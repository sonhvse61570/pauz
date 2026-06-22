import 'package:home_widget/home_widget.dart';

import '../data/local/database.dart';
import 'widget_gateway.dart';

/// `home_widget`-backed [WidgetGateway]. Writes `task` / `nextStep` /
/// `snapshotId` into the App Group `UserDefaults` the WidgetKit extension reads,
/// and surfaces widget taps through [onClick]. On Android it drives the Glance
/// widget via home_widget's SharedPreferences bridge, using
/// [qualifiedAndroidName] so the receiver class is resolved verbatim regardless
/// of flavor-suffixed applicationId.
class HomeWidgetGateway implements WidgetGateway {
  HomeWidgetGateway(this._appGroupId);

  final String _appGroupId;
  static const _iOSWidgetName = 'PauzWidget';
  static const _androidWidgetName =
      'com.sonhoang.pauz.glance.PauzWidgetReceiver';

  /// Called with the tap URI (e.g. `pauz://snapshot/{id}`) when the user taps
  /// the widget — both warm taps and cold-start launch.
  void Function(Uri uri)? onClick;

  @override
  Future<void> init() async {
    await HomeWidget.setAppGroupId(_appGroupId);
    HomeWidget.widgetClicked.listen((uri) {
      if (uri != null) onClick?.call(uri);
    });
    final launch = await HomeWidget.initiallyLaunchedFromHomeWidget();
    if (launch != null) onClick?.call(launch);
  }

  @override
  Future<void> setData(Snapshot? snapshot) async {
    await HomeWidget.saveWidgetData<String>('task', snapshot?.task ?? '');
    await HomeWidget.saveWidgetData<String>(
      'nextStep',
      snapshot?.nextStep ?? '',
    );
    await HomeWidget.saveWidgetData<String>('snapshotId', snapshot?.id ?? '');
    await HomeWidget.updateWidget(
      iOSName: _iOSWidgetName,
      qualifiedAndroidName: _androidWidgetName,
    );
  }
}
