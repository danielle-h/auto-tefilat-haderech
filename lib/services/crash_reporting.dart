import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Crash and error reports, sent to Sentry. Nothing else: no performance
/// data, no sessions, no screenshots, no user or device identifiers.
/// See docs/privacy-policy.md before changing what is sent.
class CrashReporting {
  // Not a secret: it only lets the app send reports, and ships in the app.
  // The "tefilat haderech" project, in Sentry's EU region.
  static const String _dsn =
      'https://ec27c468ef694ca4ad3e717e1da4fc51@o4509661316448256.ingest.de.sentry.io/4509740898713680';

  // Folders on the phone, which can contain the name of a file the user
  // picked (their own recording). File names can have spaces, so remove
  // everything up to a quote or the end of the line.
  static final RegExp _path =
      RegExp(r'''(/data/|/storage/|/sdcard/|content://)[^'"\n]*''');

  /// Runs [appRunner], reporting crashes from release builds only.
  static Future<void> init(AppRunner appRunner) async {
    if (!kReleaseMode || _dsn.isEmpty) {
      await appRunner();
      return;
    }
    await SentryFlutter.init(
      (options) {
        options.dsn = _dsn;
        options.sendDefaultPii = false;
        options.enableAutoSessionTracking = false;
        options.tracesSampleRate = null;
        options.enableAutoPerformanceTracing = false;
        options.attachScreenshot = false;
        options.attachThreads = false;
        // print() output can contain file paths.
        options.enablePrintBreadcrumbs = false;
        options.beforeSend = _scrub;
      },
      appRunner: appRunner,
    );
  }

  static String? _clean(String? text) => text?.replaceAll(_path, '<path>');

  static SentryEvent? _scrub(SentryEvent event, Hint hint) {
    event.user = null;
    event.serverName = null;
    final message = event.message;
    if (message != null) {
      message.formatted = _clean(message.formatted) ?? '';
      message.template = _clean(message.template);
    }
    for (final e in event.exceptions ?? <SentryException>[]) {
      e.value = _clean(e.value);
    }
    for (final b in event.breadcrumbs ?? <Breadcrumb>[]) {
      b.message = _clean(b.message);
      b.data = null;
    }
    return event;
  }
}
