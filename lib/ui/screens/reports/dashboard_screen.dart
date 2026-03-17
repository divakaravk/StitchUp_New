import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/providers/report_providers.dart';
import '../../../core/providers/supabase_provider.dart';
import '../../../core/providers/order_providers.dart';
import '../../../core/providers/customer_providers.dart';
import '../../../domain/models/order.dart';
import '../customers/customer_detail_screen.dart';
import 'advanced_reports_screen.dart';

// Helper function to safely convert to double
double _toDouble(dynamic value) {
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}

// Profile provider
final profileProvider = FutureProvider((ref) async {
  final service = ref.watch(supabaseServiceProvider);
  return await service.getProfile();
});

// In-progress orders provider
final inProgressOrdersProvider = FutureProvider<List<Order>>((ref) async {
  final ordersAsync = ref.watch(ordersProvider);
  return ordersAsync.when(
    data: (orders) => orders.where((o) => o.status == OrderStatus.inProgress).take(10).toList(),
    loading: () => [],
    error: (_, __) => [],
  );
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(orderSummaryProvider);
          ref.invalidate(paymentSummaryProvider);
          ref.invalidate(profileProvider);
          ref.invalidate(ordersProvider);
          ref.invalidate(inProgressOrdersProvider);
        },
        child: CustomScrollView(
          slivers: [
            // Isolated header - only rebuilds when profile changes
            const _DashboardHeader(),
            
            // Isolated content sections
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    // Isolated metrics - only rebuilds when order summary changes
                    const _DashboardMetrics(),
                    const SizedBox(height: 16),
                    _AdvancedReportsButton(),
                    const SizedBox(height: 20),
                    const _DashboardOperatingStatus(),
                    const SizedBox(height: 20),
                    // Isolated in-progress orders - only rebuilds when orders change
                    const _DashboardInProgressOrders(),
                    const SizedBox(height: 20),
                    const _DashboardTrendsChart(),
                    const SizedBox(height: 20),
                    const _DashboardPaymentChart(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Isolated header widget - only rebuilds when profile changes
class _DashboardHeader extends ConsumerWidget {
  const _DashboardHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileProvider);
    final colorScheme = Theme.of(context).colorScheme;
    
    return SliverToBoxAdapter(
      child: _buildHeader(context, profileAsync, colorScheme),
    );
  }
  
  Widget _buildHeader(
    BuildContext context,
    AsyncValue profileAsync,
    ColorScheme colorScheme,
  ) {
    final userName = profileAsync.maybeWhen(
      data: (profile) => profile?.name?.toUpperCase() ?? 'USER',
      orElse: () => 'USER',
    );

    return ClipPath(
      clipper: const _CurvedHeaderClipper(),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF60A5FA),
              Color(0xFF3B82F6),
            ],
          ),
        ),
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 16,
          bottom: 40,
          left: 24,
          right: 24,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hi, $userName',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Welcome back!',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.25),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.4),
                  width: 2.5,
                ),
              ),
              child: const Icon(
                Icons.person,
                color: Colors.white,
                size: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Isolated metrics widget
class _DashboardMetrics extends ConsumerWidget {
  const _DashboardMetrics();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderSummary = ref.watch(orderSummaryProvider);
    
    return orderSummary.when(
      data: (data) => _MetricCardsRow(data: data),
      loading: () => const _LoadingMetricCards(),
      error: (error, stack) => const SizedBox.shrink(),
    );
  }
}

// Isolated operating status widget
class _DashboardOperatingStatus extends ConsumerWidget {
  const _DashboardOperatingStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderSummary = ref.watch(orderSummaryProvider);
    
    return orderSummary.when(
      data: (data) => _OperatingStatusCard(data: data),
      loading: () => const _LoadingStatusCard(),
      error: (error, stack) => const SizedBox.shrink(),
    );
  }
}

// Isolated in-progress orders widget
class _DashboardInProgressOrders extends ConsumerWidget {
  const _DashboardInProgressOrders();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final inProgressOrders = ref.watch(inProgressOrdersProvider);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'In Progress Orders',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 12),
        inProgressOrders.when(
          data: (orders) {
            if (orders.isEmpty) {
              return _EmptyInProgressOrders();
            }
            return _InProgressOrdersList(orders: orders);
          },
          loading: () => const _LoadingInProgressOrders(),
          error: (error, stack) => _ErrorCard(message: 'Error loading orders: $error'),
        ),
      ],
    );
  }
}

