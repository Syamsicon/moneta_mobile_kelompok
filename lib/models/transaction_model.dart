import 'package:moneta/models/kategori_catalog.dart';
import 'package:moneta/models/kategori_model.dart';

class TransactionModel {
  final String id;
  final String merchantName;
  final String date;
  final String location;
  final double amount;
  final String? iconUrl;
  final String? description;
  final String kategoriId;

  const TransactionModel({
    required this.id,
    required this.merchantName,
    required this.date,
    required this.location,
    required this.amount,
    required this.kategoriId,
    this.iconUrl,
    this.description,
  });

  bool get isIncome => amount >= 0;
  bool get isExpense => amount < 0;
  KategoriType get transactionType =>
      isIncome ? KategoriType.income : KategoriType.expense;
  String get type => isIncome ? 'income' : 'expense';
  KategoriModel get kategori =>
      KategoriCatalog.byId(kategoriId, isIncome: isIncome);

  TransactionModel copyWith({
    String? id,
    String? merchantName,
    String? date,
    String? location,
    double? amount,
    String? iconUrl,
    String? description,
    String? kategoriId,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      merchantName: merchantName ?? this.merchantName,
      date: date ?? this.date,
      location: location ?? this.location,
      amount: amount ?? this.amount,
      iconUrl: iconUrl ?? this.iconUrl,
      description: description ?? this.description,
      kategoriId: kategoriId ?? this.kategoriId,
    );
  }

  DateTime? get parsedDate {
    final trimmed = date.trim();
    if (trimmed.isEmpty) return null;

    final parsed = DateTime.tryParse(trimmed);
    if (parsed != null) {
      return parsed.isUtc ? parsed.toLocal() : parsed;
    }

    // Fallback untuk format slash: yyyy/MM/dd atau dd/MM/yyyy
    final parts = trimmed.split('/');
    if (parts.length == 3) {
      final a = int.tryParse(parts[0]);
      final b = int.tryParse(parts[1]);
      final c = int.tryParse(parts[2]);
      if (a != null && b != null && c != null) {
        if (parts[0].length == 4 && b >= 1 && b <= 12 && c >= 1 && c <= 31) {
          return DateTime(a, b, c);
        }
        if (parts[2].length == 4 && b >= 1 && b <= 12 && a >= 1 && a <= 31) {
          return DateTime(c, b, a);
        }
      }
    }
    return null;
  }

  String get formattedAmount {
    final isNegative = amount < 0;
    final absVal = amount.abs().toInt();
    final formatted = absVal.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
    return isNegative ? '-Rp$formatted' : 'Rp$formatted';
  }

  /// Kompatibel dengan payload snake_case ERD maupun camelCase legacy.
  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    final rawAmount = json['amount'];
    final parsedAmount = rawAmount is num
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount?.toString() ?? '') ?? 0.0;

    final rawType = json['type']?.toString().toLowerCase();
    final normalizedAmount = rawType == 'expense' && parsedAmount > 0
        ? -parsedAmount
        : (rawType == 'income' && parsedAmount < 0
            ? parsedAmount.abs()
            : parsedAmount);

    final isIncomeEntry =
        rawType == 'income' || (rawType != 'expense' && normalizedAmount >= 0);

    final rawCategoryId =
        (json['category_id'] ?? json['kategoriId'] ?? '').toString().trim();
    final resolvedCategoryId = rawCategoryId.isNotEmpty
        ? rawCategoryId
        : (isIncomeEntry
            ? KategoriCatalog.pemasukanLainnya.id
            : KategoriCatalog.lainnya.id);

    return TransactionModel(
      id: json['id']?.toString() ?? '',
      merchantName:
          (json['merchant_name'] ?? json['merchantName'] ?? json['title'] ?? '')
              .toString(),
      date: (json['transaction_date'] ??
              json['date'] ??
              json['created_at'] ??
              '')
          .toString(),
      location: (json['location'] ?? '').toString(),
      amount: normalizedAmount,
      iconUrl:
          (json['icon_url'] ?? json['iconUrl'] ?? json['receipt_url'])
              ?.toString(),
      description: (json['description'] ?? json['note'])?.toString(),
      kategoriId: resolvedCategoryId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'merchant_name': merchantName,
      'transaction_date': date,
      'location': location,
      'type': type,
      'amount': amount.abs(),
      'category_id': kategoriId,
      if (iconUrl != null) 'icon_url': iconUrl,
      if (description != null) 'description': description,
    };
  }

  static List<TransactionModel> listFromJson(List<dynamic> jsonList) => jsonList
      .whereType<Map>()
      .map((item) => TransactionModel.fromJson(Map<String, dynamic>.from(item)))
      .toList();

  static List<Map<String, dynamic>> listToJson(
    List<TransactionModel> transactions,
  ) =>
      transactions.map((t) => t.toJson()).toList();
}

