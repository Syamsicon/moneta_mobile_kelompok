/// Model respons untuk endpoint `GET /transactions/summary`.
///
/// Kontrak BE menggunakan penamaan `snake_case`:
/// `period`, `total_income`, `total_expense`, `net_balance`,
/// `overall_balance`, `expense_by_category`, `budget_comparison`.
class TransactionSummaryModel {
  final DateTime? periodStartDate;
  final DateTime? periodEndDate;
  final double totalIncome;
  final double totalExpense;
  final double netBalance;
  final double overallBalance;
  final List<ExpenseCategoryBreakdown> expenseByCategory;
  final BudgetComparisonSummary? budgetComparison;

  const TransactionSummaryModel({
    this.periodStartDate,
    this.periodEndDate,
    required this.totalIncome,
    required this.totalExpense,
    required this.netBalance,
    required this.overallBalance,
    required this.expenseByCategory,
    this.budgetComparison,
  });

  factory TransactionSummaryModel.fromJson(Map<String, dynamic> json) {
    final periodRaw = json['period'];
    DateTime? startDate;
    DateTime? endDate;
    if (periodRaw is Map) {
      startDate = _parseDate(periodRaw['start_date']);
      endDate = _parseDate(periodRaw['end_date']);
    }

    final rawCategories =
        json['expense_by_category'] as List<dynamic>? ?? const [];
    final categories = rawCategories
        .whereType<Map>()
        .map(
          (item) => ExpenseCategoryBreakdown.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();

    final rawBudget = json['budget_comparison'];
    final budgetComparison = rawBudget is Map
        ? BudgetComparisonSummary.fromJson(Map<String, dynamic>.from(rawBudget))
        : null;

    return TransactionSummaryModel(
      periodStartDate: startDate,
      periodEndDate: endDate,
      totalIncome: _parseDouble(json['total_income']),
      totalExpense: _parseDouble(json['total_expense']),
      netBalance: _parseDouble(json['net_balance']),
      overallBalance: _parseDouble(json['overall_balance']),
      expenseByCategory: categories,
      budgetComparison: budgetComparison,
    );
  }

  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return null;
    return parsed.isUtc ? parsed.toLocal() : parsed;
  }
}

class ExpenseCategoryBreakdown {
  final String? categoryId;
  final double totalAmount;
  final double percentage;

  const ExpenseCategoryBreakdown({
    this.categoryId,
    required this.totalAmount,
    required this.percentage,
  });

  factory ExpenseCategoryBreakdown.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category_id']?.toString().trim();
    return ExpenseCategoryBreakdown(
      categoryId: (rawCategory == null || rawCategory.isEmpty)
          ? null
          : rawCategory,
      totalAmount: TransactionSummaryModel._parseDouble(json['total_amount']),
      percentage: TransactionSummaryModel._parseDouble(json['percentage']),
    );
  }
}

class BudgetComparisonSummary {
  final String budgetPlanId;
  final String budgetPlanName;
  final double plannedTotal;
  final double actualExpense;
  final double usagePercentage;

  const BudgetComparisonSummary({
    required this.budgetPlanId,
    required this.budgetPlanName,
    required this.plannedTotal,
    required this.actualExpense,
    required this.usagePercentage,
  });

  factory BudgetComparisonSummary.fromJson(Map<String, dynamic> json) {
    return BudgetComparisonSummary(
      budgetPlanId: json['budget_plan_id']?.toString() ?? '',
      budgetPlanName: json['budget_plan_name']?.toString() ?? '',
      plannedTotal: TransactionSummaryModel._parseDouble(json['planned_total']),
      actualExpense: TransactionSummaryModel._parseDouble(
        json['actual_expense'],
      ),
      usagePercentage: TransactionSummaryModel._parseDouble(
        json['usage_percentage'],
      ),
    );
  }
}
