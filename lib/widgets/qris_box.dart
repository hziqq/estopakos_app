import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Widget kartu QRIS Standar Nasional (Duitku Payment Gateway / Sandbox).
/// Digunakan untuk QR Pemesanan 20 Menit (FR-14) dan QR Tagihan 24 Jam (FR-03).
class QrisPaymentCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String qrPayload;
  final int totalAmount;
  final String expiryLabel;
  final bool isBookingQr;
  final String? gatewayBadge;

  const QrisPaymentCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.qrPayload,
    required this.totalAmount,
    required this.expiryLabel,
    required this.isBookingQr,
    this.gatewayBadge,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor =
        isBookingQr ? EstopaColors.accent : EstopaColors.accentDark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: EstopaColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: EstopaColors.border, width: 1.2),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isBookingQr ? 'QRIS PEMESANAN (20M)' : 'QRIS TAGIHAN (24J)',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  gatewayBadge ?? 'DUITKU QRIS',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: EstopaColors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: EstopaColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: EstopaColors.muted),
          ),
          const SizedBox(height: 14),

          // QR Code asli yang dapat dipindai (EMVCo QRIS dari Duitku)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: EstopaColors.textPrimary, width: 2),
            ),
            child: QrImageView(
              data: qrPayload.trim().isEmpty ? 'QRIS-ESTOPA-KOS' : qrPayload,
              version: QrVersions.auto,
              size: 190,
              backgroundColor: Colors.white,
              errorCorrectionLevel: QrErrorCorrectLevel.M,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            AppFormatters.currency(totalAmount),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: badgeColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            expiryLabel,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: EstopaColors.warningText,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: EstopaColors.surface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: SelectableText(
              qrPayload,
              textAlign: TextAlign.center,
              maxLines: 3,
              style: const TextStyle(
                fontSize: 10,
                fontFamily: 'monospace',
                color: EstopaColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
