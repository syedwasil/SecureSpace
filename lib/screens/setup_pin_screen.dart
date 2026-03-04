import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/colors.dart';
import '../widgets/pin_pad.dart';
import 'lock_screen.dart';

class SetupPinScreen extends StatefulWidget {
  const SetupPinScreen({super.key});

  @override
  State<SetupPinScreen> createState() => _SetupPinScreenState();
}

class _SetupPinScreenState extends State<SetupPinScreen> {
  String _pin = '';
  String _confirmPin = '';
  bool _isConfirming = false;
  String? _errorMsg;
  final AuthService _auth = AuthService();

  void _onPinChanged(String pin) {
    setState(() {
      _errorMsg = null;
      if (_isConfirming) {
        _confirmPin = pin;
      } else {
        _pin = pin;
      }
    });
    if (!_isConfirming && pin.length == 4) {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) {
          setState(() {
            _isConfirming = true;
            _confirmPin = '';
          });
        }
      });
    } else if (_isConfirming && pin.length == 4) {
      _verifyAndSetup();
    }
  }

  Future<void> _verifyAndSetup() async {
    if (_confirmPin == _pin) {
      await _auth.setupPin(_pin);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LockScreen(justSetup: true)),
      );
    } else {
      setState(() {
        _errorMsg = 'PINs do not match. Try again.';
        _confirmPin = '';
        _isConfirming = false;
        _pin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 60),
                // Icon
                Container(
                  width: 80,
                  height: 80,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.primaryGradient,
                  ),
                  child: const Icon(
                    Icons.shield_rounded,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  _isConfirming ? 'Confirm Your PIN' : 'Create Your PIN',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _isConfirming
                      ? 'Enter the same PIN again to confirm'
                      : 'Choose a 4-digit PIN to secure your vault',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                // Error message
                AnimatedOpacity(
                  opacity: _errorMsg != null ? 1 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.dangerGlow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.danger),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: AppColors.danger,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _errorMsg ?? '',
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                PinPad(
                  currentPin: _isConfirming ? _confirmPin : _pin,
                  onPinChanged: _onPinChanged,
                  maxLength: 4,
                ),
                const SizedBox(height: 40),
                // Step indicator
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _StepDot(active: !_isConfirming, completed: _isConfirming),
                    const SizedBox(width: 8),
                    _StepDot(active: _isConfirming, completed: false),
                  ],
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  final bool active;
  final bool completed;
  const _StepDot({required this.active, required this.completed});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: completed || active ? 24 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: active || completed ? AppColors.primary : AppColors.border,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}
