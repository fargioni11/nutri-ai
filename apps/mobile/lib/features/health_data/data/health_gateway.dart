import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/health.dart';

import '../domain/weight_import.dart';

enum HealthStore { appleHealth, healthConnect, none }

enum HealthAvailability {
  available,

  /// Android: Health Connect is missing or needs an update (Play Store).
  needsInstall,
  unsupported,
}

/// Read-only access to body weight in the OS health store (ADR-0016). The
/// only permission requested is weight READ; nothing is written.
abstract interface class HealthGateway {
  HealthStore get store;
  Future<HealthAvailability> availability();
  Future<void> install();

  /// Asks for weight read access. On iOS HealthKit never says whether read
  /// access was granted: a denied read just returns no samples.
  Future<bool> requestWeightRead();
  Future<List<WeightSample>> readWeights(DateTime from, DateTime to);
}

class HealthPluginGateway implements HealthGateway {
  final _health = Health();
  Future<void>? _configured;

  static const _types = [HealthDataType.WEIGHT];

  Future<void> _ready() => _configured ??= _health.configure();

  @override
  HealthStore get store => Platform.isIOS
      ? HealthStore.appleHealth
      : Platform.isAndroid
      ? HealthStore.healthConnect
      : HealthStore.none;

  @override
  Future<HealthAvailability> availability() async {
    switch (store) {
      case HealthStore.none:
        return HealthAvailability.unsupported;
      case HealthStore.appleHealth:
        return HealthAvailability.available;
      case HealthStore.healthConnect:
        await _ready();
        return switch (await _health.getHealthConnectSdkStatus()) {
          HealthConnectSdkStatus.sdkAvailable => HealthAvailability.available,
          HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired =>
            HealthAvailability.needsInstall,
          _ => HealthAvailability.unsupported,
        };
    }
  }

  @override
  Future<void> install() async {
    await _ready();
    await _health.installHealthConnect();
  }

  @override
  Future<bool> requestWeightRead() async {
    await _ready();
    return _health.requestAuthorization(
      _types,
      permissions: const [HealthDataAccess.READ],
    );
  }

  @override
  Future<List<WeightSample>> readWeights(DateTime from, DateTime to) async {
    await _ready();
    final points = await _health.getHealthDataFromTypes(
      types: _types,
      startTime: from,
      endTime: to,
    );
    return [
      for (final p in points)
        if (p.value case NumericHealthValue(:final numericValue))
          if (p.unit == HealthDataUnit.KILOGRAM)
            WeightSample(at: p.dateFrom, kg: numericValue.toDouble()),
    ];
  }
}

final healthGatewayProvider = Provider<HealthGateway>(
  (ref) => HealthPluginGateway(),
);
