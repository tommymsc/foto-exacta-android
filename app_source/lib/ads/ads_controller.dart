import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Se habilita exclusivamente por una elección explícita de compilación.
/// Nunca mostrar anuncios de prueba en una AAB enviada a Play.
const String adMode = String.fromEnvironment('FE_ADS_MODE', defaultValue: 'off');
const String liveBannerId = String.fromEnvironment('FE_BANNER_ID', defaultValue: '');
const String liveInterstitialId = String.fromEnvironment('FE_INTERSTITIAL_ID', defaultValue: '');
const String liveAppOpenId = String.fromEnvironment('FE_APP_OPEN_ID', defaultValue: '');
const String publicPrivacyUrl = String.fromEnvironment('FE_PRIVACY_URL', defaultValue: '');

const String androidTestBannerId = 'ca-app-pub-3940256099942544/9214589741';
const String androidTestInterstitialId = 'ca-app-pub-3940256099942544/1033173712';
const String androidTestAppOpenId = 'ca-app-pub-3940256099942544/3419835294';

class AdsController extends ChangeNotifier {
  bool _disposed = false;
  bool _started = false;
  Future<void>? _mobileAdsInitialization;
  int _consentGeneration = 0;
  bool _ready = false;
  bool _privacyOptions = false;
  InterstitialAd? _interstitial;
  AppOpenAd? _appOpen;
  bool _appOpenLoading = false;
  bool _fullscreenActive = false;
  DateTime? _appOpenLoadedAt;
  DateTime? _lastFullscreenShown;
  static const Duration _appOpenExpiry = Duration(hours: 4);
  static const Duration _fullscreenCooldown = Duration(seconds: 60);
  bool _interstitialLoading = false;
  DateTime? _lastInterstitialShown;
  DateTime? _interstitialLoadedAt;
  static const Duration _interstitialExpiry = Duration(hours: 1);
  static const Duration _interstitialCooldown = Duration(seconds: 60);
  bool get adsReady => _ready;
  bool get showPrivacyOptions => _privacyOptions;
  bool get enabled => adMode == 'test' || adMode == 'live';
  String get unitId => adMode == 'test' ? androidTestBannerId : liveBannerId;
  String get interstitialUnitId => adMode == 'test' ? androidTestInterstitialId : liveInterstitialId;
  String get appOpenUnitId => adMode == 'test' ? androidTestAppOpenId : liveAppOpenId;
  bool get hasReadyAppOpen => _ready && !_disposed && !_fullscreenActive
      && _appOpen != null && _appOpenLoadedAt != null
      && DateTime.now().difference(_appOpenLoadedAt!) < _appOpenExpiry;

