import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/registry.dart';
import 'theme/canon_theme.dart';
import 'tools/av_audio_tools.dart';
import 'tools/av_studio_tools.dart';
import 'tools/av_video_tools.dart';
import 'tools/calc_tools.dart';
import 'tools/code_sec_tools.dart';
import 'tools/colour_text_tools.dart';
import 'tools/dev_tools.dart';
import 'tools/extra_calc_nerd_tools.dart';
import 'tools/extra_colour_tools.dart';
import 'tools/extra_dev_text_tools.dart';
import 'tools/extra_media_print_tools.dart';
import 'tools/social_colour_sec_tools.dart';
import 'tools/text_font_tools.dart';
import 'tools/image_tools_a.dart';
import 'tools/image_tools_b.dart';
import 'tools/pdf_print_tools.dart';
import 'tools/suite_tools.dart';
import 'widgets/canon_motion.dart';
import 'widgets/canon_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FahmToolsApp());
}

enum AppRouteKind { home, workflows, tool }

class FahmToolsApp extends StatefulWidget {
  const FahmToolsApp({super.key});

  @override
  State<FahmToolsApp> createState() => _FahmToolsAppState();
}

class _FahmToolsAppState extends State<FahmToolsApp> {
  String _themeId = 'fahm';
  String _fontId = 'default';
  bool _isDark = false;
  bool _showHeroArt = true;
  int _heroIdx = 0;
  bool _storageOn = true;
  List<String> _starred = [];

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool('ft_storage') ?? true;
      if (!mounted) return;
      setState(() {
        _storageOn = enabled;
        if (enabled) {
          _themeId = prefs.getString('ft_theme') ?? 'fahm';
          _fontId = prefs.getString('ft_font') ?? 'default';
          _isDark = prefs.getBool('ft_dark') ?? false;
          _showHeroArt = prefs.getBool('ft_hero') ?? true;
          _starred = prefs.getStringList('ft_starred') ?? [];
        }
      });
    } catch (_) {}
  }

  Future<void> _savePrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('ft_storage', _storageOn);
      if (_storageOn) {
        await prefs.setString('ft_theme', _themeId);
        await prefs.setString('ft_font', _fontId);
        await prefs.setBool('ft_dark', _isDark);
        await prefs.setBool('ft_hero', _showHeroArt);
        await prefs.setStringList('ft_starred', _starred);
      }
    } catch (_) {}
  }

  void _toggleStar(String id) {
    setState(() {
      if (_starred.contains(id)) {
        _starred = _starred.where((x) => x != id).toList();
      } else {
        _starred = [..._starred, id];
      }
    });
    _savePrefs();
  }

  @override
  Widget build(BuildContext context) {
    final palette = resolveCanonPalette(_themeId, _isDark);
    return CanonScope(
      palette: palette,
      fontId: _fontId,
      child: MaterialApp(
        title: 'fahmtools',
        debugShowCheckedModeBanner: false,
        theme: buildMaterialTheme(palette, _fontId),
        home: FahmShell(
          themeId: _themeId,
          fontId: _fontId,
          isDark: _isDark,
          showHeroArt: _showHeroArt,
          heroIdx: _heroIdx,
          storageOn: _storageOn,
          starred: _starred,
          onToggleDark: () {
            setState(() => _isDark = !_isDark);
            _savePrefs();
          },
          onSetTheme: (id) {
            setState(() => _themeId = id);
            _savePrefs();
          },
          onSetFont: (id) {
            setState(() => _fontId = id);
            _savePrefs();
          },
          onSetShowHero: (v) {
            setState(() => _showHeroArt = v);
            _savePrefs();
          },
          onShuffleHero: () => setState(() => _heroIdx = (_heroIdx + 1) % 2),
          onToggleStorage: (v) {
            setState(() => _storageOn = v);
            _savePrefs();
          },
          onToggleStar: _toggleStar,
        ),
      ),
    );
  }
}

class FahmShell extends StatefulWidget {
  const FahmShell({
    super.key,
    required this.themeId,
    required this.fontId,
    required this.isDark,
    required this.showHeroArt,
    required this.heroIdx,
    required this.storageOn,
    required this.starred,
    required this.onToggleDark,
    required this.onSetTheme,
    required this.onSetFont,
    required this.onSetShowHero,
    required this.onShuffleHero,
    required this.onToggleStorage,
    required this.onToggleStar,
  });

