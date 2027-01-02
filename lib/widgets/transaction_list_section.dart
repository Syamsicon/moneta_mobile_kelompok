import 'package:flutter/material.dart';
import '../models/transaction_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'transaction_item.dart';

class TransactionListSection extends StatelessWidget {
  final List<TransactionModel> transaction;
  final VoidCallback? onViewAll;
  final ValueChanged<TransactionModel>? onItemTap;

  const TransactionListSection({
    super.key,
    required this.transaction,
    this.onViewAll,
    this.onItemTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: const BoxDecoration(
            color: AppColors.bgCanvas,
            border: Border.symmetric(
              horizontal: BorderSide(color: AppColors.borderDefault),
            )
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Transaksi Terbaru', style: AppTextStyles.sectionTitle,),
              GestureDetector(
                onTap: onViewAll,
                child: Text(
                  'Lihat Semua',
                  style: AppTextStyles.linkAction.copyWith(
                  color: AppColors.brandPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        ...transaction.map(
          (t) => TransactionItem(
            transaction: t,
            onTap: onItemTap == null ? null : () => onItemTap!(t),
          ),
        ),
      ],
    );
  }
}