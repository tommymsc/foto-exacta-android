import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Se habilita exclusivamente por una elección explícita de compilación.
/// Nunca mostrar anuncios de prueba en una AAB enviada a Play.
const String adMode = String.fromEnvironment('FE_ADS_MODE', defaultValue: 'off');
const String liveBannerId = String.fromEnvironment('FE_BANNER_ID', defaultValue: '');
const String publicPrivacyUrl = String.fromEnvironment('FE_PRIVACY_URL', defaultValue: '');

const String androidTestBannerId = 'ca-app-pub-3940256099942544/9214589741';

class AdsController extends ChangeNotifier {
  bool _disposed = false;
  bool _started = false;
  bool _mobileAdsStarted = false;
  bool _ready = false;
  bool _privacyOptions = false;
  bool get adsReady => _ready;
  bool get showPrivacyOptions => _privacyOptions;
  bool get enabled => adMode == 'test' || adMode == 'live';
  String get unitId => adMode == 'test' ? androidTestBannerId : liveBannerId;

  Future<void> start() async {
    if (!enabled || _started) return;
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
    if (_disposed) return;
    try {
      _privacyOptions = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
      // Siempre comprobar canRequestAds antes de inicializar y pedir anuncios.
      final canRequest = await ConsentInformation.instance.canRequestAds();
      if (canRequest && !_mobileAdsStarted) {
        _mobileAdsStarted = true;
        await MobileAds.instance.initialize();
        _ready = true;
      }
      if (!_disposed) notifyListeners();
    } catch (e) {
      debugPrint('AdMob/UMP: $e');
    }
  }

  void showOptions() {
    if (!_privacyOptions) return;
    ConsentForm.showPrivacyOptionsForm((error) async {
      if (error != null) debugPrint('UMP opciones: ${error.message}');
      await _refreshState();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
