import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';
import 'package:material_ui/material_ui.dart';
import 'package:just_audio/just_audio.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tefilat_haderech/l10n/app_localizations.dart';
import 'package:tefilat_haderech/model/app_model_notifier.dart';
import 'package:tefilat_haderech/pages/alarm_params_page.dart';
import 'package:tefilat_haderech/model/prayer_parameters.dart';
import 'package:tefilat_haderech/pages/settings_page.dart';
import 'package:tefilat_haderech/services/app_updates.dart';
import 'package:tefilat_haderech/services/audio_service_singleton.dart';
import 'package:tefilat_haderech/services/review_prompt.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants.dart';
import 'widgets/animated_tile.dart';

class HomePage extends StatefulWidget {
  HomePage({super.key, required this.prayerType, required this.audioService});
  final PrayerType prayerType; //For the future, not really used yet
  final AudioServiceSingleton audioService;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  //for reciting now
  //final player = AudioPlayer();
  bool isPlaying = false; //is it reciting now?
  late AudioServiceSingleton audioService;

  //alarms
  late final StreamSubscription<AlarmSet> subscription;
  bool alarmExists = false;

  //model
  PrayerParameters prayerParameters = PrayerParameters();

  //animation
  late AnimationController animationController;
  late Animation<double> animation;
  List<double> slide = [10, 30, 50, 90];

  //texts
  final String ashkenaz_returnToday =
      "יְהִי רָצוֹן מִלְּפָנֶיךָ ה' אֱלֹהֵנוּ וֵאֱלֹהֵי אֲבוֹתֵינוּ, שֶׁתּוֹלִיכֵנוּ לְשָׁלוֹם וְתַצְעִידֵנוּ לְשָׁלוֹם, וְתִסְמְכֵנוּ לְשָׁלוֹם, וְתַנְחֵנוּ אֶל מְחוֹז חֶפְצֵנוּ לְחַיִּים וְלְשִּׂמְחָה ולְשָּׁלוֹם, וְתַחְזִירֵנוּ לְשָׁלוֹם וְתַצִּילֵנוּ מִכַּף כׇּל אוֹיֵב וְאוֹרֵב בַּדֶּרֶךְ וּמִכׇּל מִינֵי פֻּרְעָנֻיּוֹת הַמִּתְרַגְּשׁוֹת לָבוֹא לָעוֹלָם, וְתִשְׁלַח בְּרָכָה בְּמַעֲשֵׂה יָדֵינוּ. וְתִתְנְנוֹ לְחֵן וּלְחֶסֶד וּלְרַחֲמִים בְּעֵינֶיךָ וּבְעֵינֵי כׇּל רוֹאֵינוּ, וְתִשְׁמַע קוֹל תַּחֲנוּנֵינוּ. כִּי אֵל שׁוֹמֵעַ תְּפִלָּה וְתַחֲנוּן אַתָּה. בָּרוּךְ אַתָּה ה' שׁוֹמֵעַ תְּפִלָּה.";

  final String ashkenaz_notReturnToday =
      "יְהִי רָצוֹן מִלְּפָנֶיךָ ה' אֱלֹהֵנוּ וֵאֱלֹהֵי אֲבוֹתֵינוּ, שֶׁתּוֹלִיכֵנוּ לְשָׁלוֹם וְתַצְעִידֵנוּ לְשָׁלוֹם, וְתִסְמְכֵנוּ לְשָׁלוֹם, וְתַנְחֵנוּ אֶל מְחוֹז חֶפְצֵנוּ לְחַיִּים וְלְשִּׂמְחָה ולְשָּׁלוֹם. וְתַצִּילֵנוּ מִכַּף כׇּל אוֹיֵב וְאוֹרֵב בַּדֶּרֶךְ וּמִכׇּל מִינֵי פֻּרְעָנֻיּוֹת הַמִּתְרַגְּשׁוֹת לָבוֹא לָעוֹלָם, וְתִשְׁלַח בְּרָכָה בְּמַעֲשֵׂה יָדֵינוּ. וְתִתְנְנוֹ לְחֵן וּלְחֶסֶד וּלְרַחֲמִים בְּעֵינֶיךָ וּבְעֵינֵי כׇּל רוֹאֵינוּ, וְתִשְׁמַע קוֹל תַּחֲנוּנֵינוּ. כִּי אֵל שׁוֹמֵעַ תְּפִלָּה וְתַחֲנוּן אַתָּה. בָּרוּךְ אַתָּה ה' שׁוֹמֵעַ תְּפִלָּה.";

  // Said only when returning today: shown in a different colour (#5).
  static const String returnWords = "וְתַחְזִירֵנוּ לְשָׁלוֹם";

