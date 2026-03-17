import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/order.dart';
import 'report_filter_provider.dart';
import 'supabase_provider.dart';

final orderSummaryProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  ref.watch(reportFilterProvider);
  final service = ref.watch(supabaseServiceProvider);
  return await service.getOrderSummary();
});

final paymentSummaryProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  ref.watch(reportFilterProvider);
  final service = ref.watch(supabaseServiceProvider);
  return await service.getPaymentSummary();
});

final customerReportProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(reportFilterProvider);
  final service = ref.watch(supabaseServiceProvider);
  return await service.getCustomerReport();
});

final datePaymentReportProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final filter = ref.watch(reportFilterProvider);
  final service = ref.watch(supabaseServiceProvider);
  return await service.getDatePaymentReport(
    startDate: filter.startDate,
    endDate: filter.endDate,
  );
});

final customerDeliverySummaryProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final filter = ref.watch(reportFilterProvider);
  final service = ref.watch(supabaseServiceProvider);
  return await service.getCustomerDeliverySummary(
    startDate: filter.startDate,
    endDate: filter.endDate,
  );
});

/// All orders with a delivery date (pending + completed) by delivery date with customer name.
/// Used by the calendar tab. Pending and completed are styled differently in the UI.
final pendingOrdersByDateProvider =
    FutureProvider<Map<DateTime, List<PendingOrderEntry>>>((ref) async {
  final service = ref.watch(supabaseServiceProvider);
  final orders = await service.getOrders();
  final customers = await service.getCustomers();
  final nameById = {for (var c in customers) c.id: c.name};

  final withDeliveryDate =
      orders.where((o) => o.deliveryDate != null).toList();

  final Map<DateTime, List<PendingOrderEntry>> byDate = {};
  for (final order in withDeliveryDate) {
    final d = order.deliveryDate!;
    final day = DateTime(d.year, d.month, d.day);
    byDate.putIfAbsent(day, () => []).add(
      
          PendingOrderEntry(
            order: order,
            customerName: nameById[order.customerId] ?? 'Unknown',
          ),
        );
  }
  for (final list in byDate.values) {
    list.sort((a, b) => a.order.deliveryDate!.compareTo(b.order.deliveryDate!));
  }
  return byDate;
});

class PendingOrderEntry {
  const PendingOrderEntry({required this.order, required this.customerName});
  final Order order;
  final String customerName;
}

