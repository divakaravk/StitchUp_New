import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/profile.dart';
import '../../domain/models/customer.dart';
import '../../domain/models/measurement.dart';
import '../../domain/models/chudi_measurement.dart';
import '../../domain/models/blouse_measurement.dart';
import '../../domain/models/maxi_measurement.dart';
import '../../domain/models/order.dart';
import '../../domain/models/payment.dart';
import '../../domain/models/settings.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/logger.dart';
import '../../core/network/network_service.dart';

class SupabaseService {
  final SupabaseClient _client;
  final NetworkService? _networkService;

  SupabaseService(this._client, {NetworkService? networkService})
      : _networkService = networkService;

  // ============================================
  // AUTH METHODS
  // ============================================
  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<AuthResponse> signUp(String email, String password) async {
    return await _client.auth.signUp(
      email: email,
      password: password,
    );
  }

  /// Ensures a profile exists for the current user, creates one if it doesn't
  Future<Profile> ensureProfileExists() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthenticationException('User not authenticated');
    }

    // Check if profile exists
    var profile = await getProfile();
    
    if (profile == null) {
      // Create profile with default values
      profile = Profile(
        id: user.id,
        name: user.email?.split('@')[0] ?? 'User',
        phone: null,
      );
      profile = await createProfile(profile);
    }
    
    return profile;
  }

  Future<AuthResponse> signIn(String email, String password) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  // ============================================
  // PROFILE METHODS
  // ============================================
  Future<Profile?> getProfile() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return null;

    final response = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (response == null) return null;
    return Profile.fromJson(response);
  }

  Future<Profile> createProfile(Profile profile) async {
    final response = await _client
        .from('profiles')
        .insert(profile.toJson())
        .select()
        .single();
    return Profile.fromJson(response);
  }

  Future<Profile> updateProfile(Profile profile) async {
    final response = await _client
        .from('profiles')
        .update(profile.toJson())
        .eq('id', profile.id)
        .select()
        .single();
    return Profile.fromJson(response);
  }

  // ============================================
  // CUSTOMER METHODS
  // ============================================
  Future<List<Customer>> getCustomers() async {
    if (_networkService != null) {
      return await _networkService!.executeWithRetry(
        call: () async {
          final response = await _client
              .from('customers')
              .select()
              .order('created_at', ascending: false);
          return (response as List).map((e) => Customer.fromJson(e)).toList();
        },
        operationName: 'Get Customers',
      );
    }

    // Fallback without network service
    final response = await _client
        .from('customers')
        .select()
        .order('created_at', ascending: false);
    return (response as List).map((e) => Customer.fromJson(e)).toList();
  }

  /// Fetches a page of customers for lazy loading. [offset] is 0-based, [limit] is page size.
  Future<List<Customer>> getCustomersPage(int offset, int limit) async {
    if (_networkService != null) {
      return await _networkService!.executeWithRetry(
        call: () async {
          final response = await _client
              .from('customers')
              .select()
              .order('created_at', ascending: false)
              .range(offset, offset + limit - 1);
          return (response as List).map((e) => Customer.fromJson(e)).toList();
        },
        operationName: 'Get Customers Page',
      );
    }

    final response = await _client
        .from('customers')
        .select()
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);
    return (response as List).map((e) => Customer.fromJson(e)).toList();
  }

  Future<Customer?> getCustomer(String id) async {
    final response = await _client
        .from('customers')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (response == null) return null;
    return Customer.fromJson(response);
  }

  Future<Customer> createCustomer(Customer customer) async {
    // Prepare data for insertion - exclude auto-generated fields and format date
    final data = <String, dynamic>{
      'id': customer.id, // Use the provided UUID
      'user_id': customer.userId,
      'name': customer.name,
      'phone': customer.phone,
      if (customer.joinedDate != null)
        'joined_date': customer.joinedDate!.toIso8601String().split('T')[0], // Format as YYYY-MM-DD
      if (customer.remarks != null && customer.remarks!.isNotEmpty) 
        'remarks': customer.remarks,
    };

    try {
      final response = await _client
          .from('customers')
          .insert(data)
          .select()
          .single();
      return Customer.fromJson(response);
    } catch (e, stackTrace) {
      AppLogger.e('Failed to create customer', e, stackTrace);
      throw DataException(
        'Failed to create customer',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<Customer> updateCustomer(Customer customer) async {
    // Prepare data for update - exclude auto-generated fields and format date
    final data = <String, dynamic>{
      'name': customer.name,
      'phone': customer.phone,
      if (customer.joinedDate != null)
        'joined_date': customer.joinedDate!.toIso8601String().split('T')[0], // Format as YYYY-MM-DD
      if (customer.remarks != null) 'remarks': customer.remarks,
      'updated_at': DateTime.now().toIso8601String(),
    };

    final response = await _client
        .from('customers')
        .update(data)
        .eq('id', customer.id)
        .select()
        .single();
    return Customer.fromJson(response);
  }

  Future<void> deleteCustomer(String id) async {
    await _client.from('customers').delete().eq('id', id);
  }

  // ============================================
  // MEASUREMENT METHODS
  // ============================================
  Future<List<Measurement>> getMeasurements(String customerId) async {
    final response = await _client
        .from('measurements')
        .select()
        .eq('customer_id', customerId)
        .order('created_at');
    return (response as List).map((e) => Measurement.fromJson(e)).toList();
  }

  Future<List<MeasurementSummary>> getMeasurementSummaries(
    String customerId,
  ) async {
    final response = await _client
        .from('measurements')
        .select('id, measurement_type')
        .eq('customer_id', customerId)
        .order('created_at');
    return (response as List)
        .map((e) => MeasurementSummary.fromJson(e))
        .toList();
  }

  Future<Measurement?> getMeasurement(String id) async {
    final response = await _client
        .from('measurements')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (response == null) return null;
    return Measurement.fromJson(response);
  }

  Future<Measurement> createMeasurement(Measurement measurement) async {
    final response = await _client
        .from('measurements')
        .insert(measurement.toJson())
        .select()
        .single();
    return Measurement.fromJson(response);
  }

  // ============================================
  // CHUDI MEASUREMENT METHODS
  // ============================================
  Future<ChudiMeasurement?> getChudiMeasurement(String measurementId) async {
    final response = await _client
        .from('chudi_measurements')
        .select()
        .eq('measurement_id', measurementId)
        .maybeSingle();
    if (response == null) return null;
    return ChudiMeasurement.fromJson(response);
  }

  Future<ChudiMeasurement> createChudiMeasurement(
      ChudiMeasurement measurement) async {
    final response = await _client
        .from('chudi_measurements')
        .insert(measurement.toJson())
        .select()
        .single();
    return ChudiMeasurement.fromJson(response);
  }

  Future<ChudiMeasurement> updateChudiMeasurement(
      ChudiMeasurement measurement) async {
    final response = await _client
        .from('chudi_measurements')
        .update(measurement.toJson())
        .eq('id', measurement.id)
        .select()
        .single();
    return ChudiMeasurement.fromJson(response);
  }

  // ============================================
  // BLOUSE MEASUREMENT METHODS
  // ============================================
  Future<BlouseMeasurement?> getBlouseMeasurement(String measurementId) async {
    final response = await _client
        .from('blouse_measurements')
        .select()
        .eq('measurement_id', measurementId)
        .maybeSingle();
    if (response == null) return null;
    return BlouseMeasurement.fromJson(response);
  }

  Future<BlouseMeasurement> createBlouseMeasurement(
      BlouseMeasurement measurement) async {
    final response = await _client
        .from('blouse_measurements')
        .insert(measurement.toJson())
        .select()
        .single();
    return BlouseMeasurement.fromJson(response);
  }

  Future<BlouseMeasurement> updateBlouseMeasurement(
      BlouseMeasurement measurement) async {
    final response = await _client
        .from('blouse_measurements')
        .update(measurement.toJson())
        .eq('id', measurement.id)
        .select()
        .single();
    return BlouseMeasurement.fromJson(response);
  }

  // ============================================
  // MAXI MEASUREMENT METHODS
  // ============================================
  Future<MaxiMeasurement?> getMaxiMeasurement(String measurementId) async {
    final response = await _client
        .from('maxi_measurements')
        .select()
        .eq('measurement_id', measurementId)
        .maybeSingle();
    if (response == null) return null;
    return MaxiMeasurement.fromJson(response);
  }

  Future<MaxiMeasurement> createMaxiMeasurement(
      MaxiMeasurement measurement) async {
    final response = await _client
        .from('maxi_measurements')
        .insert(measurement.toJson())
        .select()
        .single();
    return MaxiMeasurement.fromJson(response);
  }

  Future<MaxiMeasurement> updateMaxiMeasurement(
      MaxiMeasurement measurement) async {
    final response = await _client
        .from('maxi_measurements')
        .update(measurement.toJson())
        .eq('id', measurement.id)
        .select()
        .single();
    return MaxiMeasurement.fromJson(response);
  }

  // ============================================
  // ORDER METHODS
  // ============================================
  Future<List<Order>> getOrders({String? customerId}) async {
    if (_networkService != null) {
      return await _networkService!.executeWithRetry(
        call: () async {
          var query = _client.from('orders').select();
          if (customerId != null) {
            query = query.eq('customer_id', customerId);
          }
          final response = await query.order('created_at', ascending: false);
          return (response as List).map((e) => Order.fromJson(e)).toList();
        },
        operationName: 'Get Orders',
      );
    }
    
    // Fallback without network service
    var query = _client.from('orders').select();
    if (customerId != null) {
      query = query.eq('customer_id', customerId);
    }
    final response = await query.order('created_at', ascending: false);
    return (response as List).map((e) => Order.fromJson(e)).toList();
  }

  Future<Order?> getOrder(String id) async {
    final response = await _client
        .from('orders')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (response == null) return null;
    return Order.fromJson(response);
  }

  Future<Order> createOrder(Order order) async {
    // Prepare data for insertion - format dates correctly for DATE type columns
    final data = <String, dynamic>{
      'id': order.id,
      'user_id': order.userId,
      'customer_id': order.customerId,
      'status': order.status.value,
      if (order.orderDate != null)
        'order_date': order.orderDate!.toIso8601String().split('T')[0], // Format as YYYY-MM-DD
      if (order.deliveryDate != null)
        'delivery_date': order.deliveryDate!.toIso8601String().split('T')[0], // Format as YYYY-MM-DD
      if (order.remarks != null && order.remarks!.isNotEmpty) 
        'remarks': order.remarks,
    };

    try {
      final response = await _client
          .from('orders')
          .insert(data)
          .select()
          .single();
      return Order.fromJson(response);
    } catch (e, stackTrace) {
      AppLogger.e('Failed to create order', e, stackTrace);
      throw DataException(
        'Failed to create order',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<Order> updateOrder(Order order) async {
    // Prepare data for update - format dates correctly for DATE type columns
    // Always include status to ensure it's updated
    final data = <String, dynamic>{
      'status': order.status.value,
      'updated_at': DateTime.now().toIso8601String(),
    };
    
    // Add order_date if provided
    if (order.orderDate != null) {
      data['order_date'] = order.orderDate!.toIso8601String().split('T')[0];
    }
    
    // Add delivery_date if provided (only update if not null)
    if (order.deliveryDate != null) {
      data['delivery_date'] = order.deliveryDate!.toIso8601String().split('T')[0];
    }
    
    // Add remarks if provided
    if (order.remarks != null && order.remarks!.isNotEmpty) {
      data['remarks'] = order.remarks;
    }

    try {
      AppLogger.d('Updating order ${order.id} with status: ${order.status.value}');
      
      final response = await _client
          .from('orders')
          .update(data)
          .eq('id', order.id)
          .select()
          .single();
      
      final updatedOrder = Order.fromJson(response);
      
      // Verify the status was actually updated in the response
      if (updatedOrder.status != order.status) {
        AppLogger.w(
          'Status mismatch! Expected ${order.status.value}, got ${updatedOrder.status.value}',
        );
        // Don't throw here, just log - the database might have constraints
      }
      
      AppLogger.i('Order updated successfully: ${updatedOrder.id} with status: ${updatedOrder.status.value}');
      
      return updatedOrder;
    } catch (e, stackTrace) {
      AppLogger.e('Failed to update order ${order.id}', e, stackTrace);
      throw DataException(
        'Failed to update order',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> deleteOrder(String id) async {
    await _client.from('orders').delete().eq('id', id);
  }

  // ============================================
  // PAYMENT METHODS
  // ============================================
  Future<List<Payment>> getPayments({String? orderId, String? customerId}) async {
    var query = _client.from('payments').select();
    if (orderId != null) {
      query = query.eq('order_id', orderId);
    }
    if (customerId != null) {
      query = query.eq('customer_id', customerId);
    }
    final response = await query.order('created_at', ascending: false);
    return (response as List).map((e) => Payment.fromJson(e)).toList();
  }

  Future<Payment?> getPayment(String id) async {
    final response = await _client
        .from('payments')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (response == null) return null;
    return Payment.fromJson(response);
  }

  Future<Payment> createPayment(Payment payment) async {
    // Prepare data for insertion - format date correctly for DATE type column
    final data = <String, dynamic>{
      'id': payment.id,
      'user_id': payment.userId,
      'customer_id': payment.customerId,
      'amount': payment.amount,
      'payment_mode': payment.paymentMode.value,
      'is_received': payment.isReceived,
      if (payment.orderId != null) 'order_id': payment.orderId,
      if (payment.paymentDate != null)
        'payment_date': payment.paymentDate!.toIso8601String().split('T')[0], // Format as YYYY-MM-DD
    };

    try {
      final response = await _client
          .from('payments')
          .insert(data)
          .select()
          .single();
      return Payment.fromJson(response);
    } catch (e, stackTrace) {
      AppLogger.e('Failed to create payment', e, stackTrace);
      throw DataException(
        'Failed to create payment',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<Payment> updatePayment(Payment payment) async {
    // Prepare data for update - format date correctly for DATE type column
    final data = <String, dynamic>{
      'amount': payment.amount,
      'payment_mode': payment.paymentMode.value,
      'is_received': payment.isReceived,
      if (payment.orderId != null) 'order_id': payment.orderId,
      if (payment.paymentDate != null)
        'payment_date': payment.paymentDate!.toIso8601String().split('T')[0], // Format as YYYY-MM-DD
    };

    try {
      final response = await _client
          .from('payments')
          .update(data)
          .eq('id', payment.id)
          .select()
          .single();
      return Payment.fromJson(response);
    } catch (e, stackTrace) {
      AppLogger.e('Failed to update payment', e, stackTrace);
      throw DataException(
        'Failed to update payment',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> deletePayment(String id) async {
    await _client.from('payments').delete().eq('id', id);
  }

  // ============================================
  // SETTINGS METHODS
  // ============================================
  Future<AppSettings?> getSettings() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return null;

    final response = await _client
        .from('settings')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    if (response == null) return null;
    return AppSettings.fromJson(response);
  }

  Future<AppSettings> createOrUpdateSettings(AppSettings settings) async {
    final response = await _client
        .from('settings')
        .upsert(settings.toJson())
        .select()
        .single();
    return AppSettings.fromJson(response);
  }

  // ============================================
  // REPORT METHODS (Using SQL Views)
  // ============================================
  Future<Map<String, dynamic>> getOrderSummary() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return {};

    final response = await _client
        .from('v_order_summary')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    return response ?? {};
  }

  Future<Map<String, dynamic>> getPaymentSummary() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return {};

    final response = await _client
        .from('v_payment_summary')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    return response ?? {};
  }

  Future<List<Map<String, dynamic>>> getCustomerReport() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    final response = await _client
        .from('v_customer_report')
        .select()
        .eq('user_id', userId);
    return (response as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> getDatePaymentReport({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    final response = await _client
        .from('v_date_payment_report')
        .select()
        .eq('user_id', userId)
        .order('payment_date', ascending: false);
    var list = (response as List).cast<Map<String, dynamic>>();
    if (startDate != null || endDate != null) {
      list = _filterListByDate(
        list,
        'payment_date',
        startDate: startDate,
        endDate: endDate,
      );
    }
    return list;
  }

  Future<List<Map<String, dynamic>>> getCustomerDeliverySummary({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    final response = await _client
        .from('v_customer_delivery_summary')
        .select()
        .eq('user_id', userId)
        .order('delivery_date', ascending: false);
    var list = (response as List).cast<Map<String, dynamic>>();
    if (startDate != null || endDate != null) {
      list = _filterListByDate(
        list,
        'delivery_date',
        startDate: startDate,
        endDate: endDate,
      );
    }
    return list;
  }

  static List<Map<String, dynamic>> _filterListByDate(
    List<Map<String, dynamic>> list,
    String dateKey, {
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return list.where((e) {
      final value = e[dateKey];
      if (value == null) return false;
      DateTime date;
      if (value is String) {
        date = DateTime.tryParse(value) ?? DateTime(0);
      } else if (value is DateTime) {
        date = value;
      } else {
        return false;
      }
      final dayStart = DateTime(date.year, date.month, date.day);
      if (startDate != null) {
        final rangeStart = DateTime(startDate.year, startDate.month, startDate.day);
        if (dayStart.isBefore(rangeStart)) return false;
      }
      if (endDate != null) {
        final rangeEnd = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);
        if (dayStart.isAfter(rangeEnd)) return false;
      }
      return true;
    }).toList();
  }
}