  TextSpan _highlighted(String text, String words, Color color) {
    final start = text.indexOf(words);
    if (start < 0) {
      return TextSpan(text: text);
    }
    return TextSpan(children: [
      TextSpan(text: text.substring(0, start)),
      TextSpan(text: words, style: TextStyle(color: color)),
      TextSpan(text: text.substring(start + words.length)),
    ]);
  }

  @override
  void initState() {
    //init model
    final appModel = Provider.of<AppModelProvider>(context, listen: false);
    appModel.initModel().then((value) {
      handleNotificationPermission();
    });
    //animations
    animationController = AnimationController(
        duration: const Duration(milliseconds: 1000), vsync: this);
    animation = CurvedAnimation(
        parent: animationController, curve: Curves.fastOutSlowIn);
    startAnimation();
    //initialize player
    initPlayer();

    super.initState();
    //check alarms on resume
    WidgetsBinding.instance.addObserver(this);
    //alarms
    subscription = Alarm.ringing.listen((ringing) {
      if (ringing.containsId(Constants.alarmId)) {
        // The alarm package removes the alarm when the recitation ends but
        // doesn't tell us, so check every few seconds until it's gone.
        _ringingCheck?.cancel();
        _ringingCheck = Timer.periodic(const Duration(seconds: 5), (_) async {
          await checkForAlarms();
          if (!alarmExists) {
            _ringingCheck?.cancel();
          }
        });
      } else {
        // Stopped from the notification or the app.
        checkForAlarms();
      }
    });
  }

  Timer? _ringingCheck;

  Future<bool> checkAndroidScheduleExactAlarmPermission() async {
    final status = await Permission.scheduleExactAlarm.status;
    //print("status: $status");
    if (status.isDenied) {
      final res = await Permission.scheduleExactAlarm.request();
      //print("status: ${res.name}");

      return res.isGranted;
    } else {
      return true;
    }
  }

  void handleNotificationPermission() async {
    final model = Provider.of<AppModelProvider>(context, listen: false);

    final wasRequested = model.getRequestedPermission();
    print("wasRequested: $wasRequested");
    //if already requested, no need to ask again
    if (wasRequested) {
      return;
    }
    final granted = await checkNotificationPermission();
    model.updateRequestedPermission(true);
    //print("notification status: $status");
    if (!granted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(AppLocalizations.of(context)!.no_notification_permission)));
    }
  }

  static Future<bool> checkNotificationPermission() async {
    final status = await Permission.notification.status;
    if (status.isDenied) {
      //_log.info('Requesting notification permission...');
      final res = await Permission.notification.request();
      // _log.info(
      //   'Notification permission ${res.isGranted ? '' : 'not '}granted',
      // );
      return res.isGranted;
    }
    return true;
  }

  void startAnimation() {
    animationController.value = 0;
    animationController.forward();
  }

  Future<void> initPlayer() async {
    audioService = widget.audioService;
    //this is for reciting now only. in alarm it's handled by the alarm package
    // player.playerStateStream.listen((playerState) {
    //   print("playerstate: ${playerState.processingState}");
    //   if (playerState.processingState == ProcessingState.completed) {
    //     setState(() {
    //       isPlaying = false;
    //     });
    //   }
    // });
    // Count "Recite now" played to the end, for the rating request.
    _playerSubscription =
        audioService.player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        ReviewPrompt.playedNow();
        // just_audio still reports "playing" after the end, which left the
        // button on "Stop": stop the player so it goes back to "Recite now".
        stop();
      }
    });
    await checkForAlarms();
    await _calmMomentChecks();
    AppUpdates.check(onDownloaded: _offerRestart);
  }

  StreamSubscription<ProcessingState>? _playerSubscription;

  // True while the user is setting a recitation (including Android's
  // permission screen), so nothing pops up in the middle of it.
  bool _settingRecitation = false;

  // Ask for feedback or a rating only at a calm moment: see ReviewPrompt.
  Future<void> _calmMomentChecks() async {
    if (_settingRecitation || audioService.player.playing || _feedbackShown) {
      return;
    }
    final moment =
        await ReviewPrompt.appOpened(recitationScheduled: alarmExists);
    if (moment == CalmMoment.feedback && mounted) {
      _showFeedbackBanner();
    }
  }

  bool _feedbackShown = false;

  // One-time banner asking for feedback through a short form (#18).
  void _showFeedbackBanner() {
    final texts = AppLocalizations.of(context)!;
    final url = Localizations.localeOf(context).languageCode == "he"
        ? Constants.feedbackFormHe
        : Constants.feedbackFormEn;
    void close() {
      ReviewPrompt.feedbackDone();
      ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
    }

    _feedbackShown = true;
    ScaffoldMessenger.of(context).showMaterialBanner(MaterialBanner(
      leading: const Icon(Icons.feedback_outlined),
      content: Text(texts.feedback_banner),
      actions: [
        TextButton(onPressed: close, child: Text(texts.feedback_dismiss)),
        TextButton(
          onPressed: () {
            close();
            launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);
          },
          child: Text(texts.feedback_open),
        ),
      ],
    ));
  }

  void _offerRestart() {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(AppLocalizations.of(context)!.update_downloaded),
      duration: const Duration(days: 1),
      action: SnackBarAction(
        label: AppLocalizations.of(context)!.restart,
        onPressed: AppUpdates.install,
      ),
    ));
  }

  //check for existing alarms
  // Counts checks, so an older check that finishes late (e.g. the one run on
  // resume while an alarm is being set) can't overwrite a newer result.
  int _alarmCheck = 0;

  Future<void> checkForAlarms() async {
    final check = ++_alarmCheck;
    // The alarm package reloads its stored alarms without waiting whenever the
    // app returns to the foreground (e.g. from the permission screen), which
    // can hide an alarm that was just saved. Reload first to read what's saved.
    await (await SharedPreferences.getInstance()).reload();
    AlarmSettings? previousAlarm = await Alarm.getAlarm(Constants.alarmId);
    // Never cut off a recitation that is still playing.
    final ringing = await Alarm.isRinging(Constants.alarmId);
    if (check != _alarmCheck || !mounted) {
      return;
    }
    //print("previous alarm: $previousAlarm");
    if (previousAlarm != null &&
        !ringing &&
        previousAlarm.dateTime
            .isBefore(DateTime.now().subtract(const Duration(minutes: 1)))) {
      //might be playing now
      //print("stopping alarm");
      Alarm.stop(Constants.alarmId); //stop if not stopped already
      previousAlarm = null;
    }
    setState(() {
      alarmExists = previousAlarm != null;
    });
  }

  //recite now
  void readAloud(VoiceType voiceType) async {
    if (!isPlaying) {
      print("home voice: $voiceType");
      String voice = voiceType.name;

      if (voiceType != VoiceType.custom) {
        // print(
        //     "${Constants.assetPath}ashkenaz-$voice-${prayerParameters.returnToday.name}.mp3");
        await audioService.setAsset(
            "${Constants.assetPath}ashkenaz-$voice-${prayerParameters.returnToday.name}.mp3");
      } else {
        //print(Constants.customFilePath);
        await audioService.setFile(Constants.customFilePath);
      }
      setState(() {
        isPlaying = true;
      });
      //print("loop mode: ${player.loopMode}");
      audioService.player.seek(Duration.zero);

      audioService.player.play();
    }
  }

  //stop reciting now. This is not connected to alarms
  void stop() {
    if (isPlaying) {
      audioService.stop();
      setState(() {
        isPlaying = false;
      });
    }
  }

  @override
  void dispose() {
    animationController.dispose();
    audioService.dispose();
    WidgetsBinding.instance.removeObserver(this);
    subscription.cancel();
    _ringingCheck?.cancel();
    _playerSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.resumed) {
      //print("state: resumed");
      await checkForAlarms();
      await _calmMomentChecks();
    }
    super.didChangeAppLifecycleState(state);
  }

  @override
  Widget build(BuildContext context) {
    AppModelProvider appModel = Provider.of<AppModelProvider>(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.home_page_title),
        actions: [
          IconButton(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => SettingsPage()),
              );
              startAnimation();
            },
            icon: Icon(Icons.settings),
          ),
        ],
      ),
      // Android 16 always draws edge to edge: keep the buttons clear of
      // the navigation bar and display cutouts (the AppBar covers the top).
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            Expanded(
              child: SingleChildScrollView(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  child: AnimatedTile(
                    animation: animation,
                    slide: slide[1],
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text.rich(
                        prayerParameters.returnToday == ReturnToday.returnToday
                            ? _highlighted(ashkenaz_returnToday, returnWords,
                                Theme.of(context).colorScheme.primary)
                            : TextSpan(text: ashkenaz_notReturnToday),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // ),
            AnimatedTile(
              animation: animation,
              slide: slide[2],
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text(
                    "${AppLocalizations.of(context)!.return_today}?",
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(
                    width: 10,
                  ),
                  Switch(
                      value: prayerParameters.returnToday ==
                          ReturnToday.returnToday,
                      onChanged: (value) async {
                        setState(() {
                          if (value) {
                            prayerParameters.returnToday =
                                ReturnToday.returnToday;
                          } else {
                            prayerParameters.returnToday =
                                ReturnToday.notReturnToday;
                          }
                        });
                      }),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.all(16),
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StreamBuilder(
                      stream: audioService.player.playerStateStream,
                      builder: (context, asyncSnapshot) {
                        final playerState = asyncSnapshot.data;
                        final isPlaying = playerState?.playing ?? false;
                        return ElevatedButton(
                          onPressed: () {
                            //print("onpressed: ${appModel.getVoice()}");
                            isPlaying ? stop() : readAloud(appModel.getVoice());
                          },
                          style: isPlaying
                              ? ElevatedButton.styleFrom(
                                  backgroundColor:
                                      Theme.of(context).colorScheme.secondary,
                                  foregroundColor:
                                      Theme.of(context).colorScheme.onSecondary)
                              : ElevatedButton.styleFrom(),
                          child: isPlaying
                              ? Text(AppLocalizations.of(context)!.stop)
                              : Text(AppLocalizations.of(context)!.play_now),
                        );
                      }),
                  alarmExists
                      ? ElevatedButton(
                          onPressed: () async {
                            bool success = await Alarm.stop(Constants.alarmId);
                            if (success) {
                              ReviewPrompt.cancelled();
                              setState(() {
                                alarmExists = false;
                              });
                            }
                            if (mounted) {
                              if (success) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text(AppLocalizations.of(
                                                context)!
                                            .recitation_canceled_successfully)));
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text(
                                            AppLocalizations.of(context)!
                                                .recitation_canceled_fail)));
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  Theme.of(context).colorScheme.error,
                              foregroundColor:
                                  Theme.of(context).colorScheme.onError),
                          child: Text(
                              AppLocalizations.of(context)!.cancel_recitation),
                        )
                      : ElevatedButton(
                          onPressed: () async {
                            _settingRecitation = true;
                            try {
                              PrayerParameters? parameters =
                                  await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (context) =>
                                              AlarmParametersPage(
                                                  parameters: appModel
                                                      .getPrayerParameters())));
                              startAnimation();
                              if (parameters == null) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text(
                                              AppLocalizations.of(context)!
                                                  .recitation_not_set)));
                                }
                                return;
                              }
                              print(parameters);
                              appModel.updatePrayerParameters(parameters);
                              String filename =
                                  "${parameters.prayerType.name}-${parameters.voiceType.name}-${parameters.returnToday.name}.mp3";
                              if (context.mounted) {
                                final alarmSettings = AlarmSettings(
                                  warningNotificationOnKill: true,
                                  id: Constants.alarmId,
                                  androidFullScreenIntent: false,
                                  dateTime: DateTime.now().add(parameters.time),
                                  assetAudioPath:
                                      parameters.voiceType == VoiceType.custom
                                          ? Constants.customFilePath
                                          : '${Constants.assetPath}$filename',
                                  loopAudio: false,
                                  vibrate: false,
                                  // For interruptions other than phone calls,
                                  // which packages/alarm waits for by itself.
                                  androidSnoozeDuration:
                                      Constants.snoozeDuration,
                                  volumeSettings: VolumeSettings.fixed(
                                    volume: parameters.volume,
                                    volumeEnforced: false,
                                  ),
                                  notificationSettings: NotificationSettings(
                                    title: AppLocalizations.of(context)!
                                        .notification_title,
                                    body: AppLocalizations.of(context)!
                                        .notification_body,
                                    stopButton:
                                        AppLocalizations.of(context)!.stop,
                                    androidSnoozeButton:
                                        AppLocalizations.of(context)!.snooze,
                                    icon: 'notification_icon',
                                    // icon and iconColor optional
                                  ),
                                );
                                // Shown by packages/alarm if a call outlasts
                                // the wait, in the app's language.
                                final missedText = AppLocalizations.of(context)!
                                    .missed_because_of_call;
                                final prefs =
                                    await SharedPreferences.getInstance();
                                //verify permissions
                                bool gotPermission =
                                    await checkAndroidScheduleExactAlarmPermission();
                                print("got permission: $gotPermission");
                                if (!context.mounted) {
                                  return;
                                }
                                if (!gotPermission) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text(
                                              AppLocalizations.of(context)!
                                                  .no_permission)));
                                  return;
                                }
                                await prefs.setString(
                                    Constants.missedBecauseOfCallKey,
                                    missedText);
                                // Work out the time only now: the user may have
                                // spent minutes in Android's permission screen,
                                // and the recitation must never come early.
                                final alarmTime =
                                    DateTime.now().add(parameters.time);
                                bool success = await Alarm.set(
                                    alarmSettings: alarmSettings.copyWith(
                                        dateTime: alarmTime));
                                if (success) {
                                  await ReviewPrompt.scheduled(alarmTime);
                                  await checkForAlarms();
                                }
                              }
                            } finally {
                              _settingRecitation = false;
                            }
                          },
                          child:
                              Text(AppLocalizations.of(context)!.recite_later),
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
