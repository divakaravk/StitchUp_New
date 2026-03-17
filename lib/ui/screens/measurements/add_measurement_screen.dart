import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';
import '../../../core/providers/supabase_provider.dart';
import '../../../core/providers/measurement_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/logger.dart';
import '../../../domain/models/measurement.dart';
import '../../../domain/models/chudi_measurement.dart';
import '../../../domain/models/blouse_measurement.dart';
import '../../../domain/models/maxi_measurement.dart';
import '../../../domain/config/measurement_config.dart';
import '../../widgets/measurement_form_builder.dart';

class AddMeasurementScreen extends ConsumerStatefulWidget {
  final String customerId;
  final String? measurementId; // For editing existing measurement

  const AddMeasurementScreen({
    super.key,
    required this.customerId,
    this.measurementId,
  });

  @override
  ConsumerState<AddMeasurementScreen> createState() => _AddMeasurementScreenState();
}

class _AddMeasurementScreenState extends ConsumerState<AddMeasurementScreen> {
  final _formKey = GlobalKey<FormState>();
  MeasurementType _selectedType = MeasurementType.all;
  Map<String, double?> _measurementValues = {};
  Map<String, double?> _allMeasurementValues = {};
  bool _isLoading = false;
  bool _isLoadingData = true;
  String? _existingChudiId;
  String? _existingBlouseId;
  String? _existingMaxiId;

  String _prefixedKey(MeasurementType type, String key) {
    switch (type) {
      case MeasurementType.chudi:
        return 'chudi_$key';
      case MeasurementType.blouse:
        return 'blouse_$key';
      case MeasurementType.maxi:
        return 'maxi_$key';
      case MeasurementType.all:
        return key;
    }
  }

  double? _valueForAll(MeasurementType type, String key) {
    return _allMeasurementValues[_prefixedKey(type, key)];
  }

  void _addLoadedValue(
    Map<String, double?> loadedValues,
    MeasurementType type,
    String key,
    double? value, {
    required bool usePrefixedKeys,
  }) {
    loadedValues[usePrefixedKeys ? _prefixedKey(type, key) : key] = value;
  }

  Map<String, double?> _valuesForType(MeasurementType type) {
    if (type == MeasurementType.all) {
      return Map<String, double?>.from(_allMeasurementValues);
    }
    final fields = MeasurementConfig.getFieldsForType(type);
    final values = <String, double?>{};
    for (final field in fields) {
      final prefixedKey = _prefixedKey(type, field.key);
      if (_allMeasurementValues.containsKey(prefixedKey)) {
        values[field.key] = _allMeasurementValues[prefixedKey];
      } else if (_measurementValues.containsKey(field.key)) {
        values[field.key] = _measurementValues[field.key];
      } else {
        values[field.key] = null;
      }
    }
    return values;
  }

