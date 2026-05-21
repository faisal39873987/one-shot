enum PilotId { pulse, lock, rage, ghost }

enum StageId { neonAlley, staticCore }

enum RunPhase { menu, running, reward, paused, ended, victory }

enum TraitId { reflex, precision, aggression, nerve }

enum RunUpgradeId {
  quickReload,
  overchargedRounds,
  driftBoots,
  phaseDash,
  medCharge,
  chainReactor,
  focusLens,
  nerveGuard,
  staticField,
}

class StageSpec {
  const StageSpec({
    required this.id,
    required this.name,
    required this.zone,
    required this.description,
    required this.pressureLabel,
    required this.surviveSeconds,
    required this.bossName,
    required this.clearBonus,
    required this.accentColor,
    required this.secondaryColor,
  });

  final StageId id;
  final String name;
  final String zone;
  final String description;
  final String pressureLabel;
  final double surviveSeconds;
  final String bossName;
  final int clearBonus;
  final int accentColor;
  final int secondaryColor;
}

const neonAlleyStage = StageSpec(
  id: StageId.neonAlley,
  name: 'Neon Alley',
  zone: 'Sector 01',
  description: 'Open arena with circular warning zones.',
  pressureLabel: 'Burst hazards',
  surviveSeconds: 48,
  bossName: 'The Mirror',
  clearBonus: 1800,
  accentColor: 0xFF12E6B8,
  secondaryColor: 0xFF2D7DFF,
);

const staticCoreStage = StageSpec(
  id: StageId.staticCore,
  name: 'Static Core',
  zone: 'Sector 02',
  description: 'Rail lanes cut the arena and punish lazy routing.',
  pressureLabel: 'Rail pressure',
  surviveSeconds: 54,
  bossName: 'The Mirror',
  clearBonus: 2200,
  accentColor: 0xFFFFD166,
  secondaryColor: 0xFFFF4DFF,
);

const stageSpecs = <StageId, StageSpec>{
  StageId.neonAlley: neonAlleyStage,
  StageId.staticCore: staticCoreStage,
};

StageSpec stageSpec(StageId id) => stageSpecs[id]!;

class RunUpgradeChoice {
  const RunUpgradeChoice({
    required this.id,
    required this.title,
    required this.tag,
    required this.description,
    required this.effectLabel,
    required this.trait,
    required this.color,
  });

  final RunUpgradeId id;
  final String title;
  final String tag;
  final String description;
  final String effectLabel;
  final TraitId trait;
  final int color;
}

