import 'package:batik_app/services/auth_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  AuthService service(
    void Function(RequestOptions, RequestInterceptorHandler) respond,
  ) {
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: respond));
    return AuthService(dio: dio);
  }

  test(
    'login resumes verification only for an unverified-email response',
    () async {
      const email = 'siti@example.com';
      final auth = service((request, handler) {
        expect(request.path, '/auth/login');
        expect(request.data, {'email': email, 'password': 'rahasia123'});
        handler.reject(
          DioException.badResponse(
            statusCode: 403,
            requestOptions: request,
            response: Response(
              requestOptions: request,
              statusCode: 403,
              data: {
                'data': {'email': email, 'email_verified': false},
              },
            ),
          ),
        );
      });
      final result = await auth.login(email, 'rahasia123');
      expect(result.data?.user, isNull);
      expect(result.data?.verificationEmail, email);
    },
  );

  test('login reports a non-JSON upstream response as an error', () async {
    final auth = service((request, handler) {
      handler.reject(
        DioException.badResponse(
          statusCode: 502,
          requestOptions: request,
          response: Response(
            requestOptions: request,
            statusCode: 502,
            data: 'Bad Gateway',
          ),
        ),
      );
    });
    final result = await auth.login('siti@example.com', 'rahasia123');
    expect(result.isSuccess, isFalse);
    expect(result.message, isNotEmpty);
  });

  test(
    'email verification accepts the documented partial user payload',
    () async {
      const email = 'siti@example.com';
      final auth = service((request, handler) {
        expect(request.path, '/auth/email/verify');
        expect(request.data, {'email': email, 'otp': '001234'});
        handler.resolve(
          Response(
            requestOptions: request,
            data: {
              'data': {
                'email_verified': true,
                'user': {'id': 7, 'email': email},
              },
            },
          ),
        );
      });
      expect((await auth.verifyEmail(email, '001234')).isSuccess, isTrue);
    },
  );
}
