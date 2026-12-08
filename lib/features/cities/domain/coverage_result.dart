import 'package:equatable/equatable.dart';

/// Result of `GET /api/v1/user-addresses/check-coverage` (COV / Q1).
///
/// [covered] is the only decision field. A point inside an active city but
/// outside every delivery region has [cityId]/[cityName] and null region.
class CoverageResult extends Equatable {
  const CoverageResult({
    required this.covered,
    this.cityId,
    this.cityName,
    this.regionId,
    this.regionName,
    this.motorcycleDeliveryPrice,
    this.regularBikeDeliveryPrice,
  });

  final bool covered;
  final int? cityId;
  final String? cityName;
  final int? regionId;
  final String? regionName;
  final double? motorcycleDeliveryPrice;
  final double? regularBikeDeliveryPrice;

  /// Best name to show for a covered point: the region, else the city.
  String? get displayName {
    final region = regionName?.trim();
    if (region != null && region.isNotEmpty) return region;
    final city = cityName?.trim();
    if (city != null && city.isNotEmpty) return city;
    return null;
  }

  @override
  List<Object?> get props => [
    covered,
    cityId,
    cityName,
    regionId,
    regionName,
    motorcycleDeliveryPrice,
    regularBikeDeliveryPrice,
  ];
}
