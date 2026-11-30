import 'forecast_day_model.dart';

/// Slider payload model for POST /api/v1/forecast/simulate.
class SimulationRequest {
  final double precipitationSum;
  final double precip3dSum;
  final double precip7dSum;
  final double precipitationHours;
  final double soilMoisture0To7cm;
  final double soilMoisture28To100cm;
  final double et0FaoEvapotranspiration;
  final int month;

  const SimulationRequest({
    this.precipitationSum = 2.0,
    this.precip3dSum = 8.0,
    this.precip7dSum = 20.0,
    this.precipitationHours = 2.0,
    this.soilMoisture0To7cm = 0.32,
    this.soilMoisture28To100cm = 0.34,
    this.et0FaoEvapotranspiration = 3.8,
    this.month = 12,
  });

  SimulationRequest copyWith({
    double? precipitationSum,
    double? precip3dSum,
    double? precip7dSum,
    double? precipitationHours,
    double? soilMoisture0To7cm,
    double? soilMoisture28To100cm,
    double? et0FaoEvapotranspiration,
    int? month,
  }) {
    return SimulationRequest(
      precipitationSum: precipitationSum ?? this.precipitationSum,
      precip3dSum: precip3dSum ?? this.precip3dSum,
      precip7dSum: precip7dSum ?? this.precip7dSum,
      precipitationHours: precipitationHours ?? this.precipitationHours,
      soilMoisture0To7cm: soilMoisture0To7cm ?? this.soilMoisture0To7cm,
      soilMoisture28To100cm:
          soilMoisture28To100cm ?? this.soilMoisture28To100cm,
      et0FaoEvapotranspiration:
          et0FaoEvapotranspiration ?? this.et0FaoEvapotranspiration,
      month: month ?? this.month,
    );
  }

  Map<String, dynamic> toJson() => {
        'precipitation_sum': precipitationSum,
        'precip_3d_sum': precip3dSum,
        'precip_7d_sum': precip7dSum,
        'precipitation_hours': precipitationHours,
        'soil_moisture_0_to_7cm': soilMoisture0To7cm,
        'soil_moisture_28_to_100cm': soilMoisture28To100cm,
        'et0_fao_evapotranspiration': et0FaoEvapotranspiration,
        'month': month,
      };

  static const SimulationRequest normalDayPreset = SimulationRequest(
    precipitationSum: 2.0,
    precip3dSum: 8.0,
    precip7dSum: 20.0,
    precipitationHours: 2.0,
    soilMoisture0To7cm: 0.32,
    soilMoisture28To100cm: 0.34,
    et0FaoEvapotranspiration: 3.8,
    month: 6,
  );

  static const SimulationRequest heavyMonsoonPreset = SimulationRequest(
    precipitationSum: 42.0,
    precip3dSum: 80.0,
    precip7dSum: 145.0,
    precipitationHours: 12.0,
    soilMoisture0To7cm: 0.41,
    soilMoisture28To100cm: 0.40,
    et0FaoEvapotranspiration: 2.2,
    month: 12,
  );

  static const SimulationRequest typhoonStormPreset = SimulationRequest(
    precipitationSum: 75.0,
    precip3dSum: 165.0,
    precip7dSum: 280.0,
    precipitationHours: 20.0,
    soilMoisture0To7cm: 0.43,
    soilMoisture28To100cm: 0.44,
    et0FaoEvapotranspiration: 1.5,
    month: 1,
  );
}

class SimulationResponse {
  final double floodProb;
  final double floodProbPct;
  final String riskAdvisory;
  final double optimalThreshold;
  final List<FeatureDriver> topDrivers;

  const SimulationResponse({
    required this.floodProb,
    required this.floodProbPct,
    required this.riskAdvisory,
    required this.optimalThreshold,
    required this.topDrivers,
  });

  bool get isWarning => riskAdvisory == 'Flood Warning';

  factory SimulationResponse.fromJson(Map<String, dynamic> json) {
    final driversJson = json['top_drivers'] as List<dynamic>? ?? [];
    return SimulationResponse(
      floodProb: (json['flood_prob'] as num).toDouble(),
      floodProbPct: (json['flood_prob_pct'] as num).toDouble(),
      riskAdvisory: json['risk_advisory'] as String,
      optimalThreshold: (json['optimal_threshold'] as num).toDouble(),
      topDrivers: driversJson
          .map((e) => FeatureDriver.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
