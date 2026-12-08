import 'package:food_user_app/features/address/domain/entities/address.dart';

class AddressDto {
  final String id;
  final String? name;
  final String? fullAddress;
  final String? buildingNumber;
  final String? floor;
  final String? apartment;
  final double? lat;
  final double? lng;
  final String? type;

  /// Backend `is_default`: the single default delivery address of the user.
  final bool isDefault;

  const AddressDto({
    required this.id,
    this.name,
    this.fullAddress,
    this.buildingNumber,
    this.floor,
    this.apartment,
    this.lat,
    this.lng,
    this.type,
    this.isDefault = false,
  });

  /// Accepts `true` / `1` / `"1"` / `"true"`.
  static bool _parseBool(dynamic v) {
    if (v is bool) return v;
    if (v is num) return v == 1;
    if (v is String) {
      final t = v.trim().toLowerCase();
      return t == '1' || t == 'true';
    }
    return false;
  }

  /// Address type is `home` | `work` | `other`. Legacy `primary` is `home`.
  static String? _normalizeType(String? raw) {
    final t = raw?.trim().toLowerCase();
    if (t == null || t.isEmpty) return null;
    if (t == 'primary' || t == 'home') return 'home';
    if (t == 'work') return 'work';
    return 'other';
  }

  factory AddressDto.fromJson(Map<String, dynamic> json) {
    double? parseDouble(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v.trim());
      return null;
    }

    return AddressDto(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String?,
      fullAddress: json['full_address'] as String?,
      buildingNumber: json['building_number']?.toString(),
      floor: json['floor']?.toString(),
      apartment: json['apartment']?.toString(),
      lat: parseDouble(json['lat']),
      lng: parseDouble(json['long']) ?? parseDouble(json['lng']),
      type: _normalizeType(json['type']?.toString()),
      isDefault: _parseBool(json['is_default']),
    );
  }

  Address toEntity() {
    return Address(
      id: id,
      label: name ?? '',
      fullAddress:
          fullAddress ??
          '${buildingNumber ?? ''} ${floor ?? ''} ${apartment ?? ''}'.trim(),
      lat: lat,
      lng: lng,
      streetNumber: '',
      buildingNumber: buildingNumber ?? '',
      floor: floor ?? '',
      apartment: apartment ?? '',
      addressType: type?.toUpperCase() ?? 'OTHER',
      isDefault: isDefault,
    );
  }
}
