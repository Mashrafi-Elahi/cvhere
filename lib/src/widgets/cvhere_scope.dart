import 'package:flutter/widgets.dart';

import '../config/app_config.dart';
import '../hosting/cvhere_controller.dart';

class CvHereScope extends InheritedNotifier<CvHereController> {
  const CvHereScope({
    required this.config,
    required CvHereController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  final AppConfig config;

  static CvHereController controllerOf(BuildContext context) {
    final CvHereScope? scope =
        context.dependOnInheritedWidgetOfExactType<CvHereScope>();
    assert(scope != null, 'CvHereScope is missing above this widget.');
    return scope!.notifier!;
  }

  static AppConfig configOf(BuildContext context) {
    final CvHereScope? scope =
        context.dependOnInheritedWidgetOfExactType<CvHereScope>();
    assert(scope != null, 'CvHereScope is missing above this widget.');
    return scope!.config;
  }
}