// Isolated trends chart widget
class _DashboardTrendsChart extends ConsumerWidget {
  const _DashboardTrendsChart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderSummary = ref.watch(orderSummaryProvider);
    
    return orderSummary.when(
      data: (data) => _RepairTrendsChart(data: data),
      loading: () => const _LoadingChartCard(),
      error: (error, stack) => const SizedBox.shrink(),
    );
  }
}

// Isolated payment chart widget
class _DashboardPaymentChart extends ConsumerWidget {
  const _DashboardPaymentChart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderSummary = ref.watch(orderSummaryProvider);
    
    return orderSummary.when(
      data: (data) => _MaintainStatusChart(data: data),
      loading: () => const _LoadingChartCard(),
      error: (error, stack) => const SizedBox.shrink(),
    );
  }
}

// Custom clipper for curved header
class _CurvedHeaderClipper extends CustomClipper<Path> {
  const _CurvedHeaderClipper();

  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 40);
    
    // Create smooth curve at the bottom
    final firstControlPoint = Offset(size.width / 4, size.height);
    final firstEndPoint = Offset(size.width / 2, size.height - 20);
    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy,
      firstEndPoint.dx,
      firstEndPoint.dy,
    );
    
    final secondControlPoint = Offset(size.width * 3 / 4, size.height - 40);
    final secondEndPoint = Offset(size.width, size.height - 40);
    path.quadraticBezierTo(
      secondControlPoint.dx,
      secondControlPoint.dy,
      secondEndPoint.dx,
      secondEndPoint.dy,
    );
    
    path.lineTo(size.width, 0);
    path.close();
    
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// Three Metric Cards Row
class _MetricCardsRow extends StatelessWidget {
  final Map<String, dynamic> data;

  const _MetricCardsRow({required this.data});

