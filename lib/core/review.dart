import 'package:in_app_review/in_app_review.dart';

import 'profile.dart';

/// App Store policy-compliant rating helper using Apple's native
/// SKStoreReviewController via `in_app_review`.
class AppReview {
  AppReview._();

  static const String appStoreId = '6837854604';
  static final InAppReview _review = InAppReview.instance;

  /// Requests the native system review dialog after positive engagement
  /// (e.g., completing a Solo run at wave 2+), strictly capped once.
  static Future<void> maybePrompt(Profile profile, {required int wave}) async {
    if (profile.reviewRequested || wave < 2) return;
    try {
      if (await _review.isAvailable()) {
        profile.markReviewRequested();
        await _review.requestReview();
      }
    } catch (_) {
      // Never block gameplay if StoreKit review API is unavailable.
    }
  }

  /// Opens the App Store listing directly when the user taps "Rate App"
  /// in Settings.
  static Future<void> openStoreListing() async {
    try {
      await _review.openStoreListing(appStoreId: appStoreId);
    } catch (_) {}
  }
}
