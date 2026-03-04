import 'package:device_apps/device_apps.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:usage_stats/usage_stats.dart';
import 'dart:async';

class AppLockService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static const String _lockedAppsKey = 'vault_locked_apps';

  // Get list of installed apps (excluding system apps if desired)
  Future<List<Application>> getInstalledApps() async {
    return await DeviceApps.getInstalledApplications(
      includeAppIcons: true,
      includeSystemApps: false,
      onlyAppsWithLaunchIntent: true,
    );
  }

  // Get list of locked package IDs
  Future<Set<String>> getLockedApps() async {
    final data = await _storage.read(key: _lockedAppsKey);
    if (data == null) return {};
    return Set<String>.from(data.split(',').where((s) => s.isNotEmpty));
  }

  // Toggle lock for a package
  Future<void> toggleAppLock(String packageId) async {
    final locked = await getLockedApps();
    if (locked.contains(packageId)) {
      locked.remove(packageId);
    } else {
      locked.add(packageId);
    }
    await _storage.write(key: _lockedAppsKey, value: locked.join(','));
  }

  // Check if current foreground app is locked
  Future<String?> getActiveAppPackage() async {
    try {
      DateTime endDate = DateTime.now();
      DateTime startDate = endDate.subtract(const Duration(minutes: 1));

      List<UsageInfo> usageStats =
          await UsageStats.queryUsageStats(startDate, endDate);
      if (usageStats.isEmpty) return null;

      // Sort by last time used
      usageStats.sort((a, b) => b.lastTimeUsed!.compareTo(a.lastTimeUsed!));
      return usageStats.first.packageName;
    } catch (e) {
      return null;
    }
  }

  // Check if usage stats permission is granted
  Future<bool> checkPermission() async {
    return await UsageStats.checkUsagePermission() ?? false;
  }

  // Open usage stats settings
  Future<void> openSettings() async {
    await UsageStats.grantUsagePermission();
  }
}
