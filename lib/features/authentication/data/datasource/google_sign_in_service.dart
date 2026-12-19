import 'package:google_sign_in/google_sign_in.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/utils/app_logger.dart';

abstract interface class GoogleSignInService {
  /// Launches the Google account chooser and returns a Google ID token,
  /// or `null` if the user cancels the flow.
  Future<String?> getIdToken();

  /// Clears the cached Google session (best-effort, never throws).
  Future<void> signOut();
}

class GoogleSignInServiceImpl implements GoogleSignInService {
  GoogleSignInServiceImpl({GoogleSignIn? googleSignIn})
      : _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final GoogleSignIn _googleSignIn;
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;

    final serverClientId = ApiConstants.googleServerClientId.trim();
    await _googleSignIn.initialize(
      serverClientId: serverClientId.isEmpty ? null : serverClientId,
    );
    _initialized = true;
  }

  @override
  Future<String?> getIdToken() async {
    try {
      await _ensureInitialized();

      if (!_googleSignIn.supportsAuthenticate()) {
        throw const ApiException(
          message: 'Google Sign-In is not supported on this platform.',
        );
      }

      final account = await _googleSignIn.authenticate(
        scopeHint: const ['email', 'profile'],
      );

      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const ApiException(
          message:
              'Google did not return an ID token. Ensure GOOGLE_SERVER_CLIENT_ID is configured.',
        );
      }

      return idToken;
    } on GoogleSignInException catch (e, st) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        appLogger.d('Google Sign-In canceled by user.');
        return null;
      }
      appLogger.e(
        'GoogleSignInException: ${e.code} - ${e.description}',
        error: e,
        stackTrace: st,
      );
      throw ApiException(
        message: e.description?.isNotEmpty == true
            ? e.description!
            : 'Google Sign-In failed. Please try again.',
      );
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Google Sign-In unexpected error', error: e, stackTrace: st);
      throw const ApiException(
        message: 'Google Sign-In failed. Please try again.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _ensureInitialized();
      await _googleSignIn.signOut();
    } catch (e) {
      appLogger.d('Google signOut ignored: $e');
    }
  }
}
