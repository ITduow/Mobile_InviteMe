import '../../../../core/error/app_failure.dart';
import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

/// Example Domain UseCase encapsulating business input normalization/validation
/// before calling [AuthRepository].
final class LoginUseCase {
  const LoginUseCase(this._repository);

  final AuthRepository _repository;

  Future<AuthSession> call({
    required String email,
    required String password,
  }) {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      throw const ValidationFailure('Email và mật khẩu không được để trống.');
    }

    return _repository.login(
      email: normalizedEmail,
      password: password,
    );
  }
}