const runUpgradeChoices = <RunUpgradeId, RunUpgradeChoice>{
  RunUpgradeId.quickReload: RunUpgradeChoice(
    id: RunUpgradeId.quickReload,
    title: 'Quick Reload',
    tag: 'Tempo',
    description: 'Shots cycle faster for the rest of this run.',
    effectLabel: '+10% fire rate',
    trait: TraitId.precision,
    color: 0xFFFFD166,
  ),
  RunUpgradeId.overchargedRounds: RunUpgradeChoice(
    id: RunUpgradeId.overchargedRounds,
    title: 'Overcharged Rounds',
    tag: 'Damage',
    description: 'Bullets hit harder, especially into The Mirror.',
    effectLabel: '+0.32 damage',
    trait: TraitId.aggression,
    color: 0xFFFF4D6D,
  ),
  RunUpgradeId.driftBoots: RunUpgradeChoice(
    id: RunUpgradeId.driftBoots,
    title: 'Drift Boots',
    tag: 'Move',
    description: 'Movement speed rises without changing dash timing.',
    effectLabel: '+9% speed',
    trait: TraitId.reflex,
    color: 0xFF12E6B8,
  ),
  RunUpgradeId.phaseDash: RunUpgradeChoice(
    id: RunUpgradeId.phaseDash,
    title: 'Phase Dash',
    tag: 'Dash',
    description: 'Dash refreshes faster and gives cleaner exits.',
    effectLabel: '-14% dash cooldown',
    trait: TraitId.reflex,
    color: 0xFF66E3FF,
  ),
  RunUpgradeId.medCharge: RunUpgradeChoice(
    id: RunUpgradeId.medCharge,
    title: 'Med Charge',
    tag: 'Survive',
    description: 'Adds one max health and repairs one segment.',
    effectLabel: '+1 max HP, +1 heal',
    trait: TraitId.nerve,
    color: 0xFF7CE38B,
  ),
  RunUpgradeId.chainReactor: RunUpgradeChoice(
    id: RunUpgradeId.chainReactor,
    title: 'Chain Reactor',
    tag: 'Score',
    description: 'Kill chains pay more and stay alive longer.',
    effectLabel: '+15% score, longer chain',
    trait: TraitId.aggression,
    color: 0xFFFF9F1C,
  ),
  RunUpgradeId.focusLens: RunUpgradeChoice(
    id: RunUpgradeId.focusLens,
    title: 'Focus Lens',
    tag: 'Aim',
    description: 'Aim assist pulls harder toward high-value targets.',
    effectLabel: '+10% aim assist',
    trait: TraitId.precision,
    color: 0xFFFFD166,
  ),
  RunUpgradeId.nerveGuard: RunUpgradeChoice(
    id: RunUpgradeId.nerveGuard,
    title: 'Nerve Guard',
    tag: 'Guard',
    description: 'Taking damage gives a longer invulnerable window.',
    effectLabel: '+0.14s invulnerable',
    trait: TraitId.nerve,
    color: 0xFFB879FF,
  ),
  RunUpgradeId.staticField: RunUpgradeChoice(
    id: RunUpgradeId.staticField,
    title: 'Static Field',
    tag: 'Control',
    description: 'Hazards arm slower, giving more room to react.',
    effectLabel: '+25% hazard warning',
    trait: TraitId.reflex,
    color: 0xFF66E3FF,
  ),
};

RunUpgradeChoice runUpgradeChoice(RunUpgradeId id) => runUpgradeChoices[id]!;

class PilotSpec {
  const PilotSpec({
    required this.id,
    required this.name,
    required this.callSign,
    required this.description,
    required this.moveSpeed,
    required this.maxHealth,
    required this.fireInterval,
    required this.bulletDamage,
    required this.dashCooldown,
    required this.activeName,
    required this.activeDescription,
    required this.accentColor,
    required this.secondaryColor,
  });

  final PilotId id;
  final String name;
  final String callSign;
  final String description;
  final double moveSpeed;
  final int maxHealth;
  final double fireInterval;
  final double bulletDamage;
  final double dashCooldown;
  final String activeName;
  final String activeDescription;
  final int accentColor;
  final int secondaryColor;
}

const pilotSpecs = <PilotId, PilotSpec>{
  PilotId.pulse: PilotSpec(
    id: PilotId.pulse,
    name: 'Pulse',
    callSign: 'Reflex striker',
    description: 'Fast dash chain, thin margin.',
    moveSpeed: 232,
    maxHealth: 4,
    fireInterval: 0.34,
    bulletDamage: 1.0,
    dashCooldown: 1.05,
    activeName: 'Vector Surge',
    activeDescription: 'Blink through pressure and shock nearby targets.',
    accentColor: 0xFF12E6B8,
    secondaryColor: 0xFF2D7DFF,
  ),
  PilotId.lock: PilotSpec(
    id: PilotId.lock,
    name: 'Lock',
    callSign: 'One-hit marksman',
    description: 'Slower feet, heavier shot.',
    moveSpeed: 188,
    maxHealth: 5,
    fireInterval: 0.58,
    bulletDamage: 2.0,
    dashCooldown: 1.35,
    activeName: 'Deadeye Line',
    activeDescription: 'Fire a piercing rail shot through the lane.',
    accentColor: 0xFFFFD166,
    secondaryColor: 0xFFFF4D6D,
  ),
  PilotId.rage: PilotSpec(
    id: PilotId.rage,
    name: 'Rage',
    callSign: 'Pressure brawler',
    description: 'Gets lethal at low health.',
    moveSpeed: 208,
    maxHealth: 6,
    fireInterval: 0.42,
    bulletDamage: 1.25,
    dashCooldown: 1.22,
    activeName: 'Blood Circuit',
    activeDescription: 'Overdrive fire rate and stabilize at critical health.',
    accentColor: 0xFFFF4D4D,
    secondaryColor: 0xFFFF9F1C,
  ),
  PilotId.ghost: PilotSpec(
    id: PilotId.ghost,
    name: 'Ghost',
    callSign: 'Angle thief',
    description: 'Short invuln after dash.',
    moveSpeed: 218,
    maxHealth: 4,
    fireInterval: 0.39,
    bulletDamage: 1.15,
    dashCooldown: 0.95,
    activeName: 'Phase Veil',
    activeDescription: 'Phase out and erase nearby incoming pressure.',
    accentColor: 0xFFB879FF,
    secondaryColor: 0xFF66E3FF,
  ),
};

