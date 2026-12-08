import 'package:equatable/equatable.dart';

/// A saved card. The full card number is never stored in the app.
class PaymentCard extends Equatable {
  final String id;
  final String? gateway;
  final String? brand;
  final String? last4;

  /// Backend `card_number_masked`, e.g. `**** **** **** 0303`.
  final String? maskedNumber;
  final int? expMonth;
  final int? expYear;
  final bool isDefault;

  const PaymentCard({
    required this.id,
    this.gateway,
    this.brand,
    this.last4,
    this.maskedNumber,
    this.expMonth,
    this.expYear,
    this.isDefault = false,
  });

  /// Masked number for display: the backend's, or built from [last4].
  String get displayNumber {
    final masked = maskedNumber?.trim();
    if (masked != null && masked.isNotEmpty) return masked;
    final four = last4?.trim();
    return (four != null && four.isNotEmpty) ? '**** $four' : '****';
  }

  @override
  List<Object?> get props => [
    id,
    gateway,
    brand,
    last4,
    maskedNumber,
    expMonth,
    expYear,
    isDefault,
  ];
}
