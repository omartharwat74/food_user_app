import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_app/core/errors/failures.dart';
import 'package:food_user_app/core/pagination/paged_list_cubit.dart';
import 'package:food_user_app/features/notifications/data/notifications_repository.dart';

void main() {
  group('PagedListCubit', () {
    test('loads pages in order and stops at the last page', () async {
      final requested = <int>[];
      final cubit = PagedListCubit<int>((page) async {
        requested.add(page);
        return Right(
          PageResult(items: [page * 10], currentPage: page, lastPage: 2),
        );
      });

      await cubit.refresh();
      await cubit.loadMore();
      await cubit.loadMore(); // already on the last page

      expect(requested, [1, 2]);
      expect(cubit.state.items, [10, 20]);
      expect(cubit.state.hasMore, isFalse);
      await cubit.close();
    });

    test('a failed next page keeps the list and the error', () async {
      final cubit = PagedListCubit<int>((page) async {
        if (page == 2) return const Left(ServerFailure('boom'));
        return const Right(PageResult(items: [1], currentPage: 1, lastPage: 3));
      });

      await cubit.refresh();
      await cubit.loadMore();

      expect(cubit.state.items, [1]);
      expect(cubit.state.error, 'boom');
      expect(cubit.state.isInitialError, isFalse);
      expect(cubit.state.hasMore, isTrue);
      await cubit.close();
    });

    test('a failed first page is a full-screen error', () async {
      final cubit = PagedListCubit<int>(
        (_) async => const Left(NetworkFailure('offline')),
      );
      await cubit.refresh();
      expect(cubit.state.isInitialError, isTrue);
      await cubit.close();
    });
  });

  group('NotificationsRepository.notificationFromJson (C10)', () {
    test('parses the Postman example', () {
      final n = NotificationsRepository.notificationFromJson(const {
        'id': 1,
        'title': 'عرض جديد',
        'body': 'خصم على كل المطاعم',
        'image': 'http://127.0.0.1:8000/storage/notifications/x.jpg',
        'is_admin': true,
        'created_at': '2026-09-05T16:00:00+00:00',
      });
      expect(n.id, '1');
      expect(n.title, 'عرض جديد');
      expect(n.isBroadcast, isTrue);
      expect(n.imageUrl, isNotNull);
      expect(n.createdAt!.toUtc(), DateTime.utc(2026, 9, 5, 16));
    });

    test('empty image becomes null', () {
      final n = NotificationsRepository.notificationFromJson(const {
        'id': 2,
        'title': 't',
        'body': 'b',
        'image': '',
        'is_admin': 0,
      });
      expect(n.imageUrl, isNull);
      expect(n.isBroadcast, isFalse);
      expect(n.createdAt, isNull);
    });
  });
}
