import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Centralized Google AdMob service for Arena AR Laser Tag.
///
/// Configured with production iOS AdMob IDs and Google official test IDs
/// on Android until Android IDs are provided.
class Ads {
  Ads._();

  static final Ads instance = Ads._();

  static bool get _supported =>
      !kIsWeb && (Platform.isIOS || Platform.isAndroid);

  // Production iOS AdMob ad unit IDs (Arena AR Laser Tag).
  static String get appOpenUnitId => Platform.isIOS
      ? 'ca-app-pub-6687779687898901/3581264035'
      : 'ca-app-pub-3940256099942544/9257395921';

  static String get interstitialUnitId => Platform.isIOS
      ? 'ca-app-pub-6687779687898901/1976024975'
      : 'ca-app-pub-3940256099942544/1033173712';

  static String get rewardedUnitId => Platform.isIOS
      ? 'ca-app-pub-6687779687898901/6263267693'
      : 'ca-app-pub-3940256099942544/5224354917';

  static String get rewardedInterstitialUnitId => Platform.isIOS
      ? 'ca-app-pub-6687779687898901/7576349364'
      : 'ca-app-pub-3940256099942544/5354046379';

  bool _initialized = false;
  bool _showingFullScreen = false;
  DateTime? _lastAppOpenShown;

  AppOpenAd? _appOpenAd;
  InterstitialAd? _interstitialAd;
  RewardedInterstitialAd? _rewardedInterstitialAd;
  RewardedAd? _rewardedAd;

  bool get isRewardedReady => _rewardedAd != null;
  bool get isRewardedInterstitialReady => _rewardedInterstitialAd != null;
  bool get isInterstitialReady => _interstitialAd != null;
  bool get isSupportedPlatform => _supported;

  Future<void> init() async {
    if (_initialized || !_supported) return;
    _initialized = true;
    try {
      await MobileAds.instance.initialize();
      loadAppOpen();
      loadInterstitial();
      loadRewardedInterstitial();
      loadRewarded();
    } catch (_) {
      // Keep app responsive if SDK initialization fails.
    }
  }

  void loadAppOpen() {
    if (!_supported || _appOpenAd != null) return;
    AppOpenAd.load(
      adUnitId: appOpenUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) => _appOpenAd = ad,
        onAdFailedToLoad: (_) => _appOpenAd = null,
      ),
    );
  }

  /// Shows an App Open ad when available and outside the cooldown window.
  void showAppOpenIfReady() {
    if (!_supported || _showingFullScreen) return;
    final now = DateTime.now();
    if (_lastAppOpenShown != null &&
        now.difference(_lastAppOpenShown!) < const Duration(minutes: 2)) {
      return;
    }
    final ad = _appOpenAd;
    if (ad == null) {
      loadAppOpen();
      return;
    }
    _appOpenAd = null;
    _showingFullScreen = true;
    _lastAppOpenShown = now;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        _showingFullScreen = false;
        a.dispose();
        loadAppOpen();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        _showingFullScreen = false;
        a.dispose();
        loadAppOpen();
      },
    );
    ad.show();
  }

  void loadInterstitial() {
    if (!_supported || _interstitialAd != null) return;
    InterstitialAd.load(
      adUnitId: interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (_) => _interstitialAd = null,
      ),
    );
  }

  /// Shows a standard Interstitial ad when available. Always calls [onComplete].
  void showInterstitial({required VoidCallback onComplete}) {
    if (!_supported || _showingFullScreen) {
      onComplete();
      return;
    }
    final ad = _interstitialAd;
    if (ad == null) {
      loadInterstitial();
      onComplete();
      return;
    }
    _interstitialAd = null;
    _showingFullScreen = true;
    var finished = false;
    void done() {
      if (finished) return;
      finished = true;
      _showingFullScreen = false;
      loadInterstitial();
      onComplete();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        done();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        done();
      },
    );
    ad.show();
  }

  void loadRewardedInterstitial() {
    if (!_supported || _rewardedInterstitialAd != null) return;
    RewardedInterstitialAd.load(
      adUnitId: rewardedInterstitialUnitId,
      request: const AdRequest(),
      rewardedInterstitialAdLoadCallback: RewardedInterstitialAdLoadCallback(
        onAdLoaded: (ad) => _rewardedInterstitialAd = ad,
        onAdFailedToLoad: (_) => _rewardedInterstitialAd = null,
      ),
    );
  }

  /// Shows a Rewarded Interstitial before Play Solo. Always calls [onComplete]
  /// even if no ad is loaded so App Review and offline users are never blocked.
  Future<void> showBeforeSolo({
    required VoidCallback onComplete,
    VoidCallback? onReward,
  }) async {
    if (!_supported || _showingFullScreen) {
      onComplete();
      return;
    }
    final ad = _rewardedInterstitialAd;
    if (ad == null) {
      loadRewardedInterstitial();
      onComplete();
      return;
    }
    _rewardedInterstitialAd = null;
    _showingFullScreen = true;
    var finished = false;
    void done() {
      if (finished) return;
      finished = true;
      _showingFullScreen = false;
      loadRewardedInterstitial();
      onComplete();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        done();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        done();
      },
    );
    await ad.show(
      onUserEarnedReward: (_, _) => onReward?.call(),
    );
  }

  void loadRewarded() {
    if (!_supported || _rewardedAd != null) return;
    RewardedAd.load(
      adUnitId: rewardedUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewardedAd = ad,
        onAdFailedToLoad: (_) => _rewardedAd = null,
      ),
    );
  }

  /// Shows a Rewarded Video ad. Calls [onEarned] only when the user completes
  /// watching the ad (or returns false when no ad is currently available).
  Future<bool> showRewarded({required VoidCallback onEarned}) async {
    if (!_supported || _showingFullScreen) return false;
    final ad = _rewardedAd;
    if (ad == null) {
      loadRewarded();
      return false;
    }
    _rewardedAd = null;
    _showingFullScreen = true;
    final done = Completer<bool>();
    var earned = false;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        _showingFullScreen = false;
        a.dispose();
        loadRewarded();
        if (!done.isCompleted) done.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        _showingFullScreen = false;
        a.dispose();
        loadRewarded();
        if (!done.isCompleted) done.complete(false);
      },
    );

    await ad.show(
      onUserEarnedReward: (_, _) {
        earned = true;
        onEarned();
      },
    );
    return done.future;
  }
}
