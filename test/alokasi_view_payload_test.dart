import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:moneta/controllers/alokasi_controller.dart';
import 'package:moneta/services/planning_service.dart';
import 'package:moneta/views/alokasi_view.dart';

/// Distinct API payload fixtures used to verify UI translation is driven by
/// incoming payloads rather than dummy fallback data.
const List<Map<String, dynamic>> _uiTestPlanningPayloads = [
  {
    'id': 'api_plan_darurat',
    'user_id': 'user_ui_1',
    'name': 'Dana Darurat 2026',
    'allocation_items': [
      {'category_id': 'kesehatan', 'base_amount': '750000.00'},
      {'category_id': 'pendidikan', 'base_amount': 1250000},
      {'category_id': 'donasi', 'base_amount': 250000},
    ],
  },
  {
    'id': 'api_plan_proyek',
    'user_id': 'user_ui_1',
    'name': 'Anggaran Proyek Akhir',
    'allocation_items': [
      {'category_id': 'kebersihan', 'base_amount': 350000},
      {'category_id': 'lainnya', 'base_amount': 650000},
    ],
  },
];

String _formatRp(double amount) =>
    'Rp ${NumberFormat.currency(locale: 'id_ID', symbol: '').format(amount)}';

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets(
      'translates distinct test payload to AlokasiView UI and switches plans via dropdown',
      (WidgetTester tester) async {
    final service = PlanningService(
      testFetcher: () async => {'data': _uiTestPlanningPayloads},
    );
    final controller = Get.put<AlokasiController>(
      AlokasiController(service: service),
    );

    await tester.pumpWidget(
      const GetMaterialApp(
        home: AlokasiView(),
      ),
    );
    await tester.pumpAndSettle();

    // Confirms UI rendered test payload data, NOT dummy fallback data.
    expect(controller.isUsingDummyData.value, isFalse);
    expect(find.text('Dana Darurat 2026'), findsOneWidget);
    expect(find.text('Bulanan Utama'), findsNothing);
    expect(find.text('Mode Hemat'), findsNothing);
    expect(find.text('Dana Liburan'), findsNothing);

    // Verifies 44x44 icon buttons and removal of 'Rekomendasi' button text.
    final addButtonFinder = find.byTooltip('Tambah kategori');
    final rekomendasiButtonFinder = find.byTooltip('Rekomendasi');
    expect(addButtonFinder, findsOneWidget);
    expect(rekomendasiButtonFinder, findsOneWidget);
    expect(find.text('Rekomendasi'), findsNothing);
    expect(tester.getSize(addButtonFinder), const Size(44, 44));
    expect(tester.getSize(rekomendasiButtonFinder), const Size(44, 44));

    // Verifies centered Total Alokasi row reflects Plan 1 sum (2.250.000).
    expect(find.text('Total Alokasi'), findsOneWidget);
    expect(find.text(_formatRp(2250000)), findsOneWidget);

    // Verifies Plan 1 categories & TextFormField amounts.
    expect(find.text('Kesehatan'), findsWidgets);
    expect(find.text('Pendidikan'), findsWidgets);
    expect(find.text('Donasi'), findsWidgets);
    expect(find.widgetWithText(TextFormField, '750000'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '1250000'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '250000'), findsOneWidget);

    // Switch planning via dropdown to Plan 2.
    await tester.tap(find.text('Dana Darurat 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anggaran Proyek Akhir').last);
    await tester.pumpAndSettle();

    // Verifies Total Alokasi and category list updated to Plan 2 (1.000.000).
    expect(find.text('Anggaran Proyek Akhir'), findsOneWidget);
    expect(find.text(_formatRp(1000000)), findsOneWidget);
    expect(find.text('Kebersihan'), findsWidgets);
    expect(find.text('Lainnya'), findsWidgets);
    expect(find.widgetWithText(TextFormField, '350000'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '650000'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '750000'), findsNothing);

    // Edit an allocation amount in the UI and verify total + outgoing payload update.
    final kebersihanField = find.widgetWithText(TextFormField, '350000');
    await tester.ensureVisible(kebersihanField);
    await tester.enterText(kebersihanField, '550000');
    await tester.pumpAndSettle();

    expect(find.text(_formatRp(1200000)), findsOneWidget);

    final outgoing = controller.exportActivePlanningPayload();
    expect(outgoing?['id'], 'api_plan_proyek');
    expect(outgoing?['name'], 'Anggaran Proyek Akhir');
    final outgoingItems = outgoing?['allocation_items'] as List<dynamic>;
    expect(
      outgoingItems
          .firstWhere((e) => e['category_id'] == 'kebersihan')['base_amount'],
      550000.0,
    );
  });

  testWidgets('falls back to dummy data in AlokasiView when backend is absent',
      (WidgetTester tester) async {
    final controller = Get.put<AlokasiController>(
      AlokasiController(service: PlanningService()),
    );

    await tester.pumpWidget(
      const GetMaterialApp(
        home: AlokasiView(),
      ),
    );
    await tester.pumpAndSettle();

    expect(controller.isUsingDummyData.value, isTrue);
    expect(find.text('Bulanan Utama'), findsOneWidget);
    expect(find.text(_formatRp(4600000)), findsOneWidget);
    expect(find.text('Dana Darurat 2026'), findsNothing);
  });
}
