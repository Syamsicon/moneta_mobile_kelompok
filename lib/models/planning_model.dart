import 'package:moneta/models/alokasi_model.dart';
import 'package:moneta/models/kategori_catalog.dart';

class PlanningModel {
  final String id;
  String title;
  List<AlokasiModel> allocations;

  PlanningModel({
    required this.id,
    required this.title,
    required this.allocations,
  });

  List<AlokasiModel> get selectedAllocations =>
      allocations.where((a) => a.isSelected).toList();

  double get totalAlokasi =>
      selectedAllocations.fold(0.0, (sum, a) => sum + a.amount);

  PlanningModel copyWith({
    String? id,
    String? title,
    List<AlokasiModel>? allocations,
  }) =>
      PlanningModel(
        id: id ?? this.id,
        title: title ?? this.title,
        allocations: allocations ??
            [for (final a in this.allocations) a.copyWith()],
      );

  /// Ensures all categories from [KategoriCatalog.all] are present while
  /// preserving selections and amounts from this planning.
  PlanningModel withFullCatalog() {
    final byId = {for (final a in allocations) a.id: a};
    return PlanningModel(
      id: id,
      title: title,
      allocations: [
        for (final k in KategoriCatalog.all)
          byId[k.id]?.copyWith() ?? AlokasiModel(kategori: k),
      ],
    );
  }

  factory PlanningModel.fromJson(Map<String, dynamic> json) {
    final rawAllocations = json['allocations'] as List<dynamic>? ?? const [];
    return PlanningModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      allocations: rawAllocations
          .whereType<Map>()
          .map((item) => AlokasiModel.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }

  Map<String, dynamic> toJson({bool selectedOnly = false}) {
    final source = selectedOnly ? selectedAllocations : allocations;
    return {
      'id': id,
      'title': title,
      'allocations': source.map((a) => a.toJson()).toList(),
    };
  }

  static List<PlanningModel> listFromJson(List<dynamic> jsonList) => jsonList
      .whereType<Map>()
      .map((item) => PlanningModel.fromJson(Map<String, dynamic>.from(item)))
      .toList();

  static List<Map<String, dynamic>> listToJson(
    List<PlanningModel> plannings, {
    bool selectedOnly = false,
  }) =>
      plannings.map((p) => p.toJson(selectedOnly: selectedOnly)).toList();
}
