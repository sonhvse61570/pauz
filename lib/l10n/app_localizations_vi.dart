// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appTitle => 'Pauz';

  @override
  String get homeGreetingMorning => 'Chào buổi sáng';

  @override
  String get homeGreetingAfternoon => 'Chào buổi chiều';

  @override
  String get homeGreetingEvening => 'Chào buổi tối';

  @override
  String get homeFocusToday => 'Tập trung hôm nay';

  @override
  String get homeInterrupted => 'Bị ngắt';

  @override
  String get homeRecent => 'Gần đây';

  @override
  String get homeSeeAll => 'Xem tất cả';

  @override
  String get homeSnapshotNow => 'Snapshot ngay';

  @override
  String get homeEmpty =>
      'Chưa có snapshot nào. Ghi lại cái đầu tiên trước khi bạn rời đi.';

  @override
  String get createTitle => 'Snapshot mới';

  @override
  String get createSubtitle => 'Ghi lại ngữ cảnh trước khi bạn rời đi.';

  @override
  String get createTask => 'Bạn đang làm gì?';

  @override
  String get createProgress => 'Đến đâu rồi?';

  @override
  String get createNextStep => 'Bước tiếp theo';

  @override
  String get createSave => 'Lưu snapshot';

  @override
  String get createCancel => 'Huỷ';

  @override
  String get createSaveError => 'Không thể lưu. Thử lại.';

  @override
  String get confirmTitle => 'Đã lưu snapshot';

  @override
  String get confirmSubtitle => 'Xong rồi. Quay lại là tiếp tục được ngay.';

  @override
  String get confirmTask => 'Công việc';

  @override
  String get confirmGotTo => 'Đã đến';

  @override
  String get confirmNextStep => 'Bước tiếp theo';

  @override
  String get confirmWidgetHint =>
      'Thêm widget Pauz vào Màn hình khoá để tiếp tục chỉ trong một cái nhìn.';

  @override
  String get confirmDone => 'Xong';

  @override
  String get resumeWhereLeftOff => 'Bạn đang dừng ở đâu';

  @override
  String get resumeNextStep => 'Bước tiếp theo';

  @override
  String get resumeStart => 'Bắt đầu làm việc';

  @override
  String resumePausedAgo(Object time) {
    return 'Đã tạm dừng $time';
  }

  @override
  String get resumeNotFound => 'Không tìm thấy snapshot';

  @override
  String get resumeBackHome => 'Về trang chủ';

  @override
  String get timelineTitle => 'Dòng thời gian';

  @override
  String get timelineToday => 'Hôm nay';

  @override
  String get timelineYesterday => 'Hôm qua';

  @override
  String get timelineAllTags => 'Tất cả';

  @override
  String get timelineEmpty => 'Chưa có gì ở đây.';

  @override
  String get navHome => 'Trang chủ';

  @override
  String get navTimeline => 'Dòng thời gian';

  @override
  String get navStats => 'Thống kê';

  @override
  String get navSettings => 'Cài đặt';

  @override
  String get comingSoon => 'Sắp ra mắt';

  @override
  String get timeJustNow => 'vừa xong';

  @override
  String timeMinutesAgo(int count) {
    return '$count phút trước';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count giờ trước';
  }

  @override
  String get cardNextPrefix => 'Tiếp · ';

  @override
  String get authContinueGoogle => 'Tiếp tục với Google';

  @override
  String get authContinueApple => 'Tiếp tục với Apple';

  @override
  String get authTagline => 'Tạm dừng hỗn loạn.\nTiếp tục với sự rõ ràng.';

  @override
  String get authError => 'Đăng nhập thất bại. Vui lòng thử lại.';

  @override
  String get settingsSignInToSync => 'Đăng nhập để đồng bộ';

  @override
  String settingsSignedInAs(Object name) {
    return 'Đã đăng nhập: $name';
  }

  @override
  String get settingsSyncOn => 'Đồng bộ đang bật';

  @override
  String get settingsSyncOff => 'Đồng bộ đang tắt';

  @override
  String get settingsSignOut => 'Đăng xuất';

  @override
  String get reminderTitle => 'Vừa bị ngắt?';

  @override
  String get reminderBody =>
      'Snapshot lại context trước khi quên mạch làm việc.';

  @override
  String get settingsReminders => 'Nhắc nhở';

  @override
  String get settingsRemindersSubtitle =>
      'Nhắc tôi snapshot sau khi bị gián đoạn.';

  @override
  String get settingsRemindersBlocked =>
      'Thông báo đang bị tắt trong cài đặt hệ thống.';

  @override
  String get statsPeriodToday => 'Hôm nay';

  @override
  String get statsPeriodWeek => 'Tuần';

  @override
  String get statsPeriodAll => 'Tất cả';

  @override
  String get statsFocusTime => 'Thời gian tập trung';

  @override
  String get statsInterrupts => 'Gián đoạn';

  @override
  String get statsAvgInterrupt => 'TB gián đoạn';

  @override
  String get statsByTag => 'Theo tag';

  @override
  String get statsEmpty => 'Chưa có snapshot nào trong khoảng này.';

  @override
  String get createLinks => 'Liên kết';

  @override
  String get createAddLink => 'Thêm liên kết';

  @override
  String get linkLabelHint => 'Nhãn (tùy chọn)';

  @override
  String get linkUrlHint => 'URL';

  @override
  String get detailLinks => 'Liên kết';

  @override
  String get linkOpenError => 'Không mở được liên kết này.';

  @override
  String get projectsTitle => 'Dự án';

  @override
  String get projectsManage => 'Quản lý dự án';

  @override
  String get projectsNew => 'Dự án mới';

  @override
  String get projectName => 'Tên dự án';

  @override
  String get projectDelete => 'Xoá';

  @override
  String get projectDeleteConfirm =>
      'Xoá dự án này? Các snapshot vẫn giữ lại, không thuộc dự án nào.';

  @override
  String get projectNone => 'Không có dự án';

  @override
  String get snapshotProject => 'Dự án';

  @override
  String get filterByProject => 'Lọc theo dự án';

  @override
  String get onbSlide1Title => 'Tạm dừng sự hỗn loạn.';

  @override
  String get onbSlide1Body =>
      'Mỗi lần bị ngắt quãng tốn khoảng 23 phút để lấy lại tập trung. Pauz giữ lại mạch làm việc cho bạn.';

  @override
  String get onbSlide2Title => 'Lưu lại trong 30 giây.';

  @override
  String get onbSlide2Body =>
      'Ba trường nhanh gọn — đang làm gì, đến đâu, bước tiếp theo. Đó là snapshot của bạn.';

  @override
  String get onbSlide3Title => 'Quay lại rõ ràng.';

  @override
  String get onbSlide3Body =>
      'Chạm widget trên màn hình khoá và trở lại mạch làm việc trong chưa đầy năm giây.';

  @override
  String get onbPermTitle => 'Giữ đúng nhịp';

  @override
  String get onbPermBody =>
      'Một lời nhắc nhẹ nhàng sau khi bị gián đoạn giúp bạn quay lại. Tối đa hai lần mỗi ngày — không làm phiền.';

  @override
  String get onbEnableReminders => 'Bật nhắc nhở';

  @override
  String get onbMaybeLater => 'Để sau';

  @override
  String get onbNext => 'Tiếp tục';

  @override
  String get onbGetStarted => 'Bắt đầu';

  @override
  String get onbSkip => 'Bỏ qua';

  @override
  String get settingsLanguage => 'Ngôn ngữ';

  @override
  String get languageTitle => 'Ngôn ngữ';

  @override
  String get settingsTheme => 'Giao diện';

  @override
  String get themeTitle => 'Giao diện';

  @override
  String get themeSystem => 'Theo hệ thống';

  @override
  String get themeLight => 'Sáng';

  @override
  String get themeDark => 'Tối';

  @override
  String get statsAiSummaryTitle => 'Tóm tắt hôm nay';

  @override
  String get onbConsentTitle => 'Giúp cải thiện Pauz';

  @override
  String get onbConsentBody =>
      'Chia sẻ số liệu sử dụng ẩn danh để chúng tôi cải thiện Pauz. Chúng tôi không bao giờ thu thập nội dung snapshot của bạn. Bạn có thể đổi lựa chọn này bất cứ lúc nào trong Cài đặt.';

  @override
  String get onbConsentAllow => 'Cho phép phân tích';

  @override
  String get onbConsentDecline => 'Không, cảm ơn';

  @override
  String get settingsAnalytics => 'Chia sẻ dữ liệu sử dụng';

  @override
  String get settingsAnalyticsSubtitle =>
      'Chỉ sự kiện ẩn danh — không bao giờ là nội dung snapshot.';

  @override
  String get settingsSectionPreferences => 'Tuỳ chọn';

  @override
  String get settingsSectionData => 'Dữ liệu';

  @override
  String get settingsSectionAccount => 'Tài khoản';

  @override
  String get settingsExportData => 'Xuất dữ liệu của tôi';

  @override
  String get exportError => 'Không thể xuất dữ liệu. Vui lòng thử lại.';

  @override
  String get settingsDeleteAccount => 'Xoá tài khoản';

  @override
  String get deleteTitle => 'Xoá tài khoản';

  @override
  String get deleteWarning =>
      'Thao tác này xoá vĩnh viễn tài khoản cùng toàn bộ snapshot và project của bạn. Không thể hoàn tác.';

  @override
  String get deleteConfirmWord => 'DELETE';

  @override
  String get deleteConfirmHint => 'Nhập DELETE để xác nhận';

  @override
  String get deleteButton => 'Xoá tài khoản của tôi';

  @override
  String get deleteError => 'Không thể xoá tài khoản. Vui lòng thử lại.';

  @override
  String get searchHint => 'Tìm snapshot';

  @override
  String get createSaveEdit => 'Lưu thay đổi';

  @override
  String get editTitle => 'Sửa snapshot';

  @override
  String get detailEdit => 'Sửa';

  @override
  String get reminderResume => 'Tiếp tục';

  @override
  String get reminderCapture => 'Ghi lại';
}