class GameProfile {
  const GameProfile({
    required this.selectedPilot,
    required this.selectedStage,
    required this.bestScore,
    required this.totalRuns,
    required this.traits,
  });

  factory GameProfile.fresh() {
    return const GameProfile(
      selectedPilot: PilotId.pulse,
      selectedStage: StageId.neonAlley,
      bestScore: 0,
      totalRuns: 0,
      traits: <TraitId, int>{
        TraitId.reflex: 0,
        TraitId.precision: 0,
        TraitId.aggression: 0,
        TraitId.nerve: 0,
      },
    );
  }

  final PilotId selectedPilot;
  final StageId selectedStage;
  final int bestScore;
  final int totalRuns;
  final Map<TraitId, int> traits;

  int traitLevel(TraitId trait) => traits[trait] ?? 0;

  GameProfile copyWith({
    PilotId? selectedPilot,
    StageId? selectedStage,
    int? bestScore,
    int? totalRuns,
    Map<TraitId, int>? traits,
  }) {
    return GameProfile(
      selectedPilot: selectedPilot ?? this.selectedPilot,
      selectedStage: selectedStage ?? this.selectedStage,
      bestScore: bestScore ?? this.bestScore,
      totalRuns: totalRuns ?? this.totalRuns,
      traits: traits ?? Map<TraitId, int>.from(this.traits),
    );
  }

  GameProfile finishRun({required int score, required TraitUpgrade upgrade}) {
    final nextTraits = Map<TraitId, int>.from(traits);
    nextTraits[upgrade.trait] = (nextTraits[upgrade.trait] ?? 0) + 1;
    return copyWith(
      bestScore: score > bestScore ? score : bestScore,
      totalRuns: totalRuns + 1,
      traits: nextTraits,
    );
  }
}

class RunMetrics {
  RunMetrics({
    this.shots = 0,
    this.hits = 0,
    this.kills = 0,
    this.dashes = 0,
    this.damageTaken = 0,
    this.closeCalls = 0,
    this.pointBlankKills = 0,
    this.timeAlive = 0,
    this.longestChain = 0,
  });

  int shots;
  int hits;
  int kills;
  int dashes;
  int damageTaken;
  int closeCalls;
  int pointBlankKills;
  double timeAlive;
  int longestChain;

  double get accuracy => shots == 0 ? 0 : hits / shots;
}

class RunStats {
  const RunStats({
    required this.shots,
    required this.hits,
    required this.kills,
    required this.dashes,
    required this.damageTaken,
    required this.closeCalls,
    required this.pointBlankKills,
    required this.timeAlive,
    required this.longestChain,
  });

  factory RunStats.empty() {
    return const RunStats(
      shots: 0,
      hits: 0,
      kills: 0,
      dashes: 0,
      damageTaken: 0,
      closeCalls: 0,
      pointBlankKills: 0,
      timeAlive: 0,
      longestChain: 0,
    );
  }

  factory RunStats.fromMetrics(RunMetrics metrics) {
    return RunStats(
      shots: metrics.shots,
      hits: metrics.hits,
      kills: metrics.kills,
      dashes: metrics.dashes,
      damageTaken: metrics.damageTaken,
      closeCalls: metrics.closeCalls,
      pointBlankKills: metrics.pointBlankKills,
      timeAlive: metrics.timeAlive,
      longestChain: metrics.longestChain,
    );
  }

