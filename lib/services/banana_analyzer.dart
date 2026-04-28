import 'dart:math' as math;
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import '../models/prediction_result.dart';

class BananaAnalyzer {
  // --- HSV Thresholds (skala OpenCV: H 0-179, S 0-255, V 0-255) ---
  static const _spotHMin   = 5.0;
  static const _spotHMax   = 18.0;
  static const _spotSMin   = 50.0;
  static const _spotVMin   = 20.0;
  static const _spotVMax   = 160.0;

  static const _bananaHMin = 15.0;
  static const _bananaHMax = 40.0;
  static const _bananaSMin = 60.0;
  static const _bananaVMin = 60.0;

  static const int _targetW = 640;
  static const int _targetH = 360;

  // === ENTRY POINT ===
  static Future<PredictionResult> analyze({
    required Uint8List imageBytes,
    required String    imagePath,
  }) async {
    final original = img.decodeImage(imageBytes);
    if (original == null) throw Exception('Gagal mendekode gambar.');

    final resized = img.copyResize(
      original,
      width: _targetW, height: _targetH,
      interpolation: img.Interpolation.linear,
    );
    final blurred = img.gaussianBlur(resized, radius: 3);

    final analysisResult = _analyzeAndVisualize(blurred);

    return PredictionResult.fromAnalysis(
      densityPct:         analysisResult.densityPct,
      capturedAt:         DateTime.now(),
      imagePath:          imagePath,
      visualizationBytes: analysisResult.visualizationBytes,
      bananaPixels:       analysisResult.bananaPixels,
      spotPixels:         analysisResult.spotPixels,
    );
  }

  // Satu-Pass: Hitung Densitas + Heatmap Overlay
  static _AnalysisData _analyzeAndVisualize(img.Image source) {
    final w = source.width;
    final h = source.height;

    final vizImage = img.Image.from(source);

    int bananaCount = 0;
    int spotsCount  = 0;

    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final pixel = source.getPixel(x, y);
        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();

        final hsv = _rgbToHsvOpenCV(r, g, b);
        final hv  = hsv[0];
        final sv  = hsv[1];
        final vv  = hsv[2];

        final isSpot = hv >= _spotHMin && hv <= _spotHMax &&
                       sv >= _spotSMin && sv <= 255.0     &&
                       vv >= _spotVMin && vv <= _spotVMax;

        final isBanana = hv >= _bananaHMin && hv <= _bananaHMax &&
                         sv >= _bananaSMin && sv <= 255.0       &&
                         vv >= _bananaVMin && vv <= 255.0;

        if (isSpot) {
          spotsCount++;
          // Overlay Merah-Oranye: Bintik
          final nr = math.min(255, (r * 0.2 + 230 * 0.8).round());
          final ng = (g * 0.2 + 55  * 0.8).round();
          final nb = (b * 0.2 + 25  * 0.8).round();
          vizImage.setPixelRgb(x, y, nr, ng, nb);
        } else if (isBanana) {
          bananaCount++;
          // Overlay Hijau: Area Pisang Bersih
          final nr = (r * 0.82 + 50  * 0.18).round();
          final ng = math.min(255, (g * 0.82 + 190 * 0.18).round());
          final nb = (b * 0.82 + 80  * 0.18).round();
          vizImage.setPixelRgb(x, y, nr, ng, nb);
        } else {
          // Background: Redupkan
          vizImage.setPixelRgb(
            x, y,
            (r * 0.22).round(),
            (g * 0.22).round(),
            (b * 0.22).round(),
          );
        }
      }
    }

    final totalSilhouette = bananaCount + spotsCount;
    final density = totalSilhouette == 0
        ? 0.0
        : (spotsCount / totalSilhouette * 100.0).clamp(0.0, 100.0);

    final vizBytes = Uint8List.fromList(img.encodePng(vizImage));

    return _AnalysisData(
      densityPct:         density,
      bananaPixels:       bananaCount,
      spotPixels:         spotsCount,
      visualizationBytes: vizBytes,
    );
  }

  // RGB → HSV (Skala OpenCV)
  static List<double> _rgbToHsvOpenCV(int r, int g, int b) {
    final rn = r / 255.0;
    final gn = g / 255.0;
    final bn = b / 255.0;

    final cmax  = math.max(rn, math.max(gn, bn));
    final cmin  = math.min(rn, math.min(gn, bn));
    final delta = cmax - cmin;

    double h = 0.0;
    if (delta > 0) {
      if (cmax == rn)      h = 60.0 * (((gn - bn) / delta) % 6);
      else if (cmax == gn) h = 60.0 * (((bn - rn) / delta) + 2);
      else                 h = 60.0 * (((rn - gn) / delta) + 4);
    }
    if (h < 0) h += 360.0;

    final s = cmax == 0 ? 0.0 : delta / cmax;
    return [h / 2.0, s * 255.0, cmax * 255.0];
  }
}

class _AnalysisData {
  final double    densityPct;
  final int       bananaPixels;
  final int       spotPixels;
  final Uint8List visualizationBytes;

  const _AnalysisData({
    required this.densityPct,
    required this.bananaPixels,
    required this.spotPixels,
    required this.visualizationBytes,
  });
}
