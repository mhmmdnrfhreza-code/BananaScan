import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../theme/app_theme.dart';
import '../services/banana_analyzer.dart';
import 'hasil_prediksi_screen.dart';

class AnalisisCitraScreen extends StatefulWidget {
  const AnalisisCitraScreen({super.key});

  @override
  State<AnalisisCitraScreen> createState() => _AnalisisCitraScreenState();
}

class _AnalisisCitraScreenState extends State<AnalisisCitraScreen>
    with TickerProviderStateMixin {
  File? _selectedImage;
  bool  _isAnalyzing = false;

  late final AnimationController _pulseCtrl;
  late final Animation<double>   _pulseAnim;
  late final AnimationController _scanLineCtrl;
  late final Animation<double>   _scanLineAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.6, end: 1.0)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _scanLineCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2));
    _scanLineAnim = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _scanLineCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _scanLineCtrl.dispose();
    super.dispose();
  }

  // ── Pick Image Konfirmasi Jika Gambar Sudah Ada ──
  Future<void> _pickImage(ImageSource source) async {
    if (_selectedImage != null) {
      final confirmed = await _showConfirmDialog(
        icon:    Icons.swap_horiz_rounded,
        iconColor: AppTheme.primaryLight,
        title:   'Ganti Gambar?',
        message: 'Gambar saat ini akan diganti.',
        confirmLabel: 'Ganti',
      );
      if (!confirmed) return;
    }

    try {
      if (source == ImageSource.camera) {
        final status = await Permission.camera.request();
        if (!status.isGranted) { _showPermissionDialog(); return; }
      }

      final xFile = await ImagePicker().pickImage(
        source: source, imageQuality: 90, maxWidth: 1280, maxHeight: 1280,
      );
      if (xFile == null) return;

      setState(() { _selectedImage = File(xFile.path); _isAnalyzing = false; });
    } catch (e) {
      _showError('Gagal memuat gambar: $e');
    }
  }

  // ── Hapus Gambar ──
  Future<void> _confirmClearImage() async {
    final confirmed = await _showConfirmDialog(
      icon:    Icons.delete_outline_rounded,
      iconColor: AppTheme.danger,
      title:   'Hapus Gambar?',
      message: 'Gambar saat ini akan dihapus.',
      confirmLabel: 'Hapus',
      confirmDanger: true,
    );
    if (confirmed) setState(() { _selectedImage = null; _isAnalyzing = false; });
  }

  // ── Dialog Konfirmasi Generik ──
  Future<bool> _showConfirmDialog({
    IconData? icon,
    Color?    iconColor,
    required String   title,
    required String   message,
    required String   confirmLabel,
    bool              confirmDanger = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [
       
          if (icon != null) ...[
            Icon(icon, color: iconColor, size: 18),
            const SizedBox(width: 8),
          ],
    
          Expanded(
            child: Text(title, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ]),
        content: Text(message, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: confirmDanger ? AppTheme.danger : AppTheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _analyzeImage() async {
    if (_selectedImage == null) return;
    setState(() => _isAnalyzing = true);
    _scanLineCtrl.repeat();

    try {
      final bytes  = await _selectedImage!.readAsBytes();
      final result = await BananaAnalyzer.analyze(
        imageBytes: bytes, imagePath: _selectedImage!.path,
      );

      if (!mounted) return;
      _scanLineCtrl.stop();

      await Navigator.of(context).push(PageRouteBuilder(
        pageBuilder:     (_, anim, __) => HasilPrediksiScreen(result: result, imageFile: _selectedImage!),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ));

      setState(() { _selectedImage = null; _isAnalyzing = false; });
      _scanLineCtrl.reset();
    } catch (e) {
      _scanLineCtrl.stop();
      setState(() => _isAnalyzing = false);
      _showError('Analisis gagal: $e');
    }
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Izin Kamera', style: TextStyle(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
        content: const Text('Aktifkan izin kamera di Pengaturan untuk melanjutkan.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: AppTheme.textSecondary))),
          ElevatedButton(
            onPressed: () { openAppSettings(); Navigator.pop(context); },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0),
            child: const Text('Pengaturan'),
          ),
        ],
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg), backgroundColor: AppTheme.danger,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: Column(children: [
          Expanded(child: _buildBody()),
          _buildBottomPanel(),
        ]),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.background,
      leading: const Padding(
        padding: EdgeInsets.only(left: 16),
        child: Icon(Icons.eco_rounded, color: AppTheme.primaryLight, size: 26),
      ),
      title: const Text('Analisis Citra',
          style: TextStyle(color: AppTheme.textPrimary, fontSize: 18,
              fontWeight: FontWeight.w600, letterSpacing: -0.5)),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 16),
          decoration: BoxDecoration(color: AppTheme.surfaceCard,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.surfaceBorder)),
          child: IconButton(
            icon: const Icon(Icons.info_outline_rounded, size: 20),
            color: AppTheme.textSecondary, onPressed: _showInfoDialog,
            padding: const EdgeInsets.all(8), constraints: const BoxConstraints(),
          ),
        ),
      ],
    );
  }

  Widget _buildBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(children: [
        const SizedBox(height: 20),
        _buildViewfinder(),
        const SizedBox(height: 24),
      ]),
    );
  }

  Widget _buildViewfinder() {
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Container(
        decoration: BoxDecoration(color: AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.surfaceBorder)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: Stack(fit: StackFit.expand, children: [
            if (_selectedImage != null)
              Image.file(_selectedImage!, fit: BoxFit.cover)
            else
              _buildPlaceholder(),
            _buildCornerBrackets(),
            if (_isAnalyzing) _buildScanLine(),
            if (_isAnalyzing) _buildAnalyzingOverlay(),
            // Tombol hapus
            if (_selectedImage != null && !_isAnalyzing)
              Positioned(
                top: 10, right: 10,
                child: GestureDetector(
                  onTap: _confirmClearImage,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.background.withOpacity(0.80),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.surfaceBorder),
                    ),
                    child: const Icon(Icons.close_rounded, color: AppTheme.danger, size: 18),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedBuilder(
          animation: _pulseAnim,
          builder: (_, __) => Opacity(
            opacity: _pulseAnim.value,
            child: Container(
              width: 72, height: 72,
              decoration: BoxDecoration(color: AppTheme.surfaceBorder,
                  borderRadius: BorderRadius.circular(16)),
              child: const Icon(Icons.camera_alt_outlined, color: AppTheme.textHint, size: 32),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Posisikan pisang di bingkai',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 14, fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        const Text('Analisis dilakukan secara lokal',
            style: TextStyle(color: AppTheme.textHint, fontSize: 12)),
      ],
    );
  }

  Widget _buildCornerBrackets() {
    return CustomPaint(
      painter: _CornerBracketPainter(
        color: _selectedImage != null ? AppTheme.primaryLight : AppTheme.textHint,
        strokeWidth: 3, cornerSize: 24, padding: 16,
      ),
    );
  }

  Widget _buildScanLine() {
    return AnimatedBuilder(
      animation: _scanLineAnim,
      builder: (_, __) => Positioned(
        top: 0, bottom: 0, left: 0, right: 0,
        child: FractionallySizedBox(
          heightFactor: _scanLineAnim.value,
          alignment: Alignment.topCenter,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: 2,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  AppTheme.primaryLight.withOpacity(0),
                  AppTheme.primaryLight,
                  AppTheme.primaryLight.withOpacity(0),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnalyzingOverlay() {
    return Container(
      color: AppTheme.background.withOpacity(0.55),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(width: 40, height: 40,
              child: CircularProgressIndicator(color: AppTheme.primaryLight, strokeWidth: 2.5)),
          SizedBox(height: 12),
          Text('Menganalisis citra...',
              style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
          SizedBox(height: 4),
          Text('Deteksi bintik HSV',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildBottomPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: AppTheme.background,
        border: Border(top: BorderSide(color: AppTheme.surfaceBorder, width: 1)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        _PrimaryButton(label: 'Ambil Foto', icon: Icons.camera_alt_rounded,
            onTap: _isAnalyzing ? null : () => _pickImage(ImageSource.camera)),
        const SizedBox(height: 10),
        _SecondaryButton(label: 'Pilih dari Galeri', icon: Icons.photo_library_rounded,
            onTap: _isAnalyzing ? null : () => _pickImage(ImageSource.gallery)),
        if (_selectedImage != null && !_isAnalyzing) ...[
          const SizedBox(height: 10),
          _AccentButton(label: 'Mulai Analisis', onTap: _analyzeImage),
        ],
        const SizedBox(height: 16),
        _TipsCard(
          text: _selectedImage != null
              ? 'Gambar siap dianalisis. Tekan ✕ untuk membatalkan.'
              : 'Gunakan cahaya yang cukup. Pastikan seluruh permukaan kulit pisang terlihat jelas.',
        ),
      ]),
    );
  }

  void _showInfoDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: AppTheme.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.science_rounded, color: AppTheme.primaryLight, size: 20),
            ),
            const SizedBox(width: 12),
            const Text('Tentang BananaScan',
                style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 16),
          const _InfoRow(icon: Icons.looks_one_rounded,  label: 'Segmentasi HSV',    desc: 'Deteksi bintik cokelat pada kulit pisang'),
          const SizedBox(height: 10),
          const _InfoRow(icon: Icons.looks_two_rounded,  label: 'Densitas Bintik',   desc: 'Rasio area bintik terhadap total buah'),
          const SizedBox(height: 10),
          const _InfoRow(icon: Icons.looks_3_rounded,    label: 'Regresi Linier',    desc: 'Prediksi masa simpan dari nilai D%'),
          const SizedBox(height: 10),
          const _InfoRow(icon: Icons.looks_4_rounded,    label: 'Visualisasi Heatmap', desc: 'Overlay hasil segmentasi HSV'),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppTheme.surfaceBorder, borderRadius: BorderRadius.circular(10)),
            child: const Text('Ŷ = β₀ + β₁ × D%\nβ₀ = 146.04  |  β₁ = −1.111  |  R² = 0.87',
                style: TextStyle(color: AppTheme.textSecondary, fontFamily: 'monospace', fontSize: 12, height: 1.6)),
          ),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }
}

// ── Painter ──
class _CornerBracketPainter extends CustomPainter {
  final Color color; final double strokeWidth, cornerSize, padding;
  const _CornerBracketPainter({required this.color, required this.strokeWidth,
      required this.cornerSize, required this.padding});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final p = padding; final c = cornerSize;
    canvas.drawLine(Offset(p, p + c), Offset(p, p), paint);
    canvas.drawLine(Offset(p, p), Offset(p + c, p), paint);
    canvas.drawLine(Offset(size.width - p - c, p), Offset(size.width - p, p), paint);
    canvas.drawLine(Offset(size.width - p, p), Offset(size.width - p, p + c), paint);
    canvas.drawLine(Offset(p, size.height - p - c), Offset(p, size.height - p), paint);
    canvas.drawLine(Offset(p, size.height - p), Offset(p + c, size.height - p), paint);
    canvas.drawLine(Offset(size.width - p - c, size.height - p), Offset(size.width - p, size.height - p), paint);
    canvas.drawLine(Offset(size.width - p, size.height - p), Offset(size.width - p, size.height - p - c), paint);
  }

  @override
  bool shouldRepaint(_CornerBracketPainter old) => old.color != color;
}

// ── Buttons ──
class _PrimaryButton extends StatelessWidget {
  final String label; final IconData icon; final VoidCallback? onTap;
  const _PrimaryButton({required this.label, required this.icon, this.onTap});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity, height: 52,
    child: ElevatedButton.icon(onPressed: onTap, icon: Icon(icon, size: 20),
      label: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, foregroundColor: Colors.white,
          disabledBackgroundColor: AppTheme.surfaceBorder, disabledForegroundColor: AppTheme.textHint,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0)),
  );
}

