import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/ads.dart';
import '../core/profile.dart';
import 'lobby_screen.dart';
import 'widgets.dart';

/// Branded splash screen for **Arena AR Laser Tag** that requests iOS
/// App Tracking Transparency (ATT) permission before initializing AdMob,
/// then navigates into the Lobby.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.profile});

  final Profile profile;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    // Allow first frame to render before presenting the iOS ATT prompt.
    await Future<void>.delayed(const Duration(milliseconds: 500));

    if (!kIsWeb && Platform.isIOS) {
      try {
        final status = await AppTrackingTransparency.trackingAuthorizationStatus;
        if (status == TrackingStatus.notDetermined) {
          await AppTrackingTransparency.requestTrackingAuthorization();
        }
      } catch (_) {
        // Continue cleanly if ATT is unavailable.
      }
    }

    // Initialize AdMob after ATT prompt resolves.
    await Ads.instance.init();
    await Future<void>.delayed(const Duration(milliseconds: 900));
    Ads.instance.showAppOpenIfReady();

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => LobbyScreen(profile: widget.profile),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LLColors.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/ui/key_wide.jpg', fit: BoxFit.cover),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  LLColors.bg.withValues(alpha: 0.85),
                  LLColors.bg.withValues(alpha: 0.72),
                  LLColors.bg.withValues(alpha: 0.96),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ArenaLogo(scale: 1.05),
                SizedBox(height: 28),
                SizedBox(
                  width: 34,
                  height: 34,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: LLColors.cyan,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
