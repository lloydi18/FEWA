import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/api_constants.dart';
import 'core/theme/app_theme.dart';
import 'presentation/screens/home_forecast_screen.dart';
import 'presentation/screens/model_info_screen.dart';
import 'presentation/screens/simulator_screen.dart';
import 'providers/flood_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PoblacionFloodEwsApp());
}

class PoblacionFloodEwsApp extends StatelessWidget {
  const PoblacionFloodEwsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => FloodProvider()..initialize(),
      child: MaterialApp(
        title: 'Poblacion, Lianga Flood EWS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const MainNavigationShell(),
      ),
    );
  }
}

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _selectedIndex = 0;

  static const List<Widget> _screens = [
    HomeForecastScreen(),
    SimulatorScreen(),
    ModelInfoScreen(),
  ];

  static const List<String> _titles = [
    'Lianga Flood Early Warning',
    'Scenario Simulator',
    'Model Info & Safety',
  ];

  Future<void> _showApiSettingsDialog(BuildContext context) async {
    final provider = context.read<FloodProvider>();
    final controller = TextEditingController(text: provider.baseUrl);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('API Server Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Configure the FastAPI backend URL for UAT or local Wi-Fi testing:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Base URL',
                hintText: 'http://10.0.2.2:8000/api/v1',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ActionChip(
                  label: const Text('Cloud (Render)'),
                  onPressed: () =>
                      controller.text = ApiConstants.defaultBaseUrl,
                ),
                ActionChip(
                  label: const Text('Android Emulator'),
                  onPressed: () =>
                      controller.text = ApiConstants.emulatorPreset,
                ),
                ActionChip(
                  label: const Text('Localhost'),
                  onPressed: () =>
                      controller.text = ApiConstants.localhostPreset,
                ),
                ActionChip(
                  label: const Text('LAN Wi-Fi'),
                  onPressed: () =>
                      controller.text = ApiConstants.localWifiPreset,
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              provider.updateBaseUrl(controller.text);
              Navigator.pop(dialogContext);
            },
            child: const Text('Save & Reconnect'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_ethernet_rounded),
            tooltip: 'Configure Backend URL',
            onPressed: () => _showApiSettingsDialog(context),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.water_damage_outlined),
            selectedIcon: Icon(Icons.water_damage_rounded),
            label: 'Forecast',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune_rounded),
            label: 'Simulator',
          ),
          NavigationDestination(
            icon: Icon(Icons.info_outline_rounded),
            selectedIcon: Icon(Icons.info_rounded),
            label: 'Model Info',
          ),
        ],
      ),
    );
  }
}
