import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:moneta/routes/app_routes.dart';
import '../controllers/dashboard_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/transaction_list_section.dart';

String _rp(double v, {bool sign = false}) {
  final neg = v < 0;
  final s = v.abs().round().toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => '.',
      );
  final prefix = neg ? '-' : (sign ? '+' : '');
  return '${prefix}Rp$s';
}

String _ringkas(double v) {
  final jt = (v / 1000000).toStringAsFixed(1).replaceAll('.', ',');
  return jt.endsWith(',0') ? '${jt.substring(0, jt.length - 2)} jt' : '$jt jt';
}

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(c: controller),
              _SaldoCard(c: controller),
              _RencanaRealitaCard(c: controller),
              const SizedBox(height: 15),
              Obx(() {
                final items = controller.transactions.toList();
                if (controller.isLoading.value && items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final error = controller.errorMessage.value;
                if (error != null && items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 24,
                    ),
                    child: Center(
                      child: Column(
                        children: [
                          Text(
                            error,
                            style: const TextStyle(color: AppColors.textMuted),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: controller.loadTransactions,
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return TransactionListSection(
                  transaction: items,
                  onViewAll: () => Get.offNamed(AppRoutes.riwayat),
                  onItemTap: (t) => Get.toNamed(
                    AppRoutes.editTransaksi,
                    arguments: t,
                  ),
                );
              }),
            ],
          ),
        ),
      ),

      // bottom nav bar yang baru
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: const MonetaFab(),
      bottomNavigationBar: const MonetaBottomNav(currentIndex: 0),
    );
  }
}

class _Header extends StatelessWidget {
  final DashboardController c;
  const _Header({required this.c});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      child: Obx(() => Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.userName.value,
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(c.currentDate.value,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textMuted)),
                  ],
                ),
              ),
              GestureDetector(
                onTap: c.onSettingsClick,
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1FAE5),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Text(c.userInitial.value,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandPrimary)),
                ),
              ),
            ],
          )),
    );
  }
}

class _SaldoCard extends StatelessWidget {
  final DashboardController c;
  const _SaldoCard({required this.c});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF065F46), Color(0xFF047857)],
        ),
      ),
      child: Obx(() => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Saldo',
                      style: TextStyle(fontSize: 12, color: Colors.white)),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white54),
                    ),
                    child: Text(
                      '${c.selisihBulan >= 0 ? '+' : '-'}Rp'
                      '${_ringkas(c.selisihBulan.abs())} '
                      '(${c.bulanLabelShort})',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(_rp(c.totalSaldo),
                  style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _flow('Masuk', _rp(c.masuk, sign: true),
                        const Color(0xFF6EE7B7)),
                    _flow('Keluar', _rp(-c.keluar),
                        const Color(0xFFFDA4AF)),
                  ],
                ),
              ),
            ],
          )),
    );
  }

  Widget _flow(String label, String value, Color color) => Row(
        children: [
          Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(fontSize: 11, color: Colors.white)),
          const SizedBox(width: 6),
          Text(value,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        ],
      );
}

class _RencanaRealitaCard extends StatelessWidget {
  final DashboardController c;
  const _RencanaRealitaCard({required this.c});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Obx(() {
        final realitaColor =
            c.isOverBudget ? AppColors.expense : AppColors.brandPrimary;
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Rencana | Realita',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Text(c.bulanLabel,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.brandPrimary)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Container(
                height: 10,
                color: const Color(0xFFCBD5E1),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: c.realitaFraction,
                  child: Container(color: realitaColor),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _row('Rencana', const Color(0xFFCBD5E1), '100%',
                _rp(c.rencana)),
            const SizedBox(height: 4),
            _row('Realita', realitaColor, '${c.realitaPercent}%',
                _rp(c.realita)),
          ],
        );
      }),
    );
  }

  Widget _row(String label, Color dot, String pct, String amount) => Row(
        children: [
          Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textMuted))),
          Text(pct,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const SizedBox(width: 16),
          SizedBox(
            width: 84,
            child: Text(amount,
                textAlign: TextAlign.right,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textMuted)),
          ),
        ],
      );
}