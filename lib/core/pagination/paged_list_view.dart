import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:food_user_app/core/pagination/paged_list_cubit.dart';
import 'package:food_user_app/core/theme/app_colors.dart';
import 'package:food_user_app/core/theme/text_styles.dart';
import 'package:food_user_app/core/widgets/empty_state_widget.dart';
import 'package:food_user_app/l10n/app_localizations.dart';

/// Scrollable list for a [PagedListCubit]: first-page loading, full-screen
/// error with retry, empty state, pull-to-refresh and infinite scroll.
class PagedListView<T> extends StatefulWidget {
  const PagedListView({
    required this.itemBuilder,
    this.emptyMessage,
    this.separator,
    this.padding = const EdgeInsets.all(16),
    super.key,
  });

  final Widget Function(BuildContext context, T item) itemBuilder;
  final String? emptyMessage;
  final Widget? separator;
  final EdgeInsetsGeometry padding;

  @override
  State<PagedListView<T>> createState() => _PagedListViewState<T>();
}

class _PagedListViewState<T> extends State<PagedListView<T>> {
  static const _loadMoreThreshold = 300.0;

  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    if (position.maxScrollExtent - position.pixels <= _loadMoreThreshold) {
      context.read<PagedListCubit<T>>().loadMore();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocBuilder<PagedListCubit<T>, PagedListState<T>>(
      builder: (context, state) {
        final cubit = context.read<PagedListCubit<T>>();

        if (state.items.isEmpty && (state.isLoading || state.page == 0)) {
          if (state.isInitialError) {
            return _ErrorRetry(
              message: state.error!,
              retryLabel: l10n.tryAgain,
              onRetry: cubit.refresh,
            );
          }
          return const Center(child: CircularProgressIndicator());
        }

        if (state.items.isEmpty) {
          return RefreshIndicator(
            onRefresh: cubit.refresh,
            child: ListView(
              controller: _controller,
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 80),
                EmptyStateWidget(message: widget.emptyMessage),
              ],
            ),
          );
        }

        final showFooter = state.isLoadingMore ||
            (state.error != null && state.hasMore);

        return RefreshIndicator(
          onRefresh: cubit.refresh,
          child: ListView.separated(
            controller: _controller,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: widget.padding,
            itemCount: state.items.length + (showFooter ? 1 : 0),
            separatorBuilder: (_, _) =>
                widget.separator ?? const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index >= state.items.length) {
                if (state.isLoadingMore) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                return Center(
                  child: TextButton(
                    onPressed: cubit.loadMore,
                    child: Text(l10n.tryAgain),
                  ),
                );
              }
              return widget.itemBuilder(context, state.items[index]);
            },
          ),
        );
      },
    );
  }
}

class _ErrorRetry extends StatelessWidget {
  const _ErrorRetry({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.body(context).copyWith(
                color: AppColors.paragraph(context),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: Text(retryLabel)),
          ],
        ),
      ),
    );
  }
}
