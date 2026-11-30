/// API endpoints, location coordinates, and configurable base URL defaults.
class ApiConstants {
  ApiConstants._();

  static const String locationTitle =
      'Barangay Poblacion, Lianga, Surigao del Sur';
  static const String coordinatesLabel = '8.6336° N, 126.0947° E';
  static const double latitude = 8.6336;
  static const double longitude = 126.0947;

  /// Live Render cloud deployment URL.
  static const String defaultBaseUrl =
      'https://poblacion-flood-ews-api.onrender.com/api/v1';

  static const String emulatorPreset = 'http://10.0.2.2:8000/api/v1';
  static const String localWifiPreset = 'http://192.168.1.100:8000/api/v1';
  static const String localhostPreset = 'http://127.0.0.1:8000/api/v1';

  static const String healthEndpoint = '/health';
  static const String liveForecastEndpoint = '/forecast/live';
  static const String simulateEndpoint = '/forecast/simulate';
  static const String modelMetricsEndpoint = '/model/metrics';
}
