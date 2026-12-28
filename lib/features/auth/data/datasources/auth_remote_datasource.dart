import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/interceptors/auth_interceptor.dart';
import '../models/auth_session_dto.dart';
import '../models/login_request_dto.dart';

abstract interface class AuthRemoteDataSource {
  Future<AuthSessionDto> login(LoginRequestDto request);
  Future<AuthSessionDto> loginWithGoogle(String idToken);
  Future<AuthUserDto> getCurrentUser();
  Future<AuthUserDto> updateDisplayName(String displayName);
  Future<void> logout([String? refreshToken]);
}

final class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  const AuthRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<AuthSessionDto> login(LoginRequestDto request) async {
    final response = await _dio.post<Object?>(
      ApiEndpoints.login,
      data: request.toJson(),
      options: Options(extra: const {AuthInterceptor.skipAuthKey: true}),
    );

    final parsed = ApiResponse.fromJson<AuthSessionDto>(
      response.data,
      (json) {
        if (json is! Map<String, dynamic>) {
          throw const ServerException('Phản hồi đăng nhập từ máy chủ không hợp lệ.');
        }
        return AuthSessionDto.fromJson(json);
      },
    );

    return parsed.data;
  }

  @override
  Future<AuthSessionDto> loginWithGoogle(String idToken) async {
    final response = await _dio.post<Object?>(
      ApiEndpoints.googleLogin,
      data: {'idToken': idToken},
      options: Options(extra: const {AuthInterceptor.skipAuthKey: true}),
    );

    final parsed = ApiResponse.fromJson<AuthSessionDto>(
      response.data,
      (json) {
        if (json is! Map<String, dynamic>) {
          throw const ServerException(
            'Phản hồi đăng nhập Google từ máy chủ không hợp lệ.',
          );
        }
        return AuthSessionDto.fromJson(json);
      },
    );

    return parsed.data;
  }

  @override
  Future<AuthUserDto> getCurrentUser() async {
    final response = await _dio.get<Object?>(ApiEndpoints.currentUser);
    final parsed = ApiResponse.fromJson<AuthUserDto>(
      response.data,
      (json) {
        if (json is! Map<String, dynamic>) {
          throw const ServerException('Phản hồi thông tin người dùng không hợp lệ.');
        }
        return AuthUserDto.fromJson(json);
      },
    );

    return parsed.data;
  }

  @override
  Future<AuthUserDto> updateDisplayName(String displayName) async {
    final response = await _dio.put<Object?>(
      ApiEndpoints.currentUser,
      data: {'displayName': displayName.trim()},
    );
    final parsed = ApiResponse.fromJson<AuthUserDto>(
      response.data,
      (json) {
        if (json is! Map<String, dynamic>) {
          throw const ServerException('Phản hồi cập nhật hồ sơ không hợp lệ.');
        }
        return AuthUserDto.fromJson(json);
      },
    );
    return parsed.data;
  }

  @override
  Future<void> logout([String? refreshToken]) async {
    await _dio.post<Object?>(
      ApiEndpoints.logout,
      data: refreshToken != null && refreshToken.isNotEmpty
          ? {'refreshToken': refreshToken}
          : const <String, dynamic>{},
      options: Options(extra: const {AuthInterceptor.skipAuthKey: true}),
    );
  }
}
