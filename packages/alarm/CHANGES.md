# Changes from the original plugin

This is a copy of [alarm](https://pub.dev/packages/alarm) 5.15.0 (MIT license, see LICENSE).
The example, tests and Pigeon sources are left out.

It adds one thing: a recitation never plays over a phone call.

- Due during a call: it tries again every 30 seconds, so it plays shortly after the call ends.
- A call comes in while it plays: it stops, and plays from the beginning after the call.
- Still in a call after an hour: it gives up and leaves a notification.

Files that differ, all under `android/src/main/kotlin/com/gdelataillade/alarm/`:

- `services/CallDeferral.kt`: new, all the logic.
- `alarm/AlarmReceiver.kt`: calls `CallDeferral.holdBack` before starting the service.
- `alarm/AlarmService.kt`: calls `CallDeferral.watch` after the audio starts.
- `services/NotificationService.kt`: `iconResId` is internal instead of private.

To update: copy the new version over this folder, then add these changes again.
