import 'package:flutter/material.dart';

enum KategoriType {
  expense,
  income,
}

class KategoriModel {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final KategoriType type;

  const KategoriModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.type = KategoriType.expense,
  });

  bool get isIncome => type == KategoriType.income;
  bool get isExpense => type == KategoriType.expense;
}
