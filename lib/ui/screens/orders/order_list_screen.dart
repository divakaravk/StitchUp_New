import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../../core/providers/order_providers.dart';
import '../../../core/providers/payment_providers.dart';
import '../../../core/providers/customer_providers.dart';
import '../../../core/utils/error_messages.dart';
import '../../../domain/models/order.dart';
import '../../../domain/models/payment.dart';
import 'add_order_screen.dart';

class OrderListScreen extends ConsumerWidget {
  final String? customerId;

  const OrderListScreen({super.key, this.customerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: const _OrdersAppBar(),
      body: _OrderListBody(
        customerId: customerId,
        onUpdateOrder: (order) => _showUpdateOrderDialog(context, ref, order),
      ),
      floatingActionButton: customerId != null
          ? _AddOrderFAB(customerId: customerId!)
          : null,
    );
  }

  void _showUpdateOrderDialog(BuildContext context, WidgetRef ref, Order order) {
    showDialog(
      context: context,
      builder: (context) => _UpdateOrderDialog(
        order: order,
        onUpdate: (updatedOrder) async {
          try {
            await ref.read(orderListNotifierProvider.notifier).updateOrder(updatedOrder);
            // Invalidate providers to refresh the UI
            ref.invalidate(ordersProvider);
            ref.invalidate(orderProvider(order.id));
            ref.invalidate(orderPaymentsProvider(order.id));
            ref.invalidate(customerOrdersProvider(order.customerId));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Order updated successfully'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          } catch (e, stackTrace) {
            final message = ErrorMessages.handleAndLog(
              e,
              stackTrace: stackTrace,
              context: 'Update order',
            );
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(message),
                  backgroundColor: Colors.red,
                ),
              );
            }
            rethrow; // Re-throw to let the dialog handle it
          }
        },
      ),
    );
  }
}

class _OrderCard extends ConsumerWidget {
  final Order order;
  final VoidCallback onUpdate;

