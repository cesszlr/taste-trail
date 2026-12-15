import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/database/app_database.dart';
import 'core/database/database_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final ProviderContainer container = ProviderContainer();
  final AppDatabase db = container.read(appDatabaseProvider);
  await db.ensureDefaultCollection();
  if (kDebugMode) {
    await db.seedIfEmpty();
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const TasteTrailApp(),
    ),
  );
}
