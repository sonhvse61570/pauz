// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hebrew (`he`).
class AppLocalizationsHe extends AppLocalizations {
  AppLocalizationsHe([String locale = 'he']) : super(locale);

  @override
  String get appTitle => 'Pauz';

  @override
  String get homeGreetingMorning => 'בוקר טוב';

  @override
  String get homeGreetingAfternoon => 'צהריים טובים';

  @override
  String get homeGreetingEvening => 'ערב טוב';

  @override
  String get homeFocusToday => 'מיקוד היום';

  @override
  String get homeInterrupted => 'הופרעת';

  @override
  String get homeRecent => 'אחרונים';

  @override
  String get homeSeeAll => 'הצג הכול';

  @override
  String get homeSnapshotNow => 'צלם תמונת מצב';

  @override
  String get homeEmpty => 'עדיין אין תמונות מצב. צלם את הראשונה לפני שאתה קם.';

  @override
  String get createTitle => 'תמונת מצב חדשה';

  @override
  String get createSubtitle => 'תפוס את ההקשר שלך לפני שאתה קם.';

  @override
  String get createTask => 'על מה אתה עובד?';

  @override
  String get createProgress => 'לאן הגעת?';

  @override
  String get createNextStep => 'הצעד הבא';

  @override
  String get createSave => 'שמור תמונת מצב';

  @override
  String get createCancel => 'ביטול';

  @override
  String get createSaveError => 'השמירה נכשלה. נסה שוב.';

  @override
  String get confirmTitle => 'תמונת המצב נשמרה';

  @override
  String get confirmSubtitle => 'הכול מוכן. תוכל להמשיך ברגע שתחזור לשבת.';

  @override
  String get confirmTask => 'משימה';

  @override
  String get confirmGotTo => 'הגעת ל';

  @override
  String get confirmNextStep => 'הצעד הבא';

  @override
  String get confirmWidgetHint =>
      'הוסף את הווידג\'ט של Pauz למסך הנעילה כדי להמשיך במבט אחד.';

  @override
  String get confirmDone => 'סיום';

  @override
  String get resumeWhereLeftOff => 'היכן שעצרת';

  @override
  String get resumeNextStep => 'הצעד הבא';

  @override
  String get resumeStart => 'התחל לעבוד';

  @override
  String resumePausedAgo(Object time) {
    return 'הושהה $time';
  }

  @override
  String get resumeNotFound => 'תמונת המצב לא נמצאה';

  @override
  String get resumeBackHome => 'חזרה לבית';

  @override
  String get timelineTitle => 'ציר זמן';

  @override
  String get timelineToday => 'היום';

  @override
  String get timelineYesterday => 'אתמול';

  @override
  String get timelineAllTags => 'הכול';

  @override
  String get timelineEmpty => 'עדיין אין כאן כלום.';

  @override
  String get navHome => 'בית';

  @override
  String get navTimeline => 'ציר זמן';

  @override
  String get navStats => 'נתונים';

  @override
  String get navSettings => 'הגדרות';

  @override
  String get comingSoon => 'בקרוב';

  @override
  String get timeJustNow => 'ממש עכשיו';

  @override
  String timeMinutesAgo(int count) {
    return 'לפני $count דק\'';
  }

  @override
  String timeHoursAgo(int count) {
    return 'לפני $count שע\'';
  }

  @override
  String get cardNextPrefix => 'הבא · ';

  @override
  String get authContinueGoogle => 'המשך עם Google';

  @override
  String get authContinueApple => 'המשך עם Apple';

  @override
  String get authTagline => 'השהה את הכאוס.\nהמשך בבהירות.';

  @override
  String get authError => 'ההתחברות נכשלה. אנא נסה שוב.';

  @override
  String get settingsSignInToSync => 'התחבר כדי לסנכרן';

  @override
  String settingsSignedInAs(Object name) {
    return 'מחובר בתור $name';
  }

  @override
  String get settingsSyncOn => 'הסנכרון פעיל';

  @override
  String get settingsSyncOff => 'הסנכרון כבוי';

  @override
  String get settingsSignOut => 'התנתק';

  @override
  String get reminderTitle => 'הרגע הופרעת?';

  @override
  String get reminderBody => 'צלם את ההקשר שלך לפני שתאבד את הריכוז.';

  @override
  String get settingsReminders => 'תזכורות';

  @override
  String get settingsRemindersSubtitle => 'הזכר לי לצלם תמונת מצב אחרי הפרעה.';

  @override
  String get settingsRemindersBlocked => 'ההתראות חסומות בהגדרות המערכת.';

  @override
  String get statsPeriodToday => 'היום';

  @override
  String get statsPeriodWeek => 'שבוע';

  @override
  String get statsPeriodAll => 'הכול';

  @override
  String get statsFocusTime => 'זמן מיקוד';

  @override
  String get statsInterrupts => 'הפרעות';

  @override
  String get statsAvgInterrupt => 'הפרעה ממוצעת';

  @override
  String get statsByTag => 'לפי תגית';