  @override
  Widget build(BuildContext context) {
    final totalOrders = (data['total_orders'] ?? 0) as int;
    final inProgress = (data['in_progress_orders'] ?? 0) as int;
    final delivered = (data['delivered_orders'] ?? 0) as int;

    return Row(
      children: [
        Expanded(
          child: _MetricCard(
            label: 'Total Orders',
            value: totalOrders.toString(),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF6366F1), Color(0xFF818CF8)],
            ),
            icon: Icons.shopping_bag_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _MetricCard(
            label: 'In Progress',
            value: inProgress.toString(),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF14B8A6), Color(0xFF5EEAD4)],
            ),
            icon: Icons.hourglass_empty_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _MetricCard(
            label: 'Delivered',
            value: delivered.toString(),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF97316), Color(0xFFFB923C)],
            ),
            icon: Icons.check_circle_rounded,
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final Gradient gradient;
  final IconData icon;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.gradient,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  Icon(
                    Icons.arrow_upward_rounded,
                    color: Colors.white.withOpacity(0.8),
                    size: 16,
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.add_rounded,
                    color: Colors.white.withOpacity(0.8),
                    size: 16,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Operating Status Card
class _OperatingStatusCard extends StatelessWidget {
  final Map<String, dynamic> data;

  const _OperatingStatusCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalOrders = (data['total_orders'] ?? 0) as int;
    final delivered = (data['delivered_orders'] ?? 0) as int;
    final inProgress = (data['in_progress_orders'] ?? 0) as int;
    
    // Calculate statuses
    final deliveredCount = delivered; // Delivered
    final inProgressCount = inProgress; // In Progress
    final pending = totalOrders - delivered - inProgress; // Pending (if any)

    final total = totalOrders;
    final deliveredPercent = total > 0 ? delivered / total : 0.0;
    final inProgressPercent = total > 0 ? inProgress / total : 0.0;
    final pendingPercent = total > 0 ? pending / total : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              'Order Status',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatusItem(
                icon: Icons.check_circle_rounded,
                label: 'Delivered',
                value: _formatNumber(deliveredCount),
                color: Colors.green,
              ),
              _StatusItem(
                icon: Icons.hourglass_empty_rounded,
                label: 'In Progress',
                value: _formatNumber(inProgressCount),
                color: Colors.blue,
              ),
              _StatusItem(
                icon: Icons.pending_outlined,
                label: 'Pending',
                value: _formatNumber(pending),
                color: Colors.orange,
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              child: Row(
                children: [
                  if (deliveredPercent > 0)
                    Expanded(
                      flex: (deliveredPercent * 100).round(),
                      child: Container(color: Colors.green),
                    ),
                  if (inProgressPercent > 0)
                    Expanded(
                      flex: (inProgressPercent * 100).round(),
                      child: Container(color: Colors.blue),
                    ),
                  if (pendingPercent > 0)
                    Expanded(
                      flex: (pendingPercent * 100).round(),
                      child: Container(color: Colors.orange),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatNumber(int number) {
    if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }
}

class _StatusItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatusItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: color,
            size: 24,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
      ],
    );
  }
}

// Current Month Order Summary with Bar Chart
class _RepairTrendsChart extends StatelessWidget {
  final Map<String, dynamic> data;

  const _RepairTrendsChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // Get current month data
    final inProgress = (data['in_progress_orders'] ?? 0) as int;
    final delivered = (data['delivered_orders'] ?? 0) as int;
    final total = inProgress + delivered;
    
    // Get current month name
    final now = DateTime.now();
    final monthNames = ['January', 'February', 'March', 'April', 'May', 'June', 
                        'July', 'August', 'September', 'October', 'November', 'December'];
    final currentMonth = monthNames[now.month - 1];
    
    // Calculate max value for chart
    final maxValue = inProgress > delivered ? inProgress : delivered;
    final chartMax = (maxValue * 1.2).ceil().toDouble();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Order Summary',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    currentMonth,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Total: $total Orders',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.blue[700],
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // Bar Chart
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: chartMax > 0 ? chartMax : 10,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (group) => Colors.grey[800]!,
                    tooltipRoundedRadius: 8,
                    tooltipPadding: const EdgeInsets.all(8),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final label = group.x == 0 ? 'In Progress' : 'Delivered';
                      return BarTooltipItem(
                        '$label\n${rod.toY.toInt()} Orders',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        final style = TextStyle(
                          color: Colors.grey[700],
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        );
                        Widget text;
                        if (value == 0) {
                          text = Text('In Progress', style: style);
                        } else if (value == 1) {
                          text = Text('Delivered', style: style);
                        } else {
                          text = const Text('');
                        }
                        return SideTitleWidget(
                          axisSide: meta.axisSide,
                          child: text,
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toInt().toString(),
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: chartMax > 50 ? 10 : 5,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.grey[200]!,
                      strokeWidth: 1,
                      dashArray: [5, 5],
                    );
                  },
                ),
                borderData: FlBorderData(show: false),
                barGroups: [
                  // In Progress Bar
                  BarChartGroupData(
                    x: 0,
                    barRods: [
                      BarChartRodData(
                        toY: inProgress.toDouble(),
                        gradient: const LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Color(0xFF14B8A6),
                            Color(0xFF5EEAD4),
                          ],
                        ),
                        width: 60,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(8),
                        ),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: chartMax,
                          color: Colors.grey[100],
                        ),
                      ),
                    ],
                    showingTooltipIndicators: [],
                  ),
                  // Delivered Bar
                  BarChartGroupData(
                    x: 1,
                    barRods: [
                      BarChartRodData(
                        toY: delivered.toDouble(),
                        gradient: const LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Color(0xFF22C55E),
                            Color(0xFF86EFAC),
                          ],
                        ),
                        width: 60,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(8),
                        ),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: chartMax,
                          color: Colors.grey[100],
                        ),
                      ),
                    ],
                    showingTooltipIndicators: [],
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Statistics Summary
          Row(
            children: [
              Expanded(
                child: _OrderStatSummary(
                  label: 'In Progress',
                  count: inProgress,
                  percentage: total > 0 ? (inProgress / total * 100) : 0,
                  color: const Color(0xFF14B8A6),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _OrderStatSummary(
                  label: 'Delivered',
                  count: delivered,
                  percentage: total > 0 ? (delivered / total * 100) : 0,
                  color: const Color(0xFF22C55E),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrderStatSummary extends StatelessWidget {
  final String label;
  final int count;
  final double percentage;
  final Color color;

  const _OrderStatSummary({
    required this.label,
    required this.count,
    required this.percentage,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withOpacity(0.08),
            color.withOpacity(0.03),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${percentage.toStringAsFixed(0)}%',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            count.toString(),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// Payment Status Donut Chart
class _MaintainStatusChart extends ConsumerWidget {
  final Map<String, dynamic> data;

  const _MaintainStatusChart({required this.data});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final paymentSummaryAsync = ref.watch(paymentSummaryProvider);
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payment Status',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 16),
          paymentSummaryAsync.when(
            data: (paymentData) {
              final received = _toDouble(paymentData['total_received'] ?? 0.0);
              final pending = _toDouble(paymentData['total_pending'] ?? 0.0);
              final total = received + pending;
              
              final receivedPercent = total > 0 ? (received / total) : 0.0;
              final pendingPercent = total > 0 ? (pending / total) : 0.0;

              return SizedBox(
                height: 180,
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Center(
                        child: SizedBox(
                          width: 140,
                          height: 140,
                          child: PieChart(
                            PieChartData(
                              sectionsSpace: 3,
                              centerSpaceRadius: 45,
                              sections: [
                                PieChartSectionData(
                                  value: receivedPercent * 100,
                                  color: Colors.green,
                                  radius: 45,
                                  title: receivedPercent > 0 && receivedPercent < 1.0 
                                      ? '${(receivedPercent * 100).toStringAsFixed(0)}%'
                                      : receivedPercent >= 1.0 ? '100%' : '',
                                  titleStyle: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                PieChartSectionData(
                                  value: pendingPercent * 100,
                                  color: Colors.grey[300],
                                  radius: 45,
                                  title: '',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Received',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '₹${_formatNumber(received.toInt())}',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800],
                              fontSize: 20,
                            ),
                          ),
                          if (pending > 0) ...[
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Container(
                                  width: 14,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    color: Colors.grey[300],
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Pending',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '₹${_formatNumber(pending.toInt())}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[700],
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
            loading: () => const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
            error: (_, __) => SizedBox(
              height: 180,
              child: Center(
                child: Text(
                  'Unable to load payment data',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatNumber(int number) {
    if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }
}

// Loading States
class _LoadingMetricCards extends StatelessWidget {
  const _LoadingMetricCards();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(3, (index) => Expanded(
        child: Container(
          margin: EdgeInsets.only(right: index < 2 ? 12 : 0),
          height: 120,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Center(
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      )),
    );
  }
}

class _LoadingStatusCard extends StatelessWidget {
  const _LoadingStatusCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Center(
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}

class _LoadingChartCard extends StatelessWidget {
  const _LoadingChartCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Center(
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}

// In Progress Orders List
class _InProgressOrdersList extends ConsumerWidget {
  final List<Order> orders;

  const _InProgressOrdersList({required this.orders});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: orders.map((order) {
        final customerAsync = ref.watch(customerProvider(order.customerId));
        return customerAsync.when(
          data: (customer) => _InProgressOrderCard(
            order: order,
            customer: customer,
          ),
          loading: () => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 6,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
          error: (_, __) => const SizedBox.shrink(),
        );
      }).toList(),
    );
  }
}

class _InProgressOrderCard extends StatelessWidget {
  final Order order;
  final customer;

  const _InProgressOrderCard({
    required this.order,
    required this.customer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final customerName = customer?.name ?? 'Unknown Customer';
    final customerPhone = customer?.phone ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.blue.withOpacity(0.02),
            Colors.purple.withOpacity(0.015),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            if (customer?.id != null) {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => CustomerDetailScreen(
                    customerId: customer.id,
                  ),
                ),
              );
            }
          },
          child: Stack(
            children: [
              // White container
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.person,
                        color: Colors.blue[700],
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[800],
                        ),
                      ),
                      if (customerPhone.isNotEmpty || order.orderDate != null) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            if (customerPhone.isNotEmpty) ...[
                              Icon(
                                Icons.phone_rounded,
                                size: 11,
                                color: Colors.grey[600],
                              ),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(
                                  customerPhone,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.grey[600],
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                            if (customerPhone.isNotEmpty && order.orderDate != null)
                              const SizedBox(width: 8),
                            if (order.orderDate != null) ...[
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 11,
                                color: Colors.grey[600],
                              ),
                              const SizedBox(width: 3),
                              Text(
                                _formatDate(order.orderDate!),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.grey[600],
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'In Progress',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.blue[700],
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: Colors.grey[500],
                ),
                  ],
                ),
              ),
              // Gradient left border
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 3,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(10),
                      bottomLeft: Radius.circular(10),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.blue[400]!,
                        Colors.purple[400]!,
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _EmptyInProgressOrders extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            size: 48,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 12),
          Text(
            'No in-progress orders',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingInProgressOrders extends StatelessWidget {
  const _LoadingInProgressOrders();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Center(
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;

  const _ErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdvancedReportsButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const AdvancedReportsScreen(),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.colorScheme.primary,
              theme.colorScheme.primary.withValues(alpha: 0.7),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.primary.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.analytics,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Advanced Reports',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Detailed analytics, trends & insights',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              color: Colors.white,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
