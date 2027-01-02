import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:moneta/controllers/alokasi_controller.dart';
import 'package:moneta/controllers/rekomendasi_controller.dart';
import 'package:moneta/controllers/setelan_controller.dart';
import 'package:moneta/routes/app_pages.dart';
import 'package:moneta/routes/app_routes.dart';
import 'package:moneta/services/planning_service.dart';
import 'package:moneta/theme/app_colors.dart';
import 'package:moneta/views/rekomendasi_view.dart';
import 'package:moneta/views/setelan_view.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets(
      'SetelanView uses square preference dropdowns, removes Ekspor transaksi, and disables Edit profil',
      (WidgetTester tester) async {
    final controller = Get.put<SetelanController>(SetelanController());

    await tester.pumpWidget(
      const GetMaterialApp(
        home: SetelanView(),
      ),
    );
    await tester.pumpAndSettle();

    // Square DropdownButton used for Mode, Bahasa, and Mata uang.
    expect(find.byType(DropdownButton<String>), findsNWidgets(3));
    expect(controller.bahasaOptions, const ['Indonesia']);
    expect(controller.mataUangOptions, const ['IDR']);
    expect(find.text('Indonesia'), findsOneWidget);
    expect(find.text('IDR'), findsOneWidget);

    // Ekspor transaksi is removed.
    expect(find.text('Ekspor transaksi'), findsNothing);

    // Edit profil route is disabled in AppPages.
    expect(
      AppPages.pages.any((page) => page.name == AppRoutes.editProfil),
      isFalse,
    );

    // Edit profil text is greyed out and tapping it shows unavailable snackbar.
    final editProfilText = tester.widget<Text>(find.text('Edit profil'));
    expect(editProfilText.style?.color, isNot(AppColors.textPrimary));

    await tester.tap(find.text('Edit profil'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Layanan tidak tersedia'), findsOneWidget);
    expect(
      find.text('Fitur edit profil saat ini belum tersedia'),
      findsOneWidget,
    );
    expect(find.text('Setelan'), findsOneWidget);

    // Let snackbar timer complete cleanly.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets(
      'RekomendasiView shows shortened Rupiah category values and explicit Total instead of percentages',
      (WidgetTester tester) async {
    Get.put<AlokasiController>(
      AlokasiController(service: PlanningService()),
    );
    Get.put<RekomendasiController>(RekomendasiController());

    await tester.pumpWidget(
      const GetMaterialApp(
        home: RekomendasiView(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('50/30/20'), findsOneWidget);
    expect(find.text('Rp 1jt'), findsWidgets);
    expect(find.text('Rp 900rb'), findsWidgets);
    expect(find.text('Rp 750rb'), findsWidgets);
    expect(find.text('Rp 375rb'), findsWidgets);
    expect(find.text('Total'), findsWidgets);
    expect(find.text('Total Rp 4jt'), findsWidgets);
    expect(find.text('Rp 4jt'), findsWidgets);
    expect(find.text('25%'), findsNothing);
  });
}
