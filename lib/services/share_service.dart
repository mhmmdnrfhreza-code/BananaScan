import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../models/prediction_result.dart';
import '../widgets/share_poster_widget.dart';

class ShareService {
  static final GlobalKey _posterKey = GlobalKey();
  static GlobalKey get posterKey => _posterKey;

  static Future<Uint8List> _capturePoster() async {
    // Sedikit Render Time Agar Tidak Blank
    await Future.delayed(const Duration(milliseconds: 300));
    final boundary = _posterKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  static Future<void> saveToGallery({required BuildContext context}) async {
    try {
      _showLoading(context, 'Membuat poster...');
      
      // 1. Capture Poster Selagi Bottom Sheet Terbuka
      final bytes = await _capturePoster();

      // 2. Minta Izin Galeri
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) await Gal.requestAccess();

      // 3. Simpan Gambar
      await Gal.putImageBytes(
        bytes,
        album: 'BananaScan',
        name: 'bananascan_${DateTime.now().millisecondsSinceEpoch}.png',
      );

      if (context.mounted) {
        Navigator.of(context).pop();
        Navigator.of(context).pop();
        _showSnack(context, 'Poster berhasil disimpan ke Galeri', isSuccess: true);
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop();
        _showSnack(context, 'Gagal menyimpan: $e', isSuccess: false);
      }
    }
  }

  static Future<void> shareToSocial({
    required BuildContext context,
    required PredictionResult result,
  }) async {
    try {
      _showLoading(context, 'Menyiapkan poster...');
      
      // 1. Capture Poster Selagi Bottom Sheet Terbuka
      final bytes = await _capturePoster();

      // 2. Buat File Sementara
      final tempDir  = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/bananascan_${DateTime.now().millisecondsSinceEpoch}.png');
      await tempFile.writeAsBytes(bytes);

      if (context.mounted) {
        Navigator.of(context).pop();
        Navigator.of(context).pop();
      }

      // 3. Eksekusi share
      final caption =
          '*Analysis Results :*\n'
          '${result.densityPct.toStringAsFixed(1)}% - Densitas Bintik\n'
          '${result.shelfLifeDays} Hari - Masa Simpan\n'
          'Status - ${result.statusLabel}\n'
          '\n_BananaScan™_\n'
          '_Copyright © @_mhmmdnrfhreza.care_';

      await Share.shareXFiles(
        [XFile(tempFile.path, mimeType: 'image/png')],
        text: caption,
      );
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop();
        _showSnack(context, 'Gagal berbagi: $e', isSuccess: false);
      }
    }
  }

  static void showShareSheet({
    required BuildContext context,
    required PredictionResult result,
    required File imageFile,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151C18),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ShareBottomSheet(result: result, imageFile: imageFile),
    );
  }

  static void _showLoading(BuildContext context, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A2420),
        content: Row(children: [
          const SizedBox(
            width: 24, height: 24,
            child: CircularProgressIndicator(color: Color(0xFF4DAB70), strokeWidth: 2.5),
          ),
          const SizedBox(width: 16),
          Text(message, style: const TextStyle(color: Color(0xFFF0F4F1))),
        ]),
      ),
    );
  }

  static void _showSnack(BuildContext context, String msg, {required bool isSuccess}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isSuccess ? const Color(0xFF3A8C5C) : const Color(0xFFE05A3A),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }
}

// ── Bottom Sheet ──
class _ShareBottomSheet extends StatelessWidget {
  final PredictionResult result;
  final File imageFile;

  const _ShareBottomSheet({required this.result, required this.imageFile});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFF4A6459),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 20),

            // Preview poster (RepaintBoundary — Sumber Capture)
            FittedBox(
              fit: BoxFit.contain,
              child: RepaintBoundary(
                key: ShareService.posterKey,
                child: SharePosterWidget(result: result, imageFile: imageFile),
              ),
            ),
            const SizedBox(height: 16),

            _SheetButton(
              icon: Icons.download_rounded,
              label: 'Simpan ke Galeri',
              desc: 'Simpan poster sebagai gambar',
              color: const Color(0xFF3A8C5C),
              onTap: () {
                ShareService.saveToGallery(context: context);
              },
            ),
            const SizedBox(height: 10),
            _SheetButton(
              icon: Icons.share_rounded,
              label: 'Bagikan ke Aplikasi Lain',
              desc: 'WhatsApp, Instagram, dan lainnya',
              color: const Color(0xFF4DAB70),
              onTap: () {
                ShareService.shareToSocial(context: context, result: result);
              },
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Batal', style: TextStyle(color: Color(0xFF8BA394))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetButton extends StatelessWidget {
  final IconData icon;
  final String label, desc;
  final Color color;
  final VoidCallback onTap;

  const _SheetButton({
    required this.icon, required this.label, required this.desc,
    required this.color, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Row(children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 14),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w700)),
            Text(desc, style: const TextStyle(color: Color(0xFF8BA394), fontSize: 12)),
          ]),
          const Spacer(),
          Icon(Icons.arrow_forward_ios_rounded, color: color.withOpacity(0.5), size: 14),
        ]),
      ),
    );
  }
}