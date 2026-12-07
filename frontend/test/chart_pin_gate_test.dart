import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/core/di/providers.dart';
import 'package:frontend/core/l10n/generated/app_localizations.dart';
import 'package:frontend/core/network/token_storage.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/features/chart/presentation/chart_screen.dart';
import 'package:frontend/features/children/application/children_controller.dart';
import 'package:frontend/features/children/data/models/child_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('ChartScreen PIN gate locks out after max wrong attempts', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          useMockApiProvider.overrideWithValue(true),
          tokenStorageProvider.overrideWithValue(
            TokenStorage(prefs: prefs, inMemoryOnly: true),
          ),
          childrenControllerProvider.overrideWith(
            () => _FixedChildrenController(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.buildDarkTheme(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ChartScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Enter wrong PIN (0000) maxPinAttempts times
    for (var attempt = 0; attempt < AppConfig.maxPinAttempts; attempt++) {
      for (var d = 0; d < 4; d++) {
        await tester.tap(find.text('0'));
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    expect(
      find.text('Too many wrong attempts. Please wait a moment and try again.'),
      findsOneWidget,
    );
  });
}

class _FixedChildrenController extends ChildrenController {
  @override
  ChildrenState build() => const ChildrenState(
        children: [
          ChildDto(
            id: 'child-1',
            name: 'Alex',
            age: 10,
            avatarId: 'avatar_robot_blue',
            flames: 120,
            streakDays: 1,
          ),
        ],
        activeChildId: 'child-1',
      );
}
