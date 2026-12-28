import 'package:material_ui/material_ui.dart';
import 'package:tefilat_haderech/l10n/app_localizations.dart';

class Constants {
  // How long the notification's Snooze button puts the recitation off.
  static const Duration snoozeDuration = Duration(minutes: 3);

  // Read by packages/alarm (CallDeferral.kt): keep the names the same.
  static const String missedBecauseOfCallKey = "missed_because_of_call";

  //keys
  static String firstTimeUse = "firstTimeUse";
  static String prayerVersion = "prayerVersion";
  static String voiceType = "voiceType";
  static String isDarkTheme = "isDarkTheme";
  static String filename = "filename";
  static String locale = "he";
  //constants
  static const String femaleName = "תהילה";
  static const String maleName = "שמואל";
  static const String customName = "קובץ שלי";
  static const int alarmId = 42; //the answer to all questions.
  static const String customFilePath =
      "/data/user/0/com.honeystone.tefilat_haderech/app_flutter/custom.mp3";
  static const String assetPath = "assets/sounds/";
  //links
  static const String codeUrl =
      "https://github.com/danielle-h/auto-tefilat-haderech";
  static const String contactEmail = "danielle@honey-and-stone.com";
  static const String websiteUrl = "https://honey-and-stone.com/";
  static const String coffeeUrl = "https://www.buymeacoffee.com/369wkrttu6";
  static const String feedbackFormEn = "https://forms.gle/wS58xQxBBLLSxdxYA";
  static const String feedbackFormHe = "https://forms.gle/HrARvKDBNCMfKbrZ9";

  static String prayerParameters = "prayerParameters";
}

enum VoiceType { female, male, custom }

enum PrayerType { ashkenaz, sepharad, edotMizrach }

enum ReturnToday { returnToday, notReturnToday }

enum AppLocale { he, en }

final Map<String, String> appLanguages = {
  AppLocale.en.name: "English",
  AppLocale.he.name: "עברית"
};

class Util {
  static VoiceType string2VoiceType(String voice) {
    if (voice == Constants.maleName) {
      return VoiceType.male;
    }
    if (voice == Constants.femaleName) {
      return VoiceType.female;
    }
    return VoiceType.custom;
  }

  static String voiceType2String(VoiceType voice, BuildContext context) {
    switch (voice) {
      case VoiceType.custom:
        return AppLocalizations.of(context)!.custom_name;
      case VoiceType.female:
        return AppLocalizations.of(context)!.female_name;
      case VoiceType.male:
        return AppLocalizations.of(context)!.male_name;
    }
  }
}
