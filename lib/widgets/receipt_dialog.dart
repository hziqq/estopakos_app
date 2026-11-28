import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class PaymentReceiptDialog extends StatelessWidget {
  final PaymentRecord payment;

  const PaymentReceiptDialog({super.key, required this.payment});

  static void show(BuildContext context, PaymentRecord payment) {
    showDialog(
      context: context,
      builder: (_) => PaymentReceiptDialog(payment: payment),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.verified_rounded, color: EstopaColors.successText),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Kwitansi Digital Estopa Kos',
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: EstopaColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: EstopaColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: EstopaColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Center(
                child: Column(
                  children: [
                    Text(
                      'ESTOPA KOS MEDAN',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: EstopaColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Jl. Sei Padang, Medan Baru, Kota Medan',
                      style: TextStyle(fontSize: 11, color: EstopaColors.muted),
                    ),
                  ],
                ),
              ),
              const Divider(height: 20),
              _ReceiptLine('ID Pembayaran', payment.id),
              _ReceiptLine('Ref Gateway', payment.gatewayReference),
              _ReceiptLine('Waktu Lunas', AppFormatters.dateTime(payment.paidAt)),
              _ReceiptLine('Nama Penghuni', payment.tenantName),
              _ReceiptLine('Nomor Kamar', 'Kamar ${payment.roomNumber}'),
              _ReceiptLine('Jenis Transaksi', payment.type),
              const Divider(height: 20),
              _ReceiptLine(
                'Sewa Kamar (${payment.months} bln)',
                AppFormatters.currency(payment.roomCost),
              ),
              _ReceiptLine(
                'Biaya Air',
                AppFormatters.currency(payment.waterCost),
              ),
              _ReceiptLine(
                'Biaya Admin Gateway',
                AppFormatters.currency(payment.transactionFee),
              ),
              if (payment.lateFee > 0)
                _ReceiptLine(
                  'Denda Keterlambatan',
                  AppFormatters.currency(payment.lateFee),
                ),
              const Divider(height: 16),
              _ReceiptLine(
                'TOTAL LUNAS',
                AppFormatters.currency(payment.totalAmount),
                isBold: true,
              ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup Kwitansi'),
        ),
      ],
    );
  }
}

class _ReceiptLine extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _ReceiptLine(this.label, this.value, {this.isBold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isBold ? EstopaColors.textPrimary : EstopaColors.muted,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: isBold ? 14 : 12,
                color: isBold ? EstopaColors.accent : EstopaColors.textPrimary,
                fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
