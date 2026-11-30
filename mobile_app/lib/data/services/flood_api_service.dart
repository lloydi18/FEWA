import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../core/constants/api_constants.dart';
import '../models/forecast_day_model.dart';
import '../models/simulation_request.dart';

class FloodApiException implements Exception {
  final String message;
  FloodApiException(this.message);

  @override
  String toString() => message;
}

/// HTTP client communicating with the FastAPI XGBoost backend.
class FloodApiService {
  final http.Client _client;
  String baseUrl;

  FloodApiService({
    http.Client? client,
    this.baseUrl = ApiConstants.defaultBaseUrl,
  }) : _client = client ?? http.Client();

  String _cleanBaseUrl() => baseUrl.endsWith('/')
      ? baseUrl.substring(0, baseUrl.length - 1)
      : baseUrl;

  Future<Map<String, dynamic>> fetchLiveForecastRaw({
    bool refresh = false,
  }) async {
    final uri = Uri.parse(
      '${_cleanBaseUrl()}${ApiConstants.liveForecastEndpoint}?refresh=$refresh',
    );
    final response =
        await _client.get(uri).timeout(const Duration(seconds: 45));
    if (response.statusCode != 200) {
      throw FloodApiException(
        'Server returned HTTP ${response.statusCode}: ${response.body}',
      );
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<SimulationResponse> simulateScenario(SimulationRequest request) async {
    final uri = Uri.parse(
      '${_cleanBaseUrl()}${ApiConstants.simulateEndpoint}',
    );
    final response = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(request.toJson()),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw FloodApiException(
        'Simulation failed (HTTP ${response.statusCode}): ${response.body}',
      );
    }
    return SimulationResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<ModelMetricsResponse> fetchModelMetrics() async {
    final uri = Uri.parse(
      '${_cleanBaseUrl()}${ApiConstants.modelMetricsEndpoint}',
    );
    final response =
        await _client.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw FloodApiException(
        'Failed to load model metrics (HTTP ${response.statusCode})',
      );
    }
    return ModelMetricsResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }
}
