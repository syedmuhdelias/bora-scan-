import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Security preferences, app lock, and screenshot protection.
class SecurityService {
  SecurityService._();
  static final SecurityService instance = SecurityService._();

  static const String prefAppLock = 'security_app_lock_enabled';
  static const String prefRequireAuthOnOpen =
      'security_require_auth_on_open';
  static const String prefEncryptDocuments = 'security_encrypt_documents';
  static const String prefEncryptSignatures = 'security_encrypt_signatures';
  static const String prefBlockScreenshots = 'security_block_screenshots';

  static const MethodChannel _screenSecureChannel = MethodChannel(
    'com.example.borascan/screen_secure',
  );

  final LocalAuthentication _localAuth = LocalAuthentication();
  SharedPreferences? _prefs;
  bool _screenshotProtectionActive = false;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  SharedPreferences get _preferences {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError('SecurityService not initialized.');
    }
    return prefs;
  }

  bool get isAppLockEnabled =>
      _preferences.getBool(prefAppLock) ?? false;

  bool get requireAuthOnOpen =>
      _preferences.getBool(prefRequireAuthOnOpen) ?? true;

  bool get encryptDocuments =>
      _preferences.getBool(prefEncryptDocuments) ?? false;

  bool get encryptSignatures =>
      _preferences.getBool(prefEncryptSignatures) ?? false;

  bool get blockScreenshots =>
      _preferences.getBool(prefBlockScreenshots) ?? true;

  bool get shouldLockOnStartup => isAppLockEnabled && requireAuthOnOpen;

  Future<void> setAppLockEnabled(bool value) async {
    await _preferences.setBool(prefAppLock, value);
    if (!value) {
      await setRequireAuthOnOpen(false);
    }
  }

  Future<void> setRequireAuthOnOpen(bool value) async {
    await _preferences.setBool(prefRequireAuthOnOpen, value);
  }

  Future<void> setEncryptDocuments(bool value) async {
    await _preferences.setBool(prefEncryptDocuments, value);
  }

  Future<void> setEncryptSignatures(bool value) async {
    await _preferences.setBool(prefEncryptSignatures, value);
  }

  Future<void> setBlockScreenshots(bool value) async {
    await _preferences.setBool(prefBlockScreenshots, value);
    if (!value && _screenshotProtectionActive) {
      await disableScreenshotProtection();
    }
  }

  Future<bool> canCheckBiometrics() async {
    try {
      return await _localAuth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isDeviceSupported() async {
    try {
      return await _localAuth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<AuthResult> authenticate({
    String reason = 'Unlock BoraScan',
  }) async {
    try {
      final supported = await isDeviceSupported();
      if (!supported) {
        return const AuthResult(
          success: false,
          message:
              'Device authentication is not available. Enable a screen lock in your device settings.',
        );
      }

      final authenticated = await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
          useErrorDialogs: true,
          sensitiveTransaction: true,
        ),
      );

      if (authenticated) {
        return const AuthResult(success: true);
      }
      return const AuthResult(
        success: false,
        message: 'Authentication failed. Please try again.',
      );
    } on PlatformException catch (_) {
      return const AuthResult(
        success: false,
        message:
            'Authentication unavailable. Use your device PIN or passcode, or check device settings.',
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message: 'Unable to authenticate. Please try again.',
      );
    }
  }

  Future<void> enableScreenshotProtection() async {
    if (!blockScreenshots || kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _screenSecureChannel.invokeMethod<void>('enable');
      _screenshotProtectionActive = true;
    } catch (_) {}
  }

  Future<void> disableScreenshotProtection() async {
    if (kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _screenSecureChannel.invokeMethod<void>('disable');
      _screenshotProtectionActive = false;
    } catch (_) {}
  }
}

class AuthResult {
  const AuthResult({required this.success, this.message});

  final bool success;
  final String? message;
}
