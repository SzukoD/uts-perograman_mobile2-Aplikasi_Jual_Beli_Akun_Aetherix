import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class PaymentSuccessScreen extends StatelessWidget {
  final int total;
  final String method;
  const PaymentSuccessScreen({super.key, required this.total, required this.method});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.check_circle, size: 96, color: AppColors.success),
              const SizedBox(height: 16),
              const Text('Pesanan Berhasil Dibuat',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                  'Penjual akan segera memproses pesananmu. Pantau statusnya di tab Pesanan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.outline)),
                child: Column(children: [
                  _row('Metode', method),
                  const SizedBox(height: 8),
                  _row('Total', rupiah(total)),
                ]),
              ),
              const SizedBox(height: 28),
              PrimaryButton(
                  label: 'Kembali ke Beranda',
                  onPressed: () => context.go('/home')),
            ]),
          ),
        ),
      );

  Widget _row(String a, String b) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(a, style: const TextStyle(color: AppColors.muted)),
          Text(b, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      );
}
