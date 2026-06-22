// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Pauz';

  @override
  String get homeGreetingEvening => '晚上好';

  @override
  String get homeFocusToday => '今日专注';

  @override
  String get homeInterrupted => '被打断';

  @override
  String get homeRecent => '最近';

  @override
  String get homeSeeAll => '查看全部';

  @override
  String get homeSnapshotNow => '立即记录';

  @override
  String get homeEmpty => '还没有快照。离开前先记录第一个吧。';

  @override
  String get createTitle => '新建快照';

  @override
  String get createSubtitle => '离开前先记录下你的进度。';

  @override
  String get createTask => '你正在做什么？';

  @override
  String get createProgress => '你做到哪一步了？';

  @override
  String get createNextStep => '下一步';

  @override
  String get createSave => '保存快照';

  @override
  String get createCancel => '取消';

  @override
  String get createSaveError => '保存失败，请重试。';

  @override
  String get confirmTitle => '快照已保存';

  @override
  String get confirmSubtitle => '可以放心离开了。回来时随时继续。';

  @override
  String get confirmTask => '任务';

  @override
  String get confirmGotTo => '进度';

  @override
  String get confirmNextStep => '下一步';

  @override
  String get confirmWidgetHint => '把 Pauz 小组件添加到锁屏，一眼即可继续。';

  @override
  String get confirmDone => '完成';

  @override
  String get resumeWhereLeftOff => '上次的进度';

  @override
  String get resumeNextStep => '下一步';

  @override
  String get resumeStart => '开始工作';

  @override
  String resumePausedAgo(Object time) {
    return '已暂停 $time';
  }

  @override
  String get resumeNotFound => '未找到快照';

  @override
  String get resumeBackHome => '返回主页';

  @override
  String get timelineTitle => '时间线';

  @override
  String get timelineToday => '今天';

  @override
  String get timelineYesterday => '昨天';

  @override
  String get timelineAllTags => '全部';

  @override
  String get timelineEmpty => '这里还什么都没有。';

  @override
  String get navHome => '主页';

  @override
  String get navTimeline => '时间线';

  @override
  String get navStats => '统计';

  @override
  String get navSettings => '设置';

  @override
  String get comingSoon => '敬请期待';

  @override
  String get timeJustNow => '刚刚';

  @override
  String timeMinutesAgo(int count) {
    return '$count 分钟前';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count 小时前';
  }

  @override
  String get cardNextPrefix => '下一步 · ';

  @override
  String get authContinueGoogle => '使用 Google 继续';

  @override
  String get authContinueApple => '使用 Apple 继续';

  @override
  String get authTagline => '暂停喧嚣，\n从容继续。';

  @override
  String get authError => '登录失败，请重试。';

  @override
  String get settingsSignInToSync => '登录以同步';

  @override
  String settingsSignedInAs(Object name) {
    return '已登录为 $name';
  }

  @override
  String get settingsSyncOn => '同步已开启';

  @override
  String get settingsSyncOff => '同步已关闭';

  @override
  String get settingsSignOut => '退出登录';

  @override
  String get reminderTitle => '刚被打断了？';

  @override
  String get reminderBody => '在思路中断前记录下你的进度。';

  @override
  String get settingsReminders => '提醒';

  @override
  String get settingsRemindersSubtitle => '被打断后提醒我记录快照。';

  @override
  String get settingsRemindersBlocked => '通知已在系统设置中被禁用。';

  @override
  String get statsPeriodToday => '今天';

  @override
  String get statsPeriodWeek => '本周';

  @override
  String get statsPeriodAll => '全部';

  @override
  String get statsFocusTime => '专注时长';

  @override
  String get statsInterrupts => '打断次数';

  @override
  String get statsAvgInterrupt => '平均打断';

  @override
  String get statsByTag => '按标签';

  @override
  String get statsEmpty => '这段时间还没有快照。';

  @override
  String get createLinks => '链接';

  @override
  String get createAddLink => '添加链接';

  @override
  String get linkLabelHint => '标签（可选）';

  @override
  String get linkUrlHint => '网址';

  @override
  String get detailLinks => '链接';

  @override
  String get linkOpenError => '无法打开此链接。';

  @override
  String get projectsTitle => '项目';

  @override
  String get projectsManage => '管理项目';

  @override
  String get projectsNew => '新建项目';

  @override
  String get projectName => '项目名称';

  @override
  String get projectDelete => '删除';

  @override
  String get projectDeleteConfirm => '删除此项目？其快照将被保留，但不再归属任何项目。';

  @override
  String get projectNone => '无项目';

  @override
  String get snapshotProject => '项目';

  @override
  String get filterByProject => '按项目筛选';

  @override
  String get onbSlide1Title => '暂停喧嚣。';

  @override
  String get onbSlide1Body => '每次被打断，重新进入状态平均要花约 23 分钟。Pauz 帮你记住进度，让你不再迷失。';

  @override
  String get onbSlide2Title => '30 秒即可记录。';

  @override
  String get onbSlide2Body => '三个简短的字段——你在做什么、做到哪一步、下一步是什么。这就是你的快照。';

  @override
  String get onbSlide3Title => '从容继续。';

  @override
  String get onbSlide3Body => '点击锁屏小组件，五秒内重回状态。';

  @override
  String get onbPermTitle => '保持专注';

  @override
  String get onbPermBody => '被打断后的轻柔提醒能帮你回归。我们每天最多提醒两次——绝不打扰。';

  @override
  String get onbEnableReminders => '开启提醒';

  @override
  String get onbMaybeLater => '以后再说';

  @override
  String get onbNext => '下一步';

  @override
  String get onbGetStarted => '开始使用';

  @override
  String get onbSkip => '跳过';

  @override
  String get settingsLanguage => '语言';

  @override
  String get languageTitle => '语言';

  @override
  String get statsAiSummaryTitle => '今日总结';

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
}
