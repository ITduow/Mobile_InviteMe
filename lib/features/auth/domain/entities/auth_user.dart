import 'package:equatable/equatable.dart';

final class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.email,
    required this.fullName,
  });

  final String id;
  final String email;
  final String fullName;

  @override
  List<Object?> get props => [id, email, fullName];
}
