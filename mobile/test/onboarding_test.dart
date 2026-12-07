import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krasnale/core/theme.dart';
import 'package:krasnale/data/providers.dart';
import 'package:krasnale/data/session.dart';
import 'package:krasnale/features/onboarding/onboarding_screen.dart';
import 'package:material_ui/material_ui.dart';

class _MemorySessionStore implements SessionStore {
  int? savedMajor;

  @override
  Future<Session> load() async => const Session(playerId: '3f9a2b1c-0000-4000-8000-00000000c21e');

  @override
  Future<void> saveMajor(int majorId) async => savedMajor = majorId;
}

void main() {
  testWidgets('the player joins after choosing a major', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final store = _MemorySessionStore();
    final container = ProviderContainer(
      overrides: [
        sessionStoreProvider.overrideWithValue(store),
        initialSessionProvider.overrideWithValue(await store.load()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: buildTheme(), home: const OnboardingScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Wybierz swój kierunek'), findsOneWidget);
    expect(find.textContaining('3f9a…c21e'), findsOneWidget);
    expect(find.text('Teleinformatyka'), findsNothing);
    final join = find.widgetWithText(FilledButton, 'Dołącz do gry');
    expect(tester.widget<FilledButton>(join).onPressed, isNull);

    await tester.scrollUntilVisible(find.text('Pokaż wszystkie kierunki'), 100);
    await tester.tap(find.text('Pokaż wszystkie kierunki'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Teleinformatyka'), 100);
    expect(find.text('Teleinformatyka'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Budownictwo'), -100);
    await tester.tap(find.text('Budownictwo'));
    await tester.pump();
    expect(tester.widget<FilledButton>(join).onPressed, isNotNull);

    await tester.tap(join);
    await tester.pump();
    expect(store.savedMajor, 3);
    expect(container.read(sessionProvider).majorId, 3);
  });
}