  @override
  String get statsEmpty => 'עדיין אין תמונות מצב בתקופה זו.';

  @override
  String get createLinks => 'קישורים';

  @override
  String get createAddLink => 'הוסף קישור';

  @override
  String get linkLabelHint => 'תווית (אופציונלי)';

  @override
  String get linkUrlHint => 'כתובת URL';

  @override
  String get detailLinks => 'קישורים';

  @override
  String get linkOpenError => 'לא ניתן לפתוח את הקישור הזה.';

  @override
  String get projectsTitle => 'פרויקטים';

  @override
  String get projectsManage => 'ניהול פרויקטים';

  @override
  String get projectsNew => 'פרויקט חדש';

  @override
  String get projectName => 'שם הפרויקט';

  @override
  String get projectDelete => 'מחק';

  @override
  String get projectDeleteConfirm =>
      'למחוק את הפרויקט הזה? תמונות המצב שלו יישמרו, ללא פרויקט.';

  @override
  String get projectNone => 'ללא פרויקט';

  @override
  String get snapshotProject => 'פרויקט';

  @override
  String get filterByProject => 'סנן לפי פרויקט';

  @override
  String get onbSlide1Title => 'השהה את הכאוס.';

  @override
  String get onbSlide1Body =>
      'הפרעה עולה לך כ-23 דקות כדי לחזור להתרכז. Pauz שומר את המקום שלך כדי שלא תאבד אותו.';

  @override
  String get onbSlide2Title => 'תפוס תוך 30 שניות.';

  @override
  String get onbSlide2Body =>
      'שלושה שדות מהירים — על מה אתה עובד, לאן הגעת, והצעד הבא. זו תמונת המצב שלך.';

  @override
  String get onbSlide3Title => 'המשך בבהירות.';

  @override
  String get onbSlide3Body =>
      'הקש על הווידג\'ט במסך הנעילה ותחזור לריכוז תוך פחות מחמש שניות.';

  @override
  String get onbPermTitle => 'הישאר במסלול';

  @override
  String get onbPermBody =>
      'תזכורת עדינה אחרי הפרעה עוזרת לך לחזור. אנחנו שולחים לכל היותר שתיים ביום — אף פעם לא ספאם.';

  @override
  String get onbEnableReminders => 'הפעל תזכורות';

  @override
  String get onbMaybeLater => 'אולי מאוחר יותר';

  @override
  String get onbNext => 'הבא';

  @override
  String get onbGetStarted => 'בוא נתחיל';

  @override
  String get onbSkip => 'דלג';

  @override
  String get settingsLanguage => 'שפה';

  @override
  String get languageTitle => 'שפה';

  @override
  String get settingsTheme => 'ערכת נושא';

  @override
  String get themeTitle => 'ערכת נושא';

  @override
  String get themeSystem => 'מערכת';

  @override
  String get themeLight => 'בהיר';

  @override
  String get themeDark => 'כהה';

  @override
  String get statsAiSummaryTitle => 'סיכום היום';

  @override
  String get onbConsentTitle => 'עזור לשפר את Pauz';

  @override
  String get onbConsentBody =>
      'שתף נתוני שימוש אנונימיים כדי שנוכל לשפר את Pauz. אנחנו אף פעם לא אוספים את תוכן תמונות המצב שלך. תוכל לשנות זאת בכל עת בהגדרות.';

  @override
  String get onbConsentAllow => 'אפשר ניתוח';

  @override
  String get onbConsentDecline => 'לא תודה';

  @override
  String get settingsAnalytics => 'שתף נתוני שימוש';

  @override
  String get settingsAnalyticsSubtitle =>
      'אירועים אנונימיים בלבד — לעולם לא תוכן תמונות המצב שלך.';

  @override
  String get settingsSectionPreferences => 'העדפות';

  @override
  String get settingsSectionData => 'נתונים';

  @override
  String get settingsSectionAccount => 'חשבון';

  @override
  String get settingsExportData => 'ייצא את הנתונים שלי';

  @override
  String get exportError => 'לא ניתן לייצא את הנתונים שלך. אנא נסה שוב.';

  @override
  String get settingsDeleteAccount => 'מחק חשבון';

  @override
  String get deleteTitle => 'מחק חשבון';

  @override
  String get deleteWarning =>
      'פעולה זו מוחקת לצמיתות את חשבונך ואת כל תמונות המצב והפרויקטים שלך. לא ניתן לבטל פעולה זו.';

  @override
  String get deleteConfirmWord => 'DELETE';

  @override
  String get deleteConfirmHint => 'הקלד DELETE לאישור';

  @override
  String get deleteButton => 'מחק את החשבון שלי';

  @override
  String get deleteError => 'לא ניתן למחוק את חשבונך. אנא נסה שוב.';

  @override
  String get searchHint => 'חיפוש צילומים';

  @override
  String get createSaveEdit => 'שמור שינויים';

  @override
  String get editTitle => 'ערוך צילום';

  @override
  String get detailEdit => 'ערוך';

  @override
  String get reminderResume => 'המשך';

  @override
  String get reminderCapture => 'לכוד';
}
