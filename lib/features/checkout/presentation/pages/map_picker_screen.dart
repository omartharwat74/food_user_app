import 'dart:async';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

import 'package:food_user_app/core/constants/app_assets.dart';
import 'package:food_user_app/core/constants/app_constants.dart';
import 'package:food_user_app/core/maps/places_new_api.dart';
import 'package:food_user_app/core/testing/test_location.dart';
import 'package:food_user_app/features/cities/data/cities_repository.dart';
import 'package:food_user_app/features/cities/domain/active_city.dart';
import 'package:food_user_app/features/cities/data/coverage_repository.dart';
import 'package:food_user_app/features/cities/domain/coverage_result.dart';
import 'package:food_user_app/core/di/injection_container.dart' as di;
import 'package:food_user_app/core/router/route_names.dart';
import 'package:food_user_app/core/utils/app_language.dart';
import 'package:food_user_app/core/theme/app_colors.dart';
import 'package:food_user_app/core/theme/text_styles.dart';
import 'package:food_user_app/core/widgets/app_search_field.dart';
import 'package:food_user_app/core/widgets/keyboard_dismiss_on_tap.dart';
import 'package:food_user_app/features/checkout/domain/entities/map_picker_result.dart';
import 'package:food_user_app/l10n/app_localizations.dart';
import 'package:food_user_app/core/widgets/app_directional_icons.dart';

