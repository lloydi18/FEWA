import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/api_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/flood_provider.dart';
import '../widgets/forecast_day_tile.dart';
import '../widgets/risk_status_banner.dart';

/// Tab 1: Live 7-Day Forecast & Today's Flood Risk Hero Card.
class HomeForecastScreen extends StatelessWidget {
  const HomeForecastScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<FloodProvider>(
      builder: (context, provider, _) {
        final forecast = provider.liveForecast;
        final days = forecast?.days ?? [];

        return RefreshIndicator(
          onRefresh: () => provider.loadLiveForecast(refresh: true),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _LocationHeader(
                isLoading: provider.isLoadingForecast,
                onRefresh: () => provider.loadLiveForecast(refresh: true),
              ),
              if (provider.isOfflineCached) ...[
                const SizedBox(height: 10),
                _OfflineBanner(cachedTimestamp: provider.cachedTimestamp),
              ],
              if (provider.forecastError != null) ...[
                const SizedBox(height: 12),
                _ErrorCard(
                  message: provider.forecastError!,
                  onRetry: () => provider.loadLiveForecast(refresh: true),
                ),
              ],
              const SizedBox(height: 12),
              if (days.isNotEmpty) ...[
                RiskStatusBanner(
                  title: "Today's Flood Risk (${days.first.date})",
                  floodProbPct: days.first.floodProbPct,
                  riskAdvisory: days.first.riskAdvisory,
                  optimalThreshold: forecast?.optimalThreshold ?? 0.50,
                  topDrivers: days.first.topDrivers,
                  isLoading: provider.isLoadingForecast,
                ),
                const SizedBox(height: 18),
                Text(
                  '7-Day Early Warning Outlook',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryNavy,
                      ),
                ),
                const SizedBox(height: 6),
                ...List.generate(
                  days.length,
                  (index) => ForecastDayTile(
                    day: days[index],
                    isToday: index == 0,
                  ),
                ),
              ] else if (provider.isLoadingForecast) ...[
                const SizedBox(height: 80),
                const Center(child: CircularProgressIndicator()),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _LocationHeader extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onRefresh;

  const _LocationHeader({required this.isLoading, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppTheme.primaryNavy,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            const Icon(Icons.location_on_rounded, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ApiConstants.locationTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ApiConstants.coordinatesLabel,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: isLoading ? null : onRefresh,
              tooltip: 'Refresh Live Forecast',
              icon: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.refresh_rounded, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  final String? cachedTimestamp;

  const _OfflineBanner({this.cachedTimestamp});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.cautionAmberBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.cautionAmber.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded,
              color: AppTheme.cautionAmber, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              cachedTimestamp != null && cachedTimestamp!.isNotEmpty
                  ? 'Offline Cached Data (Last synced: $cachedTimestamp)'
                  : 'Offline Cached Data — showing last saved forecast.',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppTheme.warningRedBg,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: const TextStyle(color: AppTheme.warningRed, fontSize: 13),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry Connection'),
            ),
          ],
        ),
      ),
    );
  }
}
