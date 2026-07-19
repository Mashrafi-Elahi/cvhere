import 'package:flutter/material.dart';

import 'app_router.dart';
import 'app_theme.dart';
import 'config/app_config.dart';
import 'hosting/cvhere_controller.dart';
import 'widgets/cvhere_scope.dart';

class CvHereApp extends StatelessWidget {
  const CvHereApp({
    required this.config,
    required this.controller,
    super.key,
  });

  final AppConfig config;
  final CvHereController controller;

  @override
  Widget build(BuildContext context) {
    return CvHereScope(
      config: config,
      controller: controller,
      child: MaterialApp.router(
        title: 'CVHere — Your CV lives here',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        routerConfig: createCvHereRouter(),
      ),
    );
  }
}
