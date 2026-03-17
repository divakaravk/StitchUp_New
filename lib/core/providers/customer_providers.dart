import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/supabase_service.dart';
import '../../domain/models/customer.dart';
import '../../core/utils/logger.dart';
import 'supabase_provider.dart';

final customersProvider = FutureProvider<List<Customer>>((ref) async {
  final service = ref.watch(supabaseServiceProvider);
  return await service.getCustomers();
});

final customerProvider = FutureProvider.family<Customer?, String>((ref, id) async {
  final service = ref.watch(supabaseServiceProvider);
  return await service.getCustomer(id);
});

/// State for lazy-loaded customer list.
class CustomerListState {
  const CustomerListState({
    this.items = const [],
    this.hasMore = true,
    this.isLoadingMore = false,
    this.isLoading = true,
    this.error,
    this.stackTrace,
  });

  final List<Customer> items;
  final bool hasMore;
  final bool isLoadingMore;
  final bool isLoading;
  final Object? error;
  final StackTrace? stackTrace;

  CustomerListState copyWith({
    List<Customer>? items,
    bool? hasMore,
    bool? isLoadingMore,
    bool? isLoading,
    Object? error,
    StackTrace? stackTrace,
  }) {
    return CustomerListState(
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      stackTrace: stackTrace ?? this.stackTrace,
    );
  }
}

final customerListNotifierProvider =
    StateNotifierProvider<CustomerListNotifier, CustomerListState>((ref) {
  final service = ref.watch(supabaseServiceProvider);
  return CustomerListNotifier(service, ref);
});

class CustomerListNotifier extends StateNotifier<CustomerListState> {
  CustomerListNotifier(this._service, this._ref)
      : super(const CustomerListState()) {
    loadCustomers();
  }

  final SupabaseService _service;
  final Ref _ref;

  static const int _pageSize = 20;

  Future<void> loadCustomers() async {
    state = state.copyWith(
      items: [],
      hasMore: true,
      isLoading: true,
      error: null,
      stackTrace: null,
    );
    try {
      final page = await _service.getCustomersPage(0, _pageSize);
      state = state.copyWith(
        items: page,
        hasMore: page.length >= _pageSize,
        isLoading: false,
      );
    } catch (e, stack) {
      AppLogger.e('Failed to load customers', e, stack);
      state = state.copyWith(
        isLoading: false,
        error: e,
        stackTrace: stack,
      );
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore || state.isLoading) return;
    state = state.copyWith(isLoadingMore: true);
    try {
      final offset = state.items.length;
      final page = await _service.getCustomersPage(offset, _pageSize);
      final newItems = [...state.items, ...page];
      state = state.copyWith(
        items: newItems,
        hasMore: page.length >= _pageSize,
        isLoadingMore: false,
      );
    } catch (e, stack) {
      AppLogger.e('Failed to load more customers', e, stack);
      state = state.copyWith(
        isLoadingMore: false,
        error: e,
        stackTrace: stack,
      );
    }
  }

  Future<void> createCustomer(Customer customer) async {
    try {
      await _service.createCustomer(customer);
      await loadCustomers();
      _ref.invalidate(customersProvider);
    } catch (e, stack) {
      AppLogger.e('Failed to create customer', e, stack);
      state = state.copyWith(error: e, stackTrace: stack);
    }
  }

  Future<void> updateCustomer(Customer customer) async {
    try {
      await _service.updateCustomer(customer);
      await loadCustomers();
      _ref.invalidate(customersProvider);
      _ref.invalidate(customerProvider(customer.id));
    } catch (e, stack) {
      AppLogger.e('Failed to update customer', e, stack);
      state = state.copyWith(error: e, stackTrace: stack);
    }
  }

  Future<void> deleteCustomer(String id) async {
    try {
      await _service.deleteCustomer(id);
      await loadCustomers();
      _ref.invalidate(customersProvider);
      _ref.invalidate(customerProvider(id));
    } catch (e, stack) {
      AppLogger.e('Failed to delete customer', e, stack);
      state = state.copyWith(error: e, stackTrace: stack);
    }
  }
}

