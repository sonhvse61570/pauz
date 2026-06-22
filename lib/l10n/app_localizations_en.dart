// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Pauz';

  @override
  String get homeGreetingMorning => 'Good morning';

  @override
  String get homeGreetingAfternoon => 'Good afternoon';

  @override
  String get homeGreetingEvening => 'Good evening';

  @override
  String get homeFocusToday => 'Focus today';

  @override
  String get homeInterrupted => 'Interrupted';

  @override
  String get homeRecent => 'Recent';

  @override
  String get homeSeeAll => 'See all';

  @override
  String get homeSnapshotNow => 'Snapshot now';

  @override
  String get homeEmpty =>
      'No snapshots yet. Capture your first one before you step away.';

  @override
  String get createTitle => 'New snapshot';

  @override
  String get createSubtitle => 'Capture your context before you step away.';

  @override
  String get createTask => 'What are you working on?';

  @override
  String get createProgress => 'Where did you get to?';

  @override
  String get createNextStep => 'Next step';

  @override
  String get createSave => 'Save snapshot';

  @override
  String get createCancel => 'Cancel';

  @override
  String get createSaveError => 'Could not save. Try again.';

  @override
  String get confirmTitle => 'Snapshot saved';

  @override
  String get confirmSubtitle =>
      'You\'re good to go. Resume the moment you sit back down.';

  @override
  String get confirmTask => 'Task';

  @override
  String get confirmGotTo => 'Got to';

  @override
  String get confirmNextStep => 'Next step';

  @override
  String get confirmWidgetHint =>
      'Add the Pauz widget to your Lock Screen to resume in one glance.';

  @override
  String get confirmDone => 'Done';

  @override
  String get resumeWhereLeftOff => 'Where you left off';

  @override
  String get resumeNextStep => 'Next step';

  @override
  String get resumeStart => 'Start working';

  @override
  String resumePausedAgo(Object time) {
    return 'Paused $time';
  }

  @override
  String get resumeNotFound => 'Snapshot not found';

  @override
  String get resumeBackHome => 'Back to home';

  @override
  String get timelineTitle => 'Timeline';

  @override
  String get timelineToday => 'Today';

  @override
  String get timelineYesterday => 'Yesterday';

  @override
  String get timelineAllTags => 'All';

  @override
  String get timelineEmpty => 'Nothing here yet.';

  @override
  String get navHome => 'Home';

  @override
  String get navTimeline => 'Timeline';

  @override
  String get navStats => 'Stats';

  @override
  String get navSettings => 'Settings';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get timeJustNow => 'just now';

  @override
  String timeMinutesAgo(int count) {
    return '$count min ago';
  }

  @override
  String timeHoursAgo(int count) {
    return '${count}h ago';
  }

  @override
  String get cardNextPrefix => 'Next · ';

  @override
  String get authContinueGoogle => 'Continue with Google';

  @override
  String get authContinueApple => 'Continue with Apple';

  @override
  String get authTagline => 'Pause the chaos.\nResume with clarity.';

  @override
  String get authError => 'Sign-in failed. Please try again.';

  @override
  String get settingsSignInToSync => 'Sign in to sync';

  @override
  String settingsSignedInAs(Object name) {
    return 'Signed in as $name';
  }

  @override
  String get settingsSyncOn => 'Sync is on';

  @override
  String get settingsSyncOff => 'Sync is off';

  @override
  String get settingsSignOut => 'Sign out';

  @override
  String get reminderTitle => 'Just got interrupted?';

  @override
  String get reminderBody => 'Snapshot your context before you lose your flow.';

  @override
  String get settingsReminders => 'Reminders';

  @override
  String get settingsRemindersSubtitle =>
      'Nudge me to snapshot after an interruption.';

  @override
  String get settingsRemindersBlocked =>
      'Notifications are blocked in system settings.';

  @override
  String get statsPeriodToday => 'Today';

  @override
  String get statsPeriodWeek => 'Week';

  @override
  String get statsPeriodAll => 'All';

  @override
  String get statsFocusTime => 'Focus time';

  @override
  String get statsInterrupts => 'Interrupts';

  @override
  String get statsAvgInterrupt => 'Avg interrupt';

  @override
  String get statsByTag => 'By tag';

  @override
  String get statsEmpty => 'No snapshots in this period yet.';

  @override
  String get createLinks => 'Links';

  @override
  String get createAddLink => 'Add link';

  @override
  String get linkLabelHint => 'Label (optional)';

  @override
  String get linkUrlHint => 'URL';

  @override
  String get detailLinks => 'Links';

  @override
  String get linkOpenError => 'Couldn\'t open this link.';

  @override
  String get projectsTitle => 'Projects';

  @override
  String get projectsManage => 'Manage projects';

  @override
  String get projectsNew => 'New project';

  @override
  String get projectName => 'Project name';

  @override
  String get projectDelete => 'Delete';

  @override
  String get projectDeleteConfirm =>
      'Delete this project? Its snapshots will keep, with no project.';

  @override
  String get projectNone => 'No project';

  @override
  String get snapshotProject => 'Project';

  @override
  String get filterByProject => 'Filter by project';

  @override
  String get onbSlide1Title => 'Pause the chaos.';

  @override
  String get onbSlide1Body =>
      'Getting interrupted costs you ~23 minutes to refocus. Pauz saves your place so you don\'t lose it.';

  @override
  String get onbSlide2Title => 'Capture in 30 seconds.';

  @override
  String get onbSlide2Body =>
      'Three quick fields — what you\'re doing, where you got to, the next step. That\'s your snapshot.';

  @override
  String get onbSlide3Title => 'Resume with clarity.';

  @override
  String get onbSlide3Body =>
      'Tap the Lock Screen widget and you\'re back in flow in under five seconds.';

  @override
  String get onbPermTitle => 'Stay on track';

  @override
  String get onbPermBody =>
      'A gentle nudge after an interruption helps you come back. We send at most two a day — never spammy.';

  @override
  String get onbEnableReminders => 'Enable reminders';

  @override
  String get onbMaybeLater => 'Maybe later';

  @override
  String get onbNext => 'Next';

  @override
  String get onbGetStarted => 'Get started';

  @override
  String get onbSkip => 'Skip';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageTitle => 'Language';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeTitle => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get statsAiSummaryTitle => 'Today’s summary';

  @override
  String get onbConsentTitle => 'Help improve Pauz';

  @override
  String get onbConsentBody =>
      'Share anonymous usage stats so we can make Pauz better. We never collect the contents of your snapshots. You can change this anytime in Settings.';

  @override
  String get onbConsentAllow => 'Allow analytics';

  @override
  String get onbConsentDecline => 'No thanks';

  @override
  String get settingsAnalytics => 'Share usage analytics';

  @override
  String get settingsAnalyticsSubtitle =>
      'Anonymous events only — never your snapshot content.';

  @override
  String get settingsSectionPreferences => 'Preferences';

  @override
  String get settingsSectionData => 'Data';

  @override
  String get settingsSectionAccount => 'Account';

  @override
  String get settingsExportData => 'Export my data';

  @override
  String get exportError => 'Could not export your data. Please try again.';

  @override
  String get settingsDeleteAccount => 'Delete account';

  @override
  String get deleteTitle => 'Delete account';

  @override
  String get deleteWarning =>
      'This permanently deletes your account and all your snapshots and projects. This cannot be undone.';

  @override
  String get deleteConfirmWord => 'DELETE';

  @override
  String get deleteConfirmHint => 'Type DELETE to confirm';

  @override
  String get deleteButton => 'Delete my account';

  @override
  String get deleteError => 'Could not delete your account. Please try again.';

  @override
  String get searchHint => 'Search snapshots';

  @override
  String get createSaveEdit => 'Save changes';

  @override
  String get editTitle => 'Edit snapshot';

  @override
  String get detailEdit => 'Edit';

  @override
  String get reminderResume => 'Resume';

  @override
  String get reminderCapture => 'Capture';
}
