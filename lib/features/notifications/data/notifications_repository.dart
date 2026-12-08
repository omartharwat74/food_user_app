import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import 'package:food_user_app/core/constants/api_endpoints.dart';
import 'package:food_user_app/core/errors/exceptions.dart';
import 'package:food_user_app/core/errors/failures.dart';
import 'package:food_user_app/core/network/dio_error_mapper.dart';
import 'package:food_user_app/features/notifications/domain/entities/app_notification.dart';

/// Reads the notification inbox (C10).
class NotificationsRepository {
  NotificationsRepository(this._dio);

  final Dio _dio;

  Future<Either<Failure, List<AppNotification>>> getNotifications() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.notifications);
      final raw = response.data;
      if (raw is! Map<String, dynamic>) {
        return const Left(ServerFailure('Invalid notifications response'));
      }
      final data = raw['data'];
      if (data is! List) return const Right([]);
      final items = data
          .whereType<Map<String, dynamic>>()
          .map(notificationFromJson)
          .toList()
        ..sort((a, b) {
          final ad = a.createdAt, bd = b.createdAt;
          if (ad == null || bd == null) return 0;
          return bd.compareTo(ad);
        });
      return Right(items);
    } on DioException catch (e) {
      return Left(_toFailure(DioErrorMapper.map(e)));
    } catch (e) {
      return Left(_toFailure(e));
    }
  }

  /// `{ id, title, body, image, is_admin, created_at }`
  static AppNotification notificationFromJson(Map<String, dynamic> json) {
    final image = json['image']?.toString().trim();
    final isAdmin = json['is_admin'];
    return AppNotification(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      imageUrl: (image == null || image.isEmpty) ? null : image,
      isBroadcast: isAdmin == true || isAdmin == 1 || isAdmin == '1',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '')
          ?.toLocal(),
    );
  }

  static Failure _toFailure(Object error) {
    if (error is ServerException) return ServerFailure(error.message);
    if (error is NetworkException) return NetworkFailure(error.message);
    if (error is TimeoutException) return TimeoutFailure(error.message);
    if (error is UnauthorizedException) {
      return UnauthorizedFailure(error.message);
    }
    if (error is UnknownException) return UnknownFailure(error.message);
    return UnknownFailure(error.toString());
  }
}
