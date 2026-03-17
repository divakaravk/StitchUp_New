import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/providers/report_providers.dart';
import '../../../../domain/models/order.dart';
import '../../customers/customer_detail_screen.dart';

class CalendarTab extends ConsumerWidget {
  const CalendarTab({super.key});

  static DateTime _startOfWeek(DateTime date) {
    final weekday = date.weekday;
    return DateTime(date.year, date.month, date.day - (weekday - 1));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(pendingOrdersByDateProvider);
    return dataAsync.when(
      data: (byDate) => _CalendarBody(byDate: byDate),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded, size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 16),
            Text('Failed to load calendar', style: Theme.of(context).textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}

class _CalendarBody extends StatefulWidget {
  const _CalendarBody({required this.byDate});

  final Map<DateTime, List<PendingOrderEntry>> byDate;

  @override
  State<_CalendarBody> createState() => _CalendarBodyState();
}

class _CalendarBodyState extends State<_CalendarBody> {
  late DateTime _currentMonth;
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _currentMonth = DateTime(today.year, today.month);
    _selectedDay = DateTime(today.year, today.month, today.day);
  }

  void _goToToday() {
    final today = DateTime.now();
    setState(() {
      _currentMonth = DateTime(today.year, today.month);
      _selectedDay = DateTime(today.year, today.month, today.day);
    });
  }

  void _prevMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final selectedKey = _selectedDay != null
        ? DateTime(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day)
        : null;
    final selectedEntries =
        selectedKey != null ? (widget.byDate[selectedKey] ?? const <PendingOrderEntry>[]) : const <PendingOrderEntry>[];

    return Column(
      children: [
        _buildToolbar(colorScheme),
        const SizedBox(height: 12),
        _buildDayHeaders(colorScheme),
        const SizedBox(height: 4),
        _buildMonthGrid(colorScheme),
        const SizedBox(height: 16),
        if (selectedKey != null) _buildSelectedDaySection(context, selectedKey, selectedEntries),
      ],
    );
  }