  const _OrderCard({
    required this.order,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final customerAsync = ref.watch(customerProvider(order.customerId));
    final paymentsAsync = ref.watch(orderPaymentsProvider(order.id));
    final isCompleted = order.status == OrderStatus.completed;
    final statusColor = isCompleted ? colorScheme.primary : colorScheme.tertiary;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Slidable(
        endActionPane: ActionPane(
          motion: const StretchMotion(),
          extentRatio: 0.22,
          children: [
            SlidableAction(
              onPressed: (_) => onUpdate(),
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              icon: Icons.edit_rounded,
              label: 'Update',
              borderRadius: BorderRadius.circular(10),
            ),
          ],
        ),
        child: Stack(
          children: [
            Material(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                onTap: () {},
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      isCompleted ? Icons.check_circle_rounded : Icons.schedule_rounded,
                      color: statusColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        customerAsync.when(
                          data: (customer) => Text(
                            customer?.name ?? 'Order #${order.customerId.substring(0, 8)}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          loading: () => Text(
                            'Order #${order.id.substring(0, 8)}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          error: (_, __) => Text(
                            'Order #${order.customerId.substring(0, 8)}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (order.orderDate != null) ...[
                              Icon(Icons.calendar_today_rounded, size: 12, color: colorScheme.onSurfaceVariant),
                              const SizedBox(width: 4),
                              Text(
                                order.orderDate!.toLocal().toString().split(' ')[0],
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 11,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                order.status.value,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: statusColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            paymentsAsync.when(
                              data: (payments) {
                                if (payments.isEmpty) {
                                  return Text(
                                    'No payment',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontSize: 10,
                                      color: colorScheme.outline,
                                    ),
                                  );
                                }
                                final total = payments.fold<double>(0, (s, p) => s + p.amount);
                                final received = payments.where((p) => p.isReceived).fold<double>(0, (s, p) => s + p.amount);
                                final paid = received >= total;
                                return Text(
                                  '₹${total.toStringAsFixed(0)}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: paid ? colorScheme.primary : colorScheme.tertiary,
                                  ),
                                );
                              },
                              loading: () => const SizedBox.shrink(),
                              error: (_, __) => const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 20, color: colorScheme.outline),
                ],
              ),
            ),
          ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 4,
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(10),
                    bottomLeft: Radius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpdateOrderDialog extends ConsumerStatefulWidget {
  final Order order;
  final Function(Order) onUpdate;

  const _UpdateOrderDialog({
    required this.order,
    required this.onUpdate,
  });

  @override
  ConsumerState<_UpdateOrderDialog> createState() => _UpdateOrderDialogState();
}

class _UpdateOrderDialogState extends ConsumerState<_UpdateOrderDialog> {
  late OrderStatus _status;
  DateTime? _deliveryDate;
  bool _isLoading = false;
  Map<String, bool> _paymentReceivedStatus = {};

  @override
  void initState() {
    super.initState();
    _status = widget.order.status;
    _deliveryDate = widget.order.deliveryDate;
  }

  Future<void> _selectDeliveryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deliveryDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _deliveryDate = picked);
    }
  }

  Future<void> _update() async {
    setState(() => _isLoading = true);

    try {
      // Create updated order with new status and delivery date
      final updatedOrder = widget.order.copyWith(
        status: _status,
        deliveryDate: _deliveryDate,
      );
      
      // Verify the status was set correctly
      assert(updatedOrder.status == _status, 'Status mismatch in updated order');
      
      // Update payments if any were changed
      final paymentsAsync = ref.read(orderPaymentsProvider(widget.order.id));
      final payments = await paymentsAsync.when(
        data: (data) => Future.value(data),
        loading: () => Future.value(<Payment>[]),
        error: (_, __) => Future.value(<Payment>[]),
      );
      
      for (final payment in payments) {
        final newReceivedStatus = _paymentReceivedStatus[payment.id];
        if (newReceivedStatus != null && newReceivedStatus != payment.isReceived) {
          final updatedPayment = payment.copyWith(isReceived: newReceivedStatus);
          await ref.read(paymentListNotifierProvider.notifier).updatePayment(updatedPayment);
        }
      }
      
      // Update the order - this should update the status in the database
      await widget.onUpdate(updatedOrder);
      
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e, stackTrace) {
      final message = ErrorMessages.handleAndLog(
        e,
        stackTrace: stackTrace,
        context: 'Update order dialog',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final paymentsAsync = ref.watch(orderPaymentsProvider(widget.order.id));

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: colorScheme.surface,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 440),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 8, 16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.edit_note_rounded,
                      color: colorScheme.onPrimaryContainer,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Update Order',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: colorScheme.onSurfaceVariant),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status Dropdown
                    DropdownButtonFormField<OrderStatus>(
                      value: _status,
                      decoration: InputDecoration(
                        labelText: 'Status',
                        labelStyle: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                        prefixIcon: Icon(
                          Icons.assignment_rounded,
                          color: colorScheme.primary,
                          size: 22,
                        ),
                        filled: true,
                        fillColor: colorScheme.surfaceContainerLow,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                      dropdownColor: colorScheme.surfaceContainerLow,
                      items: OrderStatus.values.map((status) {
                        return DropdownMenuItem(
                          value: status,
                          child: Text(
                            status.value,
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: _isLoading
                          ? null
                          : (value) {
                              if (value != null) setState(() => _status = value);
                            },
                    ),
                    const SizedBox(height: 16),
                    // Delivery Date
                    Material(
                      color: colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        onTap: _isLoading ? null : _selectDeliveryDate,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                color: colorScheme.primary,
                                size: 22,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Delivery Date',
                                      style: theme.textTheme.labelMedium?.copyWith(
                                        color: colorScheme.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _deliveryDate != null
                                          ? '${_deliveryDate!.day}/${_deliveryDate!.month}/${_deliveryDate!.year}'
                                          : 'Select date (optional)',
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: _deliveryDate != null
                                            ? colorScheme.onSurface
                                            : colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Payments Section
                    paymentsAsync.when(
                      data: (payments) {
                        if (payments.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        
                        // Initialize payment received status map if not already done
                        if (_paymentReceivedStatus.isEmpty) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            setState(() {
                              for (final payment in payments) {
                                _paymentReceivedStatus[payment.id] = payment.isReceived;
                              }
                            });
                          });
                        }
                        
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.payments_rounded,
                                  size: 20,
                                  color: colorScheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Payments',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ...payments.map((payment) {
                              final isReceived = _paymentReceivedStatus[payment.id] ?? payment.isReceived;
                              final paymentColor = isReceived ? colorScheme.primary : colorScheme.tertiary;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                decoration: BoxDecoration(
                                  color: paymentColor.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: paymentColor.withValues(alpha: 0.25),
                                    width: 1,
                                  ),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                  leading: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: paymentColor.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      isReceived ? Icons.check_circle_rounded : Icons.pending_rounded,
                                      color: paymentColor,
                                      size: 22,
                                    ),
                                  ),
                                  title: Text(
                                    '₹${payment.amount.toStringAsFixed(2)}',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      '${payment.paymentMode.value} - ${payment.paymentDate != null ? payment.paymentDate!.toLocal().toString().split(' ')[0] : 'No date'}',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  trailing: Switch(
                                    value: isReceived,
                                    onChanged: _isLoading
                                        ? null
                                        : (value) {
                                            setState(() {
                                              _paymentReceivedStatus[payment.id] = value;
                                            });
                                          },
                                  ),
                                ),
                              );
                            }).toList(),
                          ],
                        );
                      },
                      loading: () => const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (_, __) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
            // Footer
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow.withValues(alpha: 0.5),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isLoading ? null : () => Navigator.pop(context),
                    child: Text(
                      'Cancel',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _isLoading ? null : _update,
                    child: _isLoading
                        ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colorScheme.onPrimary,
                            ),
                          )
                        : const Text('Update Order'),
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

// Skeleton loading
class _ShimmerBox extends StatelessWidget {
  const _ShimmerBox({
    required this.width,
    required this.height,
    this.borderRadius,
    required this.animationValue,
    required this.baseColor,
    required this.highlightColor,
  });

  final double width;
  final double height;
  final BorderRadius? borderRadius;
  final double animationValue;
  final Color baseColor;
  final Color highlightColor;

  @override
  Widget build(BuildContext context) {
    final t = animationValue.clamp(0.0, 1.0);
    const bandWidth = 0.35;
    final s1 = (t - bandWidth).clamp(0.0, 1.0);
    final s2 = (t + bandWidth).clamp(0.0, 1.0);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: borderRadius ?? BorderRadius.circular(4),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [baseColor, baseColor, highlightColor, baseColor, baseColor],
          stops: [0.0, s1, t, s2, 1.0],
        ),
      ),
    );
  }
}

