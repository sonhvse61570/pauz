// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => 'Pauz';

  @override
  String get homeGreetingMorning => '좋은 아침이에요';

  @override
  String get homeGreetingAfternoon => '좋은 오후예요';

  @override
  String get homeGreetingEvening => '좋은 저녁이에요';

  @override
  String get homeFocusToday => '오늘 집중 시간';

  @override
  String get homeInterrupted => '방해받음';

  @override
  String get homeRecent => '최근';

  @override
  String get homeSeeAll => '모두 보기';

  @override
  String get homeSnapshotNow => '지금 스냅샷';

  @override
  String get homeEmpty => '아직 스냅샷이 없어요. 자리를 비우기 전에 첫 스냅샷을 남겨 보세요.';

  @override
  String get createTitle => '새 스냅샷';

  @override
  String get createSubtitle => '자리를 비우기 전에 작업 맥락을 기록하세요.';

  @override
  String get createTask => '무엇을 하고 있나요?';

  @override
  String get createProgress => '어디까지 진행했나요?';

  @override
  String get createNextStep => '다음 단계';

  @override
  String get createSave => '스냅샷 저장';

  @override
  String get createCancel => '취소';

  @override
  String get createSaveError => '저장하지 못했어요. 다시 시도해 주세요.';

  @override
  String get confirmTitle => '스냅샷 저장됨';

  @override
  String get confirmSubtitle => '이제 떠나도 좋아요. 다시 앉는 순간 이어서 시작하세요.';

  @override
  String get confirmTask => '작업';

  @override
  String get confirmGotTo => '진행한 곳';

  @override
  String get confirmNextStep => '다음 단계';

  @override
  String get confirmWidgetHint => '잠금 화면에 Pauz 위젯을 추가하면 한눈에 이어서 시작할 수 있어요.';

  @override
  String get confirmDone => '완료';

  @override
  String get resumeWhereLeftOff => '멈춘 지점';

  @override
  String get resumeNextStep => '다음 단계';

  @override
  String get resumeStart => '작업 시작';

  @override
  String resumePausedAgo(Object time) {
    return '$time 일시정지됨';
  }

  @override
  String get resumeNotFound => '스냅샷을 찾을 수 없어요';

  @override
  String get resumeBackHome => '홈으로 돌아가기';

  @override
  String get timelineTitle => '타임라인';

  @override
  String get timelineToday => '오늘';

  @override
  String get timelineYesterday => '어제';

  @override
  String get timelineAllTags => '전체';

  @override
  String get timelineEmpty => '아직 아무것도 없어요.';

  @override
  String get navHome => '홈';

  @override
  String get navTimeline => '타임라인';

  @override
  String get navStats => '통계';

  @override
  String get navSettings => '설정';

  @override
  String get comingSoon => '곧 제공돼요';

  @override
  String get timeJustNow => '방금 전';

  @override
  String timeMinutesAgo(int count) {
    return '$count분 전';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count시간 전';
  }

  @override
  String get cardNextPrefix => '다음 · ';

  @override
  String get authContinueGoogle => 'Google로 계속하기';

  @override
  String get authContinueApple => 'Apple로 계속하기';

  @override
  String get authTagline => '혼란을 멈추세요.\n명료하게 이어가세요.';

  @override
  String get authError => '로그인에 실패했어요. 다시 시도해 주세요.';

  @override
  String get settingsSignInToSync => '동기화하려면 로그인';

  @override
  String settingsSignedInAs(Object name) {
    return '$name(으)로 로그인됨';
  }

  @override
  String get settingsSyncOn => '동기화 켜짐';

  @override
  String get settingsSyncOff => '동기화 꺼짐';

  @override
  String get settingsSignOut => '로그아웃';

  @override
  String get reminderTitle => '방금 방해받았나요?';

  @override
  String get reminderBody => '흐름을 잃기 전에 작업 맥락을 스냅샷으로 남기세요.';

  @override
  String get settingsReminders => '알림';

  @override
  String get settingsRemindersSubtitle => '방해받은 후 스냅샷을 남기도록 알려 주세요.';

  @override
  String get settingsRemindersBlocked => '시스템 설정에서 알림이 차단되어 있어요.';

  @override
  String get statsPeriodToday => '오늘';

  @override
  String get statsPeriodWeek => '주간';

  @override
  String get statsPeriodAll => '전체';

  @override
  String get statsFocusTime => '집중 시간';

  @override
  String get statsInterrupts => '방해 횟수';

  @override
  String get statsAvgInterrupt => '평균 방해';

  @override
  String get statsByTag => '태그별';

  @override
  String get statsEmpty => '이 기간에는 아직 스냅샷이 없어요.';

  @override
  String get createLinks => '링크';

  @override
  String get createAddLink => '링크 추가';

  @override
  String get linkLabelHint => '라벨 (선택)';

  @override
  String get linkUrlHint => 'URL';

  @override
  String get detailLinks => '링크';

  @override
  String get linkOpenError => '이 링크를 열 수 없어요.';

  @override
  String get projectsTitle => '프로젝트';

  @override
  String get projectsManage => '프로젝트 관리';

  @override
  String get projectsNew => '새 프로젝트';

  @override
  String get projectName => '프로젝트 이름';

  @override
  String get projectDelete => '삭제';

  @override
  String get projectDeleteConfirm => '이 프로젝트를 삭제할까요? 스냅샷은 프로젝트 없이 그대로 유지돼요.';

  @override
  String get projectNone => '프로젝트 없음';

  @override
  String get snapshotProject => '프로젝트';

  @override
  String get filterByProject => '프로젝트로 필터';

  @override
  String get onbSlide1Title => '혼란을 멈추세요.';

  @override
  String get onbSlide1Body =>
      '방해를 받으면 다시 집중하기까지 약 23분이 걸려요. Pauz가 멈춘 지점을 저장해 잃지 않게 해 줘요.';

  @override
  String get onbSlide2Title => '30초 만에 기록.';

  @override
  String get onbSlide2Body =>
      '세 가지 빠른 항목 — 무엇을 하는지, 어디까지 했는지, 다음 단계. 그게 스냅샷이에요.';

  @override
  String get onbSlide3Title => '명료하게 이어가기.';

  @override
  String get onbSlide3Body => '잠금 화면 위젯을 누르면 5초 안에 다시 흐름으로 돌아와요.';

  @override
  String get onbPermTitle => '흐름을 유지하세요';

  @override
  String get onbPermBody =>
      '방해받은 후 가벼운 알림이 복귀를 도와줘요. 하루 최대 두 번만 보내며, 절대 스팸이 아니에요.';

  @override
  String get onbEnableReminders => '알림 켜기';

  @override
  String get onbMaybeLater => '나중에';

  @override
  String get onbNext => '다음';

  @override
  String get onbGetStarted => '시작하기';

  @override
  String get onbSkip => '건너뛰기';

  @override
  String get settingsLanguage => '언어';

  @override
  String get languageTitle => '언어';

  @override
  String get settingsTheme => '테마';

  @override
  String get themeTitle => '테마';

  @override
  String get themeSystem => '시스템';

  @override
  String get themeLight => '라이트';

  @override
  String get themeDark => '다크';

  @override
  String get statsAiSummaryTitle => '오늘의 요약';

  @override
  String get onbConsentTitle => 'Pauz 개선에 참여하기';

  @override
  String get onbConsentBody =>
      '익명 사용 통계를 공유하면 Pauz를 더 좋게 만들 수 있어요. 스냅샷 내용은 절대 수집하지 않아요. 설정에서 언제든 변경할 수 있어요.';

  @override
  String get onbConsentAllow => '분석 허용';

  @override
  String get onbConsentDecline => '괜찮아요';

  @override
  String get settingsAnalytics => '사용 분석 공유';

  @override
  String get settingsAnalyticsSubtitle => '익명 이벤트만 수집해요 — 스냅샷 내용은 절대 아니에요.';

  @override
  String get settingsSectionPreferences => '환경설정';

  @override
  String get settingsSectionData => '데이터';

  @override
  String get settingsSectionAccount => '계정';

  @override
  String get settingsExportData => '내 데이터 내보내기';

  @override
  String get exportError => '데이터를 내보내지 못했어요. 다시 시도해 주세요.';

  @override
  String get settingsDeleteAccount => '계정 삭제';

  @override
  String get deleteTitle => '계정 삭제';

  @override
  String get deleteWarning => '계정과 모든 스냅샷, 프로젝트가 영구적으로 삭제돼요. 되돌릴 수 없어요.';

  @override
  String get deleteConfirmWord => 'DELETE';

  @override
  String get deleteConfirmHint => '확인하려면 DELETE를 입력하세요';

  @override
  String get deleteButton => '내 계정 삭제';

  @override
  String get deleteError => '계정을 삭제하지 못했어요. 다시 시도해 주세요.';

  @override
  String get searchHint => '스냅샷 검색';

  @override
  String get createSaveEdit => '변경 사항 저장';

  @override
  String get editTitle => '스냅샷 편집';

  @override
  String get detailEdit => '편집';

  @override
  String get reminderResume => '다시 시작';

  @override
  String get reminderCapture => '기록';
}
