import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MobileAds.instance.initialize();
  runApp(const FilmFootageCalculatorApp());
}

class FilmFootageCalculatorApp extends StatelessWidget {
  const FilmFootageCalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Film Footage Calculator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF111111),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD0A85C),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1C1C1C),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF3A3A3A)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFD0A85C), width: 1.4),
          ),
          labelStyle: const TextStyle(color: Color(0xFFE0E0E0)),
        ),
      ),
      home: const FilmCalculatorScreen(),
    );
  }
}

enum FilmFormat {
  regular8,
  super8,
  mm16,
  mm35,
  vista35_8perf,
  mm65_5perf,
  mm70_5perf,
  imax70_15perf,
}

enum LengthUnit {
  feet,
  meters,
}

enum PerfType {
  none,
  perf1,
  perf2,
  perf3,
  perf4,
}

class FilmCalculatorScreen extends StatefulWidget {
  const FilmCalculatorScreen({super.key});

  @override
  State<FilmCalculatorScreen> createState() => _FilmCalculatorScreenState();
}

class _FilmCalculatorScreenState extends State<FilmCalculatorScreen> {
  static const String _androidTestBannerId =
      'ca-app-pub-4116649081202292/9142929862';
  static const String _iosTestBannerId =
      'ca-app-pub-4116649081202292/2289887498';

  FilmFormat _selectedFormat = FilmFormat.mm16;
  int _selectedFps = 24;
  PerfType _selectedPerf = PerfType.perf1;
  LengthUnit _selectedUnit = LengthUnit.feet;

  final TextEditingController _lengthController = TextEditingController();

  double? _totalFrames;
  double? _totalSeconds;
  String? _runtimeFormatted;

  BannerAd? _bannerAd;
  bool _bannerLoaded = false;

  final List<int> _fpsOptions = const [8, 12, 16, 18, 24, 25, 30];

  String get _bannerUnitId {
    if (Platform.isAndroid) return _androidTestBannerId;
    if (Platform.isIOS) return _iosTestBannerId;
    throw UnsupportedError('Unsupported platform for banner ads');
  }

  @override
  void initState() {
    super.initState();
    _loadBanner();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _lengthController.dispose();
    super.dispose();
  }

