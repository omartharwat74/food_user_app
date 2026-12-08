import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:food_user_app/features/notifications/data/notifications_repository.dart';
import 'package:food_user_app/features/notifications/domain/entities/app_notification.dart';

class NotificationsState extends Equatable {
  const NotificationsState({
    this.items = const [],
    this.isLoading = false,
    this.hasLoaded = false,
    this.error,
  });

  final List<AppNotification> items;
  final bool isLoading;
  final bool hasLoaded;
  final String? error;

  @override
  List<Object?> get props => [items, isLoading, hasLoaded, error];
}

class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._repository) : super(const NotificationsState());

  final NotificationsRepository _repository;

  Future<void> load() async {
    emit(
      NotificationsState(
        items: state.items,
        isLoading: true,
        hasLoaded: state.hasLoaded,
      ),
    );
    final result = await _repository.getNotifications();
    if (isClosed) return;
    result.fold(
      // Keep what was shown; the message is displayed with a retry.
      (failure) => emit(
        NotificationsState(
          items: state.items,
          hasLoaded: state.hasLoaded,
          error: failure.message,
        ),
      ),
      (items) => emit(NotificationsState(items: items, hasLoaded: true)),
    );
  }
}