class _OrderCardSkeleton extends StatelessWidget {
  const _OrderCardSkeleton({
    required this.animationValue,
    required this.baseColor,
    required this.shimmerBase,
    required this.highlightColor,
  });

  final double animationValue;
  final Color baseColor;
  final Color shimmerBase;
  final Color highlightColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          _ShimmerBox(
            width: 40,
            height: 40,
            borderRadius: BorderRadius.circular(8),
            animationValue: animationValue,
            baseColor: shimmerBase,
            highlightColor: highlightColor,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ShimmerBox(
                  width: double.infinity,
                  height: 12,
                  borderRadius: BorderRadius.circular(4),
                  animationValue: animationValue,
                  baseColor: shimmerBase,
                  highlightColor: highlightColor,
                ),
                const SizedBox(height: 8),
                _ShimmerBox(
                  width: 140,
                  height: 10,
                  borderRadius: BorderRadius.circular(4),
                  animationValue: animationValue,
                  baseColor: shimmerBase,
                  highlightColor: highlightColor,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderListSkeleton extends StatefulWidget {
  const _OrderListSkeleton();

  @override
  State<_OrderListSkeleton> createState() => _OrderListSkeletonState();
}

class _OrderListSkeletonState extends State<_OrderListSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final cardColor = colorScheme.surfaceContainerLow;
    final shimmerBase = colorScheme.surfaceContainer;
    final shimmerHighlight = colorScheme.surfaceContainerHighest;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 100),
      itemCount: 8,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        return AnimatedBuilder(
          animation: _animation,
          builder: (context, _) {
            return _OrderCardSkeleton(
              animationValue: _animation.value,
              baseColor: cardColor,
              shimmerBase: shimmerBase,
              highlightColor: shimmerHighlight,
            );
          },
        );
      },
    );
  }
}

class _OrdersAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _OrdersAppBar();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AppBar(
      elevation: 0,
      backgroundColor: colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 100,
      flexibleSpace: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    colorScheme.primaryContainer.withValues(alpha: 0.5),
                    colorScheme.primaryContainer.withValues(alpha: 0.15),
                    colorScheme.surface,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: CustomPaint(
              size: const Size(double.infinity, 20),
              painter: _OrderAppBarCurvePainter(color: colorScheme.surface),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 16, 24),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.surface.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.shadow.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.shopping_bag_rounded,
                      size: 26,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Orders',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Manage your orders',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(100);
}

