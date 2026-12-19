import '../entities/login_result.dart';
import '../repositories/auth_repository.dart';

class GoogleLoginUseCase {
  GoogleLoginUseCase(this._repository);

  final AuthRepository _repository;

  /// Authenticates or registers a user via Google Sign-In.
  /// Returns `null` if the user canceled the Google account picker.
  Future<LoginResult?> call({required String role}) =>
      _repository.loginWithGoogle(role: role);
}
