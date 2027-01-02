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

  bool get isIncome => amount >= 0;
  bool get isExpense => amount < 0;
  KategoriType get transactionType =>
      isIncome ? KategoriType.income : KategoriType.expense;
  String get type => isIncome ? 'income' : 'expense';
  KategoriModel get kategori =>
      KategoriCatalog.byId(kategoriId, isIncome: isIncome);

  static final RegExp _storagePathRegex = RegExp(
    r'^[^/\\]+/\d{4}/(0[1-9]|1[0-2])/[^/\\]+\.(jpg|png|webp)$',
  );

  static bool isRemoteUrl(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
  }

  static bool isStoragePath(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return false;
    return _storagePathRegex.hasMatch(trimmed);
  }

  TransactionModel copyWith({
    String? id,
    String? merchantName,
    String? date,
    String? location,
    double? amount,
    String? iconUrl,
    bool clearIconUrl = false,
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
      iconUrl: clearIconUrl ? null : (iconUrl ?? this.iconUrl),
      description: description ?? this.description,
      kategoriId: kategoriId ?? this.kategoriId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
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

    final rawReceipt = (json['receipt_image_url'] ??
            json['receiptImageUrl'] ??
            json['receipt_url'] ??
            json['icon_url'] ??
            json['iconUrl'])
        ?.toString()
        .trim();
    final normalizedReceiptUrl =
        rawReceipt == null || rawReceipt.isEmpty ? null : rawReceipt;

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
      iconUrl: normalizedReceiptUrl,
      description: (json['description'] ?? json['note'])?.toString(),
      kategoriId: resolvedCategoryId,
      latitude: latitude,
      longitude: longitude,
    );
  }

  static const int maxTitleLength = 150;
  static const int maxLocationNameLength = 150;
  static const int maxDescriptionLength = 1000;

  /// Menormalisasi dan memotong teks nama lokasi agar tidak melebihi batas DTO BE (`<= 150`).
  static String clampLocationName(String value) {
    final trimmed = value.trim();
    if (trimmed.length <= maxLocationNameLength) return trimmed;
    return trimmed.substring(0, maxLocationNameLength).trimRight();
  }

  Map<String, dynamic> toJson() {
    final positiveAmount = amount.abs();
    final rawReceipt = iconUrl?.trim();
    final normalizedReceiptUrl =
        rawReceipt == null || rawReceipt.isEmpty ? null : rawReceipt;
    final normalizedLocation = clampLocationName(location);
    final locationPayload =
        normalizedLocation.isEmpty && latitude == null && longitude == null
            ? null
            : <String, dynamic>{
                if (normalizedLocation.isNotEmpty) 'name': normalizedLocation,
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
      'merchant_name': merchantName,
      'category_id': kategoriId,
      'receipt_image_url': normalizedReceiptUrl,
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

