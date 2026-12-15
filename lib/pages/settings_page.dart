import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:settings_ui/settings_ui.dart';
import 'package:tefilat_haderech/constants.dart';
import 'package:tefilat_haderech/l10n/app_localizations.dart';
import 'package:tefilat_haderech/model/app_model_notifier.dart';
import 'package:tefilat_haderech/services/review_prompt.dart';
import 'package:tefilat_haderech/styles.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String appVersion = "";

  @override
  void initState() {
    getPackageInfo();
    super.initState();
  }

  Future<void> getPackageInfo() async {
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    setState(() {
      appVersion = packageInfo.version;
    });
  }

  // Opens the page in a browser tab on top of the app, so Back or X returns
  // straight to the app.
  Future<void> _open(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);

  // Opens the email app. If there is none, show the address instead.
  Future<void> _email(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: Constants.contactEmail,
      query: 'subject=${Uri.encodeComponent("Tefilat HaDerech")}',
    );
    bool opened = false;
    try {
      opened = await launchUrl(uri);
    } catch (_) {}
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(Constants.contactEmail)));
    }
  }

  @override
  Widget build(BuildContext context) {
    AppModelProvider appModel = Provider.of<AppModelProvider>(context);
    //print("settings appmodel voice: ${appModel.getVoice()}");
    // No SafeArea around the Scaffold: in full-screen mode it left a
    // black strip above the app bar. The app bar handles the top itself.
    return Scaffold(
      // settings_ui 4 paints its page in surfaceContainer. Use the same color
      // behind the navigation bar, below the SafeArea.
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.settings),
      ),
      body: SafeArea(
        top: false,
        child: SettingsList(
          sections: [
            SettingsSection(
              tiles: <SettingsTile>[
                //which voice?
                SettingsTile(
                  title: Text(AppLocalizations.of(context)!.voice),
                  value: Text(appModel.getVoice() == VoiceType.custom
                      ? appModel.getFilename()
                      : Util.voiceType2String(appModel.getVoice(), context)),
                  leading: const Icon(Icons.record_voice_over),
                  onPressed: (context) async {
                    //open dialog to choose voice
                    String? newVoice = await showDialog<String>(
                        context: context,
                        builder: (context) {
                          return SimpleDialog(
                            title: Text(
                                "${AppLocalizations.of(context)!.which_voice}?"),
                            children: [
                              //female
                              SimpleDialogOption(
                                onPressed: () {
                                  //print("chose female");
                                  Navigator.pop(context, Constants.femaleName);
                                },
                                child: Text(
                                    AppLocalizations.of(context)!.female_name),
                              ),
                              //male
                              SimpleDialogOption(
                                onPressed: () {
                                  Navigator.pop(context, Constants.maleName);
                                },
                                child: Text(
                                    AppLocalizations.of(context)!.male_name),
                              ),
                              //custom filename if exists
                              appModel.getFilename().isEmpty
                                  ? const SizedBox.shrink()
                                  : SimpleDialogOption(
                                      onPressed: () {
                                        Navigator.pop(
                                            context, appModel.getFilename());
                                      },
                                      child: Text(appModel.getFilename()),
                                    ),
                              //Choose new file and copy to app directory
                              SimpleDialogOption(
                                onPressed: () async {
                                  PlatformFile? file =
                                      await FilePicker.pickFile(
                                          type: FileType.audio);
                                  // On Android the picker copies the file into
                                  // the app cache, so it has a local path.
                                  if (file != null && file.path != null) {
                                    final directory =
                                        await getApplicationDocumentsDirectory();
                                    await File(file.path!).copy(
                                        "${directory.path}${Platform.pathSeparator}custom.mp3");

                                    appModel.updateFilename(file.name);
                                    if (mounted) {
                                      Navigator.pop(context, file.name);
                                    }
                                    return;
                                  }
                                  //if canceled return null
                                  if (mounted) {
                                    Navigator.pop(context, null);
                                  }
                                },
                                child: Text(
                                    "${AppLocalizations.of(context)!.choose_file}..."),
                              )
                            ],
                          );
                        });
                    //print("settings: $newVoice");
                    //update voicetype
                    if (newVoice != null) {
                      VoiceType voiceType = Util.string2VoiceType(newVoice);
                      //print("settings: $voiceType");
                      appModel.updateVoice(voiceType);
                    }
                  },
                ),
                //dark or light mode
                SettingsTile.switchTile(
                  onToggle: (value) {
                    appModel.toggleTheme();
                  },
                  initialValue: appModel.getTheme() == AppTheme.darkTheme(),
                  leading: const Icon(Icons.format_paint),
                  title: Text(AppLocalizations.of(context)!.dark_mode),
                ),
                //language
                SettingsTile(
                  title: Text(AppLocalizations.of(context)!.language),
                  value: Text(appLanguages[appModel.getLocale()]!),
                  leading: const Icon(Icons.language),
                  onPressed: (context) async {
                    //open dialog to choose voice
                    AppLocale? newLocale = await showDialog<AppLocale>(
                        context: context,
                        builder: (context) {
                          return SimpleDialog(
                            title: Text(
                                AppLocalizations.of(context)!.choose_language),
                            children: [
                              //English
                              SimpleDialogOption(
                                onPressed: () {
                                  //print("chose english");
                                  Navigator.pop(context, AppLocale.en);
                                },
                                child: const Text("English"),
                              ),
                              //Hebrew
                              SimpleDialogOption(
                                onPressed: () {
                                  Navigator.pop(context, AppLocale.he);
                                },
                                child: const Text("עברית"),
                              ),
                            ],
                          );
                        });
                    //print("settings: $newLocale");
                    //update voicetype
                    if (newLocale != null) {
                      appModel.updateLocale(newLocale);
                    }
                  },
                ),
                //about app
                SettingsTile(
                    leading: const Icon(Icons.info_outline),
                    onPressed: (context) {
                      showAboutDialog(
                          context: context,
                          applicationVersion: appVersion,
                          applicationIcon: Image.asset(
                            'assets/icon/ic_launcher_round.png',
                            width: 50,
                          ),
                          applicationLegalese:
                              AppLocalizations.of(context)!.legalese,
                          children: [
                            Text(AppLocalizations.of(context)!.app_action),
                            Text(AppLocalizations.of(context)!.app_upload),
                            Text(AppLocalizations.of(context)!.app_free),
                            TextButton(
                                onPressed: () => _open(Constants.codeUrl),
                                child: Text(
                                    AppLocalizations.of(context)!.app_code)),
                          ]);
                    },
                    value:
                        Text(AppLocalizations.of(context)!.version(appVersion)),
                    title: Text(AppLocalizations.of(context)!.about_app)),
              ],
            ),
            // Contact and support: these used to be hidden inside About.
            SettingsSection(
              title: Text(AppLocalizations.of(context)!.contact_support),
              tiles: <SettingsTile>[
                SettingsTile(
                  leading: const Icon(Icons.mail_outline),
                  title: Text(AppLocalizations.of(context)!.contact_me),
                  value: Text(AppLocalizations.of(context)!.app_contact),
                  onPressed: (context) => _email(context),
                ),
                // The feedback form, also for people who dismissed the
                // one-time banner and changed their mind (#18).
                SettingsTile(
                  leading: const Icon(Icons.feedback_outlined),
                  title: Text(AppLocalizations.of(context)!.feedback_title),
                  value: Text(AppLocalizations.of(context)!.feedback_value),
                  onPressed: (context) {
                    ReviewPrompt.feedbackDone();
                    _open(Localizations.localeOf(context).languageCode == "he"
                        ? Constants.feedbackFormHe
                        : Constants.feedbackFormEn);
                  },
                ),
                SettingsTile(
                  leading: const Icon(Icons.star),
                  title: Text(AppLocalizations.of(context)!.rate_app),
                  onPressed: (context) {
                    InAppReview.instance.openStoreListing();
                  },
                ),
                SettingsTile(
                  leading: const Icon(Icons.local_cafe_outlined),
                  title: Text(AppLocalizations.of(context)!.buy_me_a_chocolate),
                  onPressed: (context) => _open(Constants.coffeeUrl),
                ),
                SettingsTile(
                  leading: const Icon(Icons.web),
                  title: Text(AppLocalizations.of(context)!.my_website_title),
                  value: const Text("honey-and-stone.com"),
                  onPressed: (context) => _open(Constants.websiteUrl),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
