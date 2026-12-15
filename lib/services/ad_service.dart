import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Policy-compliant AdMob + UMP (GDPR/EEA) consent manager.
///
/// - Uses Google's official test ad unit IDs automatically in debug/profile
///   builds and production IDs only in release builds.
/// - Requests UMP consent before initializing MobileAds.
/// - Exposes [isPrivacyOptionsRequired] and [showPrivacyOptionsForm] for the
///   in-app Settings screen (required in EEA/UK).
/// - Enforces an interstitial cooldown so ads never spam or block navigation.
class AdService extends ChangeNotifier {
  static const String _androidInterstitialProdId =
      'ca-app-pub-2020423994553520/8221426712';
  static const String _androidRewardedProdId =
      'ca-app-pub-2020423994553520/6916369315';

  // Official Google AdMob test unit IDs (used automatically in non-release builds)
  static const String _androidInterstitialTestId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _androidRewardedTestId =
      'ca-app-pub-3940256099942544/5224354917';

  static String? get interstitialAdUnitId {
    if (kIsWeb) return null;
    if (Platform.isAndroid) {
      return kReleaseMode
          ? _androidInterstitialProdId
          : _androidInterstitialTestId;
    }
    return null;
  }

  static String? get rewardedAdUnitId {
    if (kIsWeb) return null;
    if (Platform.isAndroid) {
      return kReleaseMode ? _androidRewardedProdId : _androidRewardedTestId;
    }
    return null;
  }

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  bool _isInitialized = false;
  bool _isPrivacyOptionsRequired = false;
  bool _isLoadingInterstitial = false;
  bool _isLoadingRewarded = false;
  int _gameOverCounter = 0;
  DateTime? _lastInterstitialShownAt;

  static const Duration _interstitialCooldown = Duration(seconds: 90);

  bool get isRewardedAdReady => _rewardedAd != null;
  bool get isInterstitialAdReady => _interstitialAd != null;
  bool get isPrivacyOptionsRequired => _isPrivacyOptionsRequired;

  /// Runs UMP consent flow and initializes MobileAds safely.
  /// Never throws or blocks app startup if offline or unsupported.
  Future<void> initialize() async {
    if (_isInitialized || kIsWeb || !Platform.isAndroid) return;

    try {
      final completer = Completer<void>();
      final params = ConsentRequestParameters();

      ConsentInformation.instance.requestConsentInfoUpdate(
        params,
        () async {
          try {
            await ConsentForm.loadAndShowConsentFormIfRequired((formError) {
              if (formError != null && kDebugMode) {
                debugPrint('UMP form error: ${formError.message}');
              }
            });
            await _refreshPrivacyOptionsRequirement();
          } finally {
            if (!completer.isCompleted) completer.complete();
          }
        },
        (FormError error) {
          if (kDebugMode) {
            debugPrint('UMP consent info update failed: ${error.message}');
          }
          if (!completer.isCompleted) completer.complete();
        },
      );

      // Avoid hanging startup if network is slow/offline.
      await completer.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );

      final canRequestAds = await ConsentInformation.instance.canRequestAds();
      if (canRequestAds) {
        await _initializeMobileAds();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('AdService initialize error: $e');
      }
    }
  }

  Future<void> _initializeMobileAds() async {
    if (_isInitialized) return;
    _isInitialized = true;
    await MobileAds.instance.initialize();
    loadInterstitialAd();
    loadRewardedAd();
  }

  Future<void> _refreshPrivacyOptionsRequirement() async {
    try {
      final status =
          await ConsentInformation.instance.getPrivacyOptionsRequirementStatus();
      _isPrivacyOptionsRequired =
          status == PrivacyOptionsRequirementStatus.required;
      notifyListeners();
    } catch (_) {
      _isPrivacyOptionsRequired = false;
    }
  }

  /// Opens the Google UMP privacy options form from Settings.
  Future<void> showPrivacyOptionsForm() async {
    if (kIsWeb || !Platform.isAndroid) return;
    final completer = Completer<void>();
    ConsentForm.showPrivacyOptionsForm((FormError? formError) async {
      if (formError != null && kDebugMode) {
        debugPrint('Privacy options form error: ${formError.message}');
      }
      await _refreshPrivacyOptionsRequirement();
      if (!completer.isCompleted) completer.complete();
    });
    await completer.future;
  }

  void loadInterstitialAd() {
    final unitId = interstitialAdUnitId;
    if (!_isInitialized ||
        unitId == null ||
        _interstitialAd != null ||
        _isLoadingInterstitial) {
      return;
    }
    _isLoadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: unitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          _isLoadingInterstitial = false;
          _interstitialAd = ad;
          ad.setImmersiveMode(true);
          notifyListeners();
        },
        onAdFailedToLoad: (LoadAdError error) {
          _isLoadingInterstitial = false;
          _interstitialAd = null;
          if (kDebugMode) {
            debugPrint('InterstitialAd failed to load: $error');
          }
        },
      ),
    );
  }

  void loadRewardedAd() {
    final unitId = rewardedAdUnitId;
    if (!_isInitialized ||
        unitId == null ||
        _rewardedAd != null ||
        _isLoadingRewarded) {
      return;
    }
    _isLoadingRewarded = true;
    RewardedAd.load(
      adUnitId: unitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (RewardedAd ad) {
          _isLoadingRewarded = false;
          _rewardedAd = ad;
          ad.setImmersiveMode(true);
          notifyListeners();
        },
        onAdFailedToLoad: (LoadAdError error) {
          _isLoadingRewarded = false;
          _rewardedAd = null;
          if (kDebugMode) {
            debugPrint('RewardedAd failed to load: $error');
          }
          notifyListeners();
        },
      ),
    );
  }

  /// Shows an interstitial ad at most every 2 game overs and respecting cooldown.
  /// Always invokes [onComplete] so UI is never blocked.
  void maybeShowInterstitialOnGameOver({required VoidCallback onComplete}) {
    _gameOverCounter++;
    final now = DateTime.now();
    final cooldownPassed = _lastInterstitialShownAt == null ||
        now.difference(_lastInterstitialShownAt!) >= _interstitialCooldown;

    if (_gameOverCounter % 2 != 0 || !cooldownPassed || _interstitialAd == null) {
      loadInterstitialAd();
      onComplete();
      return;
    }

    final ad = _interstitialAd!;
    _interstitialAd = null;
    notifyListeners();

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        _lastInterstitialShownAt = DateTime.now();
      },
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadInterstitialAd();
        onComplete();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        loadInterstitialAd();
        onComplete();
      },
    );

    ad.show();
  }

  /// Shows a voluntary rewarded ad. Calls [onRewardEarned] only when the user
  /// completes watching the ad, and [onUnavailable] if no ad is ready.
  void showRewardedAd({
    required VoidCallback onRewardEarned,
    VoidCallback? onClosed,
    VoidCallback? onUnavailable,
  }) {
    final ad = _rewardedAd;
    if (ad == null) {
      loadRewardedAd();
      onUnavailable?.call();
      return;
    }

    _rewardedAd = null;
    notifyListeners();

    bool rewarded = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadRewardedAd();
        if (rewarded) {
          onRewardEarned();
        }
        onClosed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        loadRewardedAd();
        onUnavailable?.call();
      },
    );

    ad.show(
      onUserEarnedReward: (ad, reward) {
        rewarded = true;
      },
    );
  }

  @override
  void dispose() {
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    super.dispose();
  }
}
