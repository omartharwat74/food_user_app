import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:food_user_app/core/theme/app_colors.dart';
import 'package:food_user_app/core/theme/text_styles.dart';

/// Back arrow + title row used at the top of simple list screens.
class AppBackHeader extends StatelessWidget {
  const AppBackHeader({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 16, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                Navigator.of(context).maybePop();
              }
            },
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.arrow_back_ios_new,
              size: 20,
              color: AppColors.onSurface(context),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.heading4(
                context,
              ).copyWith(fontSize: 16, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
