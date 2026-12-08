import 'package:dio/dio.dart';
import 'package:food_user_app/core/utils/app_language.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageInterceptor extends Interceptor {
  final SharedPreferences prefs;

  LanguageInterceptor(this.prefs);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final language = AppLanguage.resolve(prefs);

    // Set standard Accept-Language and backend alias headers
    options.headers['Accept-Language'] = language;
    options.headers['local'] = language;
    options.headers['locale'] = language;

    super.onRequest(options, handler);
  }
}
