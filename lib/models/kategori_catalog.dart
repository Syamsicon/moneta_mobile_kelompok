import 'package:flutter/material.dart';
import 'package:moneta/models/kategori_model.dart';

class KategoriCatalog {
  KategoriCatalog._();

  // Kategori pengeluaran & alokasi anggaran
  static const makanMinum = KategoriModel(
    id: 'makan_minum',
    name: 'Makan & Minum',
    icon: Icons.fastfood,
    color: Colors.blue,
  );
  static const tempatTinggal = KategoriModel(
    id: 'tempat_tinggal',
    name: 'Tempat Tinggal',
    icon: Icons.home,
    color: Colors.brown,
  );
  static const transportasi = KategoriModel(
    id: 'transportasi',
    name: 'Transportasi',
    icon: Icons.directions_car,
    color: Colors.teal,
  );
  static const tagihan = KategoriModel(
    id: 'tagihan',
    name: 'Tagihan',
    icon: Icons.receipt_long,
    color: Colors.purple,
  );
  static const kesehatan = KategoriModel(
    id: 'kesehatan',
    name: 'Kesehatan',
    icon: Icons.favorite,
    color: Colors.pink,
  );
  static const pendidikan = KategoriModel(
    id: 'pendidikan',
    name: 'Pendidikan',
    icon: Icons.school,
    color: Colors.indigo,
  );
  static const kebersihan = KategoriModel(
    id: 'kebersihan',
    name: 'Kebersihan',
    icon: Icons.cleaning_services,
    color: Colors.cyan,
  );
  static const hiburan = KategoriModel(
    id: 'hiburan',
    name: 'Hiburan',
    icon: Icons.sports_esports,
    color: Colors.orange,
  );
  static const donasi = KategoriModel(
    id: 'donasi',
    name: 'Donasi',
    icon: Icons.volunteer_activism,
    color: Colors.red,
  );
  static const tabungan = KategoriModel(
    id: 'tabungan',
    name: 'Tabungan',
    icon: Icons.savings,
    color: Colors.green,
  );
  static const lainnya = KategoriModel(
    id: 'lainnya',
    name: 'Lainnya',
    icon: Icons.more_horiz,
    color: Colors.grey,
  );

  // Kategori pemasukan
  static const gaji = KategoriModel(
    id: 'gaji',
    name: 'Gaji',
    icon: Icons.payments_outlined,
    color: Color(0xFF047857),
    type: KategoriType.income,
  );
  static const bonus = KategoriModel(
    id: 'bonus',
    name: 'Bonus & Tunjangan',
    icon: Icons.card_giftcard,
    color: Colors.teal,
    type: KategoriType.income,
  );
  static const usaha = KategoriModel(
    id: 'usaha',
    name: 'Usaha / Freelance',
    icon: Icons.storefront_outlined,
    color: Colors.blue,
    type: KategoriType.income,
  );
  static const investasi = KategoriModel(
    id: 'investasi',
    name: 'Investasi',
    icon: Icons.trending_up,
    color: Colors.indigo,
    type: KategoriType.income,
  );
  static const hadiah = KategoriModel(
    id: 'hadiah',
    name: 'Hadiah / Transfer',
    icon: Icons.redeem,
    color: Colors.amber,
    type: KategoriType.income,
  );
  static const pemasukanLainnya = KategoriModel(
    id: 'pemasukan_lainnya',
    name: 'Pemasukan Lainnya',
    icon: Icons.account_balance_wallet_outlined,
    color: Colors.blueGrey,
    type: KategoriType.income,
  );

  static const expenseCategories = <KategoriModel>[
    makanMinum,
    tempatTinggal,
    transportasi,
    tagihan,
    kesehatan,
    pendidikan,
    kebersihan,
    hiburan,
    donasi,
    tabungan,
    lainnya,
  ];

  static const incomeCategories = <KategoriModel>[
    gaji,
    bonus,
    usaha,
    investasi,
    hadiah,
    pemasukanLainnya,
  ];

  static const all = <KategoriModel>[
    ...expenseCategories,
    ...incomeCategories,
  ];

  static List<KategoriModel> byType(KategoriType type) =>
      type == KategoriType.income ? incomeCategories : expenseCategories;

  static KategoriModel byId(String? id, {bool isIncome = false}) {
    final fallback = isIncome ? pemasukanLainnya : lainnya;
    final normalized = id?.trim() ?? '';
    if (normalized.isEmpty) return fallback;
    return all.firstWhere((k) => k.id == normalized, orElse: () => fallback);
  }
}
