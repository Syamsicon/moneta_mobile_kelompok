import 'package:moneta/models/kategori_catalog.dart';

class TransactionModel {
  final String id;
  final String merchantName;
  final String date;
  final String location;
  final double amount;
  final String? iconUrl;
  final String? description;
  final String kategoriId;
  final double? latitude;
  final double? longitude;

  const TransactionModel({
    required this.id,
    required this.merchantName,
    required this.date,
    required this.location,
    required this.amount,
    required this.kategoriId,
    this.iconUrl,
    this.description,
    this.latitude,
    this.longitude,
  });

  TransactionModel copyWith({
    String? id,
    String? merchantName,
    String? date,
    String? location,
    double? amount,
    String? iconUrl,
    String? description,
    String? kategoriId,
    double? latitude,
    double? longitude,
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
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  DateTime? get parsedDate {
    final parsed = DateTime.tryParse(date);
    if (parsed == null) return null;
    return parsed.isUtc ? parsed.toLocal() : parsed;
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

    final rawCategoryId =
        (json['category_id'] ?? json['kategoriId'] ?? '').toString().trim();
    final resolvedCategoryId = rawCategoryId.isNotEmpty
        ? rawCategoryId
        : KategoriCatalog.lainnya.id;

    final rawLocation = json['location'];
    String location = '';
    double? latitude;
    double? longitude;
    if (rawLocation is Map) {
      location = (rawLocation['name'] ?? rawLocation['address'] ?? '')
          .toString();
      latitude = rawLocation['lat'] is num
          ? (rawLocation['lat'] as num).toDouble()
          : double.tryParse(rawLocation['lat']?.toString() ?? '');
      longitude = rawLocation['lng'] is num
          ? (rawLocation['lng'] as num).toDouble()
          : double.tryParse(rawLocation['lng']?.toString() ?? '');
    } else if (rawLocation != null) {
      location = rawLocation.toString();
    }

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
      location: location,
      amount: normalizedAmount,
      iconUrl:
          (json['icon_url'] ?? json['iconUrl'] ?? json['receipt_url'])
              ?.toString(),
      description: (json['description'] ?? json['note'])?.toString(),
      kategoriId: resolvedCategoryId,
      latitude: latitude,
      longitude: longitude,
    );
  }

  Map<String, dynamic> toJson() {
    final positiveAmount = amount.abs();
    final locationPayload =
        location.trim().isEmpty && latitude == null && longitude == null
            ? null
            : <String, dynamic>{
                if (location.trim().isNotEmpty) 'name': location.trim(),
                if (latitude != null) 'lat': latitude,
                if (longitude != null) 'lng': longitude,
              };

    return {
      if (id.isNotEmpty) 'id': id,
      'title': merchantName,
      'type': amount < 0 ? 'expense' : 'income',
      'transaction_date': date.isNotEmpty
          ? (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)
                ? date
                : (parsedDate?.toUtc().toIso8601String() ?? date))
          : DateTime.now().toUtc().toIso8601String(),
      'location': locationPayload,
      'amount': double.parse(positiveAmount.toStringAsFixed(2)),
      'category_id': kategoriId,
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
