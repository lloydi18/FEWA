import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/forecast_day_model.dart';

/// Daily forecast row showing Date, Daily Rain, 3-Day Rain, Topsoil %, and Risk %.
class ForecastDayTile extends StatelessWidget {
  final ForecastDayModel day;
  final bool isToday;

  const ForecastDayTile({
    super.key,
    required this.day,
    this.isToday = false,
  });

  String _formatDate(String isoDate) {
    try {
      final parsed = DateTime.parse(isoDate);
      final label = DateFormat('EEE, MMM d').format(parsed);
      return isToday ? '$label (Today)' : label;
    } catch (_) {
      return isoDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWarning = day.isWarning;
    final badgeColor =
        isWarning ? AppTheme.warningRed : AppTheme.normalGreen;
    final soilPct = (day.soilMoisture0To7cm * 100).toStringAsFixed(0);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _formatDate(day.date),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryNavy,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      _MetricChip(
                        icon: Icons.water_drop_outlined,
                        label: 'Rain: ${day.precipitationSum.toStringAsFixed(1)} mm',
                      ),
                      _MetricChip(
                        icon: Icons.waves_rounded,
                        label: '3d: ${day.precip3dSum.toStringAsFixed(1)} mm',
                      ),
                      _MetricChip(
                        icon: Icons.grass_rounded,
                        label: 'Soil: $soilPct%',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${day.floodProbPct.toStringAsFixed(1)}%',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: badgeColor,
                      ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: badgeColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    isWarning ? 'WARNING' : 'NORMAL',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: badgeColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetricChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.blueGrey),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.black87),
        ),
      ],
    );
  }
}
