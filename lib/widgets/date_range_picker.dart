import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class DateRangePickerScreen extends StatefulWidget {
  final DateTimeRange? selectedDateRange;
  final DateTimeRange? defaultInitialDateRange;
  final ValueChanged<DateTimeRange?>? onDateRangeSelected;

  const DateRangePickerScreen({
    super.key,
    this.selectedDateRange,
    this.defaultInitialDateRange,
    this.onDateRangeSelected,
  });

  @override
  State<DateRangePickerScreen> createState() => _DateRangePickerScreenState();
}

class _DateRangePickerScreenState extends State<DateRangePickerScreen> {
  DateTimeRange? _localDateRange;

  DateTimeRange? get _effectiveRange =>
      widget.selectedDateRange ?? _localDateRange;

  @override
  void didUpdateWidget(covariant DateRangePickerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedDateRange != widget.selectedDateRange) {
      _localDateRange = widget.selectedDateRange;
    }
  }

  DateTimeRange _resolveInitialRange() {
    if (_effectiveRange != null) return _effectiveRange!;
    if (widget.defaultInitialDateRange != null) {
      return widget.defaultInitialDateRange!;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return DateTimeRange(
      start: today.subtract(const Duration(days: 6)),
      end: today,
    );
  }

  Future<void> _showDateRangePicker(BuildContext context) async {
    final firstDate = DateTime(2020);
    final lastDate = DateTime(2030, 12, 31);
    final rawInitial = _resolveInitialRange();
    final clampedStart =
        rawInitial.start.isBefore(firstDate) ? firstDate : rawInitial.start;
    final clampedEnd =
        rawInitial.end.isAfter(lastDate) ? lastDate : rawInitial.end;
    final safeInitial = clampedStart.isAfter(clampedEnd)
        ? DateTimeRange(start: clampedEnd, end: clampedEnd)
        : DateTimeRange(start: clampedStart, end: clampedEnd);

    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: lastDate,
      initialDateRange: safeInitial,
      helpText: 'PILIH RENTANG TANGGAL',
    );

    if (picked != null && picked != _effectiveRange) {
      setState(() {
        _localDateRange = picked;
      });
      widget.onDateRangeSelected?.call(picked);
    }
  }

  void _clearDateRange() {
    setState(() {
      _localDateRange = null;
    });
    widget.onDateRangeSelected?.call(null);
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('d MMM yyyy');
    final activeRange = _effectiveRange;

    final String dateDisplayString;
    if (activeRange != null) {
      final startFormatted = dateFormat.format(activeRange.start);
      final endFormatted = dateFormat.format(activeRange.end);
      dateDisplayString = startFormatted == endFormatted
          ? startFormatted
          : '$startFormatted - $endFormatted';
    } else {
      dateDisplayString = 'Semua tanggal';
    }

    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Text(
                'Rentang: ',
                style: AppTextStyles.sectionTitle,
              ),
              Expanded(
                child: Text(
                  dateDisplayString,
                  style: AppTextStyles.sectionTitle,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ),
        if (activeRange != null) ...[
          const SizedBox(width: 6),
          InkWell(
            onTap: _clearDateRange,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.borderDefault),
                borderRadius: BorderRadius.circular(8),
                color: AppColors.bgSurface,
              ),
              child: const Icon(
                Icons.close,
                size: 18,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
        const SizedBox(width: 8),
        InkWell(
          onTap: () => _showDateRangePicker(context),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.borderAccent),
              borderRadius: BorderRadius.circular(8),
              color: AppColors.bgSubtle,
            ),
            child: const Icon(
              Icons.calendar_month,
              size: 20,
              color: AppColors.brandPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
