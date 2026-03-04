import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/colors.dart';

class PinPad extends StatelessWidget {
  final String currentPin;
  final int maxLength;
  final Function(String) onPinChanged;
  final VoidCallback? onBiometricTap;
  final bool showBiometric;

  const PinPad({
    super.key,
    required this.currentPin,
    required this.onPinChanged,
    this.maxLength = 4,
    this.onBiometricTap,
    this.showBiometric = false,
  });

  void _onDigit(String digit) {
    if (currentPin.length < maxLength) {
      HapticFeedback.lightImpact();
      onPinChanged(currentPin + digit);
    }
  }

  void _onBackspace() {
    if (currentPin.isNotEmpty) {
      HapticFeedback.lightImpact();
      onPinChanged(currentPin.substring(0, currentPin.length - 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // PIN Indicators (Glow dots)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(maxLength, (index) {
            final filled = index < currentPin.length;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled ? AppColors.primary : Colors.transparent,
                border: Border.all(
                  color: filled ? AppColors.primary : AppColors.border,
                  width: 2,
                ),
                boxShadow: filled
                    ? [
                        const BoxShadow(
                          color: AppColors.primaryGlow,
                          blurRadius: 15,
                          spreadRadius: 2,
                        ),
                      ]
                    : [],
              ),
            );
          }),
        ),
        const SizedBox(height: 48),

        // Number Grid
        Container(
          constraints: const BoxConstraints(maxWidth: 300),
          child: Column(
            children: [
              for (var row = 0; row < 3; row++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var col = 1; col <= 3; col++)
                        _PadButton(
                          label: (row * 3 + col).toString(),
                          onTap: () => _onDigit((row * 3 + col).toString()),
                        ),
                    ],
                  ),
                ),

              // Bottom row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Biometric
                  SizedBox(
                    width: 76,
                    height: 76,
                    child: showBiometric && onBiometricTap != null
                        ? _PadIconButton(
                            icon: Icons.fingerprint,
                            onTap: onBiometricTap!,
                            color: AppColors.secondary,
                          )
                        : null,
                  ),

                  // Zero
                  _PadButton(
                    label: '0',
                    onTap: () => _onDigit('0'),
                  ),

                  // Backspace
                  _PadIconButton(
                    icon: Icons.backspace_outlined,
                    onTap: _onBackspace,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PadButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const _PadButton({required this.label, required this.onTap});

  @override
  State<_PadButton> createState() => _PadButtonState();
}

class _PadButtonState extends State<_PadButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isHovered = true),
      onTapUp: (_) {
        setState(() => _isHovered = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          color: _isHovered ? AppColors.surfaceVariant : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isHovered ? AppColors.primary : AppColors.border,
            width: 1.5,
          ),
          boxShadow: _isHovered
              ? [
                  BoxShadow(
                      color: AppColors.primaryGlow.withValues(alpha: 0.3),
                      blurRadius: 10)
                ]
              : [],
        ),
        child: Center(
          child: Text(
            widget.label,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              letterSpacing: -1,
            ),
          ),
        ),
      ),
    );
  }
}

class _PadIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  const _PadIconButton({
    required this.icon,
    required this.onTap,
    required this.color,
  });

  @override
  State<_PadIconButton> createState() => _PadIconButtonState();
}

class _PadIconButtonState extends State<_PadIconButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isHovered = true),
      onTapUp: (_) {
        setState(() => _isHovered = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          color: _isHovered
              ? widget.color.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(
          widget.icon,
          color: _isHovered ? widget.color : AppColors.textSecondary,
          size: 28,
        ),
      ),
    );
  }
}
