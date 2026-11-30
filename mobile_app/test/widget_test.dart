import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:poblacion_flood_ews/core/theme/app_theme.dart';
import 'package:poblacion_flood_ews/main.dart';
import 'package:poblacion_flood_ews/providers/flood_provider.dart';

void main() {
  testWidgets('App renders 3 bottom navigation tabs', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => FloodProvider(),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MainNavigationShell(),
        ),
      ),
    );

    expect(find.text('Forecast'), findsOneWidget);
    expect(find.text('Simulator'), findsOneWidget);
    expect(find.text('Model Info'), findsOneWidget);

    await tester.tap(find.text('Model Info'));
    await tester.pump();
    expect(find.text('Public Safety Disclaimer'), findsOneWidget);
  });
}