  final int shots;
  final int hits;
  final int kills;
  final int dashes;
  final int damageTaken;
  final int closeCalls;
  final int pointBlankKills;
  final double timeAlive;
  final int longestChain;

  double get accuracy => shots == 0 ? 0 : hits / shots;
}

class StyleScores {
  const StyleScores({
    required this.reflex,
    required this.precision,
    required this.aggression,
    required this.nerve,
  });

  factory StyleScores.empty() {
    return const StyleScores(reflex: 0, precision: 0, aggression: 0, nerve: 0);
  }

  final double reflex;
  final double precision;
  final double aggression;
  final double nerve;

  Map<TraitId, double> asMap() {
    return <TraitId, double>{
      TraitId.reflex: reflex,
      TraitId.precision: precision,
      TraitId.aggression: aggression,
      TraitId.nerve: nerve,
    };
  }
}

class TraitUpgrade {
  const TraitUpgrade({
    required this.trait,
    required this.label,
    required this.reason,
    required this.newLevel,
  });

  final TraitId trait;
  final String label;
  final String reason;
  final int newLevel;
}

class StyleAnalyzer {
  const StyleAnalyzer();

  StyleScores score(RunMetrics metrics) {
    final accuracy = metrics.accuracy.clamp(0.0, 1.0).toDouble();
    final reflex =
        metrics.dashes * 0.9 +
        metrics.timeAlive * 0.018 +
        (metrics.damageTaken == 0 ? 4 : 0);
    final precision = accuracy * 12 + metrics.hits * 0.45;
    final aggression =
        metrics.pointBlankKills * 2.2 +
        metrics.kills * 0.28 +
        metrics.longestChain;
    final nerve =
        metrics.closeCalls * 3.0 +
        metrics.damageTaken * 0.8 +
        (metrics.timeAlive > 40 ? 2 : 0);

    return StyleScores(
      reflex: reflex,
      precision: precision,
      aggression: aggression,
      nerve: nerve,
    );
  }

  TraitUpgrade resolveUpgrade({
    required RunMetrics metrics,
    required GameProfile profile,
  }) {
    final scores = score(metrics).asMap();
    var winner = TraitId.reflex;
    var topScore = double.negativeInfinity;

    for (final entry in scores.entries) {
      if (entry.value > topScore) {
        winner = entry.key;
        topScore = entry.value;
      }
    }

    final nextLevel = profile.traitLevel(winner) + 1;
    return TraitUpgrade(
      trait: winner,
      label: traitLabel(winner),
      reason: traitReason(winner),
      newLevel: nextLevel,
    );
  }
}

String traitLabel(TraitId trait) {
  switch (trait) {
    case TraitId.reflex:
      return 'Reflex';
    case TraitId.precision:
      return 'Precision';
    case TraitId.aggression:
      return 'Aggression';
    case TraitId.nerve:
      return 'Nerve';
  }
}

String traitReason(TraitId trait) {
  switch (trait) {
    case TraitId.reflex:
      return 'You survived through movement and clean evasions.';
    case TraitId.precision:
      return 'You converted pressure into accurate shots.';
    case TraitId.aggression:
      return 'You played close, chained kills, and forced tempo.';
    case TraitId.nerve:
      return 'You stayed alive while the run was almost lost.';
  }
}

class RunSnapshot {
  const RunSnapshot({
    required this.phase,
    required this.stage,
    required this.objective,
    required this.stageProgress,
    required this.bossActive,
    required this.bossHealth,
    required this.bossMaxHealth,
    required this.bossEnraged,
    required this.rewardChoices,
    required this.runUpgrades,
    required this.stats,
    required this.pilot,
    required this.score,
    required this.bestScore,
    required this.health,
    required this.maxHealth,
    required this.elapsed,
    required this.wave,
    required this.heat,
    required this.dashReady,
    required this.abilityReady,
    required this.abilityCharge,
    required this.threat,
    required this.profile,
    required this.styleScores,
    this.lastUpgrade,
  });

