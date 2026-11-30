import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/api_constants.dart';
import '../models/forecast_day_model.dart';

/// SharedPreferences persistence for offline forecast fallback and API base URL.
class LocalCacheService {
  static const String _forecastCacheKey = 'cached_live_forecast_json';
  static const String _forecastTimestampKey = 'cached_live_forecast_time';
  static const String _apiBaseUrlKey = 'custom_api_base_url';

  Future<void> saveForecastJson(Map<String, dynamic> rawJson) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_forecastCacheKey, jsonEncode(rawJson));
    await prefs.setString(
      _forecastTimestampKey,
      DateTime.now().toIso8601String(),
    );
  }

  Future<({LiveForecastResponse response, String cachedAt})?>
      loadCachedForecast() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_forecastCacheKey);
    if (raw == null || raw.isEmpty) return null;
    final cachedAt = prefs.getString(_forecastTimestampKey) ?? '';
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return (
      response: LiveForecastResponse.fromJson(decoded),
      cachedAt: cachedAt,
    );
  }

  Future<void> saveBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiBaseUrlKey, url.trim());
  }

  Future<String> loadBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_apiBaseUrlKey) ?? ApiConstants.defaultBaseUrl;
  }
}