  Widget _buildToolbar(ColorScheme colorScheme) {
    final now = DateTime.now();
    final isCurrentMonth = _currentMonth.year == now.year && _currentMonth.month == now.month;
    final monthLabel = DateFormat('MMM yyyy').format(_currentMonth);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          TextButton(
            onPressed: _goToToday,
            child: Text(
              'Today',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: isCurrentMonth ? colorScheme.primary : colorScheme.onSurface,
              ),
            ),
          ),
          const Spacer(),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: _prevMonth,
                icon: const Icon(Icons.chevron_left_rounded),
                style: IconButton.styleFrom(foregroundColor: colorScheme.onSurface),
              ),
              const SizedBox(width: 4),
              Text(
                monthLabel,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: _nextMonth,
                icon: const Icon(Icons.chevron_right_rounded),
                style: IconButton.styleFrom(foregroundColor: colorScheme.onSurface),
              ),
            ],
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildDayHeaders(ColorScheme colorScheme) {
    // Fixed Mon–Sun headers, like a typical month calendar
    final startOfWeek = DateTime(2020, 1, 6); // Monday
    final days = List.generate(7, (i) => startOfWeek.add(Duration(days: i)));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: days.map((d) {
          final label = DateFormat('EEE').format(d);
          return Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMonthGrid(ColorScheme colorScheme) {
    final firstOfMonth = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final firstWeekday = firstOfMonth.weekday; // Mon=1..Sun=7
    final start = firstOfMonth.subtract(Duration(days: firstWeekday - 1));

    final rows = <Widget>[];
    for (var week = 0; week < 6; week++) {
      final days = List.generate(7, (i) => start.add(Duration(days: week * 7 + i)));
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: days
                .map(
                  (day) => Expanded(
                    child: _buildDayColumn(
                      day,
                      colorScheme,
                      day.month == _currentMonth.month,
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      );
    }

    return Column(children: rows);
  }

  Widget _buildDayColumn(
    DateTime day,
    ColorScheme colorScheme,
    bool isInCurrentMonth,
  ) {
    final dayKey = DateTime(day.year, day.month, day.day);
    final entries = widget.byDate[dayKey] ?? [];
    final hasInProgress = entries.any((e) => e.order.status == OrderStatus.inProgress);
    final hasCompleted = entries.any((e) => e.order.status == OrderStatus.completed);
    final isToday = _isSameDay(day, DateTime.now());
    final isSelected = _selectedDay != null && _isSameDay(day, _selectedDay!);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          GestureDetector(
            onTap: () {
              setState(() {
                _selectedDay = dayKey;
              });
            },
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? colorScheme.primaryContainer
                    : isToday
                        ? colorScheme.primaryContainer.withValues(alpha: 0.6)
                        : null,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                DateFormat('d').format(day),
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: isSelected || isToday ? FontWeight.w600 : FontWeight.w500,
                  color: (isSelected || isToday)
                      ? colorScheme.onPrimaryContainer
                      : isInCurrentMonth
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (entries.isNotEmpty)
            Column(
              children: [
                // Always show at least one line
                Container(
                  width: 24,
                  height: 3,
                  decoration: BoxDecoration(
                    color: hasInProgress
                        ? colorScheme.tertiary.withValues(alpha: 0.7) // light blue for in-progress
                        : colorScheme.primary.withValues(alpha: 0.6), // green when only completed
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                // If there are multiple orders, show a second line
                if (entries.length > 1) ...[
                  const SizedBox(height: 2),
                  Container(
                    width: 24,
                    height: 3,
                    decoration: BoxDecoration(
                      color: hasCompleted
                          ? colorScheme.primary.withValues(alpha: 0.6) // green indicates completed present
                          : colorScheme.tertiary.withValues(alpha: 0.7), // fallback light blue
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildSelectedDaySection(
    BuildContext context,
    DateTime day,
    List<PendingOrderEntry> entries,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dayLabel = DateFormat('d MMM').format(day);
    final weekdayLabel = DateFormat('EEE').format(day).toUpperCase();

    return Expanded(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        decoration: BoxDecoration(
          color: colorScheme.surface,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$dayLabel  $weekdayLabel',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            if (entries.isEmpty)
              Text(
                'No orders for this day',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              )
            else
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.only(top: 8, bottom: 8),
                  itemCount: entries.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    return _SelectedDayOrderCard(entry: entry);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openCustomerProfile(BuildContext context, String customerId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => CustomerDetailScreen(customerId: customerId),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _isSameWeek(DateTime weekStart, DateTime date) {
    final end = weekStart.add(const Duration(days: 6));
    return !date.isBefore(DateTime(weekStart.year, weekStart.month, weekStart.day)) &&
        !date.isAfter(DateTime(end.year, end.month, end.day));
  }
}

class _CalendarEntryCard extends StatelessWidget {
  const _CalendarEntryCard({required this.entry, required this.onTap});

  final PendingOrderEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isCompleted = entry.order.status == OrderStatus.completed;

    final cardColor = isCompleted
        ? colorScheme.primaryContainer.withValues(alpha: 0.6)
        : colorScheme.tertiaryContainer.withValues(alpha: 0.6);
    final iconColor = isCompleted
        ? colorScheme.primary
        : colorScheme.tertiary;
    final chipColor = isCompleted
        ? colorScheme.primaryContainer
        : colorScheme.tertiaryContainer;
    final chipOnColor = isCompleted
        ? colorScheme.onPrimaryContainer
        : colorScheme.onTertiaryContainer;
    final chipLabel = isCompleted ? 'Completed' : 'Pending';

    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(
                    isCompleted
                        ? Icons.check_circle_outline_rounded
                        : Icons.shopping_bag_outlined,
                    size: 16,
                    color: iconColor,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      entry.customerName,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: chipColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  chipLabel,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: chipOnColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectedDayOrderCard extends StatelessWidget {
  const _SelectedDayOrderCard({required this.entry});

  final PendingOrderEntry entry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isCompleted = entry.order.status == OrderStatus.completed;

    final backgroundColor = isCompleted
        ? Colors.green.withOpacity(0.15)
        : Colors.lightBlue.withOpacity(0.15);
    final iconColor = isCompleted ? Colors.green : Colors.lightBlue;

    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => CustomerDetailScreen(customerId: entry.order.customerId),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                Icons.event,
                color: iconColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.customerName,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isCompleted ? 'Completed' : 'In Progress',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
