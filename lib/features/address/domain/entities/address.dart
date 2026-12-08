import 'package:equatable/equatable.dart';

class Address extends Equatable {
  final String id;

  /// Free-text display name chosen by the user (backend `name`).
  final String label;

  /// Human-readable address text (backend `full_address`).
  final String fullAddress;

  /// Null when the backend has no coordinates for this address.
  final double? lat;
  final double? lng;
  final String streetNumber;
  final String buildingNumber;
  final String floor;
  final String apartment;

  /// Upper-cased place type: `HOME` | `WORK` | `OTHER`.
  final String addressType;
  final bool isDefault;

  const Address({
    required this.id,
    required this.label,
    required this.fullAddress,
    required this.lat,
    required this.lng,
    required this.streetNumber,
    required this.buildingNumber,
    required this.floor,
    required this.apartment,
    required this.addressType,
    required this.isDefault,
  });

  @override
  List<Object?> get props => [
    id,
    label,
    fullAddress,
    lat,
    lng,
    streetNumber,
    buildingNumber,
    floor,
    apartment,
    addressType,
    isDefault,
  ];
}