class _SecondaryButton extends StatelessWidget {
  final String label; final IconData icon; final VoidCallback? onTap;
  const _SecondaryButton({required this.label, required this.icon, this.onTap});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity, height: 48,
    child: OutlinedButton.icon(onPressed: onTap, icon: Icon(icon, size: 18),
      label: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      style: OutlinedButton.styleFrom(foregroundColor: AppTheme.primaryLight,
          side: const BorderSide(color: AppTheme.primary, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
  );
}

class _AccentButton extends StatelessWidget {
  final String label; 
  final VoidCallback? onTap;
  
  // Parameter icon sudah dihapus dari sini
  const _AccentButton({required this.label, this.onTap});
  
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity, height: 48,
    child: ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppTheme.primaryLight,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), 
        elevation: 0
      ),
      child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
    ),
  );
}

class _TipsCard extends StatelessWidget {
  final String text;
  const _TipsCard({required this.text});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(color: AppTheme.accentWarm.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.accentWarm.withOpacity(0.2))),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.lightbulb_outline_rounded, color: AppTheme.accentWarm, size: 16),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(color: AppTheme.accentWarm, fontSize: 12, height: 1.5))),
    ]),
  );
}

class _InfoRow extends StatelessWidget {
  final IconData icon; final String label, desc;
  const _InfoRow({required this.icon, required this.label, required this.desc});
  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, color: AppTheme.primaryLight, size: 18),
    const SizedBox(width: 12),
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
      Text(desc,  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
    ]),
  ]);
}
