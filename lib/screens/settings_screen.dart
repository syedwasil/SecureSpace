import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/vault_service.dart';
import '../services/app_lock_service.dart';
import '../theme/colors.dart';
import 'lock_screen.dart';
import 'trash_screen.dart';
import 'intruder_selfie_screen.dart';
import 'app_lock_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final AuthService _auth = AuthService();
  final VaultService _vault = VaultService();
  final AppLockService _appLock = AppLockService();

  bool _biometricEnabled = false;
  bool _canUseBiometrics = false;
  bool _intruderSelfie = false;
  int _autoLockMinutes = 5;
  bool _hasFakePin = false;
  int _vaultSizeBytes = 0;
  int _intruderCount = 0;
  int _lockedAppsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final bio = await _auth.isBiometricEnabled();
    final canBio = await _auth.canUseBiometrics();
    final intruder = await _auth.isIntruderSelfieEnabled();
    final lock = await _auth.getAutoLockMinutes();
    final fake = await _auth.hasFakePin();
    final size = await _vault.getVaultStorageBytes();
    final selfies = await _auth.getIntruderSelfies();
    final lockedApps = await _appLock.getLockedApps();

    if (mounted) {
      setState(() {
        _biometricEnabled = bio;
        _canUseBiometrics = canBio;
        _intruderSelfie = intruder;
        _autoLockMinutes = lock;
        _hasFakePin = fake;
        _vaultSizeBytes = size;
        _intruderCount = selfies.length;
        _lockedAppsCount = lockedApps.length;
      });
    }
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Cyberpunk Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 30, 24, 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'SYSTEM',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: AppColors.secondary,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'SETTINGS',
                          style: Theme.of(context)
                              .textTheme
                              .displayLarge
                              ?.copyWith(
                                fontSize: 28,
                                letterSpacing: -1,
                              ),
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: _lockVault,
                      icon: const Icon(Icons.power_settings_new_rounded,
                          color: AppColors.danger),
                    ),
                  ],
                ),
              ),
            ),

            // Security Layer
            _sectionHeader('SECURITY LAYER'),
            _settingsTile(
              icon: Icons.vpn_key_outlined,
              iconColor: AppColors.primary,
              title: 'MASTER PIN',
              subtitle: 'Update vault entrance code',
              onTap: _changePinFlow,
            ),
            _settingsTile(
              icon: Icons.fingerprint_rounded,
              iconColor: AppColors.secondary,
              title: 'BIOMETRIC LINK',
              subtitle: _canUseBiometrics
                  ? 'Fingerprint/Face ID active'
                  : 'Unavailable',
              trailing: Switch(
                value: _biometricEnabled && _canUseBiometrics,
                onChanged: _canUseBiometrics
                    ? (val) async {
                        await _auth.setBiometricEnabled(val);
                        setState(() => _biometricEnabled = val);
                      }
                    : null,
              ),
            ),
            _settingsTile(
              icon: Icons.timer_outlined,
              iconColor: AppColors.warning,
              title: 'AUTO-LOCK',
              subtitle: _autoLockLabel(_autoLockMinutes),
              onTap: _showAutoLockPicker,
            ),

            // Advanced Protection
            _sectionHeader('ADVANCED PROTECTION'),
            _settingsTile(
              icon: Icons.camera_front_outlined,
              iconColor: AppColors.danger,
              title: 'INTRUDER SELFIE',
              subtitle: 'Capture on failed attempts',
              trailing: Switch(
                value: _intruderSelfie,
                onChanged: (val) async {
                  await _auth.setIntruderSelfieEnabled(val);
                  setState(() => _intruderSelfie = val);
                },
              ),
            ),
            if (_intruderSelfie)
              _settingsTile(
                icon: Icons.photo_camera_back_outlined,
                iconColor: AppColors.danger,
                title: 'INTRUSION LOGS',
                subtitle: '$_intruderCount captures recorded',
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const IntruderSelfieScreen()),
                  );
                  _loadSettings();
                },
              ),
            _settingsTile(
              icon: Icons.app_registration_rounded,
              iconColor: AppColors.primary,
              title: 'APP LOCK',
              subtitle: '$_lockedAppsCount applications secured',
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AppLockScreen()),
                );
                _loadSettings();
              },
            ),
            _settingsTile(
              icon: Icons.theater_comedy_outlined,
              iconColor: const Color(0xFFBC13FE),
              title: 'DECOY SYSTEM',
              subtitle: _hasFakePin ? 'Fake vault PIN active' : 'Disabled',
              onTap: _setFakePinFlow,
            ),

            // Data Sector
            _sectionHeader('DATA SECTOR'),
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.storage_rounded,
                        color: AppColors.success, size: 24),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'STORAGE OCCUPANCY',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textSecondary,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatSize(_vaultSizeBytes),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            _settingsTile(
              icon: Icons.delete_outline_rounded,
              iconColor: AppColors.danger,
              title: 'TRASH SECTOR',
              subtitle: 'Recover or delete permanently',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TrashScreen()),
              ).then((_) => _loadSettings()),
            ),
            _settingsTile(
              icon: Icons.cleaning_services_outlined,
              iconColor: AppColors.warning,
              title: 'PURGE TEMP DATA',
              subtitle: 'Clear safe-viewing cache',
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                await _vault.clearTempFiles();
                if (!mounted) return;
                messenger.showSnackBar(
                  const SnackBar(content: Text('Temporary buffer cleared')),
                );
              },
            ),

            const SliverPadding(padding: EdgeInsets.only(bottom: 60)),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            color: AppColors.textHint,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }

  Widget _settingsTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return SliverToBoxAdapter(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border, width: 1.5),
          ),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 24),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null)
                trailing
              else if (onTap != null)
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppColors.textHint,
                  size: 14,
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _autoLockLabel(int minutes) {
    if (minutes == 0) return 'Disabled';
    if (minutes == 1) return '60 Seconds';
    if (minutes < 60) return '$minutes Minutes';
    return '${minutes ~/ 60} Hour${minutes >= 120 ? 's' : ''}';
  }

  void _showAutoLockPicker() {
    final options = [0, 1, 2, 5, 10, 30];
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        side: BorderSide(color: AppColors.border, width: 1),
      ),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2))),
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'SET AUTO-LOCK TIMER',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
                letterSpacing: 2,
              ),
            ),
          ),
          ...options.map(
            (min) => ListTile(
              title: Text(
                _autoLockLabel(min).toUpperCase(),
                style: TextStyle(
                  color: _autoLockMinutes == min
                      ? AppColors.secondary
                      : AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  letterSpacing: 1,
                ),
              ),
              trailing: _autoLockMinutes == min
                  ? const Icon(Icons.check_circle_rounded,
                      color: AppColors.secondary)
                  : null,
              onTap: () async {
                await _auth.setAutoLockMinutes(min);
                setState(() => _autoLockMinutes = min);
                if (mounted) Navigator.pop(context);
              },
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Future<void> _changePinFlow() async {
    final oldPin = await _showPinDialog('ENTER MASTER PIN');
    if (oldPin == null || oldPin.length != 4) return;
    final newPin = await _showPinDialog('SET NEW MASTER PIN');
    if (newPin == null || newPin.length != 4) return;
    final confirm = await _showPinDialog('CONFIRM NEW PIN');
    if (confirm != newPin) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('PIN MISMATCH DETECTED'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
      return;
    }
    final success = await _auth.changePin(oldPin, newPin);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? 'PIN RECONFIGURED' : 'AUTHENTICATION FAILED'),
        backgroundColor: success ? AppColors.success : AppColors.danger,
      ),
    );
  }

  Future<void> _setFakePinFlow() async {
    final pin = await _showPinDialog('SET DECOY PIN');
    if (pin == null || pin.length != 4) return;
    await _auth.setupFakePin(pin);
    setState(() => _hasFakePin = true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('DECOY SYSTEM ARMED'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<String?> _showPinDialog(String title) {
    String pin = '';
    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: AppColors.background,
          title: Text(title,
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1)),
          content: TextField(
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 4,
            style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: 10,
                color: AppColors.primary),
            onChanged: (v) => setS(() => pin = v),
            decoration: const InputDecoration(
              hintText: '****',
              counterText: '',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, pin),
              child: const Text('CONFIRM'),
            ),
          ],
        ),
      ),
    );
  }

  void _lockVault() {
    _vault.clearTempFiles();
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const LockScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
      (_) => false,
    );
  }
}
