import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_shot/game/models.dart';
import 'package:one_shot/game/nerve_runner_game.dart';

void main() {
  group('StyleAnalyzer', () {
    test('rewards precision for high accuracy', () {
      const analyzer = StyleAnalyzer();
      final profile = GameProfile.fresh();
      final upgrade = analyzer.resolveUpgrade(
        profile: profile,
        metrics: RunMetrics(shots: 10, hits: 10, kills: 6, timeAlive: 24),
      );

      expect(upgrade.trait, TraitId.precision);
      expect(upgrade.newLevel, 1);
    });

    test('rewards nerve when the player survives close calls', () {
      const analyzer = StyleAnalyzer();
      final profile = GameProfile.fresh();
      final upgrade = analyzer.resolveUpgrade(
        profile: profile,
        metrics: RunMetrics(
          shots: 18,
          hits: 5,
          kills: 3,
          dashes: 2,
          damageTaken: 5,
          closeCalls: 4,
          timeAlive: 52,
        ),
      );

      expect(upgrade.trait, TraitId.nerve);
    });

    test('increments the winning trait after a run', () {
      final profile = GameProfile.fresh();
      final next = profile.finishRun(
        score: 1200,
        upgrade: const TraitUpgrade(
          trait: TraitId.reflex,
          label: 'Reflex',
          reason: 'test',
          newLevel: 1,
        ),
      );

      expect(next.bestScore, 1200);
      expect(next.totalRuns, 1);
      expect(next.traitLevel(TraitId.reflex), 1);
    });

    test('each pilot exposes a signature active skill', () {
      for (final pilot in pilotSpecs.values) {
        expect(pilot.activeName, isNotEmpty);
        expect(pilot.activeDescription, isNotEmpty);
      }
    });

    test('initial snapshot starts with the active skill ready', () {
      final snapshot = RunSnapshot.initial();

      expect(snapshot.abilityReady, isTrue);
      expect(snapshot.abilityCharge, 1);
      expect(snapshot.bossEnraged, isFalse);
    });

    test('mirror enemies expose phase two state', () {
      final mirror = EnemyComponent(
        type: EnemyType.mirror,
        elite: true,
        hp: 12,
        speed: 154,
        color: const Color(0xFFB879FF),
      );

      expect(mirror.phaseTwo, isFalse);

      mirror.phaseTwo = true;

      expect(mirror.phaseTwo, isTrue);
    });
  });
}
