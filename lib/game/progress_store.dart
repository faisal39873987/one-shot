import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../backend/supabase_backend.dart';
import 'models.dart';

class ProgressStore {
  const ProgressStore();

  static const _pilotKey = 'one_shot.selected_pilot';
  static const _stageKey = 'one_shot.selected_stage';
  static const _bestScoreKey = 'one_shot.best_score';
  static const _runsKey = 'one_shot.total_runs';
  static const _deviceIdKey = 'one_shot.device_id';
  static const _profilesTable = 'one_shot_profiles';

  Future<GameProfile> load() async {
    final prefs = await SharedPreferences.getInstance();
    final deviceId = await _deviceId(prefs);
    final localProfile = _loadLocal(prefs);
    final remoteProfile = await _loadRemote(deviceId);

    if (remoteProfile == null) {
      return localProfile;
    }

    final mergedProfile = _mergeProfiles(localProfile, remoteProfile);
    await _saveLocal(prefs, mergedProfile);
    await _saveRemote(deviceId, mergedProfile);
    return mergedProfile;
  }

  Future<void> save(GameProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    final deviceId = await _deviceId(prefs);
    await _saveLocal(prefs, profile);
    await _saveRemote(deviceId, profile);
  }

  GameProfile _loadLocal(SharedPreferences prefs) {
    final selectedPilotName = prefs.getString(_pilotKey);
    final selectedPilot = _pilotFromName(selectedPilotName) ?? PilotId.pulse;
    final selectedStageName = prefs.getString(_stageKey);
    final selectedStage =
        _stageFromName(selectedStageName) ?? StageId.neonAlley;
    final traits = <TraitId, int>{};

    for (final trait in TraitId.values) {
      traits[trait] = prefs.getInt(_traitKey(trait)) ?? 0;
    }

    return GameProfile(
      selectedPilot: selectedPilot,
      selectedStage: selectedStage,
      bestScore: prefs.getInt(_bestScoreKey) ?? 0,
      totalRuns: prefs.getInt(_runsKey) ?? 0,
      traits: traits,
    );
  }

  Future<void> _saveLocal(SharedPreferences prefs, GameProfile profile) async {
    await prefs.setString(_pilotKey, profile.selectedPilot.name);
    await prefs.setString(_stageKey, profile.selectedStage.name);
    await prefs.setInt(_bestScoreKey, profile.bestScore);
    await prefs.setInt(_runsKey, profile.totalRuns);

    for (final entry in profile.traits.entries) {
      await prefs.setInt(_traitKey(entry.key), entry.value);
    }
  }

  Future<GameProfile?> _loadRemote(String deviceId) async {
    final client = SupabaseBackend.client;
    if (client == null) {
      return null;
    }

    try {
      final rows = await client
          .from(_profilesTable)
          .select()
          .eq('device_id', deviceId)
          .limit(1);
      if (rows.isEmpty) {
        return null;
      }
      final row = Map<String, dynamic>.from(rows.first as Map);
      return _profileFromRemote(row);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveRemote(String deviceId, GameProfile profile) async {
    final client = SupabaseBackend.client;
    if (client == null) {
      return;
    }

    try {
      final payload = <String, Object?>{
        'device_id': deviceId,
        'selected_pilot': profile.selectedPilot.name,
        'selected_stage': profile.selectedStage.name,
        'best_score': profile.bestScore,
        'total_runs': profile.totalRuns,
        'traits': _traitsToJson(profile.traits),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      await client
          .from(_profilesTable)
          .upsert(payload, onConflict: 'device_id');
    } catch (_) {
      await _saveRemoteLegacy(deviceId, profile);
    }
  }

  Future<void> _saveRemoteLegacy(String deviceId, GameProfile profile) async {
    final client = SupabaseBackend.client;
    if (client == null) {
      return;
    }

    try {
      await client.from(_profilesTable).upsert(<String, Object?>{
        'device_id': deviceId,
        'selected_pilot': profile.selectedPilot.name,
        'best_score': profile.bestScore,
        'total_runs': profile.totalRuns,
        'traits': _traitsToJson(profile.traits),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'device_id');
    } catch (_) {
      return;
    }
  }

  GameProfile _mergeProfiles(GameProfile local, GameProfile remote) {
    final remoteLooksNewer =
        remote.totalRuns > local.totalRuns ||
        remote.bestScore > local.bestScore;
    final mergedTraits = <TraitId, int>{};

    for (final trait in TraitId.values) {
      mergedTraits[trait] = math.max(
        local.traitLevel(trait),
        remote.traitLevel(trait),
      );
    }

    return GameProfile(
      selectedPilot: remoteLooksNewer
          ? remote.selectedPilot
          : local.selectedPilot,
      selectedStage: remoteLooksNewer
          ? remote.selectedStage
          : local.selectedStage,
      bestScore: math.max(local.bestScore, remote.bestScore),
      totalRuns: math.max(local.totalRuns, remote.totalRuns),
      traits: mergedTraits,
    );
  }

  GameProfile _profileFromRemote(Map<String, dynamic> row) {
    final traitsJson = row['traits'];
    final traits = <TraitId, int>{};

    for (final trait in TraitId.values) {
      var value = 0;
      if (traitsJson is Map && traitsJson[trait.name] is num) {
        value = (traitsJson[trait.name] as num).toInt();
      }
      traits[trait] = value;
    }

    return GameProfile(
      selectedPilot:
          _pilotFromName(row['selected_pilot'] as String?) ?? PilotId.pulse,
      selectedStage:
          _stageFromName(row['selected_stage'] as String?) ?? StageId.neonAlley,
      bestScore: _intFromRemote(row['best_score']),
      totalRuns: _intFromRemote(row['total_runs']),
      traits: traits,
    );
  }

  Map<String, int> _traitsToJson(Map<TraitId, int> traits) {
    return <String, int>{
      for (final trait in TraitId.values) trait.name: traits[trait] ?? 0,
    };
  }

  int _intFromRemote(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return 0;
  }

  Future<String> _deviceId(SharedPreferences prefs) async {
    final existing = prefs.getString(_deviceIdKey);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    final suffix = math.Random().nextInt(0x7fffffff).toRadixString(16);
    final deviceId = 'device_${DateTime.now().microsecondsSinceEpoch}_$suffix';
    await prefs.setString(_deviceIdKey, deviceId);
    return deviceId;
  }

  String _traitKey(TraitId trait) => 'one_shot.trait.${trait.name}';

  PilotId? _pilotFromName(String? name) {
    if (name == null) {
      return null;
    }
    for (final pilot in PilotId.values) {
      if (pilot.name == name) {
        return pilot;
      }
    }
    return null;
  }

  StageId? _stageFromName(String? name) {
    if (name == null) {
      return null;
    }
    for (final stage in StageId.values) {
      if (stage.name == name) {
        return stage;
      }
    }
    return null;
  }
}