class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    this.initialAddress,
    this.mode = MapPickerMode.select,
  });

  factory MapPickerScreen.fromArgs(MapPickerArgs args) {
    return MapPickerScreen(
      initialLatitude: args.initialLatitude,
      initialLongitude: args.initialLongitude,
      initialAddress: args.initialAddress,
      mode: args.mode,
    );
  }

  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialAddress;
  final MapPickerMode mode;

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  /// Two points closer than this (~1 m) are treated as the same location.
  static const _samePointEpsilon = 0.00001;
  static const _userZoom = 16.0;

  static String get _googleWebServicesApiKey {
    try {
      return dotenv.env['GOOGLE_MAPS_WEB_API_KEY'] ?? '';
    } catch (_) {
      // .env not loaded: Google web services are unavailable.
      return '';
    }
  }

  /// Language for Google requests: same source as the API `local` header.
  static String get _mapsLanguage => AppLanguage.resolve(
    di.sl.isRegistered<SharedPreferences>() ? di.sl<SharedPreferences>() : null,
  );

  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();

  GoogleMapController? _mapController;
  LatLng? _pendingCameraTarget;
  Timer? _searchDebounce;

  /// Current camera target. Updated on every camera frame without rebuilding.
  /// Without an initial location it is only set once the active city is
  /// known ([_hasMapAnchor]).
  late LatLng _selectedLatLng;
  late double _initialZoom;

  /// Active city from `GET /api/v1/cities` (Q8 / C18): map fallback center,
  /// camera framing and the "outside the service area" hint.
  ActiveCity? _city;
  bool _citiesLoading = false;
  bool _noServiceArea = false;

  /// The pin is outside [_city]'s boundary (UX hint only — the delivery
  /// decision is the server's `check-coverage`).
  bool _outsideCity = false;

  /// True once the map has somewhere to open: the saved point or the city.
  bool _hasMapAnchor = false;

  /// Server answer of `check-coverage` (COV / Q1) for [_coverageLatLng].
  /// This is the final delivery decision; the city boundary is only a hint.
  CoverageResult? _coverage;
  LatLng? _coverageLatLng;
  bool _checkingCoverage = false;
  bool _coverageFailed = false;
  int _coverageRequestId = 0;
  Timer? _coverageDebounce;

  /// Last successful geocode: [_resolvedAddress] is the text of exactly
  /// [_resolvedLatLng]. Confirming is only allowed while the camera is still
  /// on that point, so coordinates and text always match.
  LatLng? _resolvedLatLng;
  String? _resolvedAddress;

  bool _isResolvingAddress = false;
  bool _geocodeFailed = false;

  /// Incremented for every geocode / place lookup; stale responses whose id
  /// no longer matches are ignored.
  int _lookupRequestId = 0;

  bool _isSearching = false;
  List<_PlacePrediction> _predictions = const [];
  bool _didStartLocationInitialization = false;

  bool get _hasInitialLocation =>
      widget.initialLatitude != null && widget.initialLongitude != null;

  bool get _canConfirm =>
      _hasMapAnchor &&
      !_noServiceArea &&
      !_isResolvingAddress &&
      _resolvedAddress != null &&
      _resolvedLatLng != null &&
      _isSamePoint(_resolvedLatLng!, _selectedLatLng) &&
      // COV: wait for the coverage answer of this point; block when the
      // server says it is not covered. A failed check does not block (the
      // server validates again on save — 422).
      !_checkingCoverage &&
      !_isKnownNotCovered;

  /// Coverage of the current pin, when the answer belongs to it.
  CoverageResult? get _currentCoverage {
    final at = _coverageLatLng;
    if (_coverage == null || at == null) return null;
    return _isSamePoint(at, _selectedLatLng) ? _coverage : null;
  }

  bool get _isKnownNotCovered => _currentCoverage?.covered == false;

  static bool _isSamePoint(LatLng a, LatLng b) =>
      (a.latitude - b.latitude).abs() < _samePointEpsilon &&
      (a.longitude - b.longitude).abs() < _samePointEpsilon;

  @override
  void initState() {
    super.initState();
    if (_hasInitialLocation) {
      _selectedLatLng = LatLng(
        widget.initialLatitude!,
        widget.initialLongitude!,
      );
      _initialZoom = _userZoom;
      final initialAddress = widget.initialAddress?.trim();
      if (initialAddress != null && initialAddress.isNotEmpty) {
        // The saved text belongs to the saved point: keep it until the
        // user moves the map.
        _resolvedLatLng = _selectedLatLng;
        _resolvedAddress = initialAddress;
      }
      _hasMapAnchor = true;
    }
    // LEGACY (C18 / Q8): fixed fallback replaced by the active city from
    // GET /api/v1/cities.
    // } else {
    //   _selectedLatLng = AppConstants.defaultCityCenter;
    //   _initialZoom = AppConstants.defaultCityZoom;
    // }
    final cached = _citiesRepository?.cachedPrimaryCity;
    if (cached != null) {
      _applyCity(cached);
    } else if (_citiesRepository?.cached != null) {
      _noServiceArea = true; // loaded before, and empty
    } else {
      _citiesLoading = true;
      unawaited(_loadCities());
    }
  }

  static CitiesRepository? get _citiesRepository =>
      di.sl.isRegistered<CitiesRepository>() ? di.sl<CitiesRepository>() : null;

  void _retryCities() {
    setState(() => _citiesLoading = true);
    unawaited(_loadCities());
  }

  /// Callers set [_citiesLoading] first.
  Future<void> _loadCities() async {
    final repository = _citiesRepository;
    if (repository == null) {
      _citiesLoading = false;
      return;
    }
    final result = await repository.getActiveCities();
    if (!mounted) return;
    setState(() {
      _citiesLoading = false;
      result.fold(
        (failure) {
          if (kDebugMode) {
            debugPrint('[MapPicker] cities failed: ${failure.message}');
          }
        },
        (cities) {
          if (cities.isEmpty) {
            _noServiceArea = true;
          } else {
            _applyCity(cities.first);
          }
        },
      );
    });
  }

  /// Uses [city] as the fallback center (when there is no saved point) and
  /// for the boundary hint.
  void _applyCity(ActiveCity city) {
    _city = city;
    _noServiceArea = false;
    if (!_hasMapAnchor) {
      _selectedLatLng = city.center;
      _initialZoom = AppConstants.defaultCityZoom;
      _hasMapAnchor = true;
    }
    _outsideCity = !city.contains(_selectedLatLng);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didStartLocationInitialization) return;
    _didStartLocationInitialization = true;
    if (!_hasInitialLocation) {
      // Starts on the city center (not presented as the user's location)
      // and moves to the real position if it can be obtained.
      unawaited(_goToMyLocation(userInitiated: false));
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _coverageDebounce?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final String addressText;
    if (_isResolvingAddress) {
      addressText = l10n.mapPickerLoadingAddress;
    } else if (_canConfirm) {
      addressText = _resolvedAddress!;
    } else if (_geocodeFailed) {
      addressText = l10n.mapPickerFailedAddressHint;
    } else {
      addressText = l10n.mapPickerLoadingAddress;
    }

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.scaffoldBackground(context),
      body: KeyboardDismissOnTap(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 0),
                child: _MapHeader(
                  title: widget.mode == MapPickerMode.onboarding
                      ? l10n.chooseLocationOnboarding
                      : l10n.chooseLocation,
                  subtitle: widget.mode == MapPickerMode.onboarding
                      ? l10n.helpUsReachYouFaster
                      : null,
                  showBackButton:
                      widget.mode != MapPickerMode.onboarding &&
                      context.canPop(),
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SearchLocationField(
                        label: l10n.searchForAddress,
                        controller: _searchController,
                        focusNode: _searchFocusNode,
                        onChanged: _onSearchChanged,
                        isLoading: _isSearching,
                      ),
                      _PredictionsList(
                        predictions: _predictions,
                        onSelected: _selectPrediction,
                      ),
                      const SizedBox(height: 12),
                      if (_hasMapAnchor && !_noServiceArea)
                        _MapPreview(
                          initialLatLng: _selectedLatLng,
                          initialZoom: _initialZoom,
                          onMapCreated: _onMapCreated,
                          onCameraMove: _onCameraMove,
                          onCameraIdle: _onCameraIdle,
                          onMyLocation: () =>
                              _goToMyLocation(userInitiated: true),
                          myLocationTooltip: l10n.mapPickerMyLocation,
                          mapStyle: isDarkMode ? AppColors.darkMapStyle : null,
                          cityBoundary: _city?.boundary ?? const [],
                        )
                      else
                        _MapStatusBox(
                          message: _noServiceArea
                              ? l10n.mapPickerNoServiceArea
                              : _citiesLoading
                              ? l10n.mapPickerLoadingServiceArea
                              : l10n.mapPickerServiceAreaError,
                          isLoading: _citiesLoading,
                          retryLabel: (!_noServiceArea && !_citiesLoading)
                              ? l10n.tryAgain
                              : null,
                          onRetry: _retryCities,
                        ),
                      const SizedBox(height: 16),
                      if (_hasMapAnchor && !_noServiceArea)
                        _SelectedLocationRow(text: addressText),
                      if (_hasMapAnchor && !_noServiceArea)
                        ..._coverageLines(context, l10n),
                      // The boundary hint only while the server's coverage
                      // answer for this point is unknown.
                      if (_hasMapAnchor &&
                          _outsideCity &&
                          _city != null &&
                          _currentCoverage == null &&
                          !_checkingCoverage) ...[
                        const SizedBox(height: 8),
                        Text(
                          l10n.mapPickerOutsideServiceArea(_city!.name),
                          style: AppTextStyles.caption(
                            context,
                          ).copyWith(color: AppColors.error, fontSize: 12),
                        ),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              _BottomBar(
                label: l10n.confirmLocation,
                onTap: _canConfirm ? _confirmLocation : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// COV: one status line under the address for the current pin.
  List<Widget> _coverageLines(BuildContext context, AppLocalizations l10n) {
    final String text;
    final Color color;
    final coverage = _currentCoverage;
    if (_checkingCoverage) {
      text = l10n.mapPickerCheckingCoverage;
      color = AppColors.paragraph(context);
    } else if (coverage != null && coverage.covered) {
      final name = coverage.displayName;
      if (name == null) return const [];
      text = l10n.mapPickerCoveredRegion(name);
      color = AppColors.success;
    } else if (coverage != null) {
      text = l10n.mapPickerNotCovered;
      color = AppColors.error;
    } else if (_coverageFailed) {
      text = l10n.mapPickerCoverageCheckFailed;
      color = AppColors.paragraph(context);
    } else {
      return const [];
    }
    return [
      const SizedBox(height: 8),
      Text(
        text,
        style: AppTextStyles.caption(
          context,
        ).copyWith(color: color, fontSize: 12),
      ),
    ];
  }

  /// COV: asks the server whether [point] is covered (debounced; stale
  /// answers for an older pin are dropped).
  void _scheduleCoverageCheck(LatLng point) {
    final at = _coverageLatLng;
    if (at != null &&
        _isSamePoint(at, point) &&
        (_checkingCoverage || _coverage != null)) {
      return; // already known / in flight for this point
    }
    _coverageDebounce?.cancel();
    final requestId = ++_coverageRequestId;
    setState(() {
      _coverageLatLng = point;
      _coverage = null;
      _coverageFailed = false;
      _checkingCoverage = true;
    });
    _coverageDebounce = Timer(const Duration(milliseconds: 300), () {
      unawaited(_checkCoverage(point, requestId));
    });
  }

  Future<void> _checkCoverage(LatLng point, int requestId) async {
    final repository = di.sl.isRegistered<CoverageRepository>()
        ? di.sl<CoverageRepository>()
        : null;
    if (repository == null) {
      if (mounted && requestId == _coverageRequestId) {
        setState(() => _checkingCoverage = false);
      }
      return;
    }
    final result = await repository.checkCoverage(point);
    if (!mounted || requestId != _coverageRequestId) return;
    setState(() {
      _checkingCoverage = false;
      result.fold(
        (failure) {
          _coverageFailed = true;
          if (kDebugMode) {
            debugPrint('[MapPicker] check-coverage failed: ${failure.message}');
          }
        },
        (coverage) => _coverage = coverage,
      );
    });
  }

  void _onMapCreated(GoogleMapController controller) {
    // The first camera idle event triggers the initial geocode.
    _mapController = controller;
    final pending = _pendingCameraTarget;
    if (pending != null) {
      _pendingCameraTarget = null;
      unawaited(_moveCameraTo(pending));
      return;
    }
    // No user position yet and no saved point: frame the whole service area.
    final bounds = _city?.bounds;
    if (!_hasInitialLocation && bounds != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _pendingCameraTarget != null) return;
        unawaited(
          controller
              .animateCamera(CameraUpdate.newLatLngBounds(bounds, 32))
              .catchError((_) {}),
        );
      });
    }
  }

  /// Moves the map to the device's current position. When location is not
  /// available, explains why and offers the right settings screen.
  Future<void> _goToMyLocation({required bool userInitiated}) async {
    // TEST ONLY: "TEST GPS" switch → pretend the phone is in New Damietta.
    if (TestLocation.active) {
      await _moveCameraTo(TestLocation.newDamietta, zoom: _userZoom);
      return;
    }
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      if (!serviceEnabled) {
        _showLocationMessage(
          l10n.mapPickerLocationServiceOff,
          actionLabel: l10n.mapPickerEnableLocation,
          onAction: Geolocator.openLocationSettings,
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted) return;

      if (permission == LocationPermission.deniedForever) {
        _showLocationMessage(
          l10n.mapPickerPermissionDeniedForever,
          actionLabel: l10n.mapPickerOpenSettings,
          onAction: Geolocator.openAppSettings,
        );
        return;
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        if (userInitiated) {
          _showLocationMessage(l10n.mapPickerPermissionDenied);
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      await _moveCameraTo(
        LatLng(position.latitude, position.longitude),
        zoom: _userZoom,
      );
    } catch (_) {
      // Position unavailable: the map stays where it is.
    }
  }

  void _showLocationMessage(
    String message, {
    String? actionLabel,
    Future<bool> Function()? onAction,
  }) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 5),
        action: actionLabel != null && onAction != null
            ? SnackBarAction(label: actionLabel, onPressed: () => onAction())
            : null,
      ),
    );
  }

  Future<void> _moveCameraTo(LatLng latLng, {double zoom = _userZoom}) async {
    // The map isn't shown yet (cities still loading or failed — e.g. 404):
    // the user's real position (or TEST GPS) is a valid place to open it.
    // Never when the server said there is no service area at all.
    if (!_hasMapAnchor && !_noServiceArea) {
      if (!mounted) return;
      setState(() {
        _selectedLatLng = latLng;
        _initialZoom = zoom;
        _hasMapAnchor = true;
        final city = _city;
        _outsideCity = city != null && !city.contains(latLng);
      });
      return;
    }
    final controller = _mapController;
    if (controller == null) {
      // Map not ready yet: move there as soon as it is created.
      _pendingCameraTarget = latLng;
      return;
    }
    await controller.animateCamera(CameraUpdate.newLatLngZoom(latLng, zoom));
  }

  void _onCameraMove(CameraPosition position) {
    // Called every frame while dragging: no rebuild unless the confirm
    // state actually changes.
    _selectedLatLng = position.target;
    if (!_isResolvingAddress && mounted) {
      setState(() => _isResolvingAddress = true);
    }
  }

  void _onCameraIdle() {
    final city = _city;
    final outside = city != null && !city.contains(_selectedLatLng);
    if (outside != _outsideCity && mounted) {
      setState(() => _outsideCity = outside);
    }
    if (mounted) _scheduleCoverageCheck(_selectedLatLng);
    final resolved = _resolvedLatLng;
    if (resolved != null &&
        _resolvedAddress != null &&
        _isSamePoint(resolved, _selectedLatLng)) {
      // Back on (or never left) the already-resolved point.
      if (_isResolvingAddress && mounted) {
        setState(() => _isResolvingAddress = false);
      }
      return;
    }
    unawaited(_reverseGeocode(_selectedLatLng));
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    final query = value.trim();
    if (query.isEmpty) {
      setState(() {
        _predictions = const [];
        _isSearching = false;
      });
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      unawaited(_searchPlaces(query));
    });
  }

  Future<void> _searchPlaces(String query) async {
    if (!mounted) return;
    setState(() => _isSearching = true);

    // LEGACY (C14): legacy Places autocomplete — replaced by Places API (New).
    // final uri = Uri.https(
    //   'maps.googleapis.com',
    //   '/maps/api/place/autocomplete/json',
    //   {
    //     'input': query,
    //     'language': _mapsLanguage,
    //     'components': 'country:eg',
    //     'key': _googleWebServicesApiKey,
    //   },
    // );
    // final response = await http.get(uri);
    // ... status 'OK' / 'ZERO_RESULTS', body['predictions'] →
    //     _PlacePrediction.fromJson (place_id, description)
    try {
      final response = await http.post(
        PlacesNewApi.autocompleteUri(),
        headers: PlacesNewApi.headers(_googleWebServicesApiKey),
        body: jsonEncode(
          PlacesNewApi.autocompleteBody(
            query,
            languageCode: _mapsLanguage,
            biasCenter: _city?.center,
          ),
        ),
      );
      if (!mounted) return;
      // Ignore results for a query the user has already changed.
      if (_searchController.text.trim() != query) return;

      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode != 200) {
        _logGoogleApiFailure(
          'Places (New) autocomplete',
          status: PlacesNewApi.errorStatus(body),
          httpStatusCode: response.statusCode,
        );
        setState(() {
          _predictions = const [];
          _isSearching = false;
        });
        return;
      }

      final predictions = PlacesNewApi.parseAutocomplete(body)
          .map(
            (s) => _PlacePrediction(
              placeId: s.placeId,
              description: s.description,
            ),
          )
          .toList();

      setState(() {
        _predictions = predictions;
        _isSearching = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _predictions = const [];
        _isSearching = false;
      });
    }
  }

  Future<void> _selectPrediction(_PlacePrediction prediction) async {
    _searchDebounce?.cancel();
    _searchFocusNode.unfocus();
    _searchController.text = prediction.description;
    final requestId = ++_lookupRequestId;
    setState(() {
      _predictions = const [];
      _isResolvingAddress = true;
      _geocodeFailed = false;
    });

    // LEGACY (C14): legacy Place Details — replaced by Places API (New).
    // final uri =
    //     Uri.https('maps.googleapis.com', '/maps/api/place/details/json', {
    //       'place_id': prediction.placeId,
    //       'fields': 'geometry,formatted_address,name',
    //       'language': _mapsLanguage,
    //       'key': _googleWebServicesApiKey,
    //     });
    // final response = await http.get(uri);
    // ... status 'OK', result.geometry.location.{lat,lng},
    //     result.formatted_address
    try {
      final response = await http.get(
        PlacesNewApi.detailsUri(
          prediction.placeId,
          languageCode: _mapsLanguage,
        ),
        headers: PlacesNewApi.headers(
          _googleWebServicesApiKey,
          fieldMask: PlacesNewApi.detailsFieldMask,
        ),
      );
      if (!mounted || requestId != _lookupRequestId) return;

      final body = jsonDecode(utf8.decode(response.bodyBytes));
      final details = response.statusCode == 200
          ? PlacesNewApi.parseDetails(body)
          : null;
      if (details == null) {
        _logGoogleApiFailure(
          'Places (New) details',
          status: PlacesNewApi.errorStatus(body),
          httpStatusCode: response.statusCode,
        );
        setState(() {
          _isResolvingAddress = false;
          _geocodeFailed = true;
        });
        return;
      }

      final nextLatLng = LatLng(details.lat, details.lng);
      final formatted = details.formattedAddress;
      final nextAddress = formatted != null && formatted.isNotEmpty
          ? formatted
          : prediction.description;

      // Text and point come from the same place result.
      setState(() {
        _selectedLatLng = nextLatLng;
        _resolvedLatLng = nextLatLng;
        _resolvedAddress = nextAddress;
        _isResolvingAddress = false;
        _geocodeFailed = false;
      });
      _scheduleCoverageCheck(nextLatLng); // COV, right after the search pick

      await _moveCameraTo(nextLatLng);
    } catch (_) {
      if (!mounted || requestId != _lookupRequestId) return;
      setState(() {
        _isResolvingAddress = false;
        _geocodeFailed = true;
      });
    }
  }

  Future<void> _reverseGeocode(LatLng latLng) async {
    if (!mounted) return;
    final requestId = ++_lookupRequestId;
    setState(() {
      _isResolvingAddress = true;
      _geocodeFailed = false;
    });

    String? address;
    try {
      final uri = Uri.https('maps.googleapis.com', '/maps/api/geocode/json', {
        'latlng': '${latLng.latitude},${latLng.longitude}',
        'language': _mapsLanguage,
        'key': _googleWebServicesApiKey,
      });
      final response = await http.get(uri);
      if (!mounted || requestId != _lookupRequestId) return;

      final body = jsonDecode(response.body);
      final status = body is Map<String, dynamic>
          ? body['status'] as String?
          : null;
      if (response.statusCode == 200 && status == 'OK') {
        final results = (body as Map<String, dynamic>)['results'];
        if (results is List && results.isNotEmpty) {
          final first = results.first;
          if (first is Map<String, dynamic>) {
            address = (first['formatted_address'] as String?)?.trim();
          }
        }
      } else {
        _logGoogleApiFailure(
          'Geocoding',
          status: status,
          httpStatusCode: response.statusCode,
        );
      }
    } catch (_) {
      if (!mounted || requestId != _lookupRequestId) return;
    }

    if (!mounted || requestId != _lookupRequestId) return;
    setState(() {
      _isResolvingAddress = false;
      if (address != null && address.isNotEmpty) {
        _resolvedLatLng = latLng;
        _resolvedAddress = address;
        _geocodeFailed = false;
      } else {
        // No text for this point: confirming stays disabled.
        _resolvedLatLng = null;
        _resolvedAddress = null;
        _geocodeFailed = true;
      }
    });
  }

  void _logGoogleApiFailure(
    String apiName, {
    required String? status,
    required int httpStatusCode,
  }) {
    if (!kDebugMode) return;
    debugPrint(
      '[MapPicker] $apiName failed: status=$status, http=$httpStatusCode, '
      'key=${_googleWebServicesApiKey.isEmpty ? 'missing' : 'present'}',
    );
  }

  void _confirmLocation() {
    if (!_canConfirm) return;
    final coverage = _currentCoverage;
    final result = MapPickerResult(
      latitude: _resolvedLatLng!.latitude,
      longitude: _resolvedLatLng!.longitude,
      address: _resolvedAddress!,
      covered: coverage?.covered,
      regionName: coverage?.displayName,
    );

    if (widget.mode == MapPickerMode.add ||
        widget.mode == MapPickerMode.onboarding) {
      final query = widget.mode == MapPickerMode.onboarding
          ? '?isOnboarding=true'
          : '';
      context.push('${RouteNames.addressBookAddDetails}$query', extra: result);
    } else {
      context.pop(result);
    }
  }
}

