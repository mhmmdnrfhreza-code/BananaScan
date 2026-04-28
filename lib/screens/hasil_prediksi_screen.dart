import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../models/prediction_result.dart';
import '../services/share_service.dart';

class HasilPrediksiScreen extends StatefulWidget {
  final PredictionResult result;
  final File             imageFile;

  const HasilPrediksiScreen({super.key, required this.result, required this.imageFile});

  @override
  State<HasilPrediksiScreen> createState() => _HasilPrediksiScreenState();
}

class _HasilPrediksiScreenState extends State<HasilPrediksiScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _aniCtrl;
  late final Animation<double>   _fadeAnim;
  late final Animation<Offset>   _slideAnim;
  late final Animation<double>   _scaleAnim;
  late final Animation<double>   _barAnim;

  int _vizTab = 0; // 0 = Asli, 1 = Heatmap

  @override
  void initState() {
    super.initState();
    _aniCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim  = CurvedAnimation(parent: _aniCtrl, curve: const Interval(0.0, 0.6, curve: Curves.easeOut));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _aniCtrl, curve: Curves.easeOut));
    _scaleAnim = Tween<double>(begin: 0.92, end: 1.0)
        .animate(CurvedAnimation(parent: _aniCtrl, curve: Curves.easeOut));
    _barAnim   = CurvedAnimation(parent: _aniCtrl, curve: const Interval(0.3, 1.0, curve: Curves.easeOut));
    _aniCtrl.forward();
  }

  @override
  void dispose() { _aniCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: Column(children: [
                    _buildHeroCard(),
                    const SizedBox(height: 16),
                    _buildVisualizationCard(),
                    const SizedBox(height: 16),
                    _buildDensityCard(),
                    const SizedBox(height: 16),
                    _buildShelfLifeCard(),
                    const SizedBox(height: 16),
                    _buildMetricsRow(),
                    const SizedBox(height: 24),
                  ]),
                ),
              ),
            ),
          ),
          _buildBottomBar(),
        ]),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.background,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        color: AppTheme.textPrimary,
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text('Hasil Prediksi',
          style: TextStyle(color: AppTheme.textPrimary, fontSize: 18,
              fontWeight: FontWeight.w600, letterSpacing: -0.5)),
      actions: [
        TextButton.icon(
          onPressed: () => ShareService.showShareSheet(
            context:   context,
            result:    widget.result,
            imageFile: widget.imageFile,
          ),
          icon:  const Icon(Icons.share_rounded, size: 16),
          label: const Text('Bagikan', style: TextStyle(fontSize: 13)),
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.primaryLight,
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
        ),
      ],
    );
  }

  // ── Hero Card ──
  Widget _buildHeroCard() {
    final dateStr    = DateFormat('d MMMM yyyy, HH:mm', 'id_ID').format(widget.result.capturedAt);
    final statusColor = Color(widget.result.statusColor);

    return ScaleTransition(
      scale: _scaleAnim,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard, borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.surfaceBorder),
        ),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.file(widget.imageFile, width: 70, height: 70, fit: BoxFit.cover),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Pisang Cavendish',
                  style: TextStyle(color: AppTheme.textPrimary, fontSize: 17,
                      fontWeight: FontWeight.w700, letterSpacing: -0.4)),
              const SizedBox(height: 3),
              Text(dateStr, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor.withOpacity(0.35)),
                ),
                child: Text(widget.result.statusLabel,
                    style: TextStyle(color: statusColor, fontSize: 11,
                        fontWeight: FontWeight.w700, letterSpacing: 0.3)),
              ),
            ],
          )),
        ]),
      ),
    );
  }

  // ── Visualization Card (Asli vs Heatmap) ──
  Widget _buildVisualizationCard() {
    final hasViz = widget.result.visualizationBytes != null;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(children: [
              const Icon(Icons.remove_red_eye_rounded, color: AppTheme.textSecondary, size: 15),
              const SizedBox(width: 8),
              const Text('Visualisasi Deteksi',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 12,
                      fontWeight: FontWeight.w600, letterSpacing: 0.5)),
              const Spacer(),
              if (hasViz) _VizTabToggle(selected: _vizTab, onChanged: (i) => setState(() => _vizTab = i)),
            ]),
          ),

          // Gambar — Gunakan AspectRatio Agar Tidak Ter-Crop
          ClipRRect(
            borderRadius: const BorderRadius.only(
              bottomLeft:  Radius.circular(19),
              bottomRight: Radius.circular(19),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: _vizTab == 0 || !hasViz
                  ? Image.file(
                      widget.imageFile,
                      key: const ValueKey('original'),
                      width: double.infinity,
                      fit: BoxFit.contain,       // ← contain agar tidak crop
                    )
                  : Image.memory(
                      widget.result.visualizationBytes!,
                      key: const ValueKey('heatmap'),
                      width: double.infinity,
                      fit: BoxFit.contain,       // ← contain agar tidak crop
                    ),
            ),
          ),

          if (hasViz && _vizTab == 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Row(children: [
                _LegendDot(color: const Color(0xFFE63719), label: 'Bintik'),
                const SizedBox(width: 14),
                _LegendDot(color: const Color(0xFF4DAB70), label: 'Area Pisang'),
                const SizedBox(width: 14),
                _LegendDot(color: const Color(0xFF243028), label: 'Background'),
                const Spacer(),
                Text('${widget.result.spotPixels} spot px',
                    style: const TextStyle(color: AppTheme.textHint, fontSize: 11)),
              ]),
            )
          else
            const SizedBox(height: 14),
        ],
      ),
    );
  }

  // ── Density Card ──
  Widget _buildDensityCard() {
    final density     = widget.result.densityPct;
    final barFraction = (density / 100.0).clamp(0.0, 1.0);
    final barColor    = Color(widget.result.statusColor);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.grain_rounded, color: AppTheme.textSecondary, size: 15),
          SizedBox(width: 8),
          Text('Densitas Bintik (D%)',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12,
                  fontWeight: FontWeight.w600, letterSpacing: 0.5)),
        ]),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${density.toStringAsFixed(1)}%',
              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 42,
                  fontWeight: FontWeight.w800, letterSpacing: -2, height: 1)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: AppTheme.surfaceBorder, borderRadius: BorderRadius.circular(8)),
            child: const Text('β₀ + β₁×X',
                style: TextStyle(color: AppTheme.textSecondary, fontFamily: 'monospace', fontSize: 11)),
          ),
        ]),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Stack(children: [
            Container(height: 8, color: AppTheme.surfaceBorder),
            AnimatedBuilder(
              animation: _barAnim,
              builder: (_, __) => FractionallySizedBox(
                widthFactor: barFraction * _barAnim.value,
                child: Container(height: 8,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [AppTheme.primaryLight, barColor]),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 6),
        const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('0% Segar',   style: TextStyle(color: AppTheme.textHint, fontSize: 11)),
          Text('100% Busuk', style: TextStyle(color: AppTheme.textHint, fontSize: 11)),
        ]),
      ]),
    );
  }

  // ── Shelf Life Card ──
  Widget _buildShelfLifeCard() {
    final days   = widget.result.shelfLifeDays;
    final hours  = widget.result.shelfLifeHours;
    final expiry = DateFormat('~d MMMM yyyy', 'id_ID').format(widget.result.expiryDate);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.schedule_rounded, color: AppTheme.textSecondary, size: 15),
          SizedBox(width: 8),
          Text('Sisa Masa Simpan',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12,
                  fontWeight: FontWeight.w600, letterSpacing: 0.5)),
        ]),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('$days', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 56,
              fontWeight: FontWeight.w800, letterSpacing: -3, height: 1)),
          const SizedBox(width: 6),
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('hari', style: TextStyle(color: AppTheme.textSecondary,
                fontSize: 20, fontWeight: FontWeight.w500)),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.primary.withOpacity(0.25)),
            ),
            child: Text(widget.result.recommendation,
                style: const TextStyle(color: AppTheme.primaryLight,
                    fontSize: 11, fontWeight: FontWeight.w600)),
          ),
        ]),
        const SizedBox(height: 4),
        Text('Perkiraan habis: $expiry',
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
        const SizedBox(height: 4),
        Text('Setara ${hours.toStringAsFixed(1)} jam',
            style: const TextStyle(color: AppTheme.textHint, fontSize: 12)),
      ]),
    );
  }

  // ── Metrics Row ──
  Widget _buildMetricsRow() {
    return Row(children: [
      Expanded(child: _MetricTile(label: 'R²',   value: PredictionResult.r2Score.toStringAsFixed(2),      desc: 'Akurasi Model',  color: AppTheme.accent)),
      const SizedBox(width: 10),
      Expanded(child: _MetricTile(label: 'MAE',  value: '±${PredictionResult.mae.toStringAsFixed(2)} hr', desc: 'Rata-rata Error', color: AppTheme.accentWarm)),
      const SizedBox(width: 10),
      Expanded(child: _MetricTile(label: 'RMSE', value: '${PredictionResult.rmse.toStringAsFixed(2)} hr', desc: 'Std. Error',      color: AppTheme.textSecondary)),
    ]);
  }

  // ── Bottom Bar ──
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      decoration: BoxDecoration(
        color: AppTheme.background,
        border: Border(top: BorderSide(color: AppTheme.surfaceBorder)),
      ),
      child: SizedBox(
        width: double.infinity, height: 52,
        child: ElevatedButton.icon(
          onPressed: () => Navigator.pop(context),
          icon:  const Icon(Icons.refresh_rounded, size: 20),
          label: const Text('Analisis Ulang',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primary, foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 0,
          ),
        ),
      ),
    );
  }
}

