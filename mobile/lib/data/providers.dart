import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'game_repository.dart';
import 'game_snapshot.dart';
import 'models.dart';
import 'session.dart';

final sessionStoreProvider = Provider<SessionStore>((ref) => throw UnimplementedError('overridden in main()'));
final initialSessionProvider = Provider<Session>((ref) => throw UnimplementedError('overridden in main()'));

class SessionNotifier extends Notifier<Session> {
  @override
  Session build() => ref.watch(initialSessionProvider);

  /// Sprint 2 keeps the choice on the device; Sprint 3 registers the player on the server.
  Future<void> join(int majorId) async {
    await ref.read(sessionStoreProvider).saveMajor(majorId);
    state = Session(playerId: state.playerId, majorId: majorId);
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, Session>(SessionNotifier.new);

final gameRepositoryProvider = Provider<GameRepository>((ref) => SampleGameRepository(rootBundle));

final majorsProvider = FutureProvider<List<Major>>((ref) => ref.watch(gameRepositoryProvider).majors());

final gameProvider = FutureProvider<GameSnapshot>((ref) {
  final majorId = ref.watch(sessionProvider.select((session) => session.majorId));
  if (majorId == null) throw StateError('The player has not chosen a major yet.');
  return ref.watch(gameRepositoryProvider).snapshot(myMajorId: majorId);
});