class _OrderAppBarCurvePainter extends CustomPainter {
  _OrderAppBarCurvePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(size.width * 0.5, 0, size.width, size.height)
      ..lineTo(size.width, size.height + 20)
      ..lineTo(0, size.height + 20)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OrderListBody extends ConsumerStatefulWidget {
  final String? customerId;
  final Function(Order) onUpdateOrder;

  const _OrderListBody({
    required this.customerId,
    required this.onUpdateOrder,
  });

  @override
  ConsumerState<_OrderListBody> createState() => _OrderListBodyState();
}

class _OrderListBodyState extends ConsumerState<_OrderListBody> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showSkeleton = true;
  Timer? _skeletonTimer;

  @override
  void initState() {
    super.initState();
    _skeletonTimer = Timer(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _showSkeleton = false);
    });
  }

  @override
  void dispose() {
    _skeletonTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  List<Order> _filterOrders(List<Order> orders) {
    if (_searchQuery.isEmpty) return orders;
    final q = _searchQuery.toLowerCase();
    return orders.where((order) {
      final idMatch = order.id.toLowerCase().contains(q);
      final customerMatch = order.customerId.toLowerCase().contains(q);
      final statusMatch = order.status.value.toLowerCase().contains(q) ||
          (q.contains('progress') && order.status == OrderStatus.inProgress) ||
          (q.contains('complete') && order.status == OrderStatus.completed);
      return idMatch || customerMatch || statusMatch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = widget.customerId != null
        ? ref.watch(customerOrdersProvider(widget.customerId!))
        : ref.watch(ordersProvider);

    final isLoading = ordersAsync.isLoading || ordersAsync.isReloading;
    if (isLoading || _showSkeleton) {
      return const _OrderListSkeleton();
    }

    return ordersAsync.when(
      data: (orders) {
        final filtered = _filterOrders(orders);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _OrderSearchBar(
              controller: _searchController,
              searchQuery: _searchQuery,
              onChanged: (value) => setState(() => _searchQuery = value),
              onClear: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
            ),
            Expanded(
              child: orders.isEmpty
                  ? const _EmptyOrdersState()
                  : filtered.isEmpty
                      ? const _NoSearchResultsOrders()
                      : RefreshIndicator(
                          onRefresh: () async {
                            ref.invalidate(widget.customerId != null
                                ? customerOrdersProvider(widget.customerId!)
                                : ordersProvider);
                          },
                          child: ListView.builder(
                            itemCount: filtered.length,
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                            physics: const BouncingScrollPhysics(),
                            itemBuilder: (context, index) {
                              final order = filtered[index];
                              return _OrderCard(
                                order: order,
                                onUpdate: () => widget.onUpdateOrder(order),
                              );
                            },
                          ),
                        ),
            ),
          ],
        );
      },
      loading: () => const _OrderListSkeleton(),
      error: (error, stack) => _OrderErrorState(error: error.toString()),
    );
  }
}

class _OrderSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String searchQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _OrderSearchBar({
    required this.controller,
    required this.searchQuery,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
      child: TextField(
        controller: controller,
        style: theme.textTheme.bodyMedium,
        decoration: InputDecoration(
          hintText: 'Search by order ID, customer, or status',
          filled: true,
          fillColor: colorScheme.surfaceContainerLow,
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 22,
            color: colorScheme.onSurfaceVariant,
          ),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(
                    Icons.clear_rounded,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  onPressed: onClear,
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          constraints: const BoxConstraints(minHeight: 50),
        ),
        onChanged: onChanged,
      ),
    );
  }
}

class _NoSearchResultsOrders extends StatelessWidget {
  const _NoSearchResultsOrders();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 48, color: colorScheme.outline),
          const SizedBox(height: 12),
          Text(
            'No orders match your search',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyOrdersState extends StatelessWidget {
  const _EmptyOrdersState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_bag_outlined,
              size: 56,
              color: colorScheme.outline,
            ),
            const SizedBox(height: 20),
            Text(
              'No orders yet',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create your first order to get started',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderErrorState extends StatelessWidget {
  final String error;

  const _OrderErrorState({required this.error});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded, size: 48, color: colorScheme.error),
            const SizedBox(height: 16),
            Text(
              'Something went wrong',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _AddOrderFAB extends StatelessWidget {
  final String customerId;

  const _AddOrderFAB({required this.customerId});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return FloatingActionButton(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AddOrderScreen(customerId: customerId),
          ),
        );
      },
      backgroundColor: colorScheme.primaryContainer,
      foregroundColor: colorScheme.onPrimaryContainer,
      child: const Icon(Icons.add_rounded),
    );
  }
}