// ── Tab Toggle ──
class _VizTabToggle extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;
  const _VizTabToggle({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: AppTheme.surfaceBorder, borderRadius: BorderRadius.circular(10)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _tab(0, 'Asli',    Icons.image_rounded),
        _tab(1, 'Heatmap', Icons.blur_on_rounded),
      ]),
    );
  }

  Widget _tab(int idx, String label, IconData icon) {
    final active = selected == idx;
    return GestureDetector(
      onTap: () => onChanged(idx),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppTheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 12, color: active ? Colors.white : AppTheme.textHint),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
              color: active ? Colors.white : AppTheme.textHint)),
        ]),
      ),
    );
  }
}

// ── Legend Dot ──
class _LegendDot extends StatelessWidget {
  final Color color; final String label;
  const _LegendDot({required this.color, required this.label});
  @override
  Widget build(BuildContext context) => Row(children: [
    Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 5),
    Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
  ]);
}

// ── Metric Tile ──
class _MetricTile extends StatelessWidget {
  final String label, value, desc; final Color color;
  const _MetricTile({required this.label, required this.value, required this.desc, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppTheme.surfaceCard, borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppTheme.surfaceBorder),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
      const SizedBox(height: 2),
      Text(desc,  style: const TextStyle(color: AppTheme.textHint, fontSize: 10)),
    ]),
  );
}
