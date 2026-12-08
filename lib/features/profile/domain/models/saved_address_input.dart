/// Pure domain value object for creating or updating a saved address.
/// ZERO dependencies on data layer.
class SavedAddressInput {
  const SavedAddressInput({
    required this.label,
    required this.fullAddress,
    required this.lat,
    required this.lng,
    this.streetNumber,
    this.buildingNumber,
    this.floor,
    this.apartment,
    this.addressType = 'home',
    this.isDefault,
  });

  /// Free-text display name (backend `name`).
  final String label;

  /// Address text that matches [lat]/[lng] (backend `full_address`).
  final String fullAddress;

  /// Null only when editing an address that has no coordinates and the
  /// location was not changed.
  final double? lat;
  final double? lng;
  final String? streetNumber;
  final String? buildingNumber;
  final String? floor;
  final String? apartment;

  /// `home` | `work` | `other`.
  final String addressType;

  /// `true` to make this the default address. Null leaves it unchanged.
  final bool? isDefault;
}
