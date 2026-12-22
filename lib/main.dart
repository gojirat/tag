import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/profile.dart';
import 'core/sfx.dart';
import 'ui/splash_screen.dart';
import 'ui/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: LLColors.bg,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final profile = Profile();
  await profile.load();
  Sfx.instance.enabled = profile.soundOn;
  profile.addListener(() {
    Sfx.instance.enabled = profile.soundOn;
  });

  runApp(LaserloftApp(profile: profile));
}

class LaserloftApp extends StatelessWidget {
  const LaserloftApp({super.key, required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Arena AR Laser Tag',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: LLColors.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: LLColors.cyan,
          brightness: Brightness.dark,
          primary: LLColors.cyan,
          secondary: LLColors.pink,
          surface: LLColors.surface,
        ),
        useMaterial3: true,
      ),
      home: SplashScreen(profile: profile),
    );
  }
}
