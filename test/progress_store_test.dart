import 'package:flutter_test/flutter_test.dart';
import 'package:one_shot/game/models.dart';
import 'package:one_shot/game/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('ProgressStore', () {
    test('loads a fresh profile when no progress exists', () async {
      const store = ProgressStore();

      final profile = await store.load();

      expect(profile.selectedPilot, PilotId.pulse);
      expect(profile.selectedStage, StageId.neonAlley);
      expect(profile.bestScore, 0);
      expect(profile.totalRuns, 0);
      for (final trait in TraitId.values) {
        expect(profile.traitLevel(trait), 0);
      }
    });

    test('saves and restores local profile progress', () async {
      const store = ProgressStore();
      final saved = GameProfile.fresh().copyWith(
        selectedPilot: PilotId.ghost,
        selectedStage: StageId.staticCore,
        bestScore: 4200,
        totalRuns: 7,
        traits: <TraitId, int>{
          TraitId.reflex: 3,
          TraitId.precision: 2,
          TraitId.aggression: 4,
          TraitId.nerve: 1,
        },
      );

      await store.save(saved);
      final loaded = await store.load();

      expect(loaded.selectedPilot, PilotId.ghost);
      expect(loaded.selectedStage, StageId.staticCore);
      expect(loaded.bestScore, 4200);
      expect(loaded.totalRuns, 7);
      expect(loaded.traitLevel(TraitId.reflex), 3);
      expect(loaded.traitLevel(TraitId.precision), 2);
      expect(loaded.traitLevel(TraitId.aggression), 4);
      expect(loaded.traitLevel(TraitId.nerve), 1);
    });

    test('creates one stable device id for sync identity', () async {
      const store = ProgressStore();

      await store.load();
      final prefs = await SharedPreferences.getInstance();
      final firstDeviceId = prefs.getString('one_shot.device_id');

      await store.save(GameProfile.fresh().copyWith(totalRuns: 1));
      final secondDeviceId = prefs.getString('one_shot.device_id');

      expect(firstDeviceId, isNotNull);
      expect(firstDeviceId, startsWith('device_'));
      expect(secondDeviceId, firstDeviceId);
    });
  });
}
