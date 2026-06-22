import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_he.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_vi.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('he'),
    Locale('ja'),
    Locale('ko'),
    Locale('vi'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Pauz'**
  String get appTitle;

  /// No description provided for @homeGreetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get homeGreetingMorning;

  /// No description provided for @homeGreetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get homeGreetingAfternoon;

  /// No description provided for @homeGreetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get homeGreetingEvening;

  /// No description provided for @homeFocusToday.
  ///
  /// In en, this message translates to:
  /// **'Focus today'**
  String get homeFocusToday;

  /// No description provided for @homeInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Interrupted'**
  String get homeInterrupted;

  /// No description provided for @homeRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get homeRecent;

  /// No description provided for @homeSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeSeeAll;

  /// No description provided for @homeSnapshotNow.
  ///
  /// In en, this message translates to:
  /// **'Snapshot now'**
  String get homeSnapshotNow;

  /// No description provided for @homeEmpty.
  ///
  /// In en, this message translates to:
  /// **'No snapshots yet. Capture your first one before you step away.'**
  String get homeEmpty;

  /// No description provided for @createTitle.
  ///
  /// In en, this message translates to:
  /// **'New snapshot'**
  String get createTitle;

  /// No description provided for @createSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Capture your context before you step away.'**
  String get createSubtitle;

  /// No description provided for @createTask.
  ///
  /// In en, this message translates to:
  /// **'What are you working on?'**
  String get createTask;

  /// No description provided for @createProgress.
  ///
  /// In en, this message translates to:
  /// **'Where did you get to?'**
  String get createProgress;

  /// No description provided for @createNextStep.
  ///
  /// In en, this message translates to:
  /// **'Next step'**
  String get createNextStep;

  /// No description provided for @createSave.
  ///
  /// In en, this message translates to:
  /// **'Save snapshot'**
  String get createSave;

  /// No description provided for @createCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get createCancel;

  /// No description provided for @createSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Try again.'**
  String get createSaveError;

  /// No description provided for @confirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Snapshot saved'**
  String get confirmTitle;

  /// No description provided for @confirmSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re good to go. Resume the moment you sit back down.'**
  String get confirmSubtitle;

  /// No description provided for @confirmTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get confirmTask;

  /// No description provided for @confirmGotTo.
  ///
  /// In en, this message translates to:
  /// **'Got to'**
  String get confirmGotTo;

  /// No description provided for @confirmNextStep.
  ///
  /// In en, this message translates to:
  /// **'Next step'**
  String get confirmNextStep;

  /// No description provided for @confirmWidgetHint.
  ///
  /// In en, this message translates to:
  /// **'Add the Pauz widget to your Lock Screen to resume in one glance.'**
  String get confirmWidgetHint;

  /// No description provided for @confirmDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get confirmDone;

  /// No description provided for @resumeWhereLeftOff.
  ///
  /// In en, this message translates to:
  /// **'Where you left off'**
  String get resumeWhereLeftOff;

  /// No description provided for @resumeNextStep.
  ///
  /// In en, this message translates to:
  /// **'Next step'**
  String get resumeNextStep;

  /// No description provided for @resumeStart.
  ///
  /// In en, this message translates to:
  /// **'Start working'**
  String get resumeStart;

  /// No description provided for @resumePausedAgo.
  ///
  /// In en, this message translates to:
  /// **'Paused {time}'**
  String resumePausedAgo(Object time);

  /// No description provided for @resumeNotFound.
  ///
  /// In en, this message translates to:
  /// **'Snapshot not found'**
  String get resumeNotFound;

  /// No description provided for @resumeBackHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get resumeBackHome;

  /// No description provided for @timelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get timelineTitle;

  /// No description provided for @timelineToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get timelineToday;

  /// No description provided for @timelineYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get timelineYesterday;

  /// No description provided for @timelineAllTags.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get timelineAllTags;

  /// No description provided for @timelineEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get timelineEmpty;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get navTimeline;

  /// No description provided for @navStats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get navStats;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @timeJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get timeJustNow;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} min ago'**
  String timeMinutesAgo(int count);

  /// No description provided for @timeHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count}h ago'**
  String timeHoursAgo(int count);

  /// No description provided for @cardNextPrefix.
  ///
  /// In en, this message translates to:
  /// **'Next · '**
  String get cardNextPrefix;

  /// No description provided for @authContinueGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get authContinueGoogle;

  /// No description provided for @authContinueApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get authContinueApple;

  /// No description provided for @authTagline.
  ///
  /// In en, this message translates to:
  /// **'Pause the chaos.\nResume with clarity.'**
  String get authTagline;

  /// No description provided for @authError.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Please try again.'**
  String get authError;

  /// No description provided for @settingsSignInToSync.
  ///
  /// In en, this message translates to:
  /// **'Sign in to sync'**
  String get settingsSignInToSync;

  /// No description provided for @settingsSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {name}'**
  String settingsSignedInAs(Object name);

  /// No description provided for @settingsSyncOn.
  ///
  /// In en, this message translates to:
  /// **'Sync is on'**
  String get settingsSyncOn;

  /// No description provided for @settingsSyncOff.
  ///
  /// In en, this message translates to:
  /// **'Sync is off'**
  String get settingsSyncOff;

  /// No description provided for @settingsSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsSignOut;

  /// No description provided for @reminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Just got interrupted?'**
  String get reminderTitle;

  /// No description provided for @reminderBody.
  ///
  /// In en, this message translates to:
  /// **'Snapshot your context before you lose your flow.'**
  String get reminderBody;

  /// No description provided for @settingsReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get settingsReminders;

  /// No description provided for @settingsRemindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Nudge me to snapshot after an interruption.'**
  String get settingsRemindersSubtitle;

  /// No description provided for @settingsRemindersBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked in system settings.'**
  String get settingsRemindersBlocked;

  /// No description provided for @statsPeriodToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get statsPeriodToday;

  /// No description provided for @statsPeriodWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get statsPeriodWeek;

  /// No description provided for @statsPeriodAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get statsPeriodAll;

  /// No description provided for @statsFocusTime.
  ///
  /// In en, this message translates to:
  /// **'Focus time'**
  String get statsFocusTime;

  /// No description provided for @statsInterrupts.
  ///
  /// In en, this message translates to:
  /// **'Interrupts'**
  String get statsInterrupts;

  /// No description provided for @statsAvgInterrupt.
  ///
  /// In en, this message translates to:
  /// **'Avg interrupt'**
  String get statsAvgInterrupt;

  /// No description provided for @statsByTag.
  ///
  /// In en, this message translates to:
  /// **'By tag'**
  String get statsByTag;

  /// No description provided for @statsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No snapshots in this period yet.'**
  String get statsEmpty;

  /// No description provided for @createLinks.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get createLinks;

  /// No description provided for @createAddLink.
  ///
  /// In en, this message translates to:
  /// **'Add link'**
  String get createAddLink;

  /// No description provided for @linkLabelHint.
  ///
  /// In en, this message translates to:
  /// **'Label (optional)'**
  String get linkLabelHint;

  /// No description provided for @linkUrlHint.
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get linkUrlHint;

  /// No description provided for @detailLinks.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get detailLinks;

  /// No description provided for @linkOpenError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this link.'**
  String get linkOpenError;

  /// No description provided for @projectsTitle.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projectsTitle;

  /// No description provided for @projectsManage.
  ///
  /// In en, this message translates to:
  /// **'Manage projects'**
  String get projectsManage;

  /// No description provided for @projectsNew.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get projectsNew;

  /// No description provided for @projectName.
  ///
  /// In en, this message translates to:
  /// **'Project name'**
  String get projectName;

  /// No description provided for @projectDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get projectDelete;

  /// No description provided for @projectDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this project? Its snapshots will keep, with no project.'**
  String get projectDeleteConfirm;

  /// No description provided for @projectNone.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get projectNone;

  /// No description provided for @snapshotProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get snapshotProject;

  /// No description provided for @filterByProject.
  ///
  /// In en, this message translates to:
  /// **'Filter by project'**
  String get filterByProject;

  /// No description provided for @onbSlide1Title.
  ///
  /// In en, this message translates to:
  /// **'Pause the chaos.'**
  String get onbSlide1Title;

  /// No description provided for @onbSlide1Body.
  ///
  /// In en, this message translates to:
  /// **'Getting interrupted costs you ~23 minutes to refocus. Pauz saves your place so you don\'t lose it.'**
  String get onbSlide1Body;

  /// No description provided for @onbSlide2Title.
  ///
  /// In en, this message translates to:
  /// **'Capture in 30 seconds.'**
  String get onbSlide2Title;

  /// No description provided for @onbSlide2Body.
  ///
  /// In en, this message translates to:
  /// **'Three quick fields — what you\'re doing, where you got to, the next step. That\'s your snapshot.'**
  String get onbSlide2Body;

  /// No description provided for @onbSlide3Title.
  ///
  /// In en, this message translates to:
  /// **'Resume with clarity.'**
  String get onbSlide3Title;

  /// No description provided for @onbSlide3Body.
  ///
  /// In en, this message translates to:
  /// **'Tap the Lock Screen widget and you\'re back in flow in under five seconds.'**
  String get onbSlide3Body;

  /// No description provided for @onbPermTitle.
  ///
  /// In en, this message translates to:
  /// **'Stay on track'**
  String get onbPermTitle;

  /// No description provided for @onbPermBody.
  ///
  /// In en, this message translates to:
  /// **'A gentle nudge after an interruption helps you come back. We send at most two a day — never spammy.'**
  String get onbPermBody;

  /// No description provided for @onbEnableReminders.
  ///
  /// In en, this message translates to:
  /// **'Enable reminders'**
  String get onbEnableReminders;

  /// No description provided for @onbMaybeLater.
  ///
  /// In en, this message translates to:
  /// **'Maybe later'**
  String get onbMaybeLater;

  /// No description provided for @onbNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onbNext;

  /// No description provided for @onbGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onbGetStarted;

  /// No description provided for @onbSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onbSkip;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @themeTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeTitle;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @statsAiSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Today’s summary'**
  String get statsAiSummaryTitle;

  /// No description provided for @onbConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Help improve Pauz'**
  String get onbConsentTitle;

  /// No description provided for @onbConsentBody.
  ///
  /// In en, this message translates to:
  /// **'Share anonymous usage stats so we can make Pauz better. We never collect the contents of your snapshots. You can change this anytime in Settings.'**
  String get onbConsentBody;

  /// No description provided for @onbConsentAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow analytics'**
  String get onbConsentAllow;

  /// No description provided for @onbConsentDecline.
  ///
  /// In en, this message translates to:
  /// **'No thanks'**
  String get onbConsentDecline;

  /// No description provided for @settingsAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Share usage analytics'**
  String get settingsAnalytics;

  /// No description provided for @settingsAnalyticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Anonymous events only — never your snapshot content.'**
  String get settingsAnalyticsSubtitle;

  /// No description provided for @settingsSectionPreferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get settingsSectionPreferences;

  /// No description provided for @settingsSectionData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsSectionData;

  /// No description provided for @settingsSectionAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsSectionAccount;

  /// No description provided for @settingsExportData.
  ///
  /// In en, this message translates to:
  /// **'Export my data'**
  String get settingsExportData;

  /// No description provided for @exportError.
  ///
  /// In en, this message translates to:
  /// **'Could not export your data. Please try again.'**
  String get exportError;

  /// No description provided for @settingsDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get settingsDeleteAccount;

  /// No description provided for @deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteTitle;

  /// No description provided for @deleteWarning.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your account and all your snapshots and projects. This cannot be undone.'**
  String get deleteWarning;

  /// No description provided for @deleteConfirmWord.
  ///
  /// In en, this message translates to:
  /// **'DELETE'**
  String get deleteConfirmWord;

  /// No description provided for @deleteConfirmHint.
  ///
  /// In en, this message translates to:
  /// **'Type DELETE to confirm'**
  String get deleteConfirmHint;

  /// No description provided for @deleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteButton;

  /// No description provided for @deleteError.
  ///
  /// In en, this message translates to:
  /// **'Could not delete your account. Please try again.'**
  String get deleteError;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search snapshots'**
  String get searchHint;

  /// No description provided for @createSaveEdit.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get createSaveEdit;

  /// No description provided for @editTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit snapshot'**
  String get editTitle;

  /// No description provided for @detailEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get detailEdit;

  /// No description provided for @reminderResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get reminderResume;

  /// No description provided for @reminderCapture.
  ///
  /// In en, this message translates to:
  /// **'Capture'**
  String get reminderCapture;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'en',
    'es',
    'he',
    'ja',
    'ko',
    'vi',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'he':
      return AppLocalizationsHe();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'vi':
      return AppLocalizationsVi();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
