import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:one_shot/game/audio_cues.dart';
import 'package:one_shot/game/models.dart';

void main() {
  group('Audio cues', () {
    test('maps every stage and cue to a bundled asset', () {
      expect(stageLoopAssets.keys, containsAll(StageId.values));
      expect(audioCueAssets.keys, containsAll(AudioCue.values));

      final assets = <String>{
        ...stageLoopAssets.values,
        ...audioCueAssets.values,
      };

      for (final asset in assets) {
        final file = File('assets/audio/$asset');
        expect(file.existsSync(), isTrue, reason: asset);
        expect(file.lengthSync(), greaterThan(0), reason: asset);
      }
    });
  });
}
