import 'package:device_apps/device_apps.dart';
import 'package:flutter/material.dart';
import '../services/app_lock_service.dart';
import '../theme/colors.dart';

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final AppLockService _appLock = AppLockService();

  List<Application> _apps = [];
  Set<String> _lockedApps = {};
  bool _loading = true;
  bool _hasPermission = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final hasPerm = await _appLock.checkPermission();
    final apps = await _appLock.getInstalledApps();
    final locked = await _appLock.getLockedApps();

    // Sort apps alphabetically
    apps.sort(
        (a, b) => a.appName.toLowerCase().compareTo(b.appName.toLowerCase()));

    if (mounted) {
      setState(() {
        _hasPermission = hasPerm;
        _apps = apps;
        _lockedApps = locked;
        _loading = false;
      });
    }
  }

  Future<void> _requestPermission() async {
    await _appLock.openSettings();
    // Wait for user to come back and check again
    await Future.delayed(const Duration(seconds: 1));
    final hasPerm = await _appLock.checkPermission();
    if (mounted) setState(() => _hasPermission = hasPerm);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('APPLICATION LOCK'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _init,
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : Column(
              children: [
                if (!_hasPermission) _buildPermissionWarning(),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _apps.length,
                    itemBuilder: (context, index) {
                      final app = _apps[index];
                      final isLocked = _lockedApps.contains(app.packageName);
                      return _buildAppTile(app, isLocked);
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildPermissionWarning() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.warning),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'USAGE ACCESS REQUIRED',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: AppColors.warning,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'To monitor and lock other applications, SecureSpace needs usage statistics permission.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _requestPermission,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.warning,
              foregroundColor: Colors.black,
              minimumSize: const Size(double.infinity, 45),
            ),
            child: const Text('GRANT ACCESS'),
          ),
        ],
      ),
    );
  }

  Widget _buildAppTile(Application app, bool isLocked) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isLocked
              ? AppColors.primary.withValues(alpha: 0.5)
              : AppColors.border,
          width: 1.5,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: app is ApplicationWithIcon
            ? CircleAvatar(
                backgroundColor: Colors.transparent,
                backgroundImage: MemoryImage(app.icon),
              )
            : const Icon(Icons.apps_rounded, color: AppColors.textHint),
        title: Text(
          app.appName,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          app.packageName,
          style: const TextStyle(fontSize: 11, color: AppColors.textHint),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Switch(
          value: isLocked,
          activeColor: AppColors.primary,
          onChanged: (val) async {
            await _appLock.toggleAppLock(app.packageName);
            setState(() {
              if (val) {
                _lockedApps.add(app.packageName);
              } else {
                _lockedApps.remove(app.packageName);
              }
            });
          },
        ),
      ),
    );
  }
}
