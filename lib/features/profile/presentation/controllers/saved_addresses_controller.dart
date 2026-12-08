import 'package:flutter/foundation.dart';
import 'package:food_user_app/core/usecases/usecase.dart';

import 'package:food_user_app/features/profile/domain/models/saved_address.dart';
import 'package:food_user_app/features/profile/domain/models/saved_address_input.dart';
import 'package:food_user_app/features/address/domain/entities/address.dart';
import 'package:food_user_app/features/address/domain/models/address_request.dart';
import 'package:food_user_app/features/checkout/domain/usecases/get_saved_addresses_usecase.dart';
import 'package:food_user_app/features/checkout/domain/usecases/save_address_usecase.dart';
import 'package:food_user_app/features/checkout/domain/usecases/update_address_usecase.dart';
import 'package:food_user_app/features/checkout/domain/usecases/delete_address_usecase.dart';
import 'package:food_user_app/features/checkout/domain/usecases/set_default_address_usecase.dart';

import 'package:shared_preferences/shared_preferences.dart';

class SavedAddressesController extends ChangeNotifier {
  SavedAddressesController({
    required this.getSavedAddressesUseCase,
    required this.saveAddressUseCase,
    required this.updateAddressUseCase,
    required this.deleteAddressUseCase,
    required this.setDefaultAddressUseCase,
    required this.prefs,
  });

  final GetSavedAddressesUseCase getSavedAddressesUseCase;
  final SaveAddressUseCase saveAddressUseCase;
  final UpdateAddressUseCase updateAddressUseCase;
  final DeleteAddressUseCase deleteAddressUseCase;
  final SetDefaultAddressUseCase setDefaultAddressUseCase;
  final SharedPreferences prefs;

  List<SavedAddress> _addresses = const [];
  String? _selectedAddressId;
  bool _hasLoaded = false;
  bool _isLoading = false;
  bool _isMutating = false;
  Object? _lastError;

  List<SavedAddress> get addresses => List.unmodifiable(_addresses);

  String? get selectedAddressId => _selectedAddressId;

  bool get hasLoaded => _hasLoaded;

  bool get isLoading => _isLoading;

  bool get isMutating => _isMutating;

  bool get hasError => _lastError != null;

  Object? get lastError => _lastError;

  SavedAddress? get selectedAddress {
    final selectedId = _selectedAddressId;
    if (selectedId == null) return null;

    return addressById(selectedId);
  }

  SavedAddress? addressById(String id) {
    for (final address in _addresses) {
      if (address.id == id) return address;
    }
    return null;
  }

  Future<void>? _activeLoadFuture;

  Future<void> loadAddressesIfNeeded() async {
    if (_activeLoadFuture != null) {
      await _activeLoadFuture;
      return;
    }
    if (_hasLoaded) return;
    await loadAddresses();
  }

  bool get hasCachedAddresses => prefs.getBool('has_saved_address') ?? false;

  Future<void> loadAddresses() async {
    if (_activeLoadFuture != null) {
      return _activeLoadFuture;
    }

    _activeLoadFuture = _performLoadAddresses();
    try {
      await _activeLoadFuture;
    } finally {
      _activeLoadFuture = null;
    }
  }

  Future<void> _performLoadAddresses() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    final result = await getSavedAddressesUseCase(NoParams());
    result.fold(
      (failure) {
        _lastError = failure;
        _hasLoaded = true;
      },
      (addressList) {
        final parsed = addressList.map(_mapAddressToSavedAddress).toList();
        _setAddresses(parsed);
        prefs.setBool('has_saved_address', parsed.isNotEmpty);
        _hasLoaded = true;
      },
    );

    _isLoading = false;
    notifyListeners();
  }

  void clear() {
    _addresses = const [];
    _selectedAddressId = null;
    _hasLoaded = false;
    _isLoading = false;
    _lastError = null;
    _activeLoadFuture = null;
    prefs.remove('has_saved_address');
    notifyListeners();
  }

  /// Chooses the delivery address for the current session (cart, checkout,
  /// home header). Local state only: nothing is sent to the server. The
  /// selected id is what must be sent with `GET /cart` and `POST /orders`.
  void selectAddress(String id) {
    if (_selectedAddressId == id || addressById(id) == null) return;
    _selectedAddressId = id;
    notifyListeners();
  }

  /// Makes [id] the user's default address on the server
  /// (`PUT user-addresses/edit` with `is_default=true`). Only called from the
  /// explicit "make default" action in the address book.
  Future<bool> setDefaultAddress(String id) async {
    if (addressById(id) == null) return false;
    final ok = await _mutate(() async {
      final result = await setDefaultAddressUseCase(id);
      result.fold((f) => throw f, (_) => null);
    });
    if (ok) selectAddress(id);
    return ok;
  }

  Future<bool> addAddress(SavedAddressInput input) async {
    _logAddressDebug('SavedAddressesController.addAddress');
    return _mutate(() async {
      final result = await saveAddressUseCase(_mapInputToRequest(input));
      return result.fold((f) => throw f, (_) => null);
    });
  }

  Future<bool> updateAddress({
    required String id,
    required SavedAddressInput input,
  }) async {
    return _mutate(() async {
      final result = await updateAddressUseCase(
        UpdateAddressParams(id: id, request: _mapInputToRequest(input)),
      );
      return result.fold((f) => throw f, (_) => null);
    });
  }

  Future<bool> deleteAddress(String id) async {
    // The server promotes the newest remaining address to default when the
    // default one is deleted; the reload in _mutate picks that up.
    return _mutate(() async {
      final result = await deleteAddressUseCase(id);
      result.fold((f) => throw f, (_) => null);
    });
  }

  Future<bool> _mutate(Future<void> Function() action) async {
    if (_isMutating) return false;
    _isMutating = true;
    _lastError = null;
    notifyListeners();
    try {
      await action();
      await loadAddresses();
      return true;
    } catch (error) {
      _lastError = error;
      notifyListeners();
      return false;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  void _setAddresses(List<SavedAddress> addresses) {
    _addresses = addresses;
    if (_addresses.isEmpty) {
      _selectedAddressId = null;
      return;
    }

    // Keep the session's choice if it still exists; otherwise fall back to
    // the server default (returned first), then to the first address.
    final currentStillExists =
        _selectedAddressId != null && addressById(_selectedAddressId!) != null;
    if (currentStillExists) return;
    final defaults = _addresses.where((address) => address.isDefault);
    _selectedAddressId = defaults.isNotEmpty
        ? defaults.first.id
        : _addresses.first.id;
  }

  SavedAddress _mapAddressToSavedAddress(Address address) {
    return SavedAddress(
      id: address.id,
      name: address.label,
      fullAddress: address.fullAddress,
      latitude: address.lat,
      longitude: address.lng,
      streetNumber: address.streetNumber,
      buildingNumber: address.buildingNumber,
      floor: address.floor,
      apartment: address.apartment,
      addressType: SavedAddress.normalizeType(address.addressType),
      isDefault: address.isDefault,
    );
  }

  AddressRequest _mapInputToRequest(SavedAddressInput input) {
    return AddressRequest(
      label: input.label,
      fullAddress: input.fullAddress,
      lat: input.lat,
      lng: input.lng,
      streetNumber: input.streetNumber,
      buildingNumber: input.buildingNumber,
      floor: input.floor,
      apartment: input.apartment,
      addressType: input.addressType,
      isDefault: input.isDefault,
    );
  }
}

void _logAddressDebug(String message) {
  if (kDebugMode) {
    debugPrint('[ADDRESS_DEBUG] $message');
  }
}
