import 'package:equatable/equatable.dart';

/// An inbox item from `GET /api/v1/notifications`.
class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.imageUrl,
    this.isBroadcast = false,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String? imageUrl;

  /// `is_admin`: a broadcast to all users rather than a personal message.
  final bool isBroadcast;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [id, title, body, imageUrl, isBroadcast, createdAt];
}
