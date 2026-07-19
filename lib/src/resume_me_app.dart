import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'screens/home_page.dart';

class CvHereApp extends StatelessWidget {
  const CvHereApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CVHere — Your CV lives here',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const HomePage(),
    );
  }
}