  final String themeId;
  final String fontId;
  final bool isDark;
  final bool showHeroArt;
  final int heroIdx;
  final bool storageOn;
  final List<String> starred;
  final VoidCallback onToggleDark;
  final ValueChanged<String> onSetTheme;
  final ValueChanged<String> onSetFont;
  final ValueChanged<bool> onSetShowHero;
  final VoidCallback onShuffleHero;
  final ValueChanged<bool> onToggleStorage;
  final ValueChanged<String> onToggleStar;

  @override
  State<FahmShell> createState() => _FahmShellState();
}

class _FahmShellState extends State<FahmShell> {
  AppRouteKind _route = AppRouteKind.home;
  String? _toolId;
  String _search = '';
  String _drawerSearch = '';
  final _searchCtrl = TextEditingController();
  double _shuffleTurns = 0;
  double _luckyTurns = 0;
  final Set<String> _collapsedCats = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openTool(String id) {
    setState(() {
      _route = AppRouteKind.tool;
      _toolId = id;
    });
  }

  void _openHome() {
    setState(() {
      _route = AppRouteKind.home;
      _toolId = null;
    });
  }

  Widget _buildToolBody(String id) {
    final def = findTool(id);
    if (def != null && def.upcoming) {
      final p = CanonScope.of(context);
      return CanonToolScroll(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: p.card,
              border: Border.all(color: p.primary, width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(def.icon, size: 28, color: p.primary),
                    const SizedBox(width: 10),
                    CanonBadge(text: 'Upcoming on Android', tone: p.warning),
                  ],
                ),
                const SizedBox(height: 14),
                Text(def.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(def.desc, style: TextStyle(fontSize: 15, color: p.mutedFg)),
                const SizedBox(height: 14),
                Text(
                  'This tool is already included in the full fahmtools web app and is queued for native Android support in an upcoming release.',
                  style: TextStyle(fontSize: 14, height: 1.45, color: p.fg),
                ),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: _openHome, child: const Text('Back to All Tools')),
              ],
            ),
          ),
        ],
      );
    }
    return switch (id) {
      'json-formatter' => const JsonFormatterTool(),
      'regex-tester' => const RegexTesterTool(),
      'cron-builder' => const CronBuilderTool(),
      'http-status' => const HttpStatusTool(),
      'uuid-generator' => const UuidGeneratorTool(),
      'qr-generator' => const QrGeneratorTool(),
      'barcode-generator' => const BarcodeGeneratorTool(),
      'encoding-tools' => const EncodingToolsWidget(),
      'morse-code' => const MorseCodeTool(),
      'nato-phonetic' => const NatoPhoneticTool(),
      'colour-converter' => const ColourConverterTool(),
      'contrast-checker' => const ContrastCheckerTool(),
      'palette-generator' => const PaletteGeneratorTool(),
      'tailwind-shades' => const TailwindShadesTool(),
      'word-counter' => const WordCounterTool(),
      'text-diff' => const TextDiffTool(),
      'px-to-rem' => const PxToRemTool(),
      'text-scratchpad' => const TextScratchpadTool(),
      'password-generator' => const PasswordGeneratorTool(),
      'jwt-decoder' => const JwtDecoderTool(),
      'base-converter' => const BaseConverterTool(),
      'scientific-calculator' => const ScientificCalcTool(),
      'time-calculator' => const TimeCalculatorTool(),
      'unit-converter' => const UnitConverterTool(),
      'braille-converter' => const BrailleConverterTool(),
      'cipher-decoder' => const CipherDecoderTool(),
      'gradient-genny' => const GradientGennyTool(),
      'harmony-genny' => const HarmonyGennyTool(),
      'colour-atlas' => const ColourAtlasTool(),
      'colorblind-sim' => const ColorblindSimTool(),
      'palette-collection' => const PaletteCollectionTool(),
      'meta-tag-genny' => const MetaTagGennyTool(),
      'request-builder' => const RequestBuilderTool(),
      'tailwind-cheatsheet' => const TailwindCheatsheetTool(),
      'line-height-calc' => const LineHeightCalcTool(),
      'typo-calc' => const TypoCalcTool(),
      'large-type' => const LargeTypeTool(),
      'unicode-inspector' => const UnicodeInspectorTool(),
      'glyph-browser' => const GlyphBrowserTool(),
      'paper-sizes' => const PaperSizesTool(),
      'timecode-calc' => const TimecodeCalcTool(),
      'subtitle-converter' => const SubtitleConverterTool(),
      'placeholder-genny' => const PlaceholderGennyTool(),
      'svg-optimiser' => const SvgOptimiserTool(),
      'cert-decoder' => const CertDecoderTool(),
      'graph-calc' => const GraphCalcTool(),
      'algebra-calc' => const AlgebraCalcTool(),
      'expression-builder' => const ExpressionBuilderTool(),
      'crop-factor' => const CropFactorTool(),
      'recipe-table' => const RecipeTableTool(),
      'ipa-transcriber' => const IpaTranscriberTool(),
      'audio-atlas' => const AudioAtlasTool(),
      'video-atlas' => const VideoAtlasTool(),
      'audio-extractor' => const AudioExtractorTool(),
      'audio-normaliser' => const AudioNormaliserTool(),
      'matte-genny' => const MatteGennyTool(),
      'scroll-genny' => const ScrollGennyTool(),
      'social-cropper' => const SocialCropperTool(),
      'watermarker' => const WatermarkerTool(),
      'palette-extractor' => const PaletteExtractorTool(),
      'pixel-picker' => const PixelPickerTool(),
      'file-encrypter' => const FileEncrypterTool(),
      'shavian-transliterator' => const ShavianTransliteratorTool(),
      'text-editor' => const TextEditorTool(),
      'doc-converter' => const DocConverterTool(),
      'font-explorer' => const FontExplorerTool(),
      'font-subsetter' => const FontSubsetterTool(),
      'image-atlas' => const ImageAtlasTool(),
      'artwork-enhancer' => const ArtworkEnhancerTool(),
      'favicon-genny' => const FaviconGennyTool(),
      'image-clipper' => const ImageClipperTool(),
      'image-ditherer' => const ImageDithererTool(),
      'image-masker' => const ImageMaskerTool(),
      'image-splitter' => const ImageSplitterTool(),
      'image-stitcher' => const ImageStitcherTool(),
      'base64-image-encoder' => const Base64ImageEncoderTool(),
      'background-remover' => const BackgroundRemoverTool(),
      'image-compressor' => const ImageCompressorTool(),
      'image-converter' => const ImageConverterTool(),
      'image-deskewer' => const ImageDeskewerTool(),
      'image-diff' => const ImageDiffTool(),
      'image-tracer' => const ImageTracerTool(),
      'metadata-stripper' => const MetadataStripperTool(),
      'paste-image' => const PasteImageTool(),
      'pdf-preflight' => const PdfPreflightTool(),
      'pdf-organiser' => const PdfOrganiserTool(),
      'image-to-pdf' => const ImageToPdfTool(),
      'pdf-to-images' => const PdfToImagesTool(),
      'pdf-rotate-crop' => const PdfRotateCropTool(),
      'pdf-page-numberer' => const PdfPageNumbererTool(),
      'pdf-compressor' => const PdfCompressorTool(),
      'imposer' => const ImposerTool(),
      'zine-imposer' => const ZineImposerTool(),
      'riso-separator' => const RisoSeparatorTool(),
      'substrata' => const SubstrataSuiteTool(),
      'errata' => const ErrataSuiteTool(),
      'schemata' => const SchemataSuiteTool(),
      'audio-trimmer' => const AudioTrimmerTool(),
      'auto-subtitle' => const AutoSubtitleTool(),
      'frame-extractor' => const FrameExtractorTool(),
      'screen-recorder' => const ScreenRecorderTool(),
      'subtitle-studio' => const SubtitleStudioTool(),
      'video-compressor' => const VideoCompressorTool(),
      'video-muter' => const VideoMuterTool(),
      'video-to-gif' => const VideoToGifTool(),
      'video-trimmer' => const VideoTrimmerTool(),
      'voice-recorder' => const VoiceRecorderTool(),
      'waveform-genny' => const WaveformGennyTool(),
      _ => const Center(child: Text('Tool not found')),
    };
  }

  void _openSettingsDialog() {
    showCanonDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setModal) {
          final p = CanonScope.of(context);
          return AlertDialog(
            backgroundColor: p.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
              side: BorderSide(color: p.primary, width: 2),
            ),
            title: Text('Settings', style: TextStyle(fontWeight: FontWeight.w700, fontStyle: FontStyle.italic, color: p.fg)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('DISPLAY MODE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.mutedFg)),
                  const SizedBox(height: 6),
                  CanonSegmented<bool>(
                    options: const [(false, 'Light Paper'), (true, 'Dark Ink')],
                    selected: widget.isDark,
                    onChanged: (v) {
                      if (v != widget.isDark) widget.onToggleDark();
                      setModal(() {});
                    },
                  ),
                  const SizedBox(height: 14),
                  Text('FONT STYLE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.mutedFg)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final f in kCanonFonts)
                        InkWell(
                          onTap: () {
                            widget.onSetFont(f.id);
                            setModal(() {});
                          },
                          child: Container(
                            width: 116,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: widget.fontId == f.id ? p.primary : p.bg,
                              border: Border.all(
                                color: widget.fontId == f.id ? p.primary : p.borderStrong,
                                width: widget.fontId == f.id ? 2 : 1,
                              ),
                            ),
                            child: Text(
                              f.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: f.family,
                                fontSize: f.id == 'silkscreen' ? 11 : 13,
                                fontWeight: FontWeight.w700,
                                color: widget.fontId == f.id ? p.primaryFg : p.fg,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('COLOUR THEME', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.mutedFg)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final th in kCanonThemes)
                        InkWell(
                          onTap: () {
                            widget.onSetTheme(th.id);
                            setModal(() {});
                          },
                          child: Container(
                            width: 116,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: p.bg,
                              border: Border.all(
                                color: widget.themeId == th.id ? p.primary : p.borderStrong,
                                width: widget.themeId == th.id ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  decoration: BoxDecoration(border: Border.all(color: p.borderStrong, width: 1)),
                                  child: Row(
                                    children: [
                                      Expanded(child: Container(height: 12, color: th.resolve(widget.isDark).bg)),
                                      Expanded(child: Container(height: 12, color: th.resolve(widget.isDark).primary)),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(th.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Show Hero Illustration'),
                    value: widget.showHeroArt,
                    onChanged: (v) {
                      widget.onSetShowHero(v);
                      setModal(() {});
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Save Preferences Locally'),
                    value: widget.storageOn,
                    onChanged: (v) {
                      widget.onToggleStorage(v);
                      setModal(() {});
                    },
                  ),
                ],
              ),
            ),
            actions: [
              ElevatedButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Done')),
            ],
          );
        });
      },
    );
  }

  void _openInfoDialog(String title, String body) {
    final p = CanonScope.of(context);
    showCanonDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero, side: BorderSide(color: p.primary, width: 2)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontStyle: FontStyle.italic)),
        content: Text(body, style: const TextStyle(height: 1.5)),
        actions: [ElevatedButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK'))],
      ),
    );
  }

  Widget _buildToolCard(ToolDef tool, {bool compact = false, bool highlighted = false}) {
    final p = CanonScope.of(context);
    final isStar = widget.starred.contains(tool.id);
    return CanonSheenCard(
      onTap: () => _openTool(tool.id),
      highlighted: highlighted && !tool.upcoming,
      upcoming: tool.upcoming,
      padding: EdgeInsets.all(compact ? 10 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(tool.icon, size: 19, color: tool.upcoming ? p.mutedFg : p.primary),
              const SizedBox(width: 6),
              if (tool.upcoming)
                CanonBadge(text: 'Upcoming', tone: p.warning),
              const Spacer(),
              CanonStarButton(
                starred: isStar,
                onTap: () => widget.onToggleStar(tool.id),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            tool.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: highlighted && !tool.upcoming ? p.primary : p.fg,
            ),
          ),
          const SizedBox(height: 2),
          Text(tool.desc, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: p.mutedFg)),
        ],
      ),
    );
  }

  Widget _buildHome() {
    final p = CanonScope.of(context);
    final q = _search.trim().toLowerCase();
    final matches = q.isEmpty
        ? const <ToolDef>[]
        : kTools.where((t) =>
            t.name.toLowerCase().contains(q) ||
            t.desc.toLowerCase().contains(q) ||
            t.keywords.any((k) => k.contains(q))).toList();
    final heroAsset = widget.heroIdx == 0 ? 'assets/hero-2.jpg' : 'assets/hero-1.jpg';
    final liveCount = kTools.where((t) => !t.upcoming).length;
    final upCount = kTools.length - liveCount;
    final fontName = kCanonFonts.firstWhere((f) => f.id == widget.fontId, orElse: () => kCanonFonts.first).name;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // HERO with drifting blueprint grid (dt-hero-drift)
          HeroDriftPattern(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
              child: Column(
                children: [
                  if (widget.showHeroArt) ...[
                    Stack(
                      children: [
                        Container(
                          width: double.infinity,
                          height: 170,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAF5E6),
                            border: Border.all(color: p.borderStrong),
                          ),
                          child: AnimatedSwitcher(
                            duration: CanonCurves.slow,
                            switchInCurve: CanonCurves.ease,
                            switchOutCurve: Curves.easeIn,
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: ScaleTransition(
                                scale: Tween<double>(begin: 0.96, end: 1.0).animate(anim),
                                child: child,
                              ),
                            ),
                            child: Image.asset(
                              heroAsset,
                              key: ValueKey(heroAsset),
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: CanonBeacon(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              color: p.primary,
                              child: Text(
                                'fahmtools',
                                style: TextStyle(color: p.primaryFg, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic, fontSize: 14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  // Framed Omnibox
                  Container(
                    decoration: BoxDecoration(color: p.card, border: Border.all(color: p.primary, width: 2)),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          child: Row(
                            children: [
                              Icon(Icons.search, color: p.primary, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _searchCtrl,
                                  decoration: InputDecoration(
                                    hintText: 'Search ${kTools.length} tools ($liveCount live + $upCount upcoming)...',
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    fillColor: Colors.transparent,
                                  ),
                                  onChanged: (v) => setState(() => _search = v),
                                ),
                              ),
                              if (_search.isNotEmpty)
                                IconButton(
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: () => setState(() {
                                    _searchCtrl.clear();
                                    _search = '';
                                  }),
                                ),
                            ],
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(border: Border(top: BorderSide(color: p.border))),
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () {
                                    setState(() => _shuffleTurns += 0.5);
                                    widget.onShuffleHero();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 9),
                                    color: p.muted,
                                    alignment: Alignment.center,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AnimatedRotation(
                                          turns: _shuffleTurns,
                                          duration: CanonCurves.slow,
                                          curve: CanonCurves.spring,
                                          child: const Icon(Icons.shuffle, size: 14),
                                        ),
                                        const SizedBox(width: 5),
                                        const Text('Shuffle Art', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Container(width: 1, height: 34, color: p.border),
                              Expanded(
                                child: InkWell(
                                  onTap: () {
                                    setState(() => _luckyTurns += 1.0);
                                    _openTool(kTools[Random().nextInt(kTools.length)].id);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 9),
                                    color: p.muted,
                                    alignment: Alignment.center,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AnimatedRotation(
                                          turns: _luckyTurns,
                                          duration: CanonCurves.flip,
                                          curve: CanonCurves.spring,
                                          child: const Icon(Icons.casino_outlined, size: 14),
                                        ),
                                        const SizedBox(width: 5),
                                        const Text("I'm Lucky", style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // 3D Flip tagline card (dt-hero-flip)
                  HeroFlipCard(
                    front: Column(
                      children: [
                        const Text(
                          'A collection of small, low-stakes tools.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'No logins, no paywalls, no data collection. Tap to flip ↻',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: p.mutedFg, height: 1.35),
                        ),
                      ],
                    ),
                    back: Column(
                      children: [
                        Text(
                          '$liveCount LIVE · $upCount UPCOMING · 100% OFFLINE',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'monospace',
                            color: p.primary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Theme: ${p.name} · Font: $fontName · ${widget.isDark ? "Dark Ink" : "Light Paper"}',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: p.fgSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Continuous suite marquee ribbon (dt-suite-marquee)
          const SuiteMarqueeBand(
            items: [
              '66 Live Offline Tools',
              '17/17 Audio & Video',
              'Zero Tracking',
              '4 Font Styles',
              '7 Colour Themes',
              'Media3 Transcoding',
              '108 Total Catalog',
            ],
          ),

          if (q.isNotEmpty) ...[
            CanonSectionHead(title: 'Matches', trailing: '${matches.length} found'),
            if (matches.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text('No tools matched "$_search".', textAlign: TextAlign.center, style: TextStyle(color: p.mutedFg)),
              )
            else
              _buildGrid(matches),
          ] else ...[
            // Starred section
            if (widget.starred.isNotEmpty) ...[
              CanonSectionHead(title: 'Starred', icon: Icons.star, trailing: '${widget.starred.length}'),
              _buildGrid(widget.starred.map(findTool).whereType<ToolDef>().toList(), highlighted: true),
            ],

            // Greatest hits
            const CanonSectionHead(title: 'Greatest Hits', trailing: '3 picks'),
            _buildGrid(kGreatestHits.map(findTool).whereType<ToolDef>().toList(), highlighted: true),

            // Categories (collapsible with dt-hero-reveal chevron rotation)
            for (final cat in kCategories) ...[
              Builder(builder: (_) {
                final list = kTools.where((t) => t.categoryId == cat.id).toList();
                final isOpen = !_collapsedCats.contains(cat.id);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CanonSectionHead(
                      title: cat.name,
                      icon: cat.icon,
                      trailing: '${list.length} tools',
                      expanded: isOpen,
                      onToggle: () => setState(() {
                        if (isOpen) {
                          _collapsedCats.add(cat.id);
                        } else {
                          _collapsedCats.remove(cat.id);
                        }
                      }),
                    ),
                    AnimatedSize(
                      duration: CanonCurves.base,
                      curve: CanonCurves.ease,
                      alignment: Alignment.topCenter,
                      child: isOpen ? _buildGrid(list) : const SizedBox.shrink(),
                    ),
                  ],
                );
              }),
            ],
          ],
          const SizedBox(height: 36),
        ],
      ),
    );
  }

  Widget _buildGrid(List<ToolDef> items, {bool highlighted = false}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 900 ? 4 : (constraints.maxWidth >= 600 ? 3 : 2);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisExtent: 122,
          ),
          itemBuilder: (_, i) => _buildToolCard(items[i], highlighted: highlighted),
        );
      },
    );
  }

  Widget _buildWorkflows() {
    final p = CanonScope.of(context);
    return CanonToolScroll(
      children: [
        const Text('Workflows', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic)),
        Text('Quick sequences combining local fahmtools utilities.', style: TextStyle(color: p.mutedFg)),
        for (final wf in kWorkflowPresets)
          CanonPanel(
            title: wf.$2,
            trailing: ElevatedButton(
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
              onPressed: () => _openTool(wf.$3.first),
              child: const Text('Start', style: TextStyle(fontSize: 12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(wf.$1, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final id in wf.$3)
                      if (findTool(id) != null)
                        OutlinedButton.icon(
                          onPressed: () => _openTool(id),
                          icon: Icon(findTool(id)!.icon, size: 14),
                          label: Text(findTool(id)!.name, style: const TextStyle(fontSize: 12)),
                        ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildDrawer() {
    final p = CanonScope.of(context);
    final q = _drawerSearch.trim().toLowerCase();
    final filtered = q.isEmpty
        ? const <ToolDef>[]
        : kTools.where((t) => t.name.toLowerCase().contains(q) || t.desc.toLowerCase().contains(q)).toList();

    return Drawer(
      backgroundColor: p.muted,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: SafeArea(
        child: Column(
          children: [
            InkWell(
              onTap: () {
                _openHome();
                Navigator.of(context).pop();
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.border))),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('fahmtools', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic, color: p.fg)),
                          Text('indie tools · v1.3.0', style: TextStyle(fontFamily: 'monospace', fontSize: 11, color: p.mutedFg)),
                        ],
                      ),
                    ),
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(color: const Color(0xFF141C28), border: Border.all(color: p.primary, width: 2)),
                      child: Image.asset('assets/mascot.jpg', fit: BoxFit.cover),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: TextField(
                decoration: const InputDecoration(hintText: 'Search tools...', prefixIcon: Icon(Icons.search, size: 18)),
                onChanged: (v) => setState(() => _drawerSearch = v),
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  if (q.isNotEmpty) ...[
                    for (final t in filtered)
                      ListTile(
                        dense: true,
                        leading: Icon(t.icon, size: 18, color: p.primary),
                        title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        onTap: () {
                          _openTool(t.id);
                          Navigator.of(context).pop();
                        },
                      ),
                  ] else ...[
                    ListTile(
                      dense: true,
                      selected: _route == AppRouteKind.home,
                      selectedTileColor: p.primary,
                      selectedColor: p.primaryFg,
                      leading: const Icon(Icons.home_outlined, size: 18),
                      title: const Text('Home', style: TextStyle(fontWeight: FontWeight.w700)),
                      onTap: () {
                        _openHome();
                        Navigator.of(context).pop();
                      },
                    ),
                    for (final cat in kCategories)
                      ExpansionTile(
                        leading: Icon(cat.icon, size: 18, color: p.primary),
                        title: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        children: [
                          for (final t in kTools.where((x) => x.categoryId == cat.id))
                            ListTile(
                              dense: true,
                              selected: _route == AppRouteKind.tool && _toolId == t.id,
                              selectedTileColor: p.primary,
                              selectedColor: p.primaryFg,
                              contentPadding: const EdgeInsets.only(left: 44, right: 16),
                              title: Text(t.name),
                              onTap: () {
                                _openTool(t.id);
                                Navigator.of(context).pop();
                              },
                            ),
                        ],
                      ),
                  ],
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(border: Border(top: BorderSide(color: p.border))),
              child: Column(
                children: [
                  ListTile(
                    dense: true,
                    leading: Icon(Icons.alt_route, size: 18, color: p.primary),
                    title: const Text('Workflows'),
                    onTap: () {
                      setState(() => _route = AppRouteKind.workflows);
                      Navigator.of(context).pop();
                    },
                  ),
                  ListTile(
                    dense: true,
                    leading: Icon(Icons.settings_outlined, size: 18, color: p.primary),
                    title: const Text('Settings'),
                    onTap: () {
                      Navigator.of(context).pop();
                      _openSettingsDialog();
                    },
                  ),
                  ListTile(
                    dense: true,
                    leading: Icon(Icons.shield_outlined, size: 18, color: p.primary),
                    title: const Text('Privacy'),
                    onTap: () {
                      Navigator.of(context).pop();
                      _openInfoDialog('Privacy', 'Every calculation, hash, QR code, barcode, password, and JSON document runs 100% offline inside your device. Zero tracking, zero accounts, zero servers.');
                    },
                  ),
                  ListTile(
                    dense: true,
                    leading: Icon(Icons.info_outline, size: 18, color: p.primary),
                    title: const Text('About'),
                    onTap: () {
                      Navigator.of(context).pop();
                      _openInfoDialog('About fahmtools', 'fahmtools v2.0.0 — full offline-first toolkit by fahm-codes. All 108 / 108 tools live natively on Android across all 12 categories, with 4 Font Styles (including Pixel) and 7 Colour Themes.');
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final currentTool = _route == AppRouteKind.tool && _toolId != null ? findTool(_toolId!) : null;
    final title = _route == AppRouteKind.home
        ? 'fahmtools'
        : (_route == AppRouteKind.workflows ? 'Workflows' : (currentTool?.name ?? 'Tool'));
    final bodyKey = ValueKey('${_route.name}:${_toolId ?? ''}');
    final bodyWidget = _route == AppRouteKind.home
        ? _buildHome()
        : (_route == AppRouteKind.workflows ? _buildWorkflows() : _buildToolBody(_toolId!));

    return Scaffold(
      backgroundColor: p.bg,
      drawer: _buildDrawer(),
      appBar: AppBar(
        titleSpacing: 4,
        title: Row(
          children: [
            if (currentTool != null) ...[
              Icon(currentTool.icon, size: 18, color: p.primary),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontStyle: _route == AppRouteKind.home ? FontStyle.italic : FontStyle.normal,
                  fontSize: 20,
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (currentTool != null)
            CanonStarButton(
              starred: widget.starred.contains(currentTool.id),
              onTap: () => widget.onToggleStar(currentTool.id),
              size: 22,
            ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: _openSettingsDialog,
          ),
          IconButton(
            tooltip: 'Toggle theme',
            icon: Icon(widget.isDark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined),
            onPressed: widget.onToggleDark,
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: CanonCurves.base,
        switchInCurve: CanonCurves.ease,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.025),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        ),
        child: KeyedSubtree(key: bodyKey, child: bodyWidget),
      ),
    );
  }
}
