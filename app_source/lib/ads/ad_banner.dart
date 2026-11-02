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
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_update);
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  void _update() {
    if (!mounted || _loading || _banner != null || !widget.controller.adsReady) return;
    if (widget.controller.unitId.isEmpty) return;
    _loading = true;
    final banner = BannerAd(
      adUnitId: widget.controller.unitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) { ad.dispose(); return; }
          setState(() => _banner = ad as BannerAd);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          _loading = false;
          debugPrint('Banner no disponible: $error');
        },
      ),
    );
    banner.load();
  }

  @override
  void dispose() {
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
