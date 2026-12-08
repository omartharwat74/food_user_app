import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:food_user_app/core/errors/failures.dart';

/// One page of a `{ items, meta: { current_page, last_page } }` response.
class PageResult<T> extends Equatable {
  const PageResult({
    required this.items,
    required this.currentPage,
    required this.lastPage,
  });

  final List<T> items;
  final int currentPage;
  final int lastPage;

  bool get hasMore => currentPage < lastPage;

  @override
  List<Object?> get props => [items, currentPage, lastPage];
}

typedef PageFetcher<T> = Future<Either<Failure, PageResult<T>>> Function(
  int page,
);

class PagedListState<T> extends Equatable {
  const PagedListState({
    this.items = const [],
    this.page = 0,
    this.hasMore = true,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
  });

  final List<T> items;

  /// Last page loaded; 0 before the first load.
  final int page;
  final bool hasMore;

  /// First page (or a refresh) is loading.
  final bool isLoading;
  final bool isLoadingMore;

  /// Message of the last failure. With [items] empty it is a full-screen
  /// error; otherwise loading more failed and the list stays.
  final String? error;

  bool get isInitialError => error != null && items.isEmpty && !isLoading;

  PagedListState<T> copyWith({
    List<T>? items,
    int? page,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    bool clearError = false,
  }) {
    return PagedListState<T>(
      items: items ?? this.items,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props =>
      [items, page, hasMore, isLoading, isLoadingMore, error];
}

/// Infinite list over a paginated endpoint.
class PagedListCubit<T> extends Cubit<PagedListState<T>> {
  PagedListCubit(this._fetch) : super(PagedListState<T>());

  final PageFetcher<T> _fetch;

  /// Loads page 1, replacing whatever is shown.
  Future<void> refresh() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    final result = await _fetch(1);
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(isLoading: false, error: failure.message),
      ),
      (page) => emit(
        PagedListState<T>(
          items: page.items,
          page: page.currentPage,
          hasMore: page.hasMore,
        ),
      ),
    );
  }

  /// Loads the next page, if any. Safe to call repeatedly while scrolling.
  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    if (state.page == 0) return refresh();

    emit(state.copyWith(isLoadingMore: true, clearError: true));
    final result = await _fetch(state.page + 1);
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(isLoadingMore: false, error: failure.message),
      ),
      (page) => emit(
        state.copyWith(
          items: [...state.items, ...page.items],
          page: page.currentPage,
          hasMore: page.hasMore,
          isLoadingMore: false,
        ),
      ),
    );
  }
}
