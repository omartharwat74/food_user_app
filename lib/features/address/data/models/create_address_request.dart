class CreateAddressRequest {
  final String? name;
  final String? fullAddress;
  final String? buildingNumber;
  final String? floor;
  final String? apartment;
  final double? lat;
  final double? lng;

  /// `home` | `work` | `other`.
  final String? type;

  /// Optional. `true` makes this the user's default address.
  final bool? isDefault;

  const CreateAddressRequest({
    this.name,
    this.fullAddress,
    this.buildingNumber,
    this.floor,
    this.apartment,
    this.lat,
    this.lng,
    this.type,
    this.isDefault,
  });

  /// JSON body (used by `PUT user-addresses/edit`).
  Map<String, dynamic> toJson() {
    return {
      if (name != null) 'name': name,
      if (fullAddress != null) 'full_address': fullAddress,
      if (buildingNumber != null) 'building_number': buildingNumber,
      if (floor != null) 'floor': floor,
      if (apartment != null) 'apartment': apartment,
      if (lat != null) 'lat': lat,
      if (lng != null) 'long': lng,
      if (type != null) 'type': type,
      if (isDefault != null) 'is_default': isDefault,
    };
  }

  /// Multipart (form-data) fields (used by `POST user-addresses/create`).
  /// Laravel's `boolean` rule rejects the string "true", so booleans are
  /// sent as `1` / `0`.
  Map<String, dynamic> toFormFields() {
    final fields = toJson();
    if (isDefault != null) fields['is_default'] = isDefault! ? 1 : 0;
    return fields;
  }
}
