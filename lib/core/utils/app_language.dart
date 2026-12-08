import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Resolves the app's current language code (`ar` | `en`).
///
/// Single source for the API `local` / `Accept-Language` headers and for
/// Google Maps requests (geocoding, places), so both always use the same
/// language as the UI.
class AppLanguage {
  AppLanguage._();

  static const prefsKey = 'app_locale';

  static String resolve([SharedPreferences? prefs]) {
    final saved = prefs?.getString(prefsKey);
    if (saved == 'ar' || saved == 'en') return saved!;

    final defaultLocale = Intl.defaultLocale;
    if (defaultLocale != null) {
      if (defaultLocale.startsWith('ar')) return 'ar';
      if (defaultLocale.startsWith('en')) return 'en';
    }

    try {
      return Intl.getCurrentLocale().toLowerCase().startsWith('en')
          ? 'en'
          : 'ar';
    } catch (_) {
      return 'ar';
    }
  }
}