  factory RunSnapshot.initial() {
    final profile = GameProfile.fresh();
    return RunSnapshot(
      phase: RunPhase.menu,
      stage: stageSpec(profile.selectedStage),
      objective: 'Choose a pilot',
      stageProgress: 0,
      bossActive: false,
      bossHealth: 0,
      bossMaxHealth: 0,
      bossEnraged: false,
      rewardChoices: const <RunUpgradeChoice>[],
      runUpgrades: const <RunUpgradeChoice>[],
      stats: RunStats.empty(),
      pilot: pilotSpecs[profile.selectedPilot]!,
      score: 0,
      bestScore: 0,
      health: pilotSpecs[profile.selectedPilot]!.maxHealth,
      maxHealth: pilotSpecs[profile.selectedPilot]!.maxHealth,
      elapsed: 0,
      wave: 1,
      heat: 0,
      dashReady: true,
      abilityReady: true,
      abilityCharge: 1,
      threat: 0,
      profile: profile,
      styleScores: StyleScores.empty(),
    );
  }

  final RunPhase phase;
  final StageSpec stage;
  final String objective;
  final double stageProgress;
  final bool bossActive;
  final double bossHealth;
  final double bossMaxHealth;
  final bool bossEnraged;
  final List<RunUpgradeChoice> rewardChoices;
  final List<RunUpgradeChoice> runUpgrades;
  final RunStats stats;
  final PilotSpec pilot;
  final int score;
  final int bestScore;
  final int health;
  final int maxHealth;
  final double elapsed;
  final int wave;
  final double heat;
  final bool dashReady;
  final bool abilityReady;
  final double abilityCharge;
  final double threat;
  final GameProfile profile;
  final StyleScores styleScores;
  final TraitUpgrade? lastUpgrade;

  RunSnapshot copyWith({
    RunPhase? phase,
    StageSpec? stage,
    String? objective,
    double? stageProgress,
    bool? bossActive,
    double? bossHealth,
    double? bossMaxHealth,
    bool? bossEnraged,
    List<RunUpgradeChoice>? rewardChoices,
    List<RunUpgradeChoice>? runUpgrades,
    RunStats? stats,
    PilotSpec? pilot,
    int? score,
    int? bestScore,
    int? health,
    int? maxHealth,
    double? elapsed,
    int? wave,
    double? heat,
    bool? dashReady,
    bool? abilityReady,
    double? abilityCharge,
    double? threat,
    GameProfile? profile,
    StyleScores? styleScores,
    TraitUpgrade? lastUpgrade,
  }) {
    return RunSnapshot(
      phase: phase ?? this.phase,
      stage: stage ?? this.stage,
      objective: objective ?? this.objective,
      stageProgress: stageProgress ?? this.stageProgress,
      bossActive: bossActive ?? this.bossActive,
      bossHealth: bossHealth ?? this.bossHealth,
      bossMaxHealth: bossMaxHealth ?? this.bossMaxHealth,
      bossEnraged: bossEnraged ?? this.bossEnraged,
      rewardChoices: rewardChoices ?? this.rewardChoices,
      runUpgrades: runUpgrades ?? this.runUpgrades,
      stats: stats ?? this.stats,
      pilot: pilot ?? this.pilot,
      score: score ?? this.score,
      bestScore: bestScore ?? this.bestScore,
      health: health ?? this.health,
      maxHealth: maxHealth ?? this.maxHealth,
      elapsed: elapsed ?? this.elapsed,
      wave: wave ?? this.wave,
      heat: heat ?? this.heat,
      dashReady: dashReady ?? this.dashReady,
      abilityReady: abilityReady ?? this.abilityReady,
      abilityCharge: abilityCharge ?? this.abilityCharge,
      threat: threat ?? this.threat,
      profile: profile ?? this.profile,
      styleScores: styleScores ?? this.styleScores,
      lastUpgrade: lastUpgrade ?? this.lastUpgrade,
    );
  }
}
