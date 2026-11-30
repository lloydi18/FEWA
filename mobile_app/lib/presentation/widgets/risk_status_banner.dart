import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/forecast_day_model.dart';

/// Color-coded Flood Probability Hero Card / Gauge with top contributing triggers.
class RiskStatusBanner extends StatelessWidget {
  final String title;
  final double floodProbPct;
  final String riskAdvisory;
  final double optimalThreshold;
  final List<FeatureDriver> topDrivers;
  final bool isLoading;

  const RiskStatusBanner({
    super.key,
    required this.title,
    required this.floodProbPct,
    required this.riskAdvisory,
    required this.optimalThreshold,
    required this.topDrivers,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final isWarning = riskAdvisory == 'Flood Warning';
    final accentColor =
        isWarning ? AppTheme.warningRed : AppTheme.normalGreen;
    final bgColor =
        isWarning ? AppTheme.warningRedBg : AppTheme.normalGreenBg;
    final thresholdPct = (optimalThreshold * 100).toStringAsFixed(0);

    return Card(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: accentColor.withValues(alpha: 0.4), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isWarning
                      ? Icons.warning_amber_rounded
                      : Icons.verified_user_rounded,
                  color: accentColor,
                  size: 28,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryNavy,
                        ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isWarning ? 'FLOOD WARNING' : 'NORMAL',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${floodProbPct.toStringAsFixed(1)}%',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                      ),
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    'Flood Probability (Threshold: $thresholdPct%)',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.black87,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ),
                if (isLoading) ...[
                  const Spacer(),
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (floodProbPct / 100.0).clamp(0.0, 1.0),
                minHeight: 10,
                backgroundColor: Colors.white.withValues(alpha: 0.7),
                valueColor: AlwaysStoppedAnimation<Color>(accentColor),
              ),
            ),
            if (topDrivers.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'Top Contributing Triggers (TreeSHAP)',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryNavy,
                    ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: topDrivers.map((driver) {
                  final increases =
                      driver.impactDirection == 'increases_risk';
                  return Chip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: increases
                          ? AppTheme.warningRed.withValues(alpha: 0.35)
                          : AppTheme.normalGreen.withValues(alpha: 0.35),
                    ),
                    avatar: Icon(
                      increases ? Icons.arrow_upward : Icons.arrow_downward,
                      size: 14,
                      color: increases
                          ? AppTheme.warningRed
                          : AppTheme.normalGreen,
                    ),
                    label: Text(
                      '${driver.feature}: ${driver.value.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
