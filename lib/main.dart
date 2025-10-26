import 'package:flutter/material.dart';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:prosto_pos/screens/main_navigation_screen.dart';

// للـ RTL ودعم العربي
void main() {
  runApp(const ProstoApp());
}

class ProstoApp extends StatelessWidget {
  const ProstoApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
  title: 'Prosto Clone',
  theme: ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.green[700]!,
      primary: Colors.green[700],
      secondary: Colors.green[200],
      background: Colors.white,
    ),
    useMaterial3: true,
    fontFamily: 'Cairo', // هنضيف الخط العربي لاحقاً
  ),
  debugShowCheckedModeBanner: false,
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: const MainNavigationScreen(),
);

  }
}

// هنعمل شاشة التنقل الرئيسية في الخطوة الجاية

