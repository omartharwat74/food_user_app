import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'package:food_user_app/core/constants/app_assets.dart';
import 'package:food_user_app/core/di/injection_container.dart';
import 'package:food_user_app/core/theme/app_colors.dart';
import 'package:food_user_app/core/theme/text_styles.dart';
import 'package:food_user_app/core/widgets/app_back_header.dart';
import 'package:food_user_app/core/widgets/app_media.dart';
import 'package:food_user_app/features/notifications/data/notifications_repository.dart';
import 'package:food_user_app/features/notifications/domain/entities/app_notification.dart';
import 'package:food_user_app/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:food_user_app/l10n/app_localizations.dart';

/// Notification inbox (C10): `GET /api/v1/notifications`, last 30 days,
/// newest first, grouped by day.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => NotificationsCubit(sl<NotificationsRepository>())..load(),
      child: const _NotificationsView(),
    );
  }
}

class _NotificationsView extends StatelessWidget {
  const _NotificationsView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground(context),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppBackHeader(title: l10n.notificationsTitle),
            Expanded(
              child: BlocBuilder<NotificationsCubit, NotificationsState>(
                builder: (context, state) {
                  final cubit = context.read<NotificationsCubit>();

                  if (!state.hasLoaded && state.error == null) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!state.hasLoaded && state.error != null) {
                    return _Message(
                      text: state.error!,
                      actionLabel: l10n.tryAgain,
                      onAction: cubit.load,
                    );
                  }

                  if (state.items.isEmpty) {
                    return RefreshIndicator(
                      onRefresh: cubit.load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [_EmptyNotifications(l10n: l10n)],
                      ),
                    );
                  }

                  final rows = _groupByDay(context, state.items);
                  return RefreshIndicator(
                    onRefresh: cubit.load,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: rows.length,
                      itemBuilder: (context, index) {
                        final row = rows[index];
                        if (row is String) return _DayHeader(title: row);
                        return _NotificationTile(
                          notification: row as AppNotification,
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Day titles (`String`) interleaved with their notifications.
  static List<Object> _groupByDay(
    BuildContext context,
    List<AppNotification> items,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    String dayTitle(DateTime? date) {
      if (date == null) return '';
      final day = DateTime(date.year, date.month, date.day);
      final diff = today.difference(day).inDays;
      if (diff == 0) return l10n.notificationToday;
      if (diff == 1) return l10n.notificationYesterday;
      return DateFormat.yMMMd(locale).format(date);
    }

    final rows = <Object>[];
    String? current;
    for (final item in items) {
      final title = dayTitle(item.createdAt);
      if (title != current) {
        if (title.isNotEmpty) rows.add(title);
        current = title;
      }
      rows.add(item);
    }
    return rows;
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Text(
        title,
        style: AppTextStyles.caption(context).copyWith(
          color: AppColors.paragraph(context),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final createdAt = notification.createdAt;
    final image = notification.imageUrl;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border(context), width: 0.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        notification.title,
                        style: AppTextStyles.body(
                          context,
                        ).copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (createdAt != null)
                      Text(
                        DateFormat.jm(locale).format(createdAt),
                        style: AppTextStyles.caption(context).copyWith(
                          color: AppColors.paragraph(context),
                        ),
                      ),
                  ],
                ),
                if (notification.body.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    notification.body,
                    style: AppTextStyles.caption(context).copyWith(
                      color: AppColors.paragraph(context),
                      height: 1.4,
                    ),
                  ),
                ],
                if (image != null) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: AppNetworkImage(
                      image,
                      height: 140,
                      width: double.infinity,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 96, 32, 32),
      child: Column(
        children: [
          const AppSvgImage.asset(
            AppAssets.notificationEmptyIcon,
            width: 96,
            height: 96,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.notificationsEmptyTitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.heading4(context).copyWith(fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.notificationsEmptyMessage,
            textAlign: TextAlign.center,
            style: AppTextStyles.body(context).copyWith(
              color: AppColors.paragraph(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            TextButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
