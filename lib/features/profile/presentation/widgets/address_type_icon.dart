import 'package:flutter/material.dart';
import 'package:food_user_app/core/constants/app_assets.dart';
import 'package:food_user_app/features/profile/domain/models/saved_address.dart';

/// Icon for an address place type (`home` | `work` | `other`).
class AddressTypeIcon extends StatelessWidget {
  const AddressTypeIcon({
    super.key,
    required this.type,
    required this.color,
    this.size = 20,
  });

  final String type;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    switch (SavedAddress.normalizeType(type)) {
      case SavedAddress.typeWork:
        return Image.asset(
          AppAssets.addressTypeWork,
          width: size,
          height: size,
          color: color,
        );
      case SavedAddress.typeOther:
        return Icon(Icons.place_outlined, size: size, color: color);
      default:
        return Image.asset(
          AppAssets.addressTypeHome,
          width: size,
          height: size,
          color: color,
        );
    }
  }
}
