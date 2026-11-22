import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Se habilita exclusivamente por una elección explícita de compilación.
/// Nunca mostrar anuncios de prueba en una AAB enviada a Play.
const String adMode = String.fromEnvironment('FE_ADS_MODE', defaultValue: 'off');
const String liveBannerId = String.fromEnvironment('FE_BANNER_ID', defaultValue: '');
const String liveInterstitialId = String.fromEnvironment('FE_INTERSTITIAL_ID', defaultValue: '');
const String publicPrivacyUrl = String.fromEnvironment('FE_PRIVACY_URL', defaultValue: '');

const String androidTestBannerId = 'ca-app-pub-3940256099942544/9214589741';
const String androidTestInterstitialId = 'ca-app-pub-3940256099942544/1033173712';

class AdsController extends ChangeNotifier {
  bool _disposed = false;
  bool _started = false;
  bool _mobileAdsStarted = false;
  bool _ready = false;
  bool _privacyOptions = false;
  InterstitialAd? _interstitial;
  bool _interstitialLoading = false;
  DateTime? _lastInterstitialShown;
  final DateTime _sessionStarted = DateTime.now();
  static const Duration _firstAdGrace = Duration(seconds: 40);
  static const Duration _interstitialCooldown = Duration(minutes: 2);
  bool get adsReady => _ready;
  bool get showPrivacyOptions => _privacyOptions;
  bool get enabled => adMode == 'test' || adMode == 'live';
  String get unitId => adMode == 'test' ? androidTestBannerId : liveBannerId;
  String get interstitialUnitId => adMode == 'test' ? androidTestInterstitialId : liveInterstitialId;

  void _loadInterstitial() {
    if (_disposed || !_ready || _interstitialLoading || _interstitial != null ||
        interstitialUnitId.isEmpty) {
      return;
    }
    _interstitialLoading = true;
    InterstitialAd.load(
      adUnitId: interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialLoading = false;
          if (_disposed || !_ready) {
            ad.dispose();
            return;
          }
          _interstitial = ad;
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
    if (_disposed || !_ready || _interstitial == null) {
      return;
    }
    if (!await ConsentInformation.instance.canRequestAds() || _disposed) {
      return;
    }
    final now = DateTime.now();
    if (now.difference(_sessionStarted) < _firstAdGrace ||
        (_lastInterstitialShown != null &&
         now.difference(_lastInterstitialShown!) < _interstitialCooldown)) {
      return;
    }
    final ad = _interstitial!;
    _interstitial = null;
    ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
      onAdShowedFullScreenContent: (_) {
        _lastInterstitialShown = DateTime.now();
        debugPrint('FotoExactaAds: interstitial shown');
      },
      onAdImpression: (_) => debugPrint('FotoExactaAds: interstitial impression'),
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('FotoExactaAds: interstitial show failed: ${error.code}');
        ad.dispose();
        _loadInterstitial();
      },
    );
    try { await ad.show(); } catch (e) {
      debugPrint('FotoExactaAds: cannot show interstitial: $e');
      ad.dispose();
      _loadInterstitial();
    }
  }

  Future<void> start() async {
    if (!enabled || _started) {
      return;
    }
    _started = true;
    final parameters = ConsentRequestParameters();
    ConsentInformation.instance.requestConsentInfoUpdate(parameters, () async {
      await _refreshState();
      ConsentForm.loadAndShowConsentFormIfRequired((error) async {
        if (error != null) {
          debugPrint('UMP: no se pudo completar el formulario: ${error.message}');
        }
        await _refreshState();
      });
    }, (error) async {
      debugPrint('UMP: error de actualización: ${error.message}');
      // Una decisión de sesión anterior puede seguir siendo válida.
      await _refreshState();
    });
  }

  Future<void> _refreshState() async {
    if (_disposed) {
      return;
    }
    try {
      _privacyOptions = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
      // Siempre comprobar canRequestAds antes de inicializar y pedir anuncios.
      final canRequest = await ConsentInformation.instance.canRequestAds();
      if (canRequest) {
        if (!_mobileAdsStarted) {
          await MobileAds.instance.initialize();
          _mobileAdsStarted = true;
        }
        if (_disposed) {
          return;
        }
        _ready = true;
        _loadInterstitial();
      } else {
        _ready = false;
        _interstitial?.dispose();
        _interstitial = null;
      }
      if (!_disposed) {
        notifyListeners();
      }
    } catch (e) {
      debugPrint('AdMob/UMP: $e');
    }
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
    super.dispose();
  }
}
