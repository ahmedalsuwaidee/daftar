import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/database/database_provider.dart';
import 'dev/demo_seed.dart';
import 'features/settings/data/settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  // Lets screenshots/dev runs open on a given tab: --dart-define=INITIAL_TAB=2
  const initialTab = int.fromEnvironment('INITIAL_TAB');
  final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
  if (kDebugMode && const bool.fromEnvironment('SEED_DEMO')) {
    await seedDemoData(container.read(databaseProvider));
  }
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const DaftarApp(initialTab: initialTab),
    ),
  );
}
