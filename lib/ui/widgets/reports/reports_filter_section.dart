import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/providers/report_filter_provider.dart';
import '../../../domain/models/report_filter.dart';

class ReportsFilterSection extends ConsumerWidget {
  const ReportsFilterSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(reportFilterProvider);
    final notifier = ref.read(reportFilterProvider.notifier);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return const SizedBox.shrink();
  }

  static Future<void> _showDateRangePicker(
    BuildContext context,
    ReportFilterNotifier notifier,
    DateTime? startDate,
    DateTime? endDate,
  ) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: startDate != null && endDate != null
          ? DateTimeRange(start: startDate, end: endDate)
          : null,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context),
          child: child!,
        );
      },
    );

    if (picked != null && context.mounted) {
      notifier.setCustomDateRange(picked.start, picked.end);
    }
  }
}
