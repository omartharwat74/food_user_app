import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_app/core/constants/api_endpoints.dart';
import 'package:food_user_app/features/user/data/datasources/user_remote_data_source.dart';

/// Records the request instead of sending it.
class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.statusCode, this.body);

  final int statusCode;
  final String body;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    return ResponseBody.fromString(
      body,
      statusCode,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// B1 / Q9: `DELETE /api/v1/profile/delete-account`, no body.
void main() {
  test('deleteAccount sends DELETE /api/v1/profile/delete-account', () async {
    final adapter = _RecordingAdapter(
      200,
      '{"status":200,"msg":"تم حذف الحساب بنجاح","data":null}',
    );
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;

    await UserRemoteDataSourceImpl(dio: dio).deleteAccount();

    expect(adapter.last?.method, 'DELETE');
    expect(adapter.last?.path, ApiEndpoints.profileDeleteAccount);
    expect(ApiEndpoints.profileDeleteAccount, '/api/v1/profile/delete-account');
    expect(adapter.last?.data, isNull);
  });

  test('422 unfinished order surfaces as an error with the server msg',
      () async {
    final adapter = _RecordingAdapter(
      422,
      '{"status":422,"msg":"لا يمكنك حذف الحساب وعندك طلب لم يكتمل بعد.","data":[]}',
    );
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;

    Object? error;
    try {
      await UserRemoteDataSourceImpl(dio: dio).deleteAccount();
    } catch (e) {
      error = e;
    }
    expect(error, isNotNull);
    expect(error.toString(), contains('لا يمكنك حذف الحساب'));
  });
}
