import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'app/bootstrap.dart';
import 'app/theme.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await Bootstrap.init();
  runApp(const OddballApp());
}

class OddballApp extends StatelessWidget {
  const OddballApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Oddball',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.current,
      defaultTransition: Transition.cupertino,
      transitionDuration: const Duration(milliseconds: 280),
      home: const HomeScreen(),
    );
  }
}
