/// Body of `POST /user-cards/create`.
///
/// Backend (Q7): accepted fields are `card_number` + `expiry_date` only;
/// `expiry_date` must be `MM/YYYY` (e.g. `12/2026`).
///
/// The CVV is intentionally not part of this request: it must never leave
/// the device (PCI). The card form validates it locally only.
class SaveCardRequestDto {
  /// Full number, sent once so the server can derive `last_four`. It is not
  /// kept in the app after the request.
  final String cardNumber;

  /// `MM/YY` (as typed on the card form) or `MM/YYYY`; always sent as
  /// `MM/YYYY` — see [apiExpiry].
  final String expiryDate;

  // LEGACY (Q7): `is_default` is not supported by POST /user-cards/create.
  // final int isDefault;

  const SaveCardRequestDto({
    required this.cardNumber,
    required this.expiryDate,
    // LEGACY (Q7): this.isDefault = 1,
  });

  /// Normalises an expiry to the backend format `MM/YYYY`.
  /// `12/26` → `12/2026`; `12/2026` stays as is; anything else is returned
  /// trimmed so the server validation reports it.
  static String apiExpiry(String input) {
    final value = input.trim();
    final short = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(value);
    if (short != null) return '${short.group(1)}/20${short.group(2)}';
    return value;
  }

  Map<String, dynamic> toJson() {
    return {
      'card_number': cardNumber,
      'expiry_date': apiExpiry(expiryDate),
      // LEGACY (Q7): 'is_default': isDefault,
    };
  }
}
