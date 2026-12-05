import 'package:local_auth/local_auth.dart';

class BiometricService {
  BiometricService._();

  static final BiometricService instance = BiometricService._();

  final LocalAuthentication _auth = LocalAuthentication();

  Future<BiometricAvailability> checkAvailability({
    bool allowDeviceCredential = false,
  }) async {
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) {
        return BiometricAvailability(
          canAuthenticate: false,
          message: allowDeviceCredential
              ? '当前设备未设置锁屏密码'
              : '当前设备不支持生物识别',
        );
      }

      if (!allowDeviceCredential) {
        final biometrics = await _auth.getAvailableBiometrics();
        if (biometrics.isEmpty) {
          return BiometricAvailability(
            canAuthenticate: false,
            message: '请先在系统设置中录入指纹或面部识别',
          );
        }
      }

      return const BiometricAvailability(canAuthenticate: true);
    } catch (e) {
      return BiometricAvailability(
        canAuthenticate: false,
        message: '无法检查验证方式: $e',
      );
    }
  }

  Future<BiometricAuthResult> authenticate({
    bool allowDeviceCredential = false,
  }) async {
    final availability = await checkAvailability(
      allowDeviceCredential: allowDeviceCredential,
    );
    if (!availability.canAuthenticate) {
      return BiometricAuthResult(
        success: false,
        message: availability.message ?? '无法验证身份',
      );
    }

    try {
      final success = await _auth.authenticate(
        localizedReason: '验证身份以打开 MXDownloader',
        biometricOnly: !allowDeviceCredential,
        sensitiveTransaction: false,
        persistAcrossBackgrounding: true,
      );

      if (success) {
        return const BiometricAuthResult(success: true);
      }
      return const BiometricAuthResult(
        success: false,
        message: '验证未通过',
      );
    } on LocalAuthException catch (e) {
      return BiometricAuthResult(
        success: false,
        message: _mapAuthError(e),
      );
    } catch (e) {
      return BiometricAuthResult(
        success: false,
        message: '验证失败: $e',
      );
    }
  }

  String _mapAuthError(LocalAuthException e) {
    switch (e.code) {
      case LocalAuthExceptionCode.userCanceled:
      case LocalAuthExceptionCode.systemCanceled:
        return '已取消验证';
      case LocalAuthExceptionCode.noBiometricsEnrolled:
        return '请先在系统设置中录入指纹或面部识别';
      case LocalAuthExceptionCode.noCredentialsSet:
        return '请先在系统设置中设置锁屏密码';
      case LocalAuthExceptionCode.noBiometricHardware:
        return '设备未提供生物识别硬件';
      case LocalAuthExceptionCode.biometricLockout:
      case LocalAuthExceptionCode.temporaryLockout:
        return '验证次数过多，请稍后再试';
      case LocalAuthExceptionCode.authInProgress:
        return '正在验证，请稍候';
      default:
        return e.description ?? '验证失败';
    }
  }
}

class BiometricAvailability {
  const BiometricAvailability({
    required this.canAuthenticate,
    this.message,
  });

  final bool canAuthenticate;
  final String? message;
}

class BiometricAuthResult {
  const BiometricAuthResult({
    required this.success,
    this.message,
  });

  final bool success;
  final String? message;
}
