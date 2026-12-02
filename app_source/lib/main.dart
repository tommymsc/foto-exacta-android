import 'dart:async';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'translations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import 'core/compressor.dart';
import 'ads/ads_controller.dart';
import 'ads/ad_banner.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FotoExactaApp());
}

class FotoExactaApp extends StatefulWidget {
  const FotoExactaApp({super.key});
  @override
  State<FotoExactaApp> createState() => _FotoExactaAppState();
}

class _FotoExactaAppState extends State<FotoExactaApp> {
  Locale? _locale;
  @override
  void initState() {
    super.initState();
    _restoreLanguage();
  }
  Future<void> _restoreLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString('language');
      if (mounted && languageNames.containsKey(code)) {
        setState(() => _locale = Locale(code!));
      }
    } catch (_) { /* Device language remains available. */ }
  }
  Future<void> _changeLanguage(String code) async {
    setState(() => _locale = code.isEmpty ? null : Locale(code));
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('language', code);
    } catch (_) { /* Language still changes for this session. */ }
  }
  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF2563EB),
      brightness: Brightness.light,
    );
    return MaterialApp(
      title: 'Foto Exacta',
      locale: _locale,
      supportedLocales: languageNames.keys.map((code) => Locale(code)),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4F7FC),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      home: FotoExactaHome(onLanguageChanged: _changeLanguage),
    );
  }
}

class FotoExactaHome extends StatefulWidget {
  const FotoExactaHome({super.key, required this.onLanguageChanged});
  final ValueChanged<String> onLanguageChanged;
  @override
  State<FotoExactaHome> createState() => _FotoExactaHomeState();
}

class _FotoExactaHomeState extends State<FotoExactaHome> with WidgetsBindingObserver {
  String tr(String source) => translate(Localizations.localeOf(context).languageCode, source);
  final _picker = ImagePicker();
  final AdsController _ads = AdsController();
  final _kbController = TextEditingController(text: '100');
  final _widthController = TextEditingController(text: '300');
  final _heightController = TextEditingController(text: '400');
  final _blue = const Color(0xFF2563EB);

