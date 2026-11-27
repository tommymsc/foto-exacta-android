import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'ads_controller.dart';

/// Espacio propio; no superpone banners sobre controles de cámara/exportación.
class FotoExactaBanner extends StatefulWidget {
  const FotoExactaBanner({super.key, required this.controller});
  final AdsController controller;
  @override
  State<FotoExactaBanner> createState() => _FotoExactaBannerState();
}

class _FotoExactaBannerState extends State<FotoExactaBanner> {
  BannerAd? _banner;
  bool _loading = false;
  bool _disposed = false;
  bool _retryScheduled = false;
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_update);
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  void _update() {
    if (!mounted) return;
    if (!widget.controller.adsReady) {
      final oldBanner = _banner;
      if (oldBanner != null) {
        setState(() => _banner = null);
        oldBanner.dispose();
      }
      return;
    }
    if (_loading || _banner != null || widget.controller.unitId.isEmpty) return;
    _loading = true;
    debugPrint('FotoExactaAds: banner request');
    final banner = BannerAd(
      adUnitId: widget.controller.unitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          _loading = false;
          if (!mounted || !widget.controller.adsReady) {
            ad.dispose();
            return;
          }
          debugPrint('FotoExactaAds: banner loaded');
          setState(() => _banner = ad as BannerAd);
        },
        onAdImpression: (_) => debugPrint('FotoExactaAds: banner impression'),
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          _loading = false;
          debugPrint('Banner no disponible: $error');
          if (!_retryScheduled && mounted) {
            _retryScheduled = true;
            Future<void>.delayed(const Duration(seconds: 45), () {
              _retryScheduled = false;
              if (!_disposed && mounted) {
                _update();
              }
            });
          }
        },
      ),
    );
    banner.load();
  }

  @override
  void dispose() {
    _disposed = true;
    widget.controller.removeListener(_update);
    _banner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_banner == null) return const SizedBox.shrink();
    return SafeArea(top: false, child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: SizedBox(
        height: _banner!.size.height.toDouble(),
        child: Center(child: SizedBox(
          width: _banner!.size.width.toDouble(),
          height: _banner!.size.height.toDouble(),
          child: AdWidget(ad: _banner!),
        )),
      ),
    ));
  }
}
