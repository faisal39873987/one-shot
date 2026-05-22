import 'dart:async';

import 'package:flame_audio/flame_audio.dart';

import 'models.dart';

enum AudioCue { shot, dash, hit, impact, boss, reward, victory, failure }

const stageLoopAssets = <StageId, String>{
  StageId.neonAlley: 'loop_neon.mp3',
  StageId.staticCore: 'loop_static.mp3',
};

const audioCueAssets = <AudioCue, String>{
  AudioCue.shot: 'shot.mp3',
  AudioCue.dash: 'dash.mp3',
  AudioCue.hit: 'hit.mp3',
  AudioCue.impact: 'impact.mp3',
  AudioCue.boss: 'boss.mp3',
  AudioCue.reward: 'reward.mp3',
  AudioCue.victory: 'victory.mp3',
  AudioCue.failure: 'failure.mp3',
};

const _cueVolumes = <AudioCue, double>{
  AudioCue.shot: 0.16,
  AudioCue.dash: 0.22,
  AudioCue.hit: 0.18,
  AudioCue.impact: 0.26,
  AudioCue.boss: 0.30,
  AudioCue.reward: 0.22,
  AudioCue.victory: 0.28,
  AudioCue.failure: 0.28,
};

class GameAudioController {
  bool _ready = false;
  String? _loopAsset;

  Future<void> load() async {
    try {
      await FlameAudio.audioCache.loadAll(<String>[
        ...stageLoopAssets.values,
        ...audioCueAssets.values,
      ]);
      await FlameAudio.bgm.initialize();
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  void startStageLoop(StageId stageId) {
    if (!_ready) {
      return;
    }
    final asset = stageLoopAssets[stageId];
    if (asset == null || _loopAsset == asset) {
      return;
    }

    _loopAsset = asset;
    unawaited(_playLoop(asset));
  }

  void pauseLoop() {
    if (!_ready || _loopAsset == null) {
      return;
    }
    unawaited(FlameAudio.bgm.pause());
  }

  void resumeLoop() {
    if (!_ready || _loopAsset == null) {
      return;
    }
    unawaited(FlameAudio.bgm.resume());
  }

  void stopLoop() {
    if (!_ready) {
      return;
    }
    _loopAsset = null;
    unawaited(FlameAudio.bgm.stop());
  }

  void play(AudioCue cue) {
    if (!_ready) {
      return;
    }
    final asset = audioCueAssets[cue];
    if (asset == null) {
      return;
    }

    unawaited(_playCue(asset, _cueVolumes[cue] ?? 0.22));
  }

  Future<void> _playLoop(String asset) async {
    try {
      await FlameAudio.bgm.play(asset, volume: 0.18);
    } catch (_) {
      _loopAsset = null;
    }
  }

  Future<void> _playCue(String asset, double volume) async {
    try {
      await FlameAudio.play(asset, volume: volume);
    } catch (_) {
      return;
    }
  }

  void dispose() {
    stopLoop();
  }
}
