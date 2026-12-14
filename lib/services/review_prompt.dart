import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What to show when the app is opened at a calm moment.
enum CalmMoment { nothing, feedback }

/// Asks for feedback (#18) and a rating (#25) at a calm moment: never right
/// after a recitation (the user is driving) or while one is scheduled (they're
/// about to leave).
///
/// Counts recitations that played. When the app is opened with nothing
/// scheduled and at least an hour after the last recitation:
/// - after the 1st recitation, until the user opens or dismisses it, the
///   feedback banner (returns [CalmMoment.feedback]); the rating waits;
/// - after the 3rd, and again after the 10th, the rating request. Google
///   decides whether the sheet actually appears.
class ReviewPrompt {
  static const List<int> _askAfter = [3, 10];
  static const Duration _quietTime = Duration(hours: 1);

  static const String _countKey = "review_recitations";
  static const String _lastKey = "review_last_recitation";
  static const String _askedKey = "review_times_asked";
  static const String _pendingKey = "review_pending_recitation";
  static const String _feedbackKey = "feedback_done";

  /// The user opened or dismissed the feedback banner: don't show it again.
  static Future<void> feedbackDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_feedbackKey, true);
  }

  /// A recitation was scheduled for [time].
  static Future<void> scheduled(DateTime time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_pendingKey, time.millisecondsSinceEpoch);
  }

  /// The scheduled recitation was cancelled before it played.
  static Future<void> cancelled() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingKey);
  }

  /// "Recite now" played to the end.
  static Future<void> playedNow() async {
    final prefs = await SharedPreferences.getInstance();
    await _count(prefs, DateTime.now());
  }

  static Future<void> _count(SharedPreferences prefs, DateTime when) async {
    await prefs.setInt(_countKey, (prefs.getInt(_countKey) ?? 0) + 1);
    await prefs.setInt(_lastKey, when.millisecondsSinceEpoch);
  }

  /// Call when the app opens or returns to the foreground, after checking
  /// whether a recitation is still scheduled.
  static Future<CalmMoment> appOpened(
      {required bool recitationScheduled}) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();

    // A scheduled recitation whose time has passed has played (the alarm
    // package removes it when it ends, even if the app wasn't running).
    final pending = prefs.getInt(_pendingKey);
    if (pending != null && !recitationScheduled) {
      final time = DateTime.fromMillisecondsSinceEpoch(pending);
      await prefs.remove(_pendingKey);
      if (!time.isAfter(now)) {
        await _count(prefs, time);
      }
    }

    if (recitationScheduled) {
      return CalmMoment.nothing;
    }
    final count = prefs.getInt(_countKey) ?? 0;
    final last = prefs.getInt(_lastKey);
    if (count < 1 ||
        last == null ||
        now.difference(DateTime.fromMillisecondsSinceEpoch(last)) <
            _quietTime) {
      return CalmMoment.nothing;
    }
    if (!(prefs.getBool(_feedbackKey) ?? false)) {
      return CalmMoment.feedback;
    }
    final asked = prefs.getInt(_askedKey) ?? 0;
    if (asked >= _askAfter.length || count < _askAfter[asked]) {
      return CalmMoment.nothing;
    }
    await prefs.setInt(_askedKey, asked + 1);
    try {
      if (await InAppReview.instance.isAvailable()) {
        await InAppReview.instance.requestReview();
      }
    } catch (_) {}
    return CalmMoment.nothing;
  }
}