  Uint8List? _photo;
  String _photoName = '';
  PhotoDetails? _photoInfo;
  CompressionResult? _output;
  ResizeMode _mode = ResizeMode.natural;
  bool _busy = false;
  String _feedback = 'Selecciona una foto para comenzar.';
  bool _hasError = false;
  bool _launchCoverVisible = true;
  bool _openingAdShowing = false;
  Timer? _launchCoverTimeout;
  DateTime? _backgroundAt;
  bool _pickingPhoto = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _backgroundAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final backgroundAt = _backgroundAt;
      _backgroundAt = null;
      if (backgroundAt == null || DateTime.now().difference(backgroundAt) < const Duration(seconds: 60)) return;
      if (!mounted || _busy || _pickingPhoto || _photo != null || _launchCoverVisible || _openingAdShowing || ModalRoute.of(context)?.isCurrent != true) return;
      if (!_ads.hasReadyAppOpen) return;
      _openingAdShowing = true;
      final shown = _ads.showAppOpenAtLaunch(onFinished: () {
        _openingAdShowing = false;
      });
      if (!shown) _openingAdShowing = false;
    }
  }

  void _onAdAvailabilityChanged() {
    if (!mounted || !_launchCoverVisible || _openingAdShowing) {
      return;
    }
    if (_ads.hasReadyAppOpen) {
      _openingAdShowing = true;
      _launchCoverTimeout?.cancel();
      final shown = _ads.showAppOpenAtLaunch(onFinished: () {
        if (mounted) {
          setState(() {
            _openingAdShowing = false;
            _launchCoverVisible = false;
          });
        }
      });
      if (!shown && mounted) {
        setState(() {
          _openingAdShowing = false;
          _launchCoverVisible = false;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Android puede cerrar la actividad mientras se abre el selector de fotos.
    // Recuperamos el resultado pendiente, si lo hubiera.
    _recoverLostData();
    _ads.addListener(_onAdAvailabilityChanged);
    _launchCoverTimeout = Timer(const Duration(seconds: 3), () {
      if (mounted && !_openingAdShowing) {
        setState(() => _launchCoverVisible = false);
      }
    });
    _ads.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _launchCoverTimeout?.cancel();
    _ads.removeListener(_onAdAvailabilityChanged);
    _ads.dispose();
    _kbController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  Future<void> _recoverLostData() async {
    try {
      final lost = await _picker.retrieveLostData();
      if (lost.isEmpty || lost.files == null || lost.files!.isEmpty) return;
      await _acceptImage(lost.files!.first);
    } catch (_) {
      // La selección de fotografías sigue disponible manualmente.
    }
  }

  void _message(String msg, {bool error = false, bool snackbar = false}) {
    if (!mounted) return;
    setState(() {
      _feedback = msg;
      _hasError = error;
    });
    if (snackbar) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(msg))));
    }
  }

  Future<void> _acceptImage(XFile file) async {
    try {
      final bytes = await file.readAsBytes();
      if (bytes.length > 24 * 1024 * 1024) {
        throw const FormatException('El archivo supera 24 MB.');
      }
      final info = await compute(inspectPhoto, bytes);
      if (!mounted) return;
      setState(() {
        _photo = bytes;
        _photoName = file.name;
        _photoInfo = info;
        _output = null;
        _hasError = false;
        _feedback = 'Imagen lista. Elige el límite y toca «Comprimir foto».';
      });
    } catch (e) {
      _message('No se pudo abrir la imagen: $e', error: true, snackbar: true);
    }
  }

  Future<void> _selectImage(ImageSource source) async {
    if (_busy || _pickingPhoto) return;
    _pickingPhoto = true;
    try {
      final result = await _picker.pickImage(source: source);
      if (result != null) await _acceptImage(result);
    } catch (e) {
      _message('No se pudo seleccionar la foto: $e', error: true, snackbar: true);
    } finally {
      _pickingPhoto = false;
    }
  }

  void _openPicker() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(title: Text(tr('¿De dónde tomamos la foto?'), style: const TextStyle(fontWeight: FontWeight.w800))),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(tr('Galería del teléfono')),
                onTap: () { Navigator.pop(ctx); _selectImage(ImageSource.gallery); },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: Text(tr('Tomar una fotografía')),
                onTap: () { Navigator.pop(ctx); _selectImage(ImageSource.camera); },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _choosePreset(int value) {
    setState(() {
      _kbController.text = '$value';
      _output = null;
      _feedback = 'Listo para comprimir a un máximo de $value KB.';
    });
  }

  void _presetSignature() {
    setState(() {
      _mode = ResizeMode.contain;
      _widthController.text = '140';
      _heightController.text = '60';
      _kbController.text = '20';
      _output = null;
      _feedback = 'Preset ilustrativo para firma: 140 × 60 px, máximo 20 KB.';
    });
  }

  Future<void> _compress() async {
    final source = _photo;
    if (source == null || _busy) return;
    final kb = int.tryParse(_kbController.text.trim());
    final width = int.tryParse(_widthController.text.trim());
    final height = int.tryParse(_heightController.text.trim());
    if (kb == null || kb < 5 || kb > 5000) {
      _message('Escribe un límite entre 5 y 5000 KB.', error: true);
      return;
    }
    if (_mode != ResizeMode.natural &&
        (width == null || height == null ||
         width < 20 || height < 20 ||
         width > 5000 || height > 5000 ||
         width * height > 12000000)) {
      _message('Ancho y alto: entre 20 y 5000 píxeles, máximo 12 MP.', error: true);
      return;
    }
    setState(() {
      _busy = true;
      _output = null;
      _feedback = 'Procesando y comprobando el tamaño…';
      _hasError = false;
    });
    try {
      final request = CompressionRequest(
        sourceBytes: source,
        maxKb: kb,
        mode: _mode,
        width: width ?? 300,
        height: height ?? 400,
      );
      final result = await compute(compressPhoto, request);
      if (!mounted) return;
      setState(() {
        _output = result;
        _hasError = result == null;
        _feedback = result == null
            ? 'Con estas dimensiones y este límite no es posible generar un JPEG válido. Aumenta los KB, usa otras dimensiones o desactiva las dimensiones fijas.'
            : '✓ Archivo verificado: ${(result.bytes.length / 1024).toStringAsFixed(1)} KB ≤ $kb KB.';
      });
    } on FormatException catch (e) {
      _message(e.message, error: true);
    } catch (e) {
      _message('Ocurrió un error al procesar la fotografía. $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final output = _output;
    if (output == null || _busy) return;
    try {
      final unique = DateTime.now().millisecondsSinceEpoch;
      await FileSaver.instance.saveToDownloads(
        name: 'foto-exacta-${output.width}x${output.height}-$unique',
        bytes: output.bytes,
        fileExtension: 'jpg',
        mimeType: MimeType.jpeg,
        subfolder: 'Foto Exacta',
      );
      if (!mounted) return;
      // Confirm the save first: the ad may appear only after the user finishes.
      _message('Fotografía guardada en Descargas / Foto Exacta.', snackbar: true);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('¡Fotografía guardada!')),
          content: Text(tr('Tu imagen ya está disponible en Descargas / Foto Exacta.')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(tr('Continuar')),
            ),
          ],
        ),
      );
      if (mounted) {
        try {
          await _ads.showAtCompletedSaveBreak();
        } catch (e) {
          // La foto ya se guardo: un error de publicidad no es un error de guardado.
          debugPrint('FotoExactaAds: interstitial skipped after save: $e');
        }
      }
    } catch (e) {
      _message('No se pudo guardar: $e', error: true, snackbar: true);
    }
  }

  Future<void> _openPublicPrivacy() async {
    if (publicPrivacyUrl.isEmpty) {
      _message('La política pública estará disponible al publicar la aplicación.', snackbar: true);
      return;
    }
    final uri = Uri.tryParse(publicPrivacyUrl);
    if (uri == null || uri.scheme != 'https') return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _message('No se pudo abrir el sitio de privacidad.', error: true, snackbar: true);
    }
  }

  void _openPrivacy() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(tr('Privacidad y ayuda'))),
        body: SafeArea(child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SelectableText('FOTO EXACTA — PRIVACIDAD\n\n'
                'Las imágenes elegidas o capturadas se procesan localmente. '
                'No enviamos fotografías a servidores de Foto Exacta. '
                'La galería o cámara se abre únicamente a petición del usuario y '
                'las imágenes exportadas se guardan en el dispositivo. Algunas '
                'copias temporales pueden permanecer en la memoria caché de Android.\n\n'
                'Foto Exacta integra Google Mobile Ads como opción de monetización. '
                'Cuando la publicidad está activada, Google puede tratar '
                'identificadores del dispositivo, dirección IP, interacciones y '
                'datos de diagnóstico para ofrecer anuncios y prevenir fraudes. '
                'Se solicita consentimiento cuando corresponde, mediante la plataforma UMP.\n\n'
                'No se requiere crear una cuenta. Puedes eliminar los archivos '
                'guardados desde tu administrador de archivos. '
                'La compresión no garantiza la aceptación de una foto por una institución.',
                style: const TextStyle(fontSize: 15, height: 1.6)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _openPublicPrivacy,
              icon: const Icon(Icons.open_in_new),
              label: Text(tr('Ver política pública completa')),
            ),
            if (_ads.showPrivacyOptions) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _ads.showOptions,
                icon: const Icon(Icons.tune),
                label: Text(tr('Cambiar preferencias de publicidad')),
              ),
            ],
          ],
        )),
      ),
    ));
  }

  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFE7EDF7)),
      boxShadow: const [BoxShadow(color: Color(0x0A194B82), blurRadius: 20, offset: Offset(0, 5))],
    ),
    child: child,
  );

  Widget _sectionTitle(String title, IconData icon) => Row(
    children: [Icon(icon, color: _blue), const SizedBox(width: 8),
      Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)))],
  );

  Widget _numberField(TextEditingController controller, String label) => TextField(
    controller: controller,
    keyboardType: TextInputType.number,
    textInputAction: TextInputAction.done,
    onChanged: (_) => setState(() => _output = null),
    decoration: InputDecoration(labelText: label, isDense: true),
  );

  @override
  Widget build(BuildContext context) {
    final output = _output;
    final original = _photo;
    if (_launchCoverVisible) {
      return const Scaffold(
        backgroundColor: Color(0xFFF4F7FC),
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.photo_size_select_large, size: 58, color: Color(0xFF2563EB)),
            const SizedBox(height: 18),
            Text('Foto Exacta', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            CircularProgressIndicator(),
          ]),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Foto Exacta', style: const TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          PopupMenuButton<String>(
            key: const Key('languagePicker'),
            tooltip: tr(tr('Idioma')),
            icon: const Icon(Icons.language),
            onSelected: widget.onLanguageChanged,
            itemBuilder: (_) => [
              PopupMenuItem(value: '', child: Text(tr(tr('Idioma del dispositivo')))),
              ...languageNames.entries.map((entry) => PopupMenuItem(value: entry.key, child: Text(entry.value))),
            ],
          ),
          AnimatedBuilder(animation: _ads, builder: (ctx, _) => _ads.showPrivacyOptions
            ? IconButton(tooltip: tr('Opciones de privacidad de anuncios'), icon: const Icon(Icons.tune), onPressed: _ads.showOptions)
            : const SizedBox.shrink()),
          IconButton(
          key: const Key('openPrivacy'),
          tooltip: tr('Privacidad y sobre la app'),
          icon: const Icon(Icons.privacy_tip_outlined),
          onPressed: _openPrivacy,
        )],
        backgroundColor: const Color(0xFFF4F7FC),
        surfaceTintColor: Colors.transparent,
      ),
      bottomNavigationBar: FotoExactaBanner(controller: _ads),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF143C70), Color(0xFF276BE4)]),
                borderRadius: BorderRadius.circular(24),
              ),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 23),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('TU FOTO. EL TAMAÑO CORRECTO.'),
                    style: const TextStyle(color: Color(0xFFA8D9FF), fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 1.4)),
                const SizedBox(height: 8),
                Text(tr('De MB a 100 KB,\nsin adivinar.'), style: const TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.w900, height: 1.15)),
                const SizedBox(height: 9),
                Text(tr('Gratis. Funciona sin subir imágenes a internet.'), style: const TextStyle(color: Color(0xFFE4EFFB), fontSize: 13)),
              ]),
            ),
            const SizedBox(height: 16),
            _card(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _sectionTitle(tr('1. Elige tu imagen'), Icons.add_photo_alternate_outlined),
              const SizedBox(height: 13),
              if (original != null) ...[
                Semantics(label: tr('Vista previa de la foto original'),
                    child: ClipRRect(borderRadius: BorderRadius.circular(14),
                        child: Image.memory(original, height: 185, fit: BoxFit.contain, cacheWidth: 1200))),
                const SizedBox(height: 8),
                Text(_photoName, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF6A7890))),
                if (_photoInfo != null) Text('${(original.length / 1024).toStringAsFixed(1)} KB · ${_photoInfo!.width} × ${_photoInfo!.height} px',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF6A7890))),
                const SizedBox(height: 11),
              ],
              OutlinedButton.icon(
                key: const Key('selectPhoto'),
                onPressed: _busy ? null : _openPicker,
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(original == null ? tr('Elegir foto o abrir cámara') : tr('Cambiar fotografía')),
              ),
            ])),
            const SizedBox(height: 14),
            _card(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _sectionTitle(tr('2. Ajusta el tamaño'), Icons.tune_outlined),
              const SizedBox(height: 8),
              Text(tr('Peso máximo (no es un peso exacto)'), style: const TextStyle(color: Color(0xFF62738B), fontSize: 12)),
              const SizedBox(height: 11),
              Wrap(spacing: 7, runSpacing: 7,
                children: [20, 50, 100, 200, 500].map((k) => ChoiceChip(
                  label: Text('$k KB'),
                  selected: _kbController.text == '$k',
                  onSelected: (_) => _choosePreset(k),
                )).toList(),
              ),
              const SizedBox(height: 12),
              _numberField(_kbController, tr('Máximo en KB (5–5000)')),
              const SizedBox(height: 14),
              Text(tr('Dimensiones'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
              const SizedBox(height: 7),
              DropdownButtonFormField<ResizeMode>(
                key: const Key('resizeMode'),
                initialValue: _mode,
                isExpanded: true,
                items: [
                  DropdownMenuItem(value: ResizeMode.natural, child: Text(tr('Conservar proporción original'))),
                  DropdownMenuItem(value: ResizeMode.contain, child: Text(tr('Dimensiones fijas · sin recortar'))),
                  DropdownMenuItem(value: ResizeMode.crop, child: Text(tr('Dimensiones fijas · recortar centro'))),
                ],
                onChanged: (value) => setState(() { if (value != null) _mode = value; _output = null; }),
                decoration: const InputDecoration(isDense: true),
              ),
              if (_mode != ResizeMode.natural) ...[
                const SizedBox(height: 11),
                Row(children: [
                  Expanded(child: _numberField(_widthController, tr('Ancho px'))),
                  const SizedBox(width: 9),
                  Expanded(child: _numberField(_heightController, tr('Alto px'))),
                ]),
                const SizedBox(height: 7),
                Text(_mode == ResizeMode.contain
                    ? tr('La foto completa se conserva. Añadimos bordes blancos si hace falta.')
                    : tr('Se recorta el centro para completar el formato. Revisa que no corte la cara.'),
                    style: const TextStyle(color: Color(0xFF68788F), fontSize: 12)),
              ],
              const SizedBox(height: 8),
              Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                onPressed: _presetSignature,
                icon: const Icon(Icons.draw_outlined),
                label: Text(tr('Usar ejemplo: firma 140×60, 20 KB')),
              )),
              const SizedBox(height: 5),
              FilledButton.icon(
                key: const Key('compressPhoto'),
                onPressed: original == null || _busy ? null : _compress,
                icon: _busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.auto_fix_high),
                label: Text(_busy ? tr('Comprimiendo…') : tr('Comprimir foto')),
              ),
            ])),
            const SizedBox(height: 14),
            _card(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _sectionTitle(tr('3. Resultado verificado'), Icons.verified_outlined),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _hasError ? const Color(0xFFFFF2EE) : (output == null ? const Color(0xFFF1F6FE) : const Color(0xFFE9FAF2)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(tr(_feedback),
                    style: TextStyle(color: _hasError ? const Color(0xFFAA4E35) : const Color(0xFF235980), fontWeight: FontWeight.w700, fontSize: 13)),
              ),
              if (output != null) ...[
                const SizedBox(height: 13),
                ClipRRect(borderRadius: BorderRadius.circular(14),
                  child: Image.memory(output.bytes, height: 190, fit: BoxFit.contain)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Chip(label: Text('${(output.bytes.length / 1024).toStringAsFixed(1)} KB')),
                  Chip(label: Text('${output.width} × ${output.height} px')),
                  Chip(label: Text('JPG · calidad ${output.quality}')),
                ]),
                if (output.savedPercent > 0) Text('Reducción del ${output.savedPercent.toStringAsFixed(1)} % frente al archivo original.',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF587088))),
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const Key('savePhoto'),
                  onPressed: _save,
                  icon: const Icon(Icons.download_outlined),
                  label: Text(tr('Guardar JPG en Descargas')),
                ),
              ],
            ])),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Text('Tus imágenes se procesan en este dispositivo. Lee «Privacidad y ayuda» en el icono superior. Salida JPEG; la validez para trámites depende de cada institución.',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.5)),
            ),
          ],
        ),
      ),
    );
  }
}
