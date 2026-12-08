import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_app/core/services/push_notification_service.dart';

void main() {
  group('PushNotificationService.orderIdFromPayload (N1)', () {
    String? read(Map<String, dynamic> data) =>
        PushNotificationService.orderIdFromPayload(data);

    test('reads order_id first', () {
      expect(read({'order_id': '42', 'orderId': '7', 'id': '1'}), '42');
    });

    test('falls back to orderId', () {
      expect(read({'type': 'ORDER_UPDATE', 'orderId': 7}), '7');
    });

    test('accepts a bare id only for order-typed messages', () {
      expect(read({'type': 'order_status_changed', 'id': '15'}), '15');
      expect(read({'type': 'promo', 'id': '15'}), isNull);
      expect(read({'id': '15'}), isNull);
    });

    test('ignores empty or zero ids', () {
      expect(read({'order_id': '', 'orderId': '0'}), isNull);
    });
  });
}
