import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/biometric_service.dart';
import '../../providers/app_providers.dart';

/// 启动及从后台恢复时要求身份验证（可配置）。
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  bool _unlocked = false;
  bool _authenticating = false;
  String? _errorMessage;
  String? _availabilityMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAuthenticate());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool get _lockSuspended {
    return !ref.read(appSettingsProvider).biometricLockEnabled ||
        ref.read(biometricLockPausedProvider);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_lockSuspended) {
      return;
    }

    if (state == AppLifecycleState.paused && _unlocked) {
      setState(() => _unlocked = false);
    }
    if (state == AppLifecycleState.resumed && !_unlocked && !_authenticating) {
      _maybeAuthenticate();
    }
  }

  Future<void> _maybeAuthenticate() async {
    if (_lockSuspended) {
      if (mounted && !_unlocked) {
        setState(() => _unlocked = true);
      }
      return;
    }

    await _authenticate();
  }

  Future<void> _authenticate() async {
    if (_authenticating) {
      return;
    }

    setState(() {
      _authenticating = true;
      _errorMessage = null;
    });

    final allowDeviceCredential =
        ref.read(appSettingsProvider).allowDeviceCredential;

    final availability = await BiometricService.instance.checkAvailability(
      allowDeviceCredential: allowDeviceCredential,
    );
    if (!mounted) {
      return;
    }

    if (!availability.canAuthenticate) {
      setState(() {
        _authenticating = false;
        _availabilityMessage = availability.message;
      });
      return;
    }

    _availabilityMessage = null;

    final result = await BiometricService.instance.authenticate(
      allowDeviceCredential: allowDeviceCredential,
    );
    if (!mounted) {
      return;
    }

    setState(() {
      _authenticating = false;
      if (result.success) {
        _unlocked = true;
        _errorMessage = null;
      } else {
        _errorMessage = result.message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);

    ref.listen(appSettingsProvider, (previous, next) {
      final paused = ref.read(biometricLockPausedProvider);
      if (!next.biometricLockEnabled || paused) {
        if (!_unlocked) {
          setState(() {
            _unlocked = true;
            _errorMessage = null;
            _availabilityMessage = null;
          });
        }
        return;
      }

      final wasDisabled = previous?.biometricLockEnabled == false;
      if (wasDisabled && next.biometricLockEnabled && _unlocked) {
        setState(() => _unlocked = false);
        _maybeAuthenticate();
      }
    });

    ref.listen(biometricLockPausedProvider, (previous, next) {
      if (next && !_unlocked) {
        setState(() {
          _unlocked = true;
          _errorMessage = null;
          _availabilityMessage = null;
        });
      }
    });

    final lockPaused = ref.watch(biometricLockPausedProvider);
    if (!settings.biometricLockEnabled || lockPaused || _unlocked) {
      return widget.child;
    }

    final verifyHint = settings.allowDeviceCredential
        ? '请使用指纹、面容或设备密码验证'
        : '请使用指纹或面容验证';

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        ColoredBox(
          color: Theme.of(context).colorScheme.surface,
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.fingerprint,
                      size: 72,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'MXDownloader',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _availabilityMessage ?? verifyHint,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),
                    if (_authenticating)
                      const CircularProgressIndicator()
                    else if (_availabilityMessage == null)
                      FilledButton.icon(
                        onPressed: _authenticate,
                        icon: const Icon(Icons.fingerprint),
                        label: const Text('开始验证'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
