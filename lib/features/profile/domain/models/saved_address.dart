import 'dart:ui';

/// A user's saved delivery address as shown in the UI.
///
/// Backend contract: `type` is only the kind of place (`home` | `work` |
/// `other`), `name` is free text chosen by the user, `is_default` marks the
/// single default address, and `full_address` is the address text.
class SavedAddress {
  const SavedAddress({
    required this.id,
    required this.name,
    required this.fullAddress,
    this.latitude,
    this.longitude,
    this.streetNumber,
    this.buildingNumber,
    this.floor,
    this.apartment,
    this.addressType = typeHome,
    this.isDefault = false,
  });

  static const typeHome = 'home';
  static const typeWork = 'work';
  static const typeOther = 'other';

  final String id;

  /// Free-text display name (backend `name`).
  final String name;

  /// Address text (backend `full_address`).
  final String fullAddress;

  /// Null when the backend has no coordinates for this address.
  final double? latitude;
  final double? longitude;
  final String? streetNumber;
  final String? buildingNumber;
  final String? floor;
  final String? apartment;

  /// Lower-cased place type: [typeHome] | [typeWork] | [typeOther].
  final String addressType;
  final bool isDefault;

  bool get hasCoordinates => latitude != null && longitude != null;

  /// Type icon (PNG). `other` has no dedicated asset; see [isOtherType].
  String? get iconAsset {
    switch (addressType) {
      case typeWork:
        return 'assets/images/icons/address/address_type_work.png';
      case typeOther:
        return null;
      default:
        return 'assets/images/icons/address/address_type_home.png';
    }
  }

  bool get isOtherType => addressType == typeOther;

  /// Display title: the user's name for the address, or the translated type
  /// when no name was saved.
  String title(Locale locale) {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty) return trimmed;
    return typeLabel(addressType, locale);
  }

  String details(Locale locale) => fullAddress;

  String location(Locale locale) => fullAddress;

  /// Up to the first two comma-separated parts of [fullAddress], skipping
  /// plus-codes. Falls back to [title].
  String? shortLocation(Locale locale) {
    final f = fullAddress.trim();
    if (f.isNotEmpty) {
      final parts = f
          .split(RegExp(r'[،,]'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty && !s.contains('+'))
          .toList();
      if (parts.isEmpty) return f;
      final shortParts = parts.take(2).toList();
      return locale.languageCode == 'ar'
          ? shortParts.join(' ، ')
          : shortParts.join(', ');
    }
    final t = title(locale).trim();
    return t.isNotEmpty ? t : null;
  }

  /// Translated place type, used when the address has no name.
  static String typeLabel(String type, Locale locale) {
    final ar = locale.languageCode == 'ar';
    switch (type) {
      case typeWork:
        return ar ? 'العمل' : 'Work';
      case typeOther:
        return ar ? 'أخرى' : 'Other';
      default:
        return ar ? 'المنزل' : 'Home';
    }
  }

  /// `home` | `work` | `other`. Legacy `primary` is `home`.
  static String normalizeType(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'work':
        return typeWork;
      case 'other':
      case 'office':
      case 'apartment':
        return typeOther;
      default:
        return typeHome;
    }
  }

  SavedAddress copyWith({bool? isDefault}) {
    return SavedAddress(
      id: id,
      name: name,
      fullAddress: fullAddress,
      latitude: latitude,
      longitude: longitude,
      streetNumber: streetNumber,
      buildingNumber: buildingNumber,
      floor: floor,
      apartment: apartment,
      addressType: addressType,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}
