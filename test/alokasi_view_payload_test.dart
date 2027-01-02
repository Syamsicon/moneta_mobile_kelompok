import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:moneta/controllers/alokasi_controller.dart';
import 'package:moneta/models/planning_model.dart';
import 'package:moneta/services/planning_service.dart';
import 'package:moneta/views/alokasi_view.dart';

class _RecordingUiPlanningService extends PlanningService {
  final List<PlanningModel> updatedPlannings = [];

  _RecordingUiPlanningService({super.testFetcher});

  @override
  Future<PlanningModel> updatePlanning(
    PlanningModel planning, {
    Map<String, dynamic>? testPayload,
  }) async {
    updatedPlannings.add(planning.copyWith());
    return super.updatePlanning(planning, testPayload: testPayload);
  }
}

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
    await tester.pump(const Duration(milliseconds: 600));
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

  testWidgets(
      'adds a new plan via bottom dropdown tile modal with empty-name validation',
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

    // Closed dropdown must not show Edit/Delete icon buttons.
    expect(find.byTooltip('Edit perencanaan'), findsNothing);
    expect(find.byTooltip('Hapus perencanaan'), findsNothing);

    // Open dropdown and tap bottom "Tambah perencanaan" tile.
    await tester.tap(find.text('Dana Darurat 2026'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Edit perencanaan'), findsNWidgets(2));
    expect(find.byTooltip('Hapus perencanaan'), findsNWidgets(2));

    await tester.tap(find.text('Tambah perencanaan').last);
    await tester.pumpAndSettle();

    // Modal is open; submitting empty/whitespace input shows validation error.
    expect(find.text('Tambah Perencanaan'), findsOneWidget);
    final dialogField = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(dialogField, '   ');
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    expect(find.text('Nama perencanaan tidak boleh kosong'), findsOneWidget);
    expect(controller.planningList.length, 2);

    // Enter valid name and submit.
    await tester.enterText(dialogField, 'Rencana Liburan');
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Perencanaan'), findsNothing);
    expect(controller.planningList.length, 3);
    expect(controller.activePlanning?.title, 'Rencana Liburan');
    expect(find.text('Rencana Liburan'), findsOneWidget);
  });

  testWidgets(
      'edits inactive and active plan titles via dropdown Edit button without losing allocations',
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

    // Edit inactive plan (index 1: Anggaran Proyek Akhir).
    await tester.tap(find.text('Dana Darurat 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit perencanaan').at(1));
    await tester.pumpAndSettle();

    expect(find.text('Edit Nama Perencanaan'), findsOneWidget);
    expect(
      find.widgetWithText(TextField, 'Anggaran Proyek Akhir'),
      findsOneWidget,
    );

    final editDialogField = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(editDialogField, 'Proyek Akhir 2027');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    // Active plan stays Dana Darurat 2026 with unchanged total.
    expect(controller.activePlanning?.id, 'api_plan_darurat');
    expect(find.text('Dana Darurat 2026'), findsOneWidget);
    expect(find.text(_formatRp(2250000)), findsOneWidget);
    final inactive = controller.planningList
        .firstWhere((p) => p.id == 'api_plan_proyek');
    expect(inactive.title, 'Proyek Akhir 2027');
    expect(inactive.totalAlokasi, 1000000.0);

    // Edit active plan (index 0: Dana Darurat 2026).
    await tester.tap(find.text('Dana Darurat 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit perencanaan').first);
    await tester.pumpAndSettle();

    await tester.enterText(editDialogField, 'Dana Darurat Utama');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(controller.activePlanning?.title, 'Dana Darurat Utama');
    expect(find.text('Dana Darurat Utama'), findsOneWidget);
    expect(find.text(_formatRp(2250000)), findsOneWidget);
  });

  testWidgets(
      'confirms plan deletion via AlertDialog and keeps add tile accessible when list is empty',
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

    // Open dropdown and tap Delete on active plan; then cancel.
    await tester.tap(find.text('Dana Darurat 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hapus perencanaan').first);
    await tester.pumpAndSettle();

    expect(find.text('Hapus Perencanaan'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(controller.planningList.length, 2);
    expect(find.text('Dana Darurat 2026'), findsOneWidget);

    // Confirm deletion of first plan; second plan becomes active.
    await tester.tap(find.text('Dana Darurat 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hapus perencanaan').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(controller.planningList.length, 1);
    expect(controller.activePlanning?.id, 'api_plan_proyek');
    expect(find.text('Anggaran Proyek Akhir'), findsOneWidget);

    // Delete last remaining plan; dropdown hint shows and add tile remains accessible.
    await tester.tap(find.text('Anggaran Proyek Akhir'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hapus perencanaan').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(controller.planningList, isEmpty);
    expect(find.text('Pilih perencanaan'), findsOneWidget);

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    expect(find.text('Tambah perencanaan').last, findsOneWidget);
  });

  testWidgets(
      'persists formatted nominal edits without losing focus and persists category add/hide',
      (WidgetTester tester) async {
    final service = _RecordingUiPlanningService(
      testFetcher: () async => {'data': _uiTestPlanningPayloads},
    );
    Get.put<AlokasiController>(
      AlokasiController(service: service),
    );

    await tester.pumpWidget(
      const GetMaterialApp(
        home: AlokasiView(),
      ),
    );
    await tester.pumpAndSettle();

    // Enter formatted numeric input; debounce persists 1250000 without resetting/blurring.
    final kesehatanField = find.widgetWithText(TextFormField, '750000');
    await tester.ensureVisible(kesehatanField);
    await tester.tap(kesehatanField);
    await tester.enterText(kesehatanField, '1.250.000');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.text(_formatRp(2750000)), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '1.250.000'), findsOneWidget);
    final editable = tester.widget<EditableText>(
      find.descendant(
        of: find.widgetWithText(TextFormField, '1.250.000'),
        matching: find.byType(EditableText),
      ),
    );
    expect(editable.focusNode.hasFocus, isTrue);
    expect(service.updatedPlannings.length, 1);
    expect(
      service.updatedPlannings.last.allocations
          .firstWhere((a) => a.id == 'kesehatan')
          .amount,
      1250000.0,
    );

    // Toggle a category checkbox in bottom sheet -> persists immediately.
    await tester.tap(find.byTooltip('Tambah kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Makan & Minum'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();

    expect(service.updatedPlannings.length, 2);
    expect(
      service.updatedPlannings.last.selectedAllocations
          .any((a) => a.id == 'makan_minum'),
      isTrue,
    );

    // Hide a category via its card delete button -> persists immediately.
    final deleteCategoryBtn = find.byIcon(Icons.delete_outline).first;
    await tester.ensureVisible(deleteCategoryBtn);
    await tester.tap(deleteCategoryBtn);
    await tester.pumpAndSettle();

    expect(service.updatedPlannings.length, 3);
    final makanHidden = service.updatedPlannings.last.allocations
        .firstWhere((a) => a.id == 'makan_minum');
    expect(makanHidden.isSelected, isFalse);
    expect(makanHidden.amount, 0.0);
  });
}
