// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'Pauz';

  @override
  String get homeGreetingMorning => 'おはようございます';

  @override
  String get homeGreetingAfternoon => 'こんにちは';

  @override
  String get homeGreetingEvening => 'こんばんは';

  @override
  String get homeFocusToday => '今日の集中';

  @override
  String get homeInterrupted => '中断';

  @override
  String get homeRecent => '最近';

  @override
  String get homeSeeAll => 'すべて見る';

  @override
  String get homeSnapshotNow => 'スナップショットを作成';

  @override
  String get homeEmpty => 'まだスナップショットがありません。離席する前に最初の1件を記録しましょう。';

  @override
  String get createTitle => '新しいスナップショット';

  @override
  String get createSubtitle => '離席する前に、いまの状況を記録しましょう。';

  @override
  String get createTask => 'いま取り組んでいることは？';

  @override
  String get createProgress => 'どこまで進みましたか？';

  @override
  String get createNextStep => '次のステップ';

  @override
  String get createSave => 'スナップショットを保存';

  @override
  String get createCancel => 'キャンセル';

  @override
  String get createSaveError => '保存できませんでした。もう一度お試しください。';

  @override
  String get confirmTitle => 'スナップショットを保存しました';

  @override
  String get confirmSubtitle => 'これで安心です。戻ってきたらすぐに再開できます。';

  @override
  String get confirmTask => 'タスク';

  @override
  String get confirmGotTo => '到達点';

  @override
  String get confirmNextStep => '次のステップ';

  @override
  String get confirmWidgetHint => 'ロック画面にPauzウィジェットを追加すると、ひと目で再開できます。';

  @override
  String get confirmDone => '完了';

  @override
  String get resumeWhereLeftOff => '中断したところ';

  @override
  String get resumeNextStep => '次のステップ';

  @override
  String get resumeStart => '作業を始める';

  @override
  String resumePausedAgo(Object time) {
    return '$timeに一時停止';
  }

  @override
  String get resumeNotFound => 'スナップショットが見つかりません';

  @override
  String get resumeBackHome => 'ホームに戻る';

  @override
  String get timelineTitle => 'タイムライン';

  @override
  String get timelineToday => '今日';

  @override
  String get timelineYesterday => '昨日';

  @override
  String get timelineAllTags => 'すべて';

  @override
  String get timelineEmpty => 'まだ何もありません。';

  @override
  String get navHome => 'ホーム';

  @override
  String get navTimeline => 'タイムライン';

  @override
  String get navStats => '統計';

  @override
  String get navSettings => '設定';

  @override
  String get comingSoon => '近日公開';

  @override
  String get timeJustNow => 'たった今';

  @override
  String timeMinutesAgo(int count) {
    return '$count分前';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count時間前';
  }

  @override
  String get cardNextPrefix => '次 · ';

  @override
  String get authContinueGoogle => 'Googleで続ける';

  @override
  String get authContinueApple => 'Appleで続ける';

  @override
  String get authTagline => '混沌を一時停止。\n明晰さとともに再開。';

  @override
  String get authError => 'サインインに失敗しました。もう一度お試しください。';

  @override
  String get settingsSignInToSync => 'サインインして同期';

  @override
  String settingsSignedInAs(Object name) {
    return '$nameとしてサインイン中';
  }

  @override
  String get settingsSyncOn => '同期はオン';

  @override
  String get settingsSyncOff => '同期はオフ';

  @override
  String get settingsSignOut => 'サインアウト';

  @override
  String get reminderTitle => '中断されましたか？';

  @override
  String get reminderBody => '流れを失う前に、いまの状況を記録しましょう。';

  @override
  String get settingsReminders => 'リマインダー';

  @override
  String get settingsRemindersSubtitle => '中断のあとにスナップショットを促します。';

  @override
  String get settingsRemindersBlocked => 'システム設定で通知がブロックされています。';

  @override
  String get statsPeriodToday => '今日';

  @override
  String get statsPeriodWeek => '週';

  @override
  String get statsPeriodAll => 'すべて';

  @override
  String get statsFocusTime => '集中時間';

  @override
  String get statsInterrupts => '中断回数';

  @override
  String get statsAvgInterrupt => '平均中断時間';

  @override
  String get statsByTag => 'タグ別';

  @override
  String get statsEmpty => 'この期間のスナップショットはまだありません。';

  @override
  String get createLinks => 'リンク';

  @override
  String get createAddLink => 'リンクを追加';

  @override
  String get linkLabelHint => 'ラベル（任意）';

  @override
  String get linkUrlHint => 'URL';

  @override
  String get detailLinks => 'リンク';

  @override
  String get linkOpenError => 'このリンクを開けませんでした。';

  @override
  String get projectsTitle => 'プロジェクト';

  @override
  String get projectsManage => 'プロジェクトを管理';

  @override
  String get projectsNew => '新しいプロジェクト';

  @override
  String get projectName => 'プロジェクト名';

  @override
  String get projectDelete => '削除';

  @override
  String get projectDeleteConfirm => 'このプロジェクトを削除しますか？スナップショットはプロジェクトなしで残ります。';

  @override
  String get projectNone => 'プロジェクトなし';

  @override
  String get snapshotProject => 'プロジェクト';

  @override
  String get filterByProject => 'プロジェクトで絞り込む';

  @override
  String get onbSlide1Title => '混沌を一時停止。';

  @override
  String get onbSlide1Body =>
      '中断されると、再び集中するまでに約23分かかります。Pauzが続きの場所を保存するので、見失いません。';

  @override
  String get onbSlide2Title => '30秒で記録。';

  @override
  String get onbSlide2Body =>
      '3つの簡単な項目 — いま取り組んでいること、どこまで進んだか、次のステップ。それがあなたのスナップショットです。';

  @override
  String get onbSlide3Title => '明晰さとともに再開。';

  @override
  String get onbSlide3Body => 'ロック画面のウィジェットをタップすれば、5秒以内に流れへ戻れます。';

  @override
  String get onbPermTitle => '軌道を保つ';

  @override
  String get onbPermBody => '中断のあとのやさしい合図が、復帰を後押しします。送信は1日最大2回まで — しつこくはしません。';

  @override
  String get onbEnableReminders => 'リマインダーを有効にする';

  @override
  String get onbMaybeLater => 'あとで';

  @override
  String get onbNext => '次へ';

  @override
  String get onbGetStarted => '始める';

  @override
  String get onbSkip => 'スキップ';

  @override
  String get settingsLanguage => '言語';

  @override
  String get languageTitle => '言語';

  @override
  String get settingsTheme => 'テーマ';

  @override
  String get themeTitle => 'テーマ';

  @override
  String get themeSystem => 'システムに従う';

  @override
  String get themeLight => 'ライト';

  @override
  String get themeDark => 'ダーク';

  @override
  String get statsAiSummaryTitle => '今日のまとめ';

  @override
  String get onbConsentTitle => 'Pauzの改善にご協力ください';

  @override
  String get onbConsentBody =>
      '匿名の利用状況データを共有することで、Pauzをより良くできます。スナップショットの内容を収集することはありません。設定からいつでも変更できます。';

  @override
  String get onbConsentAllow => '分析を許可する';

  @override
  String get onbConsentDecline => '結構です';

  @override
  String get settingsAnalytics => '利用状況の共有';

  @override
  String get settingsAnalyticsSubtitle => '匿名のイベントのみ — スナップショットの内容は含まれません。';

  @override
  String get settingsSectionPreferences => '設定';

  @override
  String get settingsSectionData => 'データ';

  @override
  String get settingsSectionAccount => 'アカウント';

  @override
  String get settingsExportData => 'データをエクスポート';

  @override
  String get exportError => 'データをエクスポートできませんでした。もう一度お試しください。';

  @override
  String get settingsDeleteAccount => 'アカウントを削除';

  @override
  String get deleteTitle => 'アカウントを削除';

  @override
  String get deleteWarning =>
      'アカウントとすべてのスナップショット・プロジェクトが完全に削除されます。この操作は元に戻せません。';

  @override
  String get deleteConfirmWord => 'DELETE';

  @override
  String get deleteConfirmHint => '確認するには DELETE と入力してください';

  @override
  String get deleteButton => 'アカウントを削除する';

  @override
  String get deleteError => 'アカウントを削除できませんでした。もう一度お試しください。';

  @override
  String get searchHint => 'スナップショットを検索';

  @override
  String get createSaveEdit => '変更を保存';

  @override
  String get editTitle => 'スナップショットを編集';

  @override
  String get detailEdit => '編集';

  @override
  String get reminderResume => '再開';

  @override
  String get reminderCapture => '記録';
}
