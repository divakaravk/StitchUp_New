import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../../core/providers/customer_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../domain/models/customer.dart';
import '../../widgets/network_aware_widget.dart';
import 'customer_detail_screen.dart';
import 'customer_form_sheet.dart';
import '../orders/add_order_screen.dart';

class CustomerListScreen extends ConsumerStatefulWidget {
  const CustomerListScreen({super.key});

  @override
  ConsumerState<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends ConsumerState<CustomerListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Customer> _filterCustomers(List<Customer> customers) {
    if (_searchQuery.isEmpty) return customers;
    
    final query = _searchQuery.toLowerCase();
    return customers.where((customer) {
      return customer.name.toLowerCase().contains(query) ||
             customer.phone.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    
    return NetworkAwareWidget(
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              _CustomerAppBar(
                onAddPressed: () => _showCustomerForm(context, ref),
              ),
            ];
          },
          body: _CustomerListBody(
            searchController: _searchController,
            searchQuery: _searchQuery,
            onSearchChanged: (value) => setState(() => _searchQuery = value),
            onSearchCleared: () => setState(() {
              _searchController.clear();
              _searchQuery = '';
            }),
            onAddCustomer: () => _showCustomerForm(context, ref),
            onCustomerTap: (customer) => _handleSingleTap(context, customer),
            onCustomerDoubleTap: (customer) => _handleDoubleTap(context, ref, customer),
            onCustomerSwipe: (customer) => _handleSwipe(context, ref, customer),
            filterCustomers: _filterCustomers,
          ),
        ),
        floatingActionButton: _AddCustomerFAB(
          onPressed: () => _showCustomerForm(context, ref),
        ),
      ),
    );
  }

  void _handleSingleTap(BuildContext context, Customer customer) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CustomerDetailScreen(customerId: customer.id),
      ),
    );
  }

  void _handleDoubleTap(BuildContext context, WidgetRef ref, Customer customer) {
    _showCustomerForm(context, ref, customer: customer);
  }

  void _handleSwipe(BuildContext context, WidgetRef ref, Customer customer) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddOrderScreen(customerId: customer.id),
      ),
    );
  }

  void _showCustomerForm(BuildContext context, WidgetRef ref, {Customer? customer}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => CustomerFormSheet(
        customer: customer,
        onSaved: () {
          Navigator.pop(context);
          ref.read(customerListNotifierProvider.notifier).loadCustomers();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(customer == null 
                  ? 'Customer added successfully' 
                  : 'Customer updated successfully'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        },
      ),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  final Customer customer;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;
  final VoidCallback onSwipe;

  const _CustomerCard({
    required this.customer,
    required this.onTap,
    required this.onDoubleTap,
    required this.onSwipe,
  });

  static String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final initials = customer.name
        .split(' ')
        .take(2)
        .map((word) => word.isNotEmpty ? word[0].toUpperCase() : '')
        .join();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Slidable(
        endActionPane: ActionPane(
          motion: const StretchMotion(),
          extentRatio: 0.25,
          children: [
            SlidableAction(
              onPressed: (_) => onSwipe(),
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              icon: Icons.add_shopping_cart_rounded,
              label: 'New Order',
              borderRadius: BorderRadius.circular(12),
            ),
          ],
        ),
        child: Stack(
          children: [
            Material(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: onTap,
                onDoubleTap: onDoubleTap,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        initials,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customer.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              Icons.phone_outlined,
                              size: 14,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              customer.phone,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        if (customer.joinedDate != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            _formatDate(customer.joinedDate!),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.outline,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colorScheme.outline,
                    size: 22,
                  ),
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
                  color: colorScheme.primary,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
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

class _EmptyState extends StatelessWidget {
  final VoidCallback onAddCustomer;

  const _EmptyState({required this.onAddCustomer});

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
              Icons.people_outline_rounded,
              size: 64,
              color: colorScheme.outline,
            ),
            const SizedBox(height: 24),
            Text(
              'No Customers Yet',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add your first customer to manage orders and payments.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: onAddCustomer,
              icon: const Icon(Icons.person_add_rounded, size: 20),
              label: const Text('Add Customer'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shimmer placeholder box that matches the customer list layout.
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
    // Stops must be ascending: 0 <= s1 <= t <= s2 <= 1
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

class _CustomerCardSkeleton extends StatelessWidget {
  const _CustomerCardSkeleton({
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
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _ShimmerBox(
            width: 42,
            height: 42,
            borderRadius: BorderRadius.circular(10),
            animationValue: animationValue,
            baseColor: shimmerBase,
            highlightColor: highlightColor,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ShimmerBox(
                  width: double.infinity,
                  height: 14,
                  borderRadius: BorderRadius.circular(4),
                  animationValue: animationValue,
                  baseColor: shimmerBase,
                  highlightColor: highlightColor,
                ),
                const SizedBox(height: 8),
                _ShimmerBox(
                  width: 120,
                  height: 12,
                  borderRadius: BorderRadius.circular(4),
                  animationValue: animationValue,
                  baseColor: shimmerBase,
                  highlightColor: highlightColor,
                ),
                const SizedBox(height: 6),
                _ShimmerBox(
                  width: 80,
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

class _CustomerListSkeleton extends StatefulWidget {
  const _CustomerListSkeleton();

  @override
  State<_CustomerListSkeleton> createState() => _CustomerListSkeletonState();
}

class _CustomerListSkeletonState extends State<_CustomerListSkeleton>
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

    return Column(
      children: [
        const SizedBox(height: 24),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            itemCount: 8,
            physics: const NeverScrollableScrollPhysics(),
            itemBuilder: (context, index) {
              return AnimatedBuilder(
                animation: _animation,
                builder: (context, _) {
                  return _CustomerCardSkeleton(
                    animationValue: _animation.value,
                    baseColor: cardColor,
                    shimmerBase: shimmerBase,
                    highlightColor: shimmerHighlight,
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// Optimized extracted widgets to prevent unnecessary rebuilds

class _CustomerAppBar extends StatelessWidget {
  final VoidCallback onAddPressed;

  const _CustomerAppBar({required this.onAddPressed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SliverAppBar(
      expandedHeight: 140,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          final top = MediaQuery.paddingOf(context).top;
          final collapsed = constraints.biggest.height <= (kToolbarHeight + top);
          return Stack(
            children: [
              // Background with soft primary tint and bottom curve
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        colorScheme.primaryContainer.withValues(alpha: 0.45),
                        colorScheme.primaryContainer.withValues(alpha: 0.15),
                        colorScheme.surface,
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                  ),
                ),
              ),
              // Bottom curved edge
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: CustomPaint(
                  size: const Size(double.infinity, 24),
                  painter: _AppBarCurvePainter(color: colorScheme.surface),
                ),
              ),
              // Content
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 12, 20),
                  child: Row(
                    children: [
                      // Title block
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: colorScheme.surface.withValues(alpha: 0.85),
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
                                Icons.people_rounded,
                                size: 26,
                                color: colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Customers',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.onSurface,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                if (!collapsed) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Manage your contacts',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Add button
                   /*    Material(
                        color: colorScheme.primary,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: onAddPressed,
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add_rounded, size: 20, color: colorScheme.onPrimary),
                                const SizedBox(width: 6),
                                Text(
                                  'Add',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: colorScheme.onPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                   */  ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Paints a smooth curve at the bottom of the app bar.
class _AppBarCurvePainter extends CustomPainter {
  _AppBarCurvePainter({required this.color});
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

class _CustomerListBody extends ConsumerStatefulWidget {
  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchCleared;
  final VoidCallback onAddCustomer;
  final Function(Customer) onCustomerTap;
  final Function(Customer) onCustomerDoubleTap;
  final Function(Customer) onCustomerSwipe;
  final List<Customer> Function(List<Customer>) filterCustomers;

  const _CustomerListBody({
    required this.searchController,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onSearchCleared,
    required this.onAddCustomer,
    required this.onCustomerTap,
    required this.onCustomerDoubleTap,
    required this.onCustomerSwipe,
    required this.filterCustomers,
  });

  @override
  ConsumerState<_CustomerListBody> createState() => _CustomerListBodyState();
}

class _CustomerListBodyState extends ConsumerState<_CustomerListBody> {
  final ScrollController _scrollController = ScrollController();
  static const double _loadMoreThreshold = 200;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final controller = _scrollController;
    if (!controller.hasClients) return;
    final maxScroll = controller.position.maxScrollExtent;
    final currentScroll = controller.offset;
    if (maxScroll - currentScroll <= _loadMoreThreshold) {
      ref.read(customerListNotifierProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(customerListNotifierProvider);

    if (state.isLoading && state.items.isEmpty) {
      return const _CustomerListSkeleton();
    }

    if (state.error != null && state.items.isEmpty) {
      final error = state.error!;
      final isOffline = error is NetworkException && error.isOffline;
      return NetworkErrorWidget(
        message: error is NetworkException
            ? error.userMessage
            : 'Failed to load customers. Please try again.',
        onRetry: () => ref.read(customerListNotifierProvider.notifier).loadCustomers(),
        isOffline: isOffline,
      );
    }

    if (state.items.isEmpty) {
      return _EmptyState(onAddCustomer: widget.onAddCustomer);
    }

    final filteredCustomers = widget.filterCustomers(state.items);

    return Column(
      children: [
        _SearchBar(
          controller: widget.searchController,
          searchQuery: widget.searchQuery,
          onChanged: widget.onSearchChanged,
          onClear: widget.onSearchCleared,
        ),
        Expanded(
          child: filteredCustomers.isEmpty
              ? const _NoSearchResults()
              : RefreshIndicator(
                  onRefresh: () async {
                    ref.read(customerListNotifierProvider.notifier).loadCustomers();
                  },
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: filteredCustomers.length + (state.hasMore || state.isLoadingMore ? 1 : 0),
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    itemBuilder: (context, index) {
                      if (index >= filteredCustomers.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: state.isLoadingMore
                                ? const SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        );
                      }
                      final customer = filteredCustomers[index];
                      return _CustomerCard(
                        customer: customer,
                        onTap: () => widget.onCustomerTap(customer),
                        onDoubleTap: () => widget.onCustomerDoubleTap(customer),
                        onSwipe: () => widget.onCustomerSwipe(customer),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String searchQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchBar({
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
          hintText: 'Search by name or phone',
          filled: true,
          fillColor: colorScheme.surfaceContainerLow,
          prefixIcon: Icon(Icons.search_rounded, size: 22, color: colorScheme.onSurfaceVariant),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear_rounded, size: 20, color: colorScheme.onSurfaceVariant),
                  onPressed: onClear,
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          constraints: const BoxConstraints(minHeight: 52),
        ),
        onChanged: onChanged,
      ),
    );
  }
}

class _NoSearchResults extends StatelessWidget {
  const _NoSearchResults();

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
            'No customers found',
            style: theme.textTheme.bodyLarge?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _AddCustomerFAB extends StatelessWidget {
  final VoidCallback onPressed;

  const _AddCustomerFAB({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return FloatingActionButton.extended(
      onPressed: onPressed,
      icon: const Icon(Icons.person_add_rounded),
      label: const Text('Add Customer'),
      backgroundColor: colorScheme.primaryContainer,
      foregroundColor: colorScheme.onPrimaryContainer,
    );
  }
}