  void _updateValuesForType(MeasurementType type, Map<String, double?> values) {
    if (type == MeasurementType.all) {
      _allMeasurementValues = Map<String, double?>.from(values);
      _measurementValues = values;
      return;
    }
    for (final entry in values.entries) {
      _allMeasurementValues[_prefixedKey(type, entry.key)] = entry.value;
    }
    _measurementValues = values;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = ref.read(currentUserProvider);
      if (user == null) {
        throw const AuthenticationException('User not logged in');
      }

      final service = ref.read(supabaseServiceProvider);

      Measurement measurement;
      if (widget.measurementId != null) {
        // Update existing measurement
        final existingMeasurementAsync = ref.read(measurementProvider(widget.measurementId!));
        final existingMeasurement = existingMeasurementAsync.when(
          data: (m) => m,
          loading: () => null,
          error: (e, stackTrace) {
            AppLogger.e('Error loading measurement', e, stackTrace);
            return null;
          },
        );
        if (existingMeasurement == null) {
          throw const DataException('Measurement not found');
        }
        measurement = existingMeasurement.copyWith(measurementType: _selectedType);
        // Note: We don't update the measurement record itself, just the type-specific records
      } else {
        // Create new measurement record
        measurement = Measurement(
          id: const Uuid().v4(),
          userId: user.id,
          customerId: widget.customerId,
          measurementType: _selectedType,
        );
        measurement = await service.createMeasurement(measurement);
      }

      final measurementId = widget.measurementId ?? measurement.id;

      // Create or update specific measurement type record
      switch (_selectedType) {
        case MeasurementType.chudi:
          if (_existingChudiId != null) {
            // Update existing
            await service.updateChudiMeasurement(
              ChudiMeasurement(
                id: _existingChudiId!,
                measurementId: measurementId,
              topLength: _measurementValues['topLength'],
              chest: _measurementValues['chest'],
              hip: _measurementValues['hip'],
              waist: _measurementValues['waist'],
              sleeveLength: _measurementValues['sleeveLength'],
              armHole: _measurementValues['armHole'],
              capHeight: _measurementValues['capHeight'],
              frontNeck: _measurementValues['frontNeck'],
              backNeck: _measurementValues['backNeck'],
              shoulder: _measurementValues['shoulder'],
              pantLength: _measurementValues['pantLength'],
              pantWaist: _measurementValues['pantWaist'],
              pantBottomRound: _measurementValues['pantBottomRound'],
              ),
            );
          } else {
            // Create new
            await service.createChudiMeasurement(
              ChudiMeasurement(
                id: const Uuid().v4(),
                measurementId: measurementId,
                topLength: _measurementValues['topLength'],
                chest: _measurementValues['chest'],
                hip: _measurementValues['hip'],
                waist: _measurementValues['waist'],
                sleeveLength: _measurementValues['sleeveLength'],
                armHole: _measurementValues['armHole'],
                capHeight: _measurementValues['capHeight'],
                frontNeck: _measurementValues['frontNeck'],
                backNeck: _measurementValues['backNeck'],
                shoulder: _measurementValues['shoulder'],
                pantLength: _measurementValues['pantLength'],
                pantWaist: _measurementValues['pantWaist'],
                pantBottomRound: _measurementValues['pantBottomRound'],
              ),
            );
          }
          break;
        case MeasurementType.blouse:
          if (_existingBlouseId != null) {
            // Update existing
            await service.updateBlouseMeasurement(
              BlouseMeasurement(
                id: _existingBlouseId!,
                measurementId: measurementId,
              height: _measurementValues['height'],
              chest: _measurementValues['chest'],
              hip: _measurementValues['hip'],
              sleeveLength: _measurementValues['sleeveLength'],
              armHole: _measurementValues['armHole'],
              bottomRound: _measurementValues['bottomRound'],
              capHeight: _measurementValues['capHeight'],
              neckFront: _measurementValues['neckFront'],
              neckBack: _measurementValues['neckBack'],
              neckWidth: _measurementValues['neckWidth'],
              shoulder: _measurementValues['shoulder'],
              frontLength: _measurementValues['frontLength'],
              ),
            );
          } else {
            // Create new
            await service.createBlouseMeasurement(
              BlouseMeasurement(
                id: const Uuid().v4(),
                measurementId: measurementId,
                height: _measurementValues['height'],
                chest: _measurementValues['chest'],
                hip: _measurementValues['hip'],
                sleeveLength: _measurementValues['sleeveLength'],
                armHole: _measurementValues['armHole'],
                bottomRound: _measurementValues['bottomRound'],
                capHeight: _measurementValues['capHeight'],
                neckFront: _measurementValues['neckFront'],
                neckBack: _measurementValues['neckBack'],
                neckWidth: _measurementValues['neckWidth'],
                shoulder: _measurementValues['shoulder'],
                frontLength: _measurementValues['frontLength'],
              ),
            );
          }
          break;
        case MeasurementType.maxi:
          if (_existingMaxiId != null) {
            // Update existing
            await service.updateMaxiMeasurement(
              MaxiMeasurement(
                id: _existingMaxiId!,
                measurementId: measurementId,
              fullHeight: _measurementValues['fullHeight'],
              topLength: _measurementValues['topLength'],
              chest: _measurementValues['chest'],
              hip: _measurementValues['hip'],
              waist: _measurementValues['waist'],
              sleeveLength: _measurementValues['sleeveLength'],
              armHole: _measurementValues['armHole'],
              bottomRound: _measurementValues['bottomRound'],
              capHeight: _measurementValues['capHeight'],
              frontNeck: _measurementValues['frontNeck'],
              backNeck: _measurementValues['backNeck'],
              neckWidth: _measurementValues['neckWidth'],
              shoulder: _measurementValues['shoulder'],
              ),
            );
          } else {
            // Create new
            await service.createMaxiMeasurement(
              MaxiMeasurement(
                id: const Uuid().v4(),
                measurementId: measurementId,
                fullHeight: _measurementValues['fullHeight'],
                topLength: _measurementValues['topLength'],
                chest: _measurementValues['chest'],
                hip: _measurementValues['hip'],
                waist: _measurementValues['waist'],
                sleeveLength: _measurementValues['sleeveLength'],
                armHole: _measurementValues['armHole'],
                bottomRound: _measurementValues['bottomRound'],
                capHeight: _measurementValues['capHeight'],
                frontNeck: _measurementValues['frontNeck'],
                backNeck: _measurementValues['backNeck'],
                neckWidth: _measurementValues['neckWidth'],
                shoulder: _measurementValues['shoulder'],
              ),
            );
          }
          break;
        case MeasurementType.all:
          // For ALL type, create or update all three measurement types
          // Create or Update Chudi Measurement
          if (_hasChudiValues()) {
            if (_existingChudiId != null) {
              await service.updateChudiMeasurement(
                ChudiMeasurement(
                  id: _existingChudiId!,
                  measurementId: measurementId,
                  topLength: _valueForAll(MeasurementType.chudi, 'topLength'),
                  chest: _valueForAll(MeasurementType.chudi, 'chest'),
                  hip: _valueForAll(MeasurementType.chudi, 'hip'),
                  waist: _valueForAll(MeasurementType.chudi, 'waist'),
                  sleeveLength: _valueForAll(MeasurementType.chudi, 'sleeveLength'),
                  armHole: _valueForAll(MeasurementType.chudi, 'armHole'),
                  capHeight: _valueForAll(MeasurementType.chudi, 'capHeight'),
                  frontNeck: _valueForAll(MeasurementType.chudi, 'frontNeck'),
                  backNeck: _valueForAll(MeasurementType.chudi, 'backNeck'),
                  shoulder: _valueForAll(MeasurementType.chudi, 'shoulder'),
                  pantLength: _valueForAll(MeasurementType.chudi, 'pantLength'),
                  pantWaist: _valueForAll(MeasurementType.chudi, 'pantWaist'),
                  pantBottomRound: _valueForAll(MeasurementType.chudi, 'pantBottomRound'),
                ),
              );
            } else {
              await service.createChudiMeasurement(
                ChudiMeasurement(
                  id: const Uuid().v4(),
                  measurementId: measurementId,
                topLength: _valueForAll(MeasurementType.chudi, 'topLength'),
                chest: _valueForAll(MeasurementType.chudi, 'chest'),
                hip: _valueForAll(MeasurementType.chudi, 'hip'),
                waist: _valueForAll(MeasurementType.chudi, 'waist'),
                sleeveLength: _valueForAll(MeasurementType.chudi, 'sleeveLength'),
                armHole: _valueForAll(MeasurementType.chudi, 'armHole'),
                capHeight: _valueForAll(MeasurementType.chudi, 'capHeight'),
                frontNeck: _valueForAll(MeasurementType.chudi, 'frontNeck'),
                backNeck: _valueForAll(MeasurementType.chudi, 'backNeck'),
                shoulder: _valueForAll(MeasurementType.chudi, 'shoulder'),
                pantLength: _valueForAll(MeasurementType.chudi, 'pantLength'),
                pantWaist: _valueForAll(MeasurementType.chudi, 'pantWaist'),
                pantBottomRound: _valueForAll(MeasurementType.chudi, 'pantBottomRound'),
              ),
            );
            }
          }
          
          // Create or Update Blouse Measurement
          if (_hasBlouseValues()) {
            if (_existingBlouseId != null) {
              await service.updateBlouseMeasurement(
                BlouseMeasurement(
                  id: _existingBlouseId!,
                  measurementId: measurementId,
                  height: _valueForAll(MeasurementType.blouse, 'height'),
                  chest: _valueForAll(MeasurementType.blouse, 'chest'),
                  hip: _valueForAll(MeasurementType.blouse, 'hip'),
                  sleeveLength: _valueForAll(MeasurementType.blouse, 'sleeveLength'),
                  armHole: _valueForAll(MeasurementType.blouse, 'armHole'),
                  bottomRound: _valueForAll(MeasurementType.blouse, 'bottomRound'),
                  capHeight: _valueForAll(MeasurementType.blouse, 'capHeight'),
                  neckFront: _valueForAll(MeasurementType.blouse, 'neckFront'),
                  neckBack: _valueForAll(MeasurementType.blouse, 'neckBack'),
                  neckWidth: _valueForAll(MeasurementType.blouse, 'neckWidth'),
                  shoulder: _valueForAll(MeasurementType.blouse, 'shoulder'),
                  frontLength: _valueForAll(MeasurementType.blouse, 'frontLength'),
                ),
              );
            } else {
              await service.createBlouseMeasurement(
                BlouseMeasurement(
                  id: const Uuid().v4(),
                  measurementId: measurementId,
                height: _valueForAll(MeasurementType.blouse, 'height'),
                chest: _valueForAll(MeasurementType.blouse, 'chest'),
                hip: _valueForAll(MeasurementType.blouse, 'hip'),
                sleeveLength: _valueForAll(MeasurementType.blouse, 'sleeveLength'),
                armHole: _valueForAll(MeasurementType.blouse, 'armHole'),
                bottomRound: _valueForAll(MeasurementType.blouse, 'bottomRound'),
                capHeight: _valueForAll(MeasurementType.blouse, 'capHeight'),
                neckFront: _valueForAll(MeasurementType.blouse, 'neckFront'),
                neckBack: _valueForAll(MeasurementType.blouse, 'neckBack'),
                neckWidth: _valueForAll(MeasurementType.blouse, 'neckWidth'),
                shoulder: _valueForAll(MeasurementType.blouse, 'shoulder'),
                frontLength: _valueForAll(MeasurementType.blouse, 'frontLength'),
              ),
            );
            }
          }
          
          // Create or Update Maxi Measurement
          if (_hasMaxiValues()) {
            if (_existingMaxiId != null) {
              await service.updateMaxiMeasurement(
                MaxiMeasurement(
                  id: _existingMaxiId!,
                  measurementId: measurementId,
                  fullHeight: _valueForAll(MeasurementType.maxi, 'fullHeight'),
                  topLength: _valueForAll(MeasurementType.maxi, 'topLength'),
                  chest: _valueForAll(MeasurementType.maxi, 'chest'),
                  hip: _valueForAll(MeasurementType.maxi, 'hip'),
                  waist: _valueForAll(MeasurementType.maxi, 'waist'),
                  sleeveLength: _valueForAll(MeasurementType.maxi, 'sleeveLength'),
                  armHole: _valueForAll(MeasurementType.maxi, 'armHole'),
                  bottomRound: _valueForAll(MeasurementType.maxi, 'bottomRound'),
                  capHeight: _valueForAll(MeasurementType.maxi, 'capHeight'),
                  frontNeck: _valueForAll(MeasurementType.maxi, 'frontNeck'),
                  backNeck: _valueForAll(MeasurementType.maxi, 'backNeck'),
                  neckWidth: _valueForAll(MeasurementType.maxi, 'neckWidth'),
                  shoulder: _valueForAll(MeasurementType.maxi, 'shoulder'),
                ),
              );
            } else {
              await service.createMaxiMeasurement(
                MaxiMeasurement(
                  id: const Uuid().v4(),
                  measurementId: measurementId,
                  fullHeight: _valueForAll(MeasurementType.maxi, 'fullHeight'),
                  topLength: _valueForAll(MeasurementType.maxi, 'topLength'),
                  chest: _valueForAll(MeasurementType.maxi, 'chest'),
                  hip: _valueForAll(MeasurementType.maxi, 'hip'),
                  waist: _valueForAll(MeasurementType.maxi, 'waist'),
                  sleeveLength: _valueForAll(MeasurementType.maxi, 'sleeveLength'),
                  armHole: _valueForAll(MeasurementType.maxi, 'armHole'),
                  bottomRound: _valueForAll(MeasurementType.maxi, 'bottomRound'),
                  capHeight: _valueForAll(MeasurementType.maxi, 'capHeight'),
                  frontNeck: _valueForAll(MeasurementType.maxi, 'frontNeck'),
                  backNeck: _valueForAll(MeasurementType.maxi, 'backNeck'),
                  neckWidth: _valueForAll(MeasurementType.maxi, 'neckWidth'),
                  shoulder: _valueForAll(MeasurementType.maxi, 'shoulder'),
                ),
              );
            }
          }
          break;
      }

      // Invalidate providers to refresh data
      ref.invalidate(customerMeasurementsProvider(widget.customerId));
      if (widget.measurementId != null) {
        ref.invalidate(measurementProvider(widget.measurementId!));
        ref.invalidate(chudiMeasurementProvider(widget.measurementId!));
        ref.invalidate(blouseMeasurementProvider(widget.measurementId!));
        ref.invalidate(maxiMeasurementProvider(widget.measurementId!));
      } else {
        ref.invalidate(measurementProvider(measurementId));
        ref.invalidate(chudiMeasurementProvider(measurementId));
        ref.invalidate(blouseMeasurementProvider(measurementId));
        ref.invalidate(maxiMeasurementProvider(measurementId));
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.measurementId != null 
                ? 'Measurement updated successfully' 
                : 'Measurement saved successfully'),
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e, stackTrace) {
      final message = ErrorMessages.handleAndLog(
        e,
        stackTrace: stackTrace,
        context: 'Save measurement',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Theme.of(context).colorScheme.errorContainer,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  bool _hasChudiValues() {
    if (_selectedType == MeasurementType.all) {
      return _allMeasurementValues[_prefixedKey(MeasurementType.chudi, 'topLength')] !=
              null ||
          _allMeasurementValues[_prefixedKey(MeasurementType.chudi, 'pantLength')] !=
              null;
    }
    return _measurementValues['topLength'] != null ||
        _measurementValues['pantLength'] != null;
  }

  bool _hasBlouseValues() {
    if (_selectedType == MeasurementType.all) {
      return _allMeasurementValues[_prefixedKey(MeasurementType.blouse, 'height')] !=
              null ||
          _allMeasurementValues[_prefixedKey(MeasurementType.blouse, 'frontLength')] !=
              null;
    }
    return _measurementValues['height'] != null ||
        _measurementValues['frontLength'] != null;
  }

  bool _hasMaxiValues() {
    if (_selectedType == MeasurementType.all) {
      return _allMeasurementValues[_prefixedKey(MeasurementType.maxi, 'fullHeight')] !=
          null;
    }
    return _measurementValues['fullHeight'] != null;
  }

  Future<void> _loadExistingMeasurement() async {
    if (widget.measurementId == null) {
      setState(() => _isLoadingData = false);
      return;
    }

    try {
      final measurement = await ref.read(
        measurementProvider(widget.measurementId!).future,
      );

      if (measurement == null) {
        setState(() => _isLoadingData = false);
        return;
      }

      // Clear existing values first
      final loadedValues = <String, double?>{};
      
      bool hasChudi = false;
      bool hasBlouse = false;
      bool hasMaxi = false;
      final chudiValues = <String, double?>{};
      final blouseValues = <String, double?>{};
      final maxiValues = <String, double?>{};

      // Load chudi measurement
      ChudiMeasurement? chudi;
      try {
        chudi = await ref.read(
          chudiMeasurementProvider(measurement.id).future,
        );
      } catch (_) {
        chudi = null;
      }
      if (chudi != null) {
        hasChudi = true;
        _existingChudiId = chudi.id;
        chudiValues.addAll({
          'topLength': chudi.topLength,
          'chest': chudi.chest,
          'hip': chudi.hip,
          'waist': chudi.waist,
          'sleeveLength': chudi.sleeveLength,
          'armHole': chudi.armHole,
          'capHeight': chudi.capHeight,
          'frontNeck': chudi.frontNeck,
          'backNeck': chudi.backNeck,
          'shoulder': chudi.shoulder,
          'pantLength': chudi.pantLength,
          'pantWaist': chudi.pantWaist,
          'pantBottomRound': chudi.pantBottomRound,
        });
      }

      // Load blouse measurement
      BlouseMeasurement? blouse;
      try {
        blouse = await ref.read(
          blouseMeasurementProvider(measurement.id).future,
        );
      } catch (_) {
        blouse = null;
      }
      if (blouse != null) {
        hasBlouse = true;
        _existingBlouseId = blouse.id;
        blouseValues.addAll({
          'height': blouse.height,
          'chest': blouse.chest,
          'hip': blouse.hip,
          'sleeveLength': blouse.sleeveLength,
          'armHole': blouse.armHole,
          'bottomRound': blouse.bottomRound,
          'capHeight': blouse.capHeight,
          'neckFront': blouse.neckFront,
          'neckBack': blouse.neckBack,
          'neckWidth': blouse.neckWidth,
          'shoulder': blouse.shoulder,
          'frontLength': blouse.frontLength,
        });
      }

      // Load maxi measurement
      MaxiMeasurement? maxi;
      try {
        maxi = await ref.read(
          maxiMeasurementProvider(measurement.id).future,
        );
      } catch (_) {
        maxi = null;
      }
      if (maxi != null) {
        hasMaxi = true;
        _existingMaxiId = maxi.id;
        maxiValues.addAll({
          'fullHeight': maxi.fullHeight,
          'topLength': maxi.topLength,
          'chest': maxi.chest,
          'hip': maxi.hip,
          'waist': maxi.waist,
          'sleeveLength': maxi.sleeveLength,
          'armHole': maxi.armHole,
          'bottomRound': maxi.bottomRound,
          'capHeight': maxi.capHeight,
          'frontNeck': maxi.frontNeck,
          'backNeck': maxi.backNeck,
          'neckWidth': maxi.neckWidth,
          'shoulder': maxi.shoulder,
        });
      }

      final typeCount = (hasChudi ? 1 : 0) +
          (hasBlouse ? 1 : 0) +
          (hasMaxi ? 1 : 0);
      final usePrefixedKeys = typeCount > 1;
      final selectedType = usePrefixedKeys
          ? MeasurementType.all
          : (hasChudi
              ? MeasurementType.chudi
              : hasBlouse
                  ? MeasurementType.blouse
                  : hasMaxi
                      ? MeasurementType.maxi
                      : measurement.measurementType);

      if (hasChudi) {
        chudiValues.forEach((key, value) {
          _addLoadedValue(
            loadedValues,
            MeasurementType.chudi,
            key,
            value,
            usePrefixedKeys: usePrefixedKeys,
          );
        });
      }
      if (hasBlouse) {
        blouseValues.forEach((key, value) {
          _addLoadedValue(
            loadedValues,
            MeasurementType.blouse,
            key,
            value,
            usePrefixedKeys: usePrefixedKeys,
          );
        });
      }
      if (hasMaxi) {
        maxiValues.forEach((key, value) {
          _addLoadedValue(
            loadedValues,
            MeasurementType.maxi,
            key,
            value,
            usePrefixedKeys: usePrefixedKeys,
          );
        });
      }

      // Update state with all loaded values at once
      AppLogger.d('Loaded measurement values: ${loadedValues.length} fields');
      AppLogger.d('Measurement type: ${measurement.measurementType.value}');
      
      final newAllValues = usePrefixedKeys
          ? Map<String, double?>.from(loadedValues)
          : <String, double?>{
              ...chudiValues.map(
                (key, value) => MapEntry(
                  _prefixedKey(MeasurementType.chudi, key),
                  value,
                ),
              ),
              ...blouseValues.map(
                (key, value) => MapEntry(
                  _prefixedKey(MeasurementType.blouse, key),
                  value,
                ),
              ),
              ...maxiValues.map(
                (key, value) => MapEntry(
                  _prefixedKey(MeasurementType.maxi, key),
                  value,
                ),
              ),
            };

      setState(() {
        _selectedType = selectedType;
        _allMeasurementValues = newAllValues;
        _measurementValues = usePrefixedKeys
            ? loadedValues
            : _valuesForType(selectedType);
        _isLoadingData = false;
      });
    } catch (e, stackTrace) {
      ErrorMessages.handleAndLog(
        e,
        stackTrace: stackTrace,
        context: 'Load measurement',
      );
      setState(() => _isLoadingData = false);
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.measurementId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadExistingMeasurement();
      });
    } else {
      setState(() => _isLoadingData = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingData) {
      final cs = Theme.of(context).colorScheme;
      return Scaffold(
        backgroundColor: cs.surface,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: cs.surface,
          surfaceTintColor: cs.surfaceTint,
          title: Text(
            'Loading...',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              fontSize: 18,
              color: cs.onSurface,
            ),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(20),
            ),
            side: BorderSide(
              color: cs.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: colorScheme.surface,
        surfaceTintColor: colorScheme.surfaceTint,
        title: Text(
          widget.measurementId != null ? 'Edit Measurement' : 'Add Measurement',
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
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            // Measurement Type Selector
            Container(
              margin: const EdgeInsets.fromLTRB(12, 12, 12, 10),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.category_rounded,
                            color: colorScheme.onPrimaryContainer,
                            size: 17,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Select Measurement Type',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: MeasurementType.values.map((type) {
                        final isSelected = _selectedType == type;
                        return _MeasurementTypeChip(
                          type: type,
                          isSelected: isSelected,
                          onTap: () {
                            setState(() {
                              if (_selectedType != type) {
                                _selectedType = type;
                                _measurementValues = _valuesForType(type);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

            // Form Fields
            Expanded(
              child: MeasurementFormBuilder(
                key: ValueKey('${_selectedType}_${widget.measurementId ?? 'new'}_${_isLoadingData ? 'loading' : 'loaded'}_${_measurementValues.length}'),
                measurementType: _selectedType,
                initialValues: _measurementValues,
                onChanged: (values) {
                  setState(() => _updateValuesForType(_selectedType, values));
                },
              ),
            ),

            // Save Button
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border(
                  top: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _isLoading ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: colorScheme.onPrimary,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.save_rounded,
                                size: 20,
                                color: colorScheme.onPrimary,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Save Measurement',
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onPrimary,
                                ),
                              ),
                            ],
                          ),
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

class _MeasurementTypeChip extends StatelessWidget {
  final MeasurementType type;
  final bool isSelected;
  final VoidCallback onTap;

  const _MeasurementTypeChip({
    required this.type,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    IconData icon;
    Color color;
    String label;

    switch (type) {
      case MeasurementType.all:
        icon = Icons.apps_rounded;
        color = colorScheme.primary;
        label = 'All';
        break;
      case MeasurementType.chudi:
        icon = Icons.checkroom_rounded;
        color = colorScheme.primary;
        label = 'Chudi';
        break;
      case MeasurementType.blouse:
        icon = Icons.woman_rounded;
        color = colorScheme.tertiary;
        label = 'Blouse';
        break;
      case MeasurementType.maxi:
        icon = Icons.airline_seat_flat_rounded;
        color = colorScheme.secondary;
        label = 'Maxi';
        break;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: 0.15)
                : colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : colorScheme.outlineVariant,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: isSelected
                      ? colorScheme.onPrimary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? color : colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
