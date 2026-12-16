import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/core/error/app_failure.dart';
import 'package:invite_me/core/error/error_mapper.dart';

void main() {
  group('ErrorMapper', () {
    final requestOptions = RequestOptions(path: '/auth/login');

    test('maps connection timeout to NetworkFailure', () {
      final dioError = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.connectionTimeout,
      );

      final failure = ErrorMapper.map(dioError);
      expect(failure, isA<NetworkFailure>());
    });

    test('maps 401 response to UnauthorizedFailure with backend message', () {
      final dioError = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.badResponse,
        response: Response<Map<String, dynamic>>(
          requestOptions: requestOptions,
          statusCode: 401,
          data: {'message': 'Token invalid'},
        ),
      );

      final failure = ErrorMapper.map(dioError);
      expect(failure, isA<UnauthorizedFailure>());
      expect(failure.message, 'Token invalid');
    });

    test('maps 422 response to ValidationFailure with fieldErrors', () {
      final dioError = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.badResponse,
        response: Response<Map<String, dynamic>>(
          requestOptions: requestOptions,
          statusCode: 422,
          data: {
            'message': 'Validation failed',
            'errors': {
              'email': ['Email is already taken'],
            },
          },
        ),
      );

      final failure = ErrorMapper.map(dioError);
      expect(failure, isA<ValidationFailure>());
      final validation = failure as ValidationFailure;
      expect(validation.message, 'Validation failed');
      expect(validation.fieldErrors['email'], ['Email is already taken']);
    });

    test('maps 500 response to ServerFailure', () {
      final dioError = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.badResponse,
        response: Response<Map<String, dynamic>>(
          requestOptions: requestOptions,
          statusCode: 500,
          data: {'message': 'Internal error'},
        ),
      );

      final failure = ErrorMapper.map(dioError);
      expect(failure, isA<ServerFailure>());
      expect(failure.code, '500');
    });
  });
}
