import 'package:in_app_update/in_app_update.dart';

/// Asks Google Play whether a newer version of the app exists (#24).
///
/// Works only for copies installed from Google Play. Anywhere else (a build
/// installed from the computer, no network) it fails quietly.
class AppUpdates {
  /// Play Console update priority (0–5) from which the update blocks the app
  /// until it's installed. Set it per release, only for critical fixes.
  static const int _immediatePriority = 4;

  /// Checks for an update. If a flexible update was downloaded, calls
  /// [onDownloaded]; the app should then offer to restart with [install].
  static Future<void> check({required void Function() onDownloaded}) async {
    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.installStatus == InstallStatus.downloaded) {
        // Downloaded earlier but not installed yet.
        onDownloaded();
        return;
      }
      if (info.updateAvailability ==
          UpdateAvailability.developerTriggeredUpdateInProgress) {
        // A blocking update was interrupted: resume it.
        await InAppUpdate.performImmediateUpdate();
        return;
      }
      if (info.updateAvailability != UpdateAvailability.updateAvailable) {
        return;
      }
      if (info.updatePriority >= _immediatePriority &&
          info.immediateUpdateAllowed) {
        await InAppUpdate.performImmediateUpdate();
      } else if (info.flexibleUpdateAllowed) {
        // Play asks the user, then downloads in the background.
        final result = await InAppUpdate.startFlexibleUpdate();
        if (result == AppUpdateResult.success) {
          onDownloaded();
        }
      }
    } catch (_) {
      // Not installed from Play, offline, or Play unavailable.
    }
  }

  /// Installs a downloaded update. The app restarts.
  static Future<void> install() async {
    try {
      await InAppUpdate.completeFlexibleUpdate();
    } catch (_) {}
  }
}
