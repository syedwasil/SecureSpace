import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import '../services/auth_service.dart';
import '../theme/colors.dart';
import '../widgets/pin_pad.dart';
import '../main.dart'; // To access the cameras list
import 'home_screen.dart';

class LockScreen extends StatefulWidget {
  final bool justSetup;
  const LockScreen({super.key, this.justSetup = false});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen>
    with SingleTickerProviderStateMixin {
  String _pin = '';
  String _errorMsg = '';
  bool _showError = false;
  int _failedAttempts = 0;
  bool _biometricAvailable = false;
  bool _biometricEnabled = false;

  final AuthService _auth = AuthService();
  late AnimationController _shakeController;
  late Animation<double> _shakeAnim;

  CameraController? _cameraController;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _shakeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );
    _checkBiometrics();
    _initializeCamera();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.black,
      ),
    );
  }

  Future<void> _initializeCamera() async {
    final enabled = await _auth.isIntruderSelfieEnabled();
    if (!enabled || cameras.isEmpty) return;

    try {
      // Find front camera
      final frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();
    } catch (e) {
      debugPrint('Intruder camera error: $e');
    }
  }

  Future<void> _checkBiometrics() async {
    final canUse = await _auth.canUseBiometrics();
    final enabled = await _auth.isBiometricEnabled();
    if (mounted) {
      setState(() {
        _biometricAvailable = canUse;
        _biometricEnabled = enabled;
      });
      if (canUse && enabled && !widget.justSetup) {
        Future.delayed(const Duration(milliseconds: 500), _biometricAuth);
      }
    }
  }

  Future<void> _biometricAuth() async {
    final success = await _auth.authenticateBiometric();
    if (success && mounted) {
      _unlock();
    }
  }

  void _onPinChanged(String pin) {
    setState(() {
      _pin = pin;
      _showError = false;
    });
    if (pin.length == 4) {
      Future.delayed(const Duration(milliseconds: 150), _checkPin);
    }
  }

  Future<void> _checkPin() async {
    final isFake = await _auth.isFakePinLogin(_pin);
    if (isFake) {
      _unlock(fake: true);
      return;
    }

    final valid = await _auth.verifyPin(_pin);
    if (valid) {
      await _auth.resetFailedAttempts();
      _unlock();
    } else {
      _failedAttempts++;
      await _auth.incrementFailedAttempts();
      _shakeController.forward(from: 0);
      HapticFeedback.heavyImpact();

      // Capture intruder selfie after 3 attempts
      if (_failedAttempts >= 3) {
        _captureIntruderPic();
      }

      if (mounted) {
        setState(() {
          _pin = '';
          _showError = true;
          _errorMsg = _failedAttempts >= 5
              ? 'ACCESS DENIED: $_failedAttempts ATTEMPTS'
              : 'INVALID PIN: $_failedAttempts FAILED';
        });
      }
    }
  }

  Future<void> _captureIntruderPic() async {
    if (_cameraController == null ||
        !_cameraController!.value.isInitialized ||
        _isCapturing) {
      return;
    }

    try {
      _isCapturing = true;
      final image = await _cameraController!.takePicture();
      await _auth.captureIntruderSelfie(image);
    } catch (e) {
      debugPrint('Selfie capture failed: $e');
    } finally {
      _isCapturing = false;
    }
  }

  void _unlock({bool fake = false}) {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => HomeScreen(isFakeVault: fake),
        transitionsBuilder: (_, anim, __, child) {
          return FadeTransition(
            opacity: anim,
            child: ScaleTransition(
              scale: Tween<double>(begin: 1.1, end: 1.0).animate(
                CurvedAnimation(parent: anim, curve: Curves.easeOut),
              ),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Cyberpunk Background
          Container(
            decoration: const BoxDecoration(
              color: AppColors.background,
            ),
          ),

          // Background Glow Decoration
          Positioned(
            top: -100,
            right: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryGlow.withValues(alpha: 0.1),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 60),

                // Animated Logo / Icon
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(seconds: 1),
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value,
                      child: Transform.scale(
                        scale: 0.8 + (0.2 * value),
                        child: child,
                      ),
                    );
                  },
                  child: Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.primaryGlow,
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.shield_outlined,
                      color: AppColors.primary,
                      size: 44,
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                Text(
                  'SECURE SPACE',
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        letterSpacing: 4,
                        color: AppColors.primary,
                      ),
                ),

                const SizedBox(height: 8),

                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    widget.justSetup ? 'SYSTEM READY' : 'ENCRYPTION ACTIVE',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: AppColors.secondary,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // Error Output
                SizedBox(
                  height: 30,
                  child: _showError
                      ? Text(
                          _errorMsg,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            letterSpacing: 1,
                          ),
                        )
                      : null,
                ),

                const Spacer(),

                // PIN Pad with Cyberpunk styling
                AnimatedBuilder(
                  animation: _shakeAnim,
                  builder: (context, child) {
                    final offset = Curves.elasticIn.transform(_shakeAnim.value);
                    return Transform.translate(
                      offset: Offset(
                        _shakeController.isAnimating
                            ? (offset * 24 - 12) *
                                (_shakeController.value > 0.5 ? -1 : 1)
                            : 0,
                        0,
                      ),
                      child: child,
                    );
                  },
                  child: PinPad(
                    currentPin: _pin,
                    onPinChanged: _onPinChanged,
                    maxLength: 4,
                    showBiometric: _biometricAvailable && _biometricEnabled,
                    onBiometricTap: _biometricAuth,
                  ),
                ),

                const SizedBox(height: 50),

                if (_biometricAvailable && _biometricEnabled)
                  IconButton(
                    onPressed: _biometricAuth,
                    icon: const Icon(
                      Icons.fingerprint,
                      color: AppColors.secondary,
                      size: 32,
                    ),
                  )
                else
                  const SizedBox(height: 48),

                const SizedBox(height: 20),
              ],
            ),
          ),

          // Hidden camera bit
          if (_cameraController != null &&
              _cameraController!.value.isInitialized)
            const SizedBox(width: 1, height: 1, child: Opacity(opacity: 0)),
        ],
      ),
    );
  }
}
