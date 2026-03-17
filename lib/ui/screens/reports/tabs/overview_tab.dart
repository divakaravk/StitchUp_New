import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../../core/providers/report_providers.dart';

class OverviewTab extends ConsumerWidget {
  const OverviewTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderSummaryAsync = ref.watch(orderSummaryProvider);
    final paymentSummaryAsync = ref.watch(paymentSummaryProvider);
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(orderSummaryProvider);
        ref.invalidate(paymentSummaryProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Key Metrics',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          
          // Order Summary Cards
          orderSummaryAsync.when(
            data: (orderData) => paymentSummaryAsync.when(
              data: (paymentData) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _OrdersStatusChart(orderData: orderData),
                  const SizedBox(height: 20),
                  _buildMetricsGrid(context, orderData, paymentData),
                  const SizedBox(height: 24),
                  _buildOrdersBreakdown(context, orderData),
                  const SizedBox(height: 24),
                  _buildPaymentsBreakdown(context, paymentData),
                ],
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => _buildErrorWidget(context, error),
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => _buildErrorWidget(context, error),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsGrid(BuildContext context, Map<String, dynamic> orderData, Map<String, dynamic> paymentData) {
    final totalOrders = orderData['total_orders'] ?? 0;
    final deliveredOrders = orderData['delivered_orders'] ?? 0;
    final inProgressOrders = orderData['in_progress_orders'] ?? 0;
    final totalReceived = _toDouble(paymentData['total_received']);
    final totalPending = _toDouble(paymentData['total_pending']);

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      // Slightly taller cards to avoid vertical overflow
      childAspectRatio: 2.0,
      children: [
        _MetricCard(
          title: 'Total Orders',
          value: totalOrders.toString(),
          icon: Icons.shopping_bag,
          color: Colors.blue,
        ),
        _MetricCard(
          title: 'Delivered',
          value: deliveredOrders.toString(),
          icon: Icons.check_circle,
          color: Colors.green,
        ),
        _MetricCard(
          title: 'In Progress',
          value: inProgressOrders.toString(),
          icon: Icons.pending,
          color: Colors.orange,
        ),
        _MetricCard(
          title: 'Total Received',
          value: '₹${NumberFormat('#,##0').format(totalReceived)}',
          icon: Icons.currency_rupee,
          color: Colors.green.shade700,
        ),
        _MetricCard(
          title: 'Pending',
          value: '₹${NumberFormat('#,##0').format(totalPending)}',
          icon: Icons.pending_actions,
          color: Colors.red,
        ),
        _MetricCard(
          title: 'Collection Rate',
          value: '${_calculateCollectionRate(totalReceived, totalPending)}%',
          icon: Icons.analytics,
          color: Colors.purple,
        ),
      ],
    );
  }

  Widget _buildOrdersBreakdown(BuildContext context, Map<String, dynamic> data) {
    final delivered = data['delivered_orders'] ?? 0;
    final inProgress = data['in_progress_orders'] ?? 0;
    final total = data['total_orders'] ?? 1;
    
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorScheme.primary.withValues(alpha: 0.10),
            colorScheme.primary.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.stacked_bar_chart_rounded,
                    color: colorScheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Orders Breakdown',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onPrimaryContainer,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Delivered vs in-progress share',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onPrimaryContainer.withValues(alpha: 0.8),
                          ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            _ProgressBar(
              label: 'Delivered',
              value: delivered,
              total: total,
              color: Colors.green,
            ),
            const SizedBox(height: 14),
            _ProgressBar(
              label: 'In Progress',
              value: inProgress,
              total: total,
              color: Colors.orange,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentsBreakdown(BuildContext context, Map<String, dynamic> data) {
    final received = _toDouble(data['total_received']);
    final pending = _toDouble(data['total_pending']);
    final total = received + pending;
    
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            colorScheme.tertiary.withValues(alpha: 0.10),
            colorScheme.tertiary.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_rounded,
                    color: colorScheme.tertiary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Payments Breakdown',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onTertiaryContainer,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Received vs pending collections',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onTertiaryContainer.withValues(alpha: 0.85),
                          ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            _ProgressBar(
              label: 'Received',
              value: received.toInt(),
              total: total.toInt(),
              color: Colors.green.shade700,
              isCurrency: true,
            ),
            const SizedBox(height: 14),
            _ProgressBar(
              label: 'Pending',
              value: pending.toInt(),
              total: total.toInt(),
              color: Colors.red,
              isCurrency: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorWidget(BuildContext context, Object error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text('Error loading data: $error'),
        ],
      ),
    );
  }

  double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  String _calculateCollectionRate(double received, double pending) {
    final total = received + pending;
    if (total == 0) return '0';
    return ((received / total) * 100).toStringAsFixed(1);
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    color.withValues(alpha: 0.18),
                    color.withValues(alpha: 0.05),
                  ],
                ),
              ),
              child: Icon(
                icon,
                color: color,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdersStatusChart extends StatelessWidget {
  final Map<String, dynamic> orderData;

  const _OrdersStatusChart({required this.orderData});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = (orderData['total_orders'] ?? 0) as int;
    final delivered = (orderData['delivered_orders'] ?? 0) as int;
    final inProgress = (orderData['in_progress_orders'] ?? 0) as int;
    final pending = total - delivered - inProgress;

    final sections = <PieChartSectionData>[];
    if (delivered > 0) {
      sections.add(
        PieChartSectionData(
          value: delivered.toDouble(),
          color: Colors.green,
          title: '',
          radius: 28,
        ),
      );
    }
    if (inProgress > 0) {
      sections.add(
        PieChartSectionData(
          value: inProgress.toDouble(),
          color: Colors.orange,
          title: '',
          radius: 28,
        ),
      );
    }
    if (pending > 0) {
      sections.add(
        PieChartSectionData(
          value: pending.toDouble(),
          color: Colors.blueGrey,
          title: '',
          radius: 28,
        ),
      );
    }

    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox(
              height: 90,
              width: 90,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 26,
                  sections: sections.isEmpty
                      ? [
                          PieChartSectionData(
                            value: 1,
                            color: Colors.grey.shade300,
                            title: '',
                            radius: 28,
                          ),
                        ]
                      : sections,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Orders Overview',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Total $total orders',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _legendItem(
                    context,
                    color: Colors.green,
                    label: 'Delivered',
                    value: delivered,
                  ),
                  const SizedBox(height: 4),
                  _legendItem(
                    context,
                    color: Colors.orange,
                    label: 'In Progress',
                    value: inProgress,
                  ),
                  const SizedBox(height: 4),
                  _legendItem(
                    context,
                    color: Colors.blueGrey,
                    label: 'Pending',
                    value: pending.clamp(0, total),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendItem(BuildContext context,
      {required Color color, required String label, required int value}) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall,
          ),
        ),
        Text(
          value.toString(),
          style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final String label;
  final int value;
  final int total;
  final Color color;
  final bool isCurrency;

  const _ProgressBar({
    required this.label,
    required this.value,
    required this.total,
    required this.color,
    this.isCurrency = false,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = total > 0 ? (value / total) : 0.0;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            Text(
              isCurrency 
                ? '₹${NumberFormat('#,##0').format(value)}' 
                : value.toString(),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: percentage,
            backgroundColor: color.withValues(alpha: 0.2),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }
}
