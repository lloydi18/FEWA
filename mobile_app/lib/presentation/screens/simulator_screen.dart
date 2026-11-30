import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/simulation_request.dart';
import '../../providers/flood_provider.dart';
import '../widgets/parameter_slider.dart';
import '../widgets/risk_status_banner.dart';

/// Tab 2: Interactive Scenario Simulator with 3 presets and 8 debounced sliders.
class SimulatorScreen extends StatelessWidget {
  const SimulatorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<FloodProvider>(
      builder: (context, provider, _) {
        final req = provider.simulationRequest;
        final sim = provider.simulationResponse;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            RiskStatusBanner(
              title: 'Simulated Flood Risk',
              floodProbPct: sim?.floodProbPct ?? 0.0,
              riskAdvisory: sim?.riskAdvisory ?? 'Normal',
              optimalThreshold: sim?.optimalThreshold ?? 0.50,
              topDrivers: sim?.topDrivers ?? const [],
              isLoading: provider.isSimulating,
            ),
            if (provider.simulationError != null) ...[
              const SizedBox(height: 8),
              Text(
                provider.simulationError!,
                style:
                    const TextStyle(color: AppTheme.warningRed, fontSize: 12),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              'Quick Scenario Presets',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryNavy,
                  ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.wb_sunny_outlined, size: 16),
                  label: const Text('Normal Day'),
                  onPressed: () => provider
                      .applySimulationPreset(SimulationRequest.normalDayPreset),
                ),
                ActionChip(
                  avatar: const Icon(Icons.grain_rounded, size: 16),
                  label: const Text('Heavy Monsoon Rain'),
                  onPressed: () => provider.applySimulationPreset(
                      SimulationRequest.heavyMonsoonPreset),
                ),
                ActionChip(
                  avatar: const Icon(Icons.thunderstorm_rounded, size: 16),
                  label: const Text('Shear Line / Typhoon Storm'),
                  onPressed: () => provider.applySimulationPreset(
                      SimulationRequest.typhoonStormPreset),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Hydro-Meteorological Volume Controls',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryNavy,
                  ),
            ),
            const SizedBox(height: 6),
            ParameterSlider(
              label: 'Daily Rain (precipitation_sum)',
              unit: 'mm',
              value: req.precipitationSum,
              min: 0,
              max: 150,
              divisions: 150,
              onChanged: (v) => provider.updateSimulationSlider(
                req.copyWith(precipitationSum: v),
              ),
            ),
            ParameterSlider(
              label: '3-Day Rain Sum (precip_3d_sum)',
              unit: 'mm',
              value: req.precip3dSum,
              min: 0,
              max: 250,
              divisions: 250,
              onChanged: (v) => provider.updateSimulationSlider(
                req.copyWith(precip3dSum: v),
              ),
            ),
            ParameterSlider(
              label: '7-Day Rain Sum (precip_7d_sum)',
              unit: 'mm',
              value: req.precip7dSum,
              min: 0,
              max: 400,
              divisions: 200,
              onChanged: (v) => provider.updateSimulationSlider(
                req.copyWith(precip7dSum: v),
              ),
            ),
            ParameterSlider(
              label: 'Rain Duration (precipitation_hours)',
              unit: 'hrs',
              value: req.precipitationHours,
              min: 0,
              max: 24,
              divisions: 24,
              decimals: 0,
              onChanged: (v) => provider.updateSimulationSlider(
                req.copyWith(precipitationHours: v),
              ),
            ),
            ParameterSlider(
              label: 'Topsoil Moisture (0–7 cm)',
              unit: 'm³/m³',
              value: req.soilMoisture0To7cm,
              min: 0.15,
              max: 0.48,
              divisions: 66,
              decimals: 2,
              onChanged: (v) => provider.updateSimulationSlider(
                req.copyWith(soilMoisture0To7cm: v),
              ),
            ),
            ParameterSlider(
              label: 'Deep Soil Moisture (28–100 cm)',
              unit: 'm³/m³',
              value: req.soilMoisture28To100cm,
              min: 0.20,
              max: 0.48,
              divisions: 56,
              decimals: 2,
              onChanged: (v) => provider.updateSimulationSlider(
                req.copyWith(soilMoisture28To100cm: v),
              ),
            ),
            ParameterSlider(
              label: 'Evapotranspiration (ET0)',
              unit: 'mm/day',
              value: req.et0FaoEvapotranspiration,
              min: 0.5,
              max: 7.0,
              divisions: 65,
              onChanged: (v) => provider.updateSimulationSlider(
                req.copyWith(et0FaoEvapotranspiration: v),
              ),
            ),
            ParameterSlider(
              label: 'Calendar Month',
              unit: '',
              value: req.month.toDouble(),
              min: 1,
              max: 12,
              divisions: 11,
              decimals: 0,
              onChanged: (v) => provider.updateSimulationSlider(
                req.copyWith(month: v.round()),
              ),
            ),
          ],
        );
      },
    );
  }
}
