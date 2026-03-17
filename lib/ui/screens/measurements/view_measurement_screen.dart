import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/providers/measurement_providers.dart';
import '../../../core/utils/error_messages.dart';
import '../../../domain/models/measurement.dart';

double _cmToInch(double cm) => cm * 0.3937007874;
String _inchDisplay(double? cm) =>
    cm == null ? '' : ((_cmToInch(cm) * 10).round() / 10).toStringAsFixed(1);

class ViewMeasurementScreen extends ConsumerStatefulWidget {
  final String customerId;
  final String? initialMeasurementId;

  const ViewMeasurementScreen({
    super.key,
    required this.customerId,
    this.initialMeasurementId,
  });

  @override
  ConsumerState<ViewMeasurementScreen> createState() =>
      _ViewMeasurementScreenState();
}

class _ViewMeasurementScreenState
    extends ConsumerState<ViewMeasurementScreen> with SingleTickerProviderStateMixin {
  String? _selectedMeasurementId;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  MeasurementSummary _resolveInitialSummary(
    List<MeasurementSummary> summaries,
  ) {
    if (widget.initialMeasurementId != null) {
      for (final summary in summaries) {
        if (summary.id == widget.initialMeasurementId) {
          return summary;
        }
      }
    }
    return summaries.first;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final summariesAsync =
        ref.watch(customerMeasurementSummariesProvider(widget.customerId));

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: colorScheme.surface,
        surfaceTintColor: colorScheme.surfaceTint,
        title: Text(
          'Measurements',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 18,
            color: colorScheme.onSurface,
          ),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(20),
          ),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      body: summariesAsync.when(
        data: (summaries) {
          if (summaries.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(alpha: 0.4),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.straighten_rounded,
                      size: 64,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'No Measurements Found',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add measurements to get started',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          }

          final initialSummary = _resolveInitialSummary(summaries);
          final hasSelected = _selectedMeasurementId != null &&
              summaries.any((summary) => summary.id == _selectedMeasurementId);
          if (!hasSelected) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              setState(() {
                _selectedMeasurementId = initialSummary.id;
              });
            });
          }

          final selectedSummary = summaries.firstWhere(
            (summary) => summary.id == _selectedMeasurementId,
            orElse: () => initialSummary,
          );

          return Column(
            children: [
              // Measurement Type Filter Tabs
              Container(
                margin: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  labelColor: colorScheme.onPrimaryContainer,
                  unselectedLabelColor: colorScheme.onSurfaceVariant,
                  labelStyle: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                  unselectedLabelStyle: GoogleFonts.poppins(
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  padding: const EdgeInsets.all(4),
                  tabs: [
                    Tab(
                      icon: Icon(Icons.checkroom_rounded, size: 20),
                      text: 'Chudi',
                    ),
                    Tab(
                      icon: Icon(Icons.woman_rounded, size: 20),
                      text: 'Blouse',
                    ),
                    Tab(
                      icon: Icon(Icons.airline_seat_flat_rounded, size: 20),
                      text: 'Maxi',
                    ),
                  ],
                ),
              ),

              // Measurement selector if multiple
              if (summaries.length > 1)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Version',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: summaries.map((summary) {
                          final isSelected = summary.id == selectedSummary.id;
                          return FilterChip(
                            label: Text(
                              summary.measurementType.value,
                              style: TextStyle(
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                fontSize: 12,
                                letterSpacing: 0.3,
                              ),
                            ),
                            selected: isSelected,
                            onSelected: (_) {
                              setState(() {
                                _selectedMeasurementId = summary.id;
                              });
                            },
                            selectedColor: colorScheme.primaryContainer,
                            checkmarkColor: colorScheme.primary,
                            side: BorderSide(
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant,
                              width: 1.5,
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),

              // Measurement Content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildMeasurementContent('chudi', selectedSummary.id),
                    _buildMeasurementContent('blouse', selectedSummary.id),
                    _buildMeasurementContent('maxi', selectedSummary.id),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer.withValues(alpha: 0.4),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.error_outline_rounded,
                  size: 64,
                  color: colorScheme.error,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Error Loading Measurements',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  error.toString(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMeasurementContent(String type, String measurementId) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
      child: _MeasurementTypeSection(
        measurementId: measurementId,
        type: type,
      ),
    );
  }
}

class _MeasurementTypeSection extends ConsumerWidget {
  final String measurementId;
  final String type;

  const _MeasurementTypeSection({
    required this.measurementId,
    required this.type,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    Widget content;
    if (type == 'chudi') {
      final chudiAsync = ref.watch(chudiMeasurementProvider(measurementId));
      content = chudiAsync.when(
        data: (chudi) {
          if (chudi == null) {
            return _buildEmptyState(context, 'Chudi');
          }
          return _buildChudiFields(chudi, theme, colorScheme);
        },
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          ),
        ),
        error: (error, stack) {
          ErrorMessages.handleAndLog(error, context: 'Load chudi measurement');
          return _buildErrorState(context, colorScheme);
        },
      );
    } else if (type == 'blouse') {
      final blouseAsync = ref.watch(blouseMeasurementProvider(measurementId));
      content = blouseAsync.when(
        data: (blouse) {
          if (blouse == null) {
            return _buildEmptyState(context, 'Blouse');
          }
          return _buildBlouseFields(blouse, theme, colorScheme);
        },
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          ),
        ),
        error: (error, stack) {
          ErrorMessages.handleAndLog(error, context: 'Load blouse measurement');
          return _buildErrorState(context, colorScheme);
        },
      );
    } else {
      final maxiAsync = ref.watch(maxiMeasurementProvider(measurementId));
      content = maxiAsync.when(
        data: (maxi) {
          if (maxi == null) {
            return _buildEmptyState(context, 'Maxi');
          }
          return _buildMaxiFields(maxi, theme, colorScheme);
        },
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          ),
        ),
        error: (error, stack) {
          ErrorMessages.handleAndLog(error, context: 'Load maxi measurement');
          return _buildErrorState(context, colorScheme);
        },
      );
    }

    return content;
  }

  Widget _buildEmptyState(BuildContext context, String typeName) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.straighten_rounded,
              size: 48,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No $typeName Measurements',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Measurements for $typeName have not been added yet',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, ColorScheme colorScheme) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.error.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: colorScheme.error,
            size: 48,
          ),
          const SizedBox(height: 16),
          Text(
            'Error Loading Measurements',
            style: theme.textTheme.titleMedium?.copyWith(
              color: colorScheme.error,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildChudiFields(chudi, ThemeData theme, ColorScheme colorScheme) {
    final topFields = <Map<String, dynamic>>[
      {'label': 'Top Length', 'value': chudi.topLength, 'icon': Icons.height_rounded},
      {'label': 'Chest', 'value': chudi.chest, 'icon': Icons.monitor_heart_rounded},
      {'label': 'Hip', 'value': chudi.hip, 'icon': Icons.straighten_rounded},
      {'label': 'Waist', 'value': chudi.waist, 'icon': Icons.width_normal_rounded},
      {'label': 'Sleeve Length', 'value': chudi.sleeveLength, 'icon': Icons.straighten_rounded},
      {'label': 'Arm Hole', 'value': chudi.armHole, 'icon': Icons.circle_outlined},
      {'label': 'Cap Height', 'value': chudi.capHeight, 'icon': Icons.height_rounded},
      {'label': 'Front Neck', 'value': chudi.frontNeck, 'icon': Icons.splitscreen_rounded},
      {'label': 'Back Neck', 'value': chudi.backNeck, 'icon': Icons.splitscreen_rounded},
      {'label': 'Shoulder', 'value': chudi.shoulder, 'icon': Icons.straighten_rounded},
    ];

    final pantFields = <Map<String, dynamic>>[
      {'label': 'Pant Length', 'value': chudi.pantLength, 'icon': Icons.height_rounded},
      {'label': 'Pant Waist', 'value': chudi.pantWaist, 'icon': Icons.width_normal_rounded},
      {'label': 'Pant Bottom Round', 'value': chudi.pantBottomRound, 'icon': Icons.circle_outlined},
    ];

    return Column(
      children: [
        _buildCategoryCard('Top Measurements', topFields, theme, colorScheme, colorScheme.primary),
        const SizedBox(height: 12),
        _buildCategoryCard('Pant Measurements', pantFields, theme, colorScheme, colorScheme.primaryContainer),
      ],
    );
  }

  Widget _buildBlouseFields(blouse, ThemeData theme, ColorScheme colorScheme) {
    final fields = <Map<String, dynamic>>[
      {'label': 'Height', 'value': blouse.height, 'icon': Icons.height_rounded},
      {'label': 'Chest', 'value': blouse.chest, 'icon': Icons.monitor_heart_rounded},
      {'label': 'Hip', 'value': blouse.hip, 'icon': Icons.straighten_rounded},
      {'label': 'Sleeve Length', 'value': blouse.sleeveLength, 'icon': Icons.straighten_rounded},
      {'label': 'Arm Hole', 'value': blouse.armHole, 'icon': Icons.circle_outlined},
      {'label': 'Bottom Round', 'value': blouse.bottomRound, 'icon': Icons.circle_outlined},
      {'label': 'Cap Height', 'value': blouse.capHeight, 'icon': Icons.height_rounded},
      {'label': 'Neck Front', 'value': blouse.neckFront, 'icon': Icons.splitscreen_rounded},
      {'label': 'Neck Back', 'value': blouse.neckBack, 'icon': Icons.splitscreen_rounded},
      {'label': 'Neck Width', 'value': blouse.neckWidth, 'icon': Icons.width_normal_rounded},
      {'label': 'Shoulder', 'value': blouse.shoulder, 'icon': Icons.straighten_rounded},
      {'label': 'Front Length', 'value': blouse.frontLength, 'icon': Icons.height_rounded},
    ];

    return _buildCategoryCard('Blouse Measurements', fields, theme, colorScheme, colorScheme.tertiary);
  }

  Widget _buildMaxiFields(maxi, ThemeData theme, ColorScheme colorScheme) {
    final fields = <Map<String, dynamic>>[
      {'label': 'Full Height', 'value': maxi.fullHeight, 'icon': Icons.height_rounded},
      {'label': 'Top Length', 'value': maxi.topLength, 'icon': Icons.height_rounded},
      {'label': 'Chest', 'value': maxi.chest, 'icon': Icons.monitor_heart_rounded},
      {'label': 'Hip', 'value': maxi.hip, 'icon': Icons.straighten_rounded},
      {'label': 'Waist', 'value': maxi.waist, 'icon': Icons.width_normal_rounded},
      {'label': 'Sleeve Length', 'value': maxi.sleeveLength, 'icon': Icons.straighten_rounded},
      {'label': 'Arm Hole', 'value': maxi.armHole, 'icon': Icons.circle_outlined},
      {'label': 'Bottom Round', 'value': maxi.bottomRound, 'icon': Icons.circle_outlined},
      {'label': 'Cap Height', 'value': maxi.capHeight, 'icon': Icons.height_rounded},
      {'label': 'Front Neck', 'value': maxi.frontNeck, 'icon': Icons.splitscreen_rounded},
      {'label': 'Back Neck', 'value': maxi.backNeck, 'icon': Icons.splitscreen_rounded},
      {'label': 'Neck Width', 'value': maxi.neckWidth, 'icon': Icons.width_normal_rounded},
      {'label': 'Shoulder', 'value': maxi.shoulder, 'icon': Icons.straighten_rounded},
    ];

    return _buildCategoryCard('Maxi Measurements', fields, theme, colorScheme, colorScheme.secondary);
  }

  Widget _buildCategoryCard(
    String title,
    List<Map<String, dynamic>> fields,
    ThemeData theme,
    ColorScheme colorScheme,
    Color accentColor,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.straighten_rounded,
                    color: accentColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: fields.map((field) {
                final value = field['value'] as double?;
                final icon = field['icon'] as IconData;
                final inchStr = value != null ? _inchDisplay(value) : null;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          icon,
                          size: 16,
                          color: accentColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          field['label'] as String,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Text(
                        value != null ? '$inchStr in' : 'Not set',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: value != null ? accentColor : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
