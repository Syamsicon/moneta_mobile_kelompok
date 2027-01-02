import 'package:moneta/models/alokasi_model.dart';
import 'package:moneta/models/kategori_catalog.dart';

class PlanningModel {
  final String id;
  final String? userId;
  String title;
  DateTime? updatedAt;
  List<AlokasiModel> allocations;

  PlanningModel({
    required this.id,
    required this.title,
    required this.allocations,
    this.userId,
    this.updatedAt,
  });

  factory PlanningModel.empty({
    required String id,
    required String title,
    String? userId,
  }) =>
      PlanningModel(
        id: id,
        userId: userId,
        title: title,
        allocations: [
          for (final k in KategoriCatalog.expenseCategories)
            AlokasiModel(kategori: k),
        ],
      );

  List<AlokasiModel> get selectedAllocations =>
      allocations.where((a) => a.isSelected).toList();

  double get totalAlokasi =>
      selectedAllocations.fold(0.0, (sum, a) => sum + a.amount);

  PlanningModel copyWith({
    String? id,
    String? userId,
    String? title,
    DateTime? updatedAt,
    List<AlokasiModel>? allocations,
  }) =>
      PlanningModel(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        title: title ?? this.title,
        updatedAt: updatedAt ?? this.updatedAt,
        allocations: allocations ??
            [for (final a in this.allocations) a.copyWith()],
      );

  /// Ensures all expense/allocation categories from
  /// [KategoriCatalog.expenseCategories] are present while preserving
  /// selections and amounts from this planning.
  PlanningModel withFullCatalog() {
    final byId = {for (final a in allocations) a.id: a};
    return PlanningModel(
      id: id,
      userId: userId,
      title: title,
      updatedAt: updatedAt,
      allocations: [
        for (final k in KategoriCatalog.expenseCategories)
          byId[k.id]?.copyWith() ?? AlokasiModel(kategori: k),
      ],
    );
  }

  /// Synced with ERD `budget_plans` (`id`, `user_id`, `name`, `updated_at`,
  /// `allocation_items`) while remaining compatible with `title`/`allocations`.
  factory PlanningModel.fromJson(Map<String, dynamic> json) {
    final rawAllocations =
        (json['allocation_items'] ?? json['allocations']) as List<dynamic>? ??
            const [];
    final rawUpdatedAt = json['updated_at'] ?? json['updatedAt'];
    final parsedUpdatedAt = rawUpdatedAt is DateTime
        ? rawUpdatedAt
        : DateTime.tryParse(rawUpdatedAt?.toString() ?? '');

    return PlanningModel(
      id: json['id']?.toString() ?? '',
      userId: (json['user_id'] ?? json['userId'])?.toString(),
      title: (json['name'] ?? json['title'] ?? '').toString(),
      updatedAt: parsedUpdatedAt,
      allocations: rawAllocations
          .whereType<Map>()
          .map((item) => AlokasiModel.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }

  Map<String, dynamic> toJson({bool selectedOnly = true}) {
    final source = selectedOnly ? selectedAllocations : allocations;
    return {
      if (id.isNotEmpty) 'id': id,
      if (userId != null) 'user_id': userId,
      'name': title,
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
      'allocation_items': source
          .map((a) => a.toJson(includeSelection: !selectedOnly))
          .toList(),
    };
  }

  static List<PlanningModel> listFromJson(List<dynamic> jsonList) => jsonList
      .whereType<Map>()
      .map((item) => PlanningModel.fromJson(Map<String, dynamic>.from(item)))
      .toList();

  static List<Map<String, dynamic>> listToJson(
    List<PlanningModel> plannings, {
    bool selectedOnly = true,
  }) =>
      plannings.map((p) => p.toJson(selectedOnly: selectedOnly)).toList();
}

