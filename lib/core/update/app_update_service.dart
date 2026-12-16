import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../network/api_client.dart';
import '../network/api_endpoints.dart';
import '../storage/local_storage_service.dart';
import '../../app/theme/app_colors.dart';

/// Checks the backend's admin-controlled app-version settings and, if this
/// install is out of date, shows a dialog pointing to the store listing.
/// A build below `minBuild` blocks the app (no dismiss); anything below
/// `latestBuild` is a dismissible nudge, snoozed for a day.
class AppUpdateService {
  AppUpdateService._();

  static const _snoozeKey = 'update_prompt_dismissed';
  static bool _dialogOpen = false;
  static _ResumeWatcher? _watcher;

  /// Checks once now, then again every time the app returns to the
  /// foreground — so a forced update keeps re-blocking until actually
  /// installed, and an optional one re-offers once its snooze expires.
  static void watch() {
    checkForUpdate();
    _watcher ??= _ResumeWatcher()..attach();
  }

  static Future<void> checkForUpdate() async {
    if (kIsWeb || _dialogOpen) return;
    if (!Platform.isAndroid && !Platform.isIOS) return;

    try {
      final response = await ApiClient.instance.get(ApiEndpoints.appVersion);
      final body = response.data;
      final data = body is Map && body['data'] is Map
          ? Map<String, dynamic>.from(body['data'] as Map)
          : (body is Map ? Map<String, dynamic>.from(body) : <String, dynamic>{});
      if (data['enabled'] != true) return;

      final platform = Platform.isIOS ? data['ios'] : data['android'];
      if (platform is! Map) return;

      final latestBuild = (platform['latestBuild'] as num?)?.toInt() ?? 0;
      final minBuild = (platform['minBuild'] as num?)?.toInt() ?? 0;
      final storeUrl = platform['storeUrl']?.toString() ?? '';
      if (latestBuild <= 0 || storeUrl.isEmpty) return;

      final info = await PackageInfo.fromPlatform();
      final currentBuild = int.tryParse(info.buildNumber) ?? 0;
      if (currentBuild >= latestBuild) return;

      final forced = currentBuild < minBuild;
      if (!forced && _isSnoozed(latestBuild)) return;

      final latestVersion = platform['latestVersion']?.toString() ?? '';
      final title = data['title']?.toString();
      final message = data['message']?.toString();

      _show(
        forced: forced,
        storeUrl: storeUrl,
        latestVersion: latestVersion,
        title: title,
        message: message,
        latestBuild: latestBuild,
      );
    } catch (_) {
      // Best-effort — never block the app over a failed version check.
    }
  }

  static bool _isSnoozed(int latestBuild) {
    final snoozed = LocalStorageService.to.read<Map>(_snoozeKey);
    if (snoozed == null) return false;
    final build = (snoozed['build'] as num?)?.toInt() ?? 0;
    final at = DateTime.tryParse(snoozed['at']?.toString() ?? '');
    if (build < latestBuild || at == null) return false;
    return DateTime.now().difference(at) < const Duration(days: 1);
  }

  static void _snooze(int latestBuild) {
    LocalStorageService.to.write(_snoozeKey, {
      'build': latestBuild,
      'at': DateTime.now().toIso8601String(),
    });
  }

  static void _show({
    required bool forced,
    required String storeUrl,
    required String latestVersion,
    required String? title,
    required String? message,
    required int latestBuild,
  }) {
    final context = Get.context;
    if (context == null) return;

    _dialogOpen = true;
    showDialog<void>(
      context: context,
      barrierDismissible: !forced,
      builder: (dialogContext) => PopScope(
        canPop: !forced,
        child: AlertDialog(
          title: Text(
            (title?.isNotEmpty ?? false)
                ? title!
                : (forced ? 'Update required' : 'Update available'),
          ),
          content: Text(
            (message?.isNotEmpty ?? false)
                ? message!
                : (latestVersion.isNotEmpty
                      ? 'A new version ($latestVersion) is available.'
                      : 'A new version is available.'),
          ),
          actions: [
            if (!forced)
              TextButton(
                onPressed: () {
                  _snooze(latestBuild);
                  Navigator.of(dialogContext).pop();
                },
                child: const Text('Later'),
              ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () => launchUrl(
                Uri.parse(storeUrl),
                mode: LaunchMode.externalApplication,
              ),
              child: const Text('Update now'),
            ),
          ],
        ),
      ),
    ).then((_) => _dialogOpen = false);
  }
}

class _ResumeWatcher extends WidgetsBindingObserver {
  void attach() => WidgetsBinding.instance.addObserver(this);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) AppUpdateService.checkForUpdate();
  }
}