class _PlacePrediction {
  const _PlacePrediction({required this.placeId, required this.description});

  // LEGACY (C14): legacy Places prediction JSON — replaced by
  // PlacesNewApi.parseAutocomplete.
  // factory _PlacePrediction.fromJson(Map<String, dynamic> json) {
  //   return _PlacePrediction(
  //     placeId: json['place_id'] as String? ?? '',
  //     description: json['description'] as String? ?? '',
  //   );
  // }

  final String placeId;
  final String description;
}

class _MapHeader extends StatelessWidget {
  const _MapHeader({
    required this.title,
    this.subtitle,
    this.showBackButton = true,
  });

  final String title;
  final String? subtitle;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showBackButton) ...[
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => context.pop(),
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: Icon(
                      AppDirectionalIcons.backChevron(context),
                      size: 28,
                      color: AppColors.onSurface(context),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.start,
                  style: AppTextStyles.appBarTitle(context).copyWith(
                    color: AppColors.onSurface(context),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle!,
              textAlign: TextAlign.start,
              style: TextStyle(
                color: AppColors.paragraph(context),
                fontSize: 12,
                fontFamily: 'Expo Arabic',
                fontWeight: FontWeight.w400,
                height: 1.30,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SearchLocationField extends StatelessWidget {
  const _SearchLocationField({
    required this.label,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.isLoading,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return AppSearchField(
      controller: controller,
      focusNode: focusNode,
      hint: label,
      onChanged: onChanged,
      isLoading: isLoading,
      iconAsset: AppAssets.addressSearchIcon,
      iconGap: 4,
      loadingSize: 14,
      loadingStrokeWidth: 1.5,
      hintColor: AppColors.paragraph(context),
    );
  }
}

class _PredictionsList extends StatelessWidget {
  const _PredictionsList({required this.predictions, required this.onSelected});

  final List<_PlacePrediction> predictions;
  final ValueChanged<_PlacePrediction> onSelected;

  @override
  Widget build(BuildContext context) {
    if (predictions.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsetsDirectional.only(top: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border(context), width: 0.5),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsetsDirectional.zero,
        itemCount: predictions.length,
        separatorBuilder: (_, _) => Divider(
          height: 1,
          thickness: 0.5,
          color: AppColors.border(context),
        ),
        itemBuilder: (context, index) {
          final prediction = predictions[index];
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onSelected(prediction),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              child: Text(
                prediction.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.start,
                style: AppTextStyles.caption(context).copyWith(
                  color: AppColors.onSurface(context),
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  height: 1.3,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MapPreview extends StatelessWidget {
  const _MapPreview({
    required this.initialLatLng,
    required this.initialZoom,
    required this.onMapCreated,
    required this.onCameraMove,
    required this.onCameraIdle,
    required this.onMyLocation,
    required this.myLocationTooltip,
    required this.mapStyle,
    this.cityBoundary = const [],
  });

  /// Active city outline (Q8): shows where the service area is.
  final List<LatLng> cityBoundary;
  final LatLng initialLatLng;
  final double initialZoom;
  final ValueChanged<GoogleMapController> onMapCreated;
  final CameraPositionCallback onCameraMove;
  final VoidCallback onCameraIdle;
  final VoidCallback onMyLocation;
  final String myLocationTooltip;
  final String? mapStyle;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 469,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: initialLatLng,
                zoom: initialZoom,
              ),
              // The map sits inside a scroll view: claim drag gestures so
              // panning moves the map, not the page.
              gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                Factory<OneSequenceGestureRecognizer>(
                  () => EagerGestureRecognizer(),
                ),
              },
              onMapCreated: onMapCreated,
              onCameraMove: onCameraMove,
              onCameraIdle: onCameraIdle,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              style: mapStyle,
              polygons: cityBoundary.length < 3
                  ? const <Polygon>{}
                  : {
                      Polygon(
                        polygonId: const PolygonId('active-city'),
                        points: cityBoundary,
                        strokeColor: AppColors.primary,
                        strokeWidth: 2,
                        fillColor: AppColors.primary.withValues(alpha: 0.06),
                        consumeTapEvents: false,
                      ),
                    },
            ),
            PositionedDirectional(
              end: 12,
              bottom: 12,
              child: Material(
                color: AppColors.surfaceCard(context),
                shape: const CircleBorder(),
                elevation: 2,
                child: IconButton(
                  tooltip: myLocationTooltip,
                  onPressed: onMyLocation,
                  icon: Icon(
                    Icons.my_location,
                    color: AppColors.onSurface(context),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: SvgPicture.asset(
                AppAssets.addressLocationIcon,
                width: 32,
                height: 32,
                colorFilter: const ColorFilter.mode(
                  AppColors.primary,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Takes the map's place while the service area is loading, failed, or
/// there is none (never falls back to a hard-coded city).
class _MapStatusBox extends StatelessWidget {
  const _MapStatusBox({
    required this.message,
    required this.isLoading,
    this.retryLabel,
    this.onRetry,
  });

  final String message;
  final bool isLoading;
  final String? retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 469,
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isLoading) ...[
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
          ] else
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Icon(
                Icons.location_off_outlined,
                size: 40,
                color: AppColors.onSurface(context),
              ),
            ),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.body(context),
          ),
          if (retryLabel != null && onRetry != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: Text(retryLabel!)),
          ],
        ],
      ),
    );
  }
}

class _SelectedLocationRow extends StatelessWidget {
  const _SelectedLocationRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SvgPicture.asset(
          AppAssets.addressLocationIcon,
          width: 24,
          height: 24,
          colorFilter: const ColorFilter.mode(
            AppColors.primary,
            BlendMode.srcIn,
          ),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: null,
            overflow: TextOverflow.visible,
            softWrap: true,
            textAlign: TextAlign.start,
            style: AppTextStyles.footerSecondary(context).copyWith(
              color: AppColors.onSurface(context),
              fontSize: 14,
              fontWeight: FontWeight.w400,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.label, required this.onTap});

  final String label;

  /// Null disables the button.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.of(context).padding.bottom;
    final enabled = onTap != null;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(16, 16, 16, bottomSafe + 20),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled
                ? AppColors.primary
                : AppColors.primary.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: AppTextStyles.primaryButtonLabel.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.25,
            ),
          ),
        ),
      ),
    );
  }
}
