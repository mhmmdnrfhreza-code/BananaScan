import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/prediction_result.dart';

class SharePosterWidget extends StatelessWidget {
  final PredictionResult result;
  final File             imageFile;

  const SharePosterWidget({
    super.key,
    required this.result,
    required this.imageFile,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = Color(result.statusColor);
    final dateStr     = DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(result.capturedAt);
    final expiryStr   = DateFormat('d MMM yyyy', 'id_ID').format(result.expiryDate);
    final barFraction = (result.densityPct / 100.0).clamp(0.0, 1.0);

    return Container(
      width: 360,
      color: const Color(0xFF0D1A14),
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──
          Row(children: [
            const Icon(Icons.eco_rounded, color: Color(0xFF4DAB70), size: 16),
            const SizedBox(width: 6),
            const Text('BananaScan',
              style: TextStyle(color: Color(0xFFF0F4F1), fontSize: 14,
                  fontWeight: FontWeight.w800)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: statusColor.withOpacity(0.4)),
              ),
              child: Text(result.statusLabel,
                style: TextStyle(color: statusColor, fontSize: 10,
                    fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 12),

          // ── Foto ──
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(imageFile,
              width: double.infinity,
              height: 160,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 14),

          // ── Densitas + Sisa Simpan ──
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Densitas Bintik',
                  style: TextStyle(color: Color(0xFF8BA394), fontSize: 10)),
                Text('${result.densityPct.toStringAsFixed(1)}%',
                  style: const TextStyle(color: Color(0xFFF0F4F1), fontSize: 32,
                      fontWeight: FontWeight.w800, letterSpacing: -1.5, height: 1.1)),
              ]),
              const Spacer(),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                const Text('Sisa Masa Simpan',
                  style: TextStyle(color: Color(0xFF8BA394), fontSize: 10)),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${result.shelfLifeDays}',
                    style: const TextStyle(color: Color(0xFFF0F4F1), fontSize: 32,
                        fontWeight: FontWeight.w800, letterSpacing: -1.5, height: 1.1)),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 3, left: 4),
                    child: Text('hari',
                      style: TextStyle(color: Color(0xFF8BA394), fontSize: 13)),
                  ),
                ]),
              ]),
            ],
          ),
          const SizedBox(height: 8),

          // Progress bar
          Stack(children: [
            Container(height: 5,
              decoration: BoxDecoration(color: const Color(0xFF243028),
                  borderRadius: BorderRadius.circular(99))),
            FractionallySizedBox(
              widthFactor: barFraction,
              child: Container(height: 5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [const Color(0xFF4DAB70), statusColor]),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 12),

          // ── Metrics (R², MAE, RMSE) ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF151C18),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF243028)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _Chip('R²',   PredictionResult.r2Score.toStringAsFixed(2),        const Color(0xFFC8F564)),
                _divider(),
                _Chip('MAE',  '±${PredictionResult.mae.toStringAsFixed(2)} hr',   const Color(0xFFF4C542)),
                _divider(),
                _Chip('RMSE', '${PredictionResult.rmse.toStringAsFixed(2)} hr',   const Color(0xFF8BA394)),
                _divider(),
                _Chip('Habis', expiryStr,                                          const Color(0xFF4DAB70)),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // ── Footer ──
          Row(children: [
            Text(dateStr,
              style: const TextStyle(color: Color(0xFF4A6459), fontSize: 9)),
            const Spacer(),
            const Text('BananaScan™ Copyright © @_mhmmdnrfhreza.care',
              style: TextStyle(color: Color(0xFF4A6459), fontSize: 9)),
          ]),
        ],
      ),
    );
  }

  Widget _divider() => Container(
    width: 1, height: 28,
    color: const Color(0xFF243028),
    margin: const EdgeInsets.symmetric(horizontal: 4),
  );
}

class _Chip extends StatelessWidget {
  final String label, value;
  final Color  color;
  const _Chip(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(label, style: TextStyle(color: color, fontSize: 9,
          fontWeight: FontWeight.w700, letterSpacing: 0.5)),
      const SizedBox(height: 2),
      Text(value, style: const TextStyle(color: Color(0xFFF0F4F1),
          fontSize: 10, fontWeight: FontWeight.w600)),
    ]);
  }
}
