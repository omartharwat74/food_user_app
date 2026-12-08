import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:food_user_app/core/constants/app_assets.dart';
import 'package:food_user_app/core/localization/app_locale_scope.dart';
import 'package:food_user_app/core/theme/app_colors.dart';
import 'package:food_user_app/core/theme/app_spacing.dart';
import 'package:food_user_app/core/theme/app_theme_scope.dart';
import 'package:food_user_app/core/theme/text_styles.dart';
import 'package:food_user_app/core/widgets/app_media.dart';
import 'package:food_user_app/features/auth/presentation/widgets/app_language_picker_modal.dart';
import 'package:food_user_app/l10n/app_localizations.dart';
import 'package:food_user_app/core/widgets/app_directional_icons.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:food_user_app/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:food_user_app/features/profile/presentation/bloc/profile_event.dart';
import 'package:food_user_app/features/profile/presentation/bloc/profile_state.dart';
import 'package:food_user_app/features/user/domain/models/update_settings_request.dart';
import 'package:food_user_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:food_user_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:food_user_app/core/services/snackbar_service.dart';
import 'package:food_user_app/core/di/injection_container.dart' as di;
import 'package:food_user_app/features/wallet/presentation/cubit/wallet_cubit.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ProfileBloc>().add(const GetSettingsEvent());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = AppLocaleScope.of(context).locale;
    final themeController = AppThemeScope.of(context);
    final themeMode = themeController.themeMode;
    final isDark = switch (themeMode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system => Theme.of(context).brightness == Brightness.dark,
    };

    return BlocConsumer<ProfileBloc, ProfileState>(
      listener: (context, state) {
        if (state.deleteAccountSuccess) {
          context.read<AuthBloc>().add(const LogoutRequested());
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                l10n.deleteAccountSuccess,
                style: AppTextStyles.snackBarMessage(context),
              ),
            ),
          );
        }
        if (state.updateSettingsSuccess) {
          di.sl<SnackbarService>().showSuccess(l10n.settingsUpdatedSuccess);
        }
        if (state.errorMessage != null) {
          di.sl<SnackbarService>().showError(state.errorMessage!);
        }
      },
      builder: (context, state) {
        final notificationsEnabled = state.settings?.pushNotifications ?? true;

        return Scaffold(
          backgroundColor: AppColors.scaffoldBackground(context),
          body: SafeArea(
            bottom: false,
            child: Stack(
              children: [
                Column(
                  children: [
                    _SettingsHeader(title: l10n.generalSettingsTitle),
                    const SizedBox(height: 28),
                    Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: Column(
                        children: [
                          _SettingsRow(
                            iconAsset: AppAssets.generalSettingsLanguage,
                            title: l10n.changeAppLanguage,
                            trailing: _LanguageTrailing(
                              label: locale.languageCode == 'ar'
                                  ? l10n.arabicLanguage
                                  : l10n.englishLanguage,
                            ),
                            onTap: () => showAppLanguagePicker(context),
                          ),
                          _SettingsDivider(),
                          _SettingsRow(
                            iconAsset: AppAssets.generalSettingsNotifications,
                            title: l10n.notificationsControl,
                            trailing: _NotificationSwitch(
                              value: notificationsEnabled,
                              onChanged: (value) {
                                context.read<ProfileBloc>().add(
                                  UpdateSettingsEvent(
                                    UpdateSettingsRequest(
                                      pushNotifications: value,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          _SettingsDivider(),
                          _SettingsRow(
                            iconAsset: AppAssets.generalSettingsDarkMode,
                            title: l10n.darkMode,
                            trailing: _DarkModeSwitch(
                              value: isDark,
                              onChanged: (value) {
                                themeController.setThemeMode(
                                  value ? ThemeMode.dark : ThemeMode.light,
                                );
                              },
                            ),
                          ),
                          _SettingsDivider(),
                          _SettingsRow(
                            iconAsset: AppAssets.generalSettingsDeleteAccount,
                            title: l10n.deleteAccount,
                            titleColor: AppColors.error,
                            onTap: () => _showDeleteAccountDialog(context),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (state.isLoading)
                  const Positioned.fill(
                    child: ColoredBox(
                      color: Colors.black26,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showDeleteAccountDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    // B1 / Q9: warn that the wallet balance is lost with the account. Shows
    // the amount when the wallet was already loaded and is not empty.
    final wallet = context.read<WalletCubit>().state;
    final balance = double.tryParse(wallet.walletData.balance) ?? 0;
    final walletWarning = wallet.isLoaded && balance > 0
        ? l10n.deleteAccountWalletBalanceWarning(
            '${wallet.walletData.balance} ${wallet.walletData.currency}',
          )
        : l10n.deleteAccountWalletWarning;

    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteAccountConfirmationTitle),
        // LEGACY (B1): content: Text(l10n.deleteAccountConfirmationMessage),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.deleteAccountConfirmationMessage),
            const SizedBox(height: 12),
            Text(
              walletWarning,
              style: const TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.read<ProfileBloc>().add(const DeleteAccountEvent());
            },
            child: Text(
              l10n.confirm,
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.md,
        ),
        child: Row(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => context.pop(),
              child: SizedBox(
                width: 28,
                height: 28,
                child: Icon(
                  _visualBackChevronIcon(context),
                  size: 28,
                  color: AppColors.onSurface(context),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.start,
                style: AppTextStyles.appBarTitle(context).copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _visualBackChevronIcon(BuildContext context) {
  return AppDirectionalIcons.backChevron(context);
}

class _LanguageTrailing extends StatelessWidget {
  const _LanguageTrailing({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.body(context).copyWith(
            color: AppColors.paragraph(context),
            fontSize: 14,
            fontWeight: FontWeight.w500,
            height: 1.25,
          ),
        ),
        const SizedBox(width: 4),
        SizedBox(
          width: 24,
          height: 28,
          child: Icon(
            Icons.chevron_right_rounded,
            size: 24,
            color: AppColors.paragraph(context),
          ),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.iconAsset,
    required this.title,
    this.trailing,
    this.onTap,
    this.titleColor,
  });

  final String iconAsset;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 64,
        child: Row(
          children: [
            AppSvgImage.asset(iconAsset, width: 32, height: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.start,
                style: AppTextStyles.body(context).copyWith(
                  color: titleColor ?? AppColors.onSurface(context),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.25,
                ),
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Divider(height: 1, thickness: 0.5, color: AppColors.border(context));
  }
}

class _NotificationSwitch extends StatelessWidget {
  const _NotificationSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final trackColor = value
        ? AppColors.success
        : Theme.of(context).brightness == Brightness.dark
        ? AppColors.settingsDarkTrack
        : AppColors.settingsLightTrack;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Semantics(
        toggled: value,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: 56,
          height: 28,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: trackColor,
            borderRadius: BorderRadius.circular(999),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            alignment: value
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: AppColors.text,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.black.withValues(alpha: 0.12),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DarkModeSwitch extends StatelessWidget {
  const _DarkModeSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Semantics(
        toggled: value,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: 56,
          height: 28,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: AppColors.text,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.settingsSwitchBorder,
              width: 0.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.black.withValues(alpha: 0.08),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            alignment: value ? Alignment.centerLeft : Alignment.centerRight,
            child: _DarkModeSwitchKnob(value: value),
          ),
        ),
      ),
    );
  }
}

class _DarkModeSwitchKnob extends StatelessWidget {
  const _DarkModeSwitchKnob({required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: value ? AppColors.darkModeKnobOn : AppColors.darkModeKnobOff,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(
        value ? Icons.nightlight_round : Icons.wb_sunny_rounded,
        size: 16,
        color: value ? AppColors.text : AppColors.sunIcon,
      ),
    );
  }
}