  void _loadBanner() {
    _bannerAd = BannerAd(
      adUnitId: _bannerUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) return;
          setState(() {
            _bannerLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          _bannerAd = null;
          _bannerLoaded = false;
          debugPrint('Banner failed to load: $error');
        },
      ),
    )..load();
  }

  bool get _usesPerfSelector {
    return _selectedFormat == FilmFormat.mm16 ||
        _selectedFormat == FilmFormat.mm35;
  }

  List<PerfType> get _availablePerfOptions {
    switch (_selectedFormat) {
      case FilmFormat.regular8:
      case FilmFormat.super8:
      case FilmFormat.vista35_8perf:
      case FilmFormat.mm65_5perf:
      case FilmFormat.mm70_5perf:
      case FilmFormat.imax70_15perf:
        return const [PerfType.none];
      case FilmFormat.mm16:
        return const [PerfType.perf1];
      case FilmFormat.mm35:
        return const [PerfType.perf2, PerfType.perf3, PerfType.perf4];
    }
  }

  String _formatLabel(FilmFormat format) {
    switch (format) {
      case FilmFormat.regular8:
        return '8mm';
      case FilmFormat.super8:
        return 'Super 8';
      case FilmFormat.mm16:
        return '16mm';
      case FilmFormat.mm35:
        return '35mm';
      case FilmFormat.vista35_8perf:
        return '35mm VistaVision (8 perf)';
      case FilmFormat.mm65_5perf:
        return '65mm (5 perf)';
      case FilmFormat.mm70_5perf:
        return '70mm (5 perf)';
      case FilmFormat.imax70_15perf:
        return '70mm IMAX (15 perf)';
    }
  }

  String _perfLabel(PerfType perf) {
    switch (perf) {
      case PerfType.none:
        return 'N/A';
      case PerfType.perf1:
        return '1 perf';
      case PerfType.perf2:
        return '2 perf';
      case PerfType.perf3:
        return '3 perf';
      case PerfType.perf4:
        return '4 perf';
    }
  }

  String _unitLabel(LengthUnit unit) {
    switch (unit) {
      case LengthUnit.feet:
        return 'Feet';
      case LengthUnit.meters:
        return 'Meters';
    }
  }

  double _framesPerFoot(FilmFormat format, PerfType perf) {
    switch (format) {
      case FilmFormat.regular8:
        return 80.0;
      case FilmFormat.super8:
        return 72.0;
      case FilmFormat.mm16:
        return 40.0;
      case FilmFormat.mm35:
        switch (perf) {
          case PerfType.perf2:
            return 32.0;
          case PerfType.perf3:
            return 21.3333333333;
          case PerfType.perf4:
            return 16.0;
          case PerfType.none:
          case PerfType.perf1:
            return 16.0;
        }
      case FilmFormat.vista35_8perf:
        return 8.0;
      case FilmFormat.mm65_5perf:
        return 12.8;
      case FilmFormat.mm70_5perf:
        return 12.8;
      case FilmFormat.imax70_15perf:
        return 5.3333333333;
    }
  }

  void _onFormatChanged(FilmFormat? value) {
    if (value == null) return;

    setState(() {
      _selectedFormat = value;
      final perfOptions = _availablePerfOptions;
      if (!perfOptions.contains(_selectedPerf)) {
        _selectedPerf = perfOptions.first;
      }
    });
  }

  void _calculate() {
    final raw = _lengthController.text.trim().replaceAll(',', '.');
    final lengthValue = double.tryParse(raw);

    if (lengthValue == null || lengthValue <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid film length greater than zero.'),
        ),
      );
      return;
    }

    final lengthInFeet = _selectedUnit == LengthUnit.feet
        ? lengthValue
        : lengthValue * 3.28084;

    final framesPerFoot = _framesPerFoot(_selectedFormat, _selectedPerf);
    final totalFrames = lengthInFeet * framesPerFoot;
    final totalSeconds = totalFrames / _selectedFps;
    final runtimeFormatted = _formatDuration(totalSeconds);

    setState(() {
      _totalFrames = totalFrames;
      _totalSeconds = totalSeconds;
      _runtimeFormatted = runtimeFormatted;
    });
  }

  void _reset() {
    setState(() {
      _selectedFormat = FilmFormat.mm16;
      _selectedFps = 24;
      _selectedPerf = PerfType.perf1;
      _selectedUnit = LengthUnit.feet;
      _lengthController.clear();
      _totalFrames = null;
      _totalSeconds = null;
      _runtimeFormatted = null;
    });
  }

  String _formatDuration(double seconds) {
    final total = seconds.round();
    final hours = total ~/ 3600;
    final minutes = (total % 3600) ~/ 60;
    final secs = total % 60;

    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(hours)}:${two(minutes)}:${two(secs)}';
  }

  @override
  Widget build(BuildContext context) {
    final showPerf = _usesPerfSelector;

    return Scaffold(
      bottomNavigationBar: _bannerLoaded && _bannerAd != null
          ? SafeArea(
        top: false,
        child: SizedBox(
          height: _bannerAd!.size.height.toDouble(),
          child: AdWidget(ad: _bannerAd!),
        ),
      )
          : null,
      appBar: AppBar(
        title: const Text('Film Footage Calculator'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SectionCard(
              title: 'Input',
              child: Column(
                children: [
                  DropdownButtonFormField<FilmFormat>(
                    value: _selectedFormat,
                    decoration: const InputDecoration(
                      labelText: 'Format',
                    ),
                    items: FilmFormat.values
                        .map(
                          (format) => DropdownMenuItem(
                        value: format,
                        child: Text(_formatLabel(format)),
                      ),
                    )
                        .toList(),
                    onChanged: _onFormatChanged,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<int>(
                    value: _selectedFps,
                    decoration: const InputDecoration(
                      labelText: 'FPS',
                    ),
                    items: _fpsOptions
                        .map(
                          (fps) => DropdownMenuItem(
                        value: fps,
                        child: Text('$fps fps'),
                      ),
                    )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _selectedFps = value;
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  if (showPerf)
                    DropdownButtonFormField<PerfType>(
                      value: _selectedPerf,
                      decoration: const InputDecoration(
                        labelText: 'Perf',
                      ),
                      items: _availablePerfOptions
                          .map(
                            (perf) => DropdownMenuItem(
                          value: perf,
                          child: Text(_perfLabel(perf)),
                        ),
                      )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          _selectedPerf = value;
                        });
                      },
                    ),
                  if (showPerf) const SizedBox(height: 14),
                  TextField(
                    controller: _lengthController,
                    keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9\.,]')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Length (${_unitLabel(_selectedUnit)})',
                    ),
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<LengthUnit>(
                    segments: const [
                      ButtonSegment(
                        value: LengthUnit.feet,
                        label: Text('Feet'),
                      ),
                      ButtonSegment(
                        value: LengthUnit.meters,
                        label: Text('Meters'),
                      ),
                    ],
                    selected: {_selectedUnit},
                    onSelectionChanged: (selection) {
                      setState(() {
                        _selectedUnit = selection.first;
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _calculate,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Calculate'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _reset,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Reset'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Results',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ResultRow(
                    label: 'Total frames',
                    value: _totalFrames == null
                        ? '—'
                        : _totalFrames!.round().toString(),
                  ),
                  const SizedBox(height: 12),
                  _ResultRow(
                    label: 'Runtime',
                    value: _runtimeFormatted ?? '—',
                  ),
                  const SizedBox(height: 12),
                  _ResultRow(
                    label: 'Total seconds',
                    value: _totalSeconds == null
                        ? '—'
                        : _totalSeconds!.toStringAsFixed(2),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Calculations use precise frame-per-foot values. Some online calculators use rounded industry reference values, so minor differences are normal.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Reference',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('8mm: 80 frames/ft'),
                  SizedBox(height: 6),
                  Text('Super 8: 72 frames/ft'),
                  SizedBox(height: 6),
                  Text('16mm (1 perf): 40 frames/ft'),
                  SizedBox(height: 6),
                  Text('35mm (2 perf): 32 frames/ft'),
                  SizedBox(height: 6),
                  Text('35mm (3 perf): 21.33 frames/ft'),
                  SizedBox(height: 6),
                  Text('35mm (4 perf): 16 frames/ft'),
                  SizedBox(height: 6),
                  Text('35mm VistaVision (8 perf): 8 frames/ft'),
                  SizedBox(height: 6),
                  Text('65mm (5 perf): 12.8 frames/ft'),
                  SizedBox(height: 6),
                  Text('70mm (5 perf): 12.8 frames/ft'),
                  SizedBox(height: 6),
                  Text('70mm IMAX (15 perf): 5.33 frames/ft'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF171717),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFF2C2C2C)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  final String label;
  final String value;

  const _ResultRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final valueStyle = Theme.of(context).textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w800,
      color: const Color(0xFFD0A85C),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Text(value, style: valueStyle),
      ],
    );
  }
}