import 'package:flutter/widgets.dart';
import 'package:moneta/models/kategori_catalog.dart';
import 'package:moneta/models/kategori_model.dart';

class AlokasiModel {
  final KategoriModel kategori;
  bool isSelected;
  double amount;

  AlokasiModel({
    required this.kategori,
    this.isSelected = false,
    this.amount = 0.0,
  });

  // Delegates, so existing views keep using item.id / name / icon / color.
  String get id => kategori.id;
  String get name => kategori.name;
  IconData get icon => kategori.icon;
  Color get color => kategori.color;

  AlokasiModel copyWith({bool? isSelected, double? amount}) => AlokasiModel(
        kategori: kategori,
        isSelected: isSelected ?? this.isSelected,
        amount: amount ?? this.amount,
      );


  factory AlokasiModel.fromJson(Map<String, dynamic> json) {
    final categoryId =
        (json['category_id'] ?? json['kategoriId'] ?? '').toString();
    final rawAmount = json['base_amount'] ?? json['amount'];
    final parsedAmount = rawAmount is num
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount?.toString() ?? '') ?? 0.0;
    final hasExplicitSelection =
        json.containsKey('isSelected') || json.containsKey('is_selected');
    final parsedSelected = hasExplicitSelection
        ? (json['isSelected'] ?? json['is_selected']) == true
        : true;

    return AlokasiModel(
      kategori: KategoriCatalog.byId(categoryId),
      isSelected: parsedSelected,
      amount: parsedAmount,
    );
  }

  // Icon atau warna tidak termasuk; mengikuti kolom ERD `allocation_items`.
  Map<String, dynamic> toJson({bool includeSelection = false}) => {
        'category_id': kategori.id,
        'base_amount': amount,
        if (includeSelection) 'isSelected': isSelected,
      };
}
