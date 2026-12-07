import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/providers.dart';
import 'data/session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final store = await PreferencesSessionStore.open();
  final session = await store.load();
  runApp(
    ProviderScope(
      overrides: [sessionStoreProvider.overrideWithValue(store), initialSessionProvider.overrideWithValue(session)],
      child: const KrasnaleApp(),
    ),
  );
}
