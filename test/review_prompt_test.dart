import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tefilat_haderech/services/review_prompt.dart';

// The rating sheet itself can't show in a test (no Play), so these check
// when ReviewPrompt decides to ask, through the "times asked" counter.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  int hoursAgo(int h) =>
      DateTime.now().subtract(Duration(hours: h)).millisecondsSinceEpoch;

  Future<int> asked() async =>
      (await SharedPreferences.getInstance()).getInt("review_times_asked") ??
      0;

  test("doesn't ask before the 3rd recitation", () async {
    SharedPreferences.setMockInitialValues(
        {"review_recitations": 2, "review_last_recitation": hoursAgo(2)});
    await ReviewPrompt.appOpened(recitationScheduled: false);
    expect(await asked(), 0);
  });

  test("asks after the 3rd recitation, an hour later", () async {
    SharedPreferences.setMockInitialValues(
        {"review_recitations": 3, "review_last_recitation": hoursAgo(2)});
    await ReviewPrompt.appOpened(recitationScheduled: false);
    expect(await asked(), 1);
  });

  test("doesn't ask within an hour of the last recitation", () async {
    SharedPreferences.setMockInitialValues({
      "review_recitations": 3,
      "review_last_recitation": DateTime.now().millisecondsSinceEpoch
    });
    await ReviewPrompt.appOpened(recitationScheduled: false);
    expect(await asked(), 0);
  });

  test("doesn't ask while a recitation is scheduled", () async {
    SharedPreferences.setMockInitialValues(
        {"review_recitations": 5, "review_last_recitation": hoursAgo(2)});
    await ReviewPrompt.appOpened(recitationScheduled: true);
    expect(await asked(), 0);
  });

  test("asks again only after the 10th, then never", () async {
    SharedPreferences.setMockInitialValues({
      "review_recitations": 9,
      "review_last_recitation": hoursAgo(2),
      "review_times_asked": 1
    });
    await ReviewPrompt.appOpened(recitationScheduled: false);
    expect(await asked(), 1);

    SharedPreferences.setMockInitialValues({
      "review_recitations": 10,
      "review_last_recitation": hoursAgo(2),
      "review_times_asked": 1
    });
    await ReviewPrompt.appOpened(recitationScheduled: false);
    expect(await asked(), 2);

    SharedPreferences.setMockInitialValues({
      "review_recitations": 50,
      "review_last_recitation": hoursAgo(2),
      "review_times_asked": 2
    });
    await ReviewPrompt.appOpened(recitationScheduled: false);
    expect(await asked(), 2);
  });

  test("a scheduled recitation that has passed counts", () async {
    SharedPreferences.setMockInitialValues({
      "review_recitations": 2,
      "review_pending_recitation": hoursAgo(3),
    });
    await ReviewPrompt.appOpened(recitationScheduled: false);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt("review_recitations"), 3);
    expect(prefs.getInt("review_pending_recitation"), isNull);
    expect(await asked(), 1);
  });

  test("a cancelled recitation doesn't count", () async {
    SharedPreferences.setMockInitialValues({"review_recitations": 2});
    await ReviewPrompt.scheduled(DateTime.now().add(Duration(minutes: 30)));
    await ReviewPrompt.cancelled();
    await ReviewPrompt.appOpened(recitationScheduled: false);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt("review_recitations"), 2);
  });
}
