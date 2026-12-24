import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:spy_love/app/core/config/app_config.dart';

/// Wraps Google Sign-In and returns ID tokens for backend verification.
class GoogleSignInService {
  static bool _initialized = false;

  /// Android, iOS, and macOS can return an ID token through [authenticate].
  /// Web uses the Google-rendered button. Windows and Linux have no plugin.
  static bool get isSupported {
    if (kIsWeb) return true;
    final platform = defaultTargetPlatform;
    return platform == TargetPlatform.android ||
        platform == TargetPlatform.iOS ||
        platform == TargetPlatform.macOS;
  }

  static bool get usesRenderedButton => kIsWeb;

  /// Call once at app startup before [runApp].
  static Future<void> initAtStartup() async {
    if (_initialized || !isSupported) return;

    await GoogleSignIn.instance.initialize(
      clientId: kIsWeb ? AppConfig.googleWebClientId : null,
      // Web GIS rejects serverClientId; mobile uses it to mint the ID token.
      serverClientId: kIsWeb ? null : AppConfig.googleWebClientId,
    );
    _initialized = true;
  }

  /// Web sign-in completes through GIS, then this stream yields the ID token.
  static Stream<String> webIdTokens() {
    return GoogleSignIn.instance.authenticationEvents
        .where((event) => event is GoogleSignInAuthenticationEventSignIn)
        .map((event) {
          final account =
              (event as GoogleSignInAuthenticationEventSignIn).user;
          return account.authentication.idToken ?? '';
        })
        .where((token) => token.isNotEmpty);
  }

  Future<void> ensureInitialized() async {
    if (!_initialized) {
      await initAtStartup();
    }
  }

  /// Returns a Google ID token, or null if the user cancelled.
  Future<String?> getIdToken() async {
    await ensureInitialized();

    if (!GoogleSignIn.instance.supportsAuthenticate()) {
      throw UnsupportedError('Google Sign-In is not supported on this platform');
    }

    try {
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null || token.isEmpty) {
        throw StateError('Google did not return an ID token');
      }
      return token;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      rethrow;
    } on PlatformException catch (e) {
      if (e.code == 'channel-error') {
        throw StateError(
          'Google Sign-In native plugin is not loaded. '
          'Stop the app, run "flutter clean", then "flutter run" for a full rebuild.',
        );
      }
      rethrow;
    }
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    await GoogleSignIn.instance.signOut();
  }
}
