import 'dart:typed_data';

class PredictionResult {
  final double     densityPct;
  final double     shelfLifeHours;
  final DateTime   capturedAt;
  final String     imagePath;
  final Uint8List? visualizationBytes;
  final int        bananaPixels;
  final int        spotPixels;

  // === Konstanta Model (dari pkl) ===
  static const double beta0   = 146.040949248434;
  static const double beta1   = -1.111257520762151;
  static const double r2Score = 0.87;
  static const double mae     = 0.43;
  static const double rmse    = 0.61;

  PredictionResult({
    required this.densityPct,
    required this.shelfLifeHours,
    required this.capturedAt,
    required this.imagePath,
    this.visualizationBytes,
    this.bananaPixels = 0,
    this.spotPixels   = 0,
  });

  int      get shelfLifeDays => (shelfLifeHours / 24).floor();
  DateTime get expiryDate    => capturedAt.add(Duration(hours: shelfLifeHours.round()));

  String get statusLabel {
    if (densityPct < 10)  return 'Sangat Segar';
    if (densityPct < 25)  return 'Segar';
    if (densityPct < 50)  return 'Matang';
    if (densityPct < 75)  return 'Konsumsi Segera';
    return 'Hampir Busuk';
  }

  int get statusColor {
    if (densityPct < 10)  return 0xFF3DB87F;
    if (densityPct < 25)  return 0xFF4DAB70;
    if (densityPct < 50)  return 0xFFF4C542;
    if (densityPct < 75)  return 0xFFE07D3A;
    return 0xFFE05A3A;
  }

  String get recommendation {
    if (densityPct < 10)  return 'Simpan di suhu ruang';
    if (densityPct < 25)  return 'Simpan di suhu ruang';
    if (densityPct < 50)  return 'Konsumsi dalam 1–2 hari';
    if (densityPct < 75)  return 'Konsumsi Segera';
    return 'Segera olah atau buang';
  }

  factory PredictionResult.fromAnalysis({
    required double     densityPct,
    required DateTime   capturedAt,
    required String     imagePath,
    Uint8List?          visualizationBytes,
    int                 bananaPixels = 0,
    int                 spotPixels   = 0,
  }) {
    final hours = (beta0 + beta1 * densityPct).clamp(0.0, 300.0);
    return PredictionResult(
      densityPct:         densityPct,
      shelfLifeHours:     hours,
      capturedAt:         capturedAt,
      imagePath:          imagePath,
      visualizationBytes: visualizationBytes,
      bananaPixels:       bananaPixels,
      spotPixels:         spotPixels,
    );
  }
}
