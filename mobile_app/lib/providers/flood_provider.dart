import 'dart:async';
import 'package:flutter/foundation.dart';

import '../data/models/forecast_day_model.dart';
import '../data/models/simulation_request.dart';
import '../data/services/flood_api_service.dart';
import '../data/services/local_cache_service.dart';

/// Central state manager for live 7-day forecast, offline cache, and simulator.
class FloodProvider extends ChangeNotifier {
  final FloodApiService _api;
  final LocalCacheService _cache;

  FloodProvider({
    FloodApiService? apiService,
    LocalCacheService? cacheService,
  })  : _api = apiService ?? FloodApiService(),
        _cache = cacheService ?? LocalCacheService();

  bool _isLoadingForecast = false;
  bool _isSimulating = false;
  bool _isLoadingMetrics = false;
  bool _isOfflineCached = false;
  String? _forecastError;
  String? _simulationError;
  String? _cachedTimestamp;

  LiveForecastResponse? _liveForecast;
  ModelMetricsResponse? _modelMetrics;
  SimulationRequest _simulationRequest = SimulationRequest.normalDayPreset;
  SimulationResponse? _simulationResponse;
  Timer? _debounceTimer;

  bool get isLoadingForecast => _isLoadingForecast;
  bool get isSimulating => _isSimulating;
  bool get isLoadingMetrics => _isLoadingMetrics;
  bool get isOfflineCached => _isOfflineCached;
  String? get forecastError => _forecastError;
  String? get simulationError => _simulationError;
  String? get cachedTimestamp => _cachedTimestamp;
  String get baseUrl => _api.baseUrl;

  LiveForecastResponse? get liveForecast => _liveForecast;
  ModelMetricsResponse? get modelMetrics => _modelMetrics;
  SimulationRequest get simulationRequest => _simulationRequest;
  SimulationResponse? get simulationResponse => _simulationResponse;

  Future<void> initialize() async {
    _api.baseUrl = await _cache.loadBaseUrl();
    notifyListeners();
    await Future.wait([
      loadLiveForecast(),
      loadModelMetrics(),
      runSimulationNow(),
    ]);
  }

  Future<void> updateBaseUrl(String newUrl) async {
    final trimmed = newUrl.trim();
    if (trimmed.isEmpty) return;
    _api.baseUrl = trimmed;
    await _cache.saveBaseUrl(trimmed);
    notifyListeners();
    await Future.wait([
      loadLiveForecast(refresh: true),
      loadModelMetrics(),
      runSimulationNow(),
    ]);
  }

  Future<void> loadLiveForecast({bool refresh = false}) async {
    _isLoadingForecast = true;
    _forecastError = null;
    notifyListeners();

    try {
      final rawJson = await _api.fetchLiveForecastRaw(refresh: refresh);
      await _cache.saveForecastJson(rawJson);
      _liveForecast = LiveForecastResponse.fromJson(rawJson);
      _isOfflineCached = _liveForecast?.dataSource == 'cached';
      _cachedTimestamp = _liveForecast?.fetchedAt;
    } catch (e) {
      final cached = await _cache.loadCachedForecast();
      if (cached != null) {
        _liveForecast = cached.response;
        _isOfflineCached = true;
        _cachedTimestamp = cached.cachedAt;
        _forecastError = null;
      } else {
        _forecastError =
            'Unable to reach server (${_api.baseUrl}) and no offline cache is available.';
      }
    } finally {
      _isLoadingForecast = false;
      notifyListeners();
    }
  }

  void updateSimulationSlider(SimulationRequest updated) {
    // Enforce cumulative consistency locally while dragging sliders
    var fixed = updated;
    if (fixed.precip3dSum < fixed.precipitationSum) {
      fixed = fixed.copyWith(precip3dSum: fixed.precipitationSum);
    }
    if (fixed.precip7dSum < fixed.precip3dSum) {
      fixed = fixed.copyWith(precip7dSum: fixed.precip3dSum);
    }
    _simulationRequest = fixed;
    notifyListeners();

    _debounceTimer?.cancel();
    _debounceTimer = Timer(
      const Duration(milliseconds: 250),
      () => runSimulationNow(),
    );
  }

  void applySimulationPreset(SimulationRequest preset) {
    _debounceTimer?.cancel();
    _simulationRequest = preset;
    notifyListeners();
    runSimulationNow();
  }

  Future<void> runSimulationNow() async {
    _isSimulating = true;
    _simulationError = null;
    notifyListeners();

    try {
      _simulationResponse = await _api.simulateScenario(_simulationRequest);
    } catch (e) {
      _simulationError = 'Simulation server unreachable: $e';
    } finally {
      _isSimulating = false;
      notifyListeners();
    }
  }

  Future<void> loadModelMetrics() async {
    _isLoadingMetrics = true;
    notifyListeners();
    try {
      _modelMetrics = await _api.fetchModelMetrics();
    } catch (_) {
      // Non-fatal: Model Info screen falls back to static thesis metadata if offline
    } finally {
      _isLoadingMetrics = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
