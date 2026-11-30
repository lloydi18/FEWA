/// Data models for 7-day live forecast, TreeSHAP drivers, and model metrics.
class FeatureDriver {
  final String feature;
  final double value;
  final double contribution;
  final String impactDirection;

  const FeatureDriver({
    required this.feature,
    required this.value,
    required this.contribution,
    required this.impactDirection,
  });

  factory FeatureDriver.fromJson(Map<String, dynamic> json) {
    return FeatureDriver(
      feature: json['feature'] as String,
      value: (json['value'] as num).toDouble(),
      contribution: (json['contribution'] as num).toDouble(),
      impactDirection: json['impact_direction'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'feature': feature,
        'value': value,
        'contribution': contribution,
        'impact_direction': impactDirection,
      };
}

class ForecastDayModel {
  final String date;
  final double precipitationSum;
  final double precip3dSum;
  final double soilMoisture0To7cm;
  final double floodProb;
  final double floodProbPct;
  final String riskAdvisory;
  final List<FeatureDriver> topDrivers;

  const ForecastDayModel({
    required this.date,
    required this.precipitationSum,
    required this.precip3dSum,
    required this.soilMoisture0To7cm,
    required this.floodProb,
    required this.floodProbPct,
    required this.riskAdvisory,
    required this.topDrivers,
  });

  bool get isWarning => riskAdvisory == 'Flood Warning';

  factory ForecastDayModel.fromJson(Map<String, dynamic> json) {
    final driversJson = json['top_drivers'] as List<dynamic>? ?? [];
    return ForecastDayModel(
      date: json['date'] as String,
      precipitationSum: (json['precipitation_sum'] as num).toDouble(),
      precip3dSum: (json['precip_3d_sum'] as num).toDouble(),
      soilMoisture0To7cm: (json['soil_moisture_0_to_7cm'] as num).toDouble(),
      floodProb: (json['flood_prob'] as num).toDouble(),
      floodProbPct: (json['flood_prob_pct'] as num).toDouble(),
      riskAdvisory: json['risk_advisory'] as String,
      topDrivers: driversJson
          .map((e) => FeatureDriver.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'date': date,
        'precipitation_sum': precipitationSum,
        'precip_3d_sum': precip3dSum,
        'soil_moisture_0_to_7cm': soilMoisture0To7cm,
        'flood_prob': floodProb,
        'flood_prob_pct': floodProbPct,
        'risk_advisory': riskAdvisory,
        'top_drivers': topDrivers.map((d) => d.toJson()).toList(),
      };
}

class LiveForecastResponse {
  final String location;
  final double latitude;
  final double longitude;
  final String timezone;
  final String dataSource;
  final String fetchedAt;
  final double optimalThreshold;
  final List<ForecastDayModel> days;

  const LiveForecastResponse({
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.dataSource,
    required this.fetchedAt,
    required this.optimalThreshold,
    required this.days,
  });

  factory LiveForecastResponse.fromJson(Map<String, dynamic> json) {
    final daysJson = json['days'] as List<dynamic>? ?? [];
    return LiveForecastResponse(
      location: json['location'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      timezone: json['timezone'] as String,
      dataSource: json['data_source'] as String,
      fetchedAt: json['fetched_at'] as String,
      optimalThreshold: (json['optimal_threshold'] as num).toDouble(),
      days: daysJson
          .map((e) => ForecastDayModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class FeatureInfoItem {
  final String name;
  final String unit;
  final String description;
  final double importance;

  const FeatureInfoItem({
    required this.name,
    required this.unit,
    required this.description,
    required this.importance,
  });

  factory FeatureInfoItem.fromJson(Map<String, dynamic> json) {
    return FeatureInfoItem(
      name: json['name'] as String,
      unit: json['unit'] as String,
      description: json['description'] as String,
      importance: (json['importance'] as num).toDouble(),
    );
  }
}

class ModelMetricsResponse {
  final String modelVersionId;
  final String artifactFile;
  final String modelLoadedFrom;
  final double optimalThreshold;
  final Map<String, double> baselineMetrics;
  final Map<String, double> tunedMetrics;
  final List<FeatureInfoItem> features;

  const ModelMetricsResponse({
    required this.modelVersionId,
    required this.artifactFile,
    required this.modelLoadedFrom,
    required this.optimalThreshold,
    required this.baselineMetrics,
    required this.tunedMetrics,
    required this.features,
  });

  factory ModelMetricsResponse.fromJson(Map<String, dynamic> json) {
    Map<String, double> parseMap(Map<String, dynamic> m) =>
        m.map((k, v) => MapEntry(k, (v as num).toDouble()));

    final featuresJson = json['features'] as List<dynamic>? ?? [];
    return ModelMetricsResponse(
      modelVersionId: json['model_version_id'] as String,
      artifactFile: json['artifact_file'] as String,
      modelLoadedFrom: json['model_loaded_from'] as String,
      optimalThreshold: (json['optimal_threshold'] as num).toDouble(),
      baselineMetrics:
          parseMap(json['baseline_metrics'] as Map<String, dynamic>),
      tunedMetrics: parseMap(json['tuned_metrics'] as Map<String, dynamic>),
      features: featuresJson
          .map((e) => FeatureInfoItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