  void _loadAppOpen() {
    if (_disposed || !_ready || _appOpenLoading || _appOpen != null || appOpenUnitId.isEmpty) {
      return;
    }
    _appOpenLoading = true;
    debugPrint('FotoExactaAds: app open request');
    final generation = _consentGeneration;
    AppOpenAd.load(
      adUnitId: appOpenUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpenLoading = false;
          if (_disposed || !_ready || generation != _consentGeneration) {
            ad.dispose();
            return;
          }
          debugPrint('FotoExactaAds: app open loaded');
          _appOpen = ad;
          _appOpenLoadedAt = DateTime.now();
          notifyListeners();
        },
        onAdFailedToLoad: (error) {
          _appOpenLoading = false;
          debugPrint('FotoExactaAds: App Open load failed: ${error.code}');
          Future<void>.delayed(const Duration(seconds: 60), () {
            if (!_disposed && _ready) {
              _loadAppOpen();
            }
          });
        },
      ),
    );
  }

  /// Use only on the initial launch cover, never after the home becomes interactive.
  /// Failed/no-fill advertising must never prevent a user from using the app.
  bool showAppOpenAtLaunch({required VoidCallback onFinished}) {
    if (!hasReadyAppOpen ||
        (_lastFullscreenShown != null &&
         DateTime.now().difference(_lastFullscreenShown!) < _fullscreenCooldown)) {
      return false;
    }
    final ad = _appOpen!;
    _appOpen = null;
    _appOpenLoadedAt = null;
    _fullscreenActive = true;
    bool finished = false;
    void finish() {
      if (finished) {
        return;
      }
      finished = true;
      _fullscreenActive = false;
      ad.dispose();
      onFinished();
      _loadAppOpen();
    }
    ad.fullScreenContentCallback = FullScreenContentCallback<AppOpenAd>(
      onAdShowedFullScreenContent: (_) {
        _lastFullscreenShown = DateTime.now();
        debugPrint('FotoExactaAds: app open shown');
      },
      onAdImpression: (_) => debugPrint('FotoExactaAds: app open impression'),
      onAdDismissedFullScreenContent: (_) => finish(),
      onAdFailedToShowFullScreenContent: (_, error) {
        debugPrint('FotoExactaAds: App Open show failed: ${error.code}');
        finish();
      },
    );
    try {
      ad.show();
    } catch (e) {
      debugPrint('FotoExactaAds: App Open skipped: $e');
      finish();
    }
    return true;
  }


  void _loadInterstitial() {
    if (_disposed || !_ready || _interstitialLoading || _interstitial != null ||
        interstitialUnitId.isEmpty) {
      return;
    }
    _interstitialLoading = true;
    debugPrint('FotoExactaAds: interstitial request');
    final generation = _consentGeneration;
    InterstitialAd.load(
      adUnitId: interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialLoading = false;
          if (_disposed || !_ready || generation != _consentGeneration) {
            ad.dispose();
            return;
          }
          _interstitial = ad;
          _interstitialLoadedAt = DateTime.now();
          debugPrint('FotoExactaAds: interstitial loaded');
        },
        onAdFailedToLoad: (error) {
          _interstitialLoading = false;
          debugPrint('FotoExactaAds: interstitial load failed: ${error.code}');
          // Reintento diferido en caso de falta de inventario o error temporal.
          Future<void>.delayed(const Duration(seconds: 30), () {
            if (!_disposed && _ready) {
              _loadInterstitial();
            }
          });
        },
      ),
    );
  }

  /// Show only when the successful-save confirmation has been acknowledged.
  /// Never show at app start, on photo selection, while compressing or on errors.
  Future<void> showAtCompletedSaveBreak() async {
    if (_disposed || !_ready || _fullscreenActive) {
      return;
    }
    if (!await ConsentInformation.instance.canRequestAds() || _disposed ||
        !_ready || _fullscreenActive) {
      return;
    }
    final now = DateTime.now();
    if ((_lastInterstitialShown != null &&
         now.difference(_lastInterstitialShown!) < _interstitialCooldown) ||
        (_lastFullscreenShown != null &&
         now.difference(_lastFullscreenShown!) < _fullscreenCooldown)) {
      return;
    }
    if (_interstitialLoadedAt != null &&
        now.difference(_interstitialLoadedAt!) >= _interstitialExpiry) {
      _interstitial?.dispose();
      _interstitial = null;
      _interstitialLoadedAt = null;
    }
    if (_interstitial == null) {
      _loadInterstitial();
      return;
    }
    final ad = _interstitial!;
    _interstitial = null;
    _interstitialLoadedAt = null;
    _fullscreenActive = true;
    ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
      onAdShowedFullScreenContent: (_) {
        _lastInterstitialShown = DateTime.now();
        _lastFullscreenShown = DateTime.now();
        debugPrint('FotoExactaAds: interstitial shown');
      },
      onAdImpression: (_) => debugPrint('FotoExactaAds: interstitial impression'),
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _fullscreenActive = false;
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('FotoExactaAds: interstitial show failed: ${error.code}');
        ad.dispose();
        _fullscreenActive = false;
        _loadInterstitial();
      },
    );
    try { await ad.show(); } catch (e) {
      debugPrint('FotoExactaAds: cannot show interstitial: $e');
      ad.dispose();
      _fullscreenActive = false;
      _loadInterstitial();
    }
  }

  bool _refreshing = false;
  bool _retryPending = false;
  bool _refreshAgain = false;

  void _scheduleConsentRetry() {
    if (_disposed || _retryPending) return;
    _retryPending = true;
    Future<void>.delayed(const Duration(seconds: 60), () {
      _retryPending = false;
      if (!_disposed && !_ready) {
        _started = false;
        start();
      }
    });
  }

  Future<void> start() async {
    if (!enabled || _started || _disposed) return;
    _started = true;
    debugPrint('FotoExactaAds: start mode=$adMode');
    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          if (_disposed) return;
          // A valid stored consent can allow ads without waiting for the form.
          await _refreshState();
          if (_disposed) return;
          ConsentForm.loadAndShowConsentFormIfRequired((error) async {
            if (error != null) {
              debugPrint('FotoExactaAds: UMP form error ${error.message}');
            }
            await _refreshState();
            if (!_ready) _scheduleConsentRetry();
          });
        },
        (error) async {
          debugPrint('FotoExactaAds: UMP update error ${error.message}');
          await _refreshState();
          if (!_ready) _scheduleConsentRetry();
        },
      );
      // UMP permits checking an existing consent immediately after requesting
      // the update, without bypassing canRequestAds.
      await _refreshState();
    } catch (e) {
      debugPrint('FotoExactaAds: consent start error $e');
      _scheduleConsentRetry();
    }
  }

  Future<void> _refreshState() async {
    if (_disposed) return;
    if (_refreshing) {
      _refreshAgain = true;
      return;
    }
    _refreshing = true;
    try {
      // Privacy-options lookup must not prevent ad initialization if it fails.
      try {
        _privacyOptions = await ConsentInformation.instance
            .getPrivacyOptionsRequirementStatus() ==
            PrivacyOptionsRequirementStatus.required;
      } catch (e) {
        debugPrint('FotoExactaAds: privacy options error $e');
      }
      final canRequest = await ConsentInformation.instance.canRequestAds();
      debugPrint('FotoExactaAds: consent canRequestAds=$canRequest');
      if (_disposed) return;
      if (canRequest) {
        try {
          await (_mobileAdsInitialization ??= MobileAds.instance
              .initialize().then<void>((_) {}));
        } catch (e) {
          _mobileAdsInitialization = null;
          rethrow;
        }
        if (_disposed) return;
        if (await ConsentInformation.instance.canRequestAds() && !_disposed) {
          _ready = true;
          debugPrint('FotoExactaAds: SDK ready');
          _loadAppOpen();
          _loadInterstitial();
        } else {
          _clearConsentAds();
        }
      } else {
        _clearConsentAds();
      }
      if (!_disposed) notifyListeners();
    } catch (e) {
      debugPrint('FotoExactaAds: SDK/UMP error $e');
      _scheduleConsentRetry();
    } finally {
      _refreshing = false;
      if (_refreshAgain && !_disposed) {
        _refreshAgain = false;
        _refreshState();
      }
    }
  }

  void _clearConsentAds() {
    _consentGeneration++;
    _ready = false;
    _interstitial?.dispose();
    _interstitial = null;
    _interstitialLoadedAt = null;
    _appOpen?.dispose();
    _appOpen = null;
    _appOpenLoadedAt = null;
  }

  void showOptions() {
    if (!_privacyOptions) {
      return;
    }
    ConsentForm.showPrivacyOptionsForm((error) async {
      if (error != null) {
        debugPrint('UMP opciones: ${error.message}');
      }
      await _refreshState();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _interstitial?.dispose();
    _interstitial = null;
    _appOpen?.dispose();
    _appOpen = null;
    super.dispose();
  }
}
