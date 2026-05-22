import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'audio_cues.dart';
import 'models.dart';
import 'progress_store.dart';

class NerveRunnerGame extends FlameGame with KeyboardEvents {
  NerveRunnerGame({ProgressStore progressStore = const ProgressStore()})
    : _progressStore = progressStore;

  final ProgressStore _progressStore;
  final ValueNotifier<RunSnapshot> snapshot = ValueNotifier<RunSnapshot>(
    RunSnapshot.initial(),
  );

  final _random = math.Random();
  final _analyzer = const StyleAnalyzer();
  final _enemies = <EnemyComponent>[];
  final _bullets = <ShotComponent>[];
  final _hazards = <HazardComponent>[];
  final _rewardMilestones = <double>[15, 30, 42];
  final _audio = GameAudioController();

  GameProfile _profile = GameProfile.fresh();
  PilotSpec _pilot = pilotSpecs[PilotId.pulse]!;
  StageSpec _stage = neonAlleyStage;
  RunPhase _phase = RunPhase.menu;
  RunMetrics _metrics = RunMetrics();
  PlayerComponent? _player;

  Vector2 _moveInput = Vector2.zero();
  Vector2 _aimInput = Vector2(1, 0);
  Set<LogicalKeyboardKey> _keysPressed = <LogicalKeyboardKey>{};

  int _health = 4;
  int _score = 0;
  int _wave = 1;
  int _chain = 0;
  double _chainTimer = 0;
  double _elapsed = 0;
  double _threat = 0;
  double _shootCooldown = 0;
  double _dashCooldown = 0;
  double _abilityCooldown = 0;
  double _abilityMaxCooldown = 1;
  double _spawnTimer = 0;
  double _hazardTimer = 5;
  double _snapshotTimer = 0;
  double _screenShake = 0;
  double _hitStopTimer = 0;
  double _shotFeedbackCooldown = 0;
  double _impactFeedbackCooldown = 0;
  double _runMoveMultiplier = 1.0;
  double _runFireIntervalMultiplier = 1.0;
  double _runDamageBonus = 0;
  double _runDashCooldownMultiplier = 1.0;
  double _runScoreMultiplier = 1.0;
  double _runAimAssistBonus = 0;
  double _runInvulnerableBonus = 0;
  double _runHazardArmMultiplier = 1.0;
  double _rageOverdriveTimer = 0;
  bool _fireHeld = false;
  bool _mirrorSpawned = false;
  int _runMaxHealthBonus = 0;
  int _nextRewardIndex = 0;
  List<RunUpgradeChoice> _pendingRewardChoices = const <RunUpgradeChoice>[];
  final _appliedRunUpgrades = <RunUpgradeChoice>[];
  TraitUpgrade? _lastUpgrade;

  Rect get arena {
    final width = math.max(280.0, size.x - 56);
    final height = math.max(360.0, size.y - 156);
    return Rect.fromLTWH(28, 72, width, height);
  }

  bool get isRunning => _phase == RunPhase.running;

  int get _maxHealth => _pilot.maxHealth + _runMaxHealthBonus;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await _audio.load();
    _profile = await _progressStore.load();
    _pilot = pilotSpecs[_profile.selectedPilot]!;
    _stage = stageSpec(_profile.selectedStage);
    _health = _pilot.maxHealth;
    _publishSnapshot(force: true);
  }

  @override
  Color backgroundColor() => const Color(0xFF05070C);

  void disposeAudio() {
    _audio.dispose();
  }

  void selectPilot(PilotId pilotId) {
    if (_phase == RunPhase.running) {
      return;
    }
    _pilot = pilotSpecs[pilotId]!;
    _profile = _profile.copyWith(selectedPilot: pilotId);
    _health = _pilot.maxHealth;
    _abilityCooldown = 0;
    _abilityMaxCooldown = _abilityCooldownDuration;
    _progressStore.save(_profile);
    _publishSnapshot(force: true);
  }

  void selectStage(StageId stageId) {
    if (_phase == RunPhase.running) {
      return;
    }
    _stage = stageSpec(stageId);
    _profile = _profile.copyWith(selectedStage: stageId);
    _progressStore.save(_profile);
    _publishSnapshot(force: true);
  }

  void startRun() {
    _clearRun();
    _phase = RunPhase.running;
    _audio.startStageLoop(_stage.id);
    _metrics = RunMetrics();
    _score = 0;
    _wave = 1;
    _chain = 0;
    _chainTimer = 0;
    _elapsed = 0;
    _threat = 0;
    _shootCooldown = 0;
    _dashCooldown = 0;
    _abilityCooldown = 0;
    _abilityMaxCooldown = _abilityCooldownDuration;
    _spawnTimer = 0.25;
    _hazardTimer = _stage.id == StageId.staticCore ? 4.4 : 5.5;
    _screenShake = 0;
    _hitStopTimer = 0;
    _shotFeedbackCooldown = 0;
    _impactFeedbackCooldown = 0;
    _fireHeld = false;
    _mirrorSpawned = false;
    _nextRewardIndex = 0;
    _pendingRewardChoices = const <RunUpgradeChoice>[];
    _appliedRunUpgrades.clear();
    _resetRunBonuses();
    _lastUpgrade = null;
    _health = _maxHealth;

    final spawnPoint = Vector2(arena.center.dx, arena.center.dy);
    final player = PlayerComponent(
      accent: Color(_pilot.accentColor),
      secondary: Color(_pilot.secondaryColor),
    )..position = spawnPoint;
    _player = player;
    add(player);

    for (var i = 0; i < 3; i++) {
      _spawnEnemy();
    }
    _publishSnapshot(force: true);
  }

  void restartRun() => startRun();

  void openMenu() {
    if (_phase == RunPhase.running) {
      return;
    }
    _phase = RunPhase.menu;
    _audio.stopLoop();
    _clearRun();
    _health = _pilot.maxHealth;
    _publishSnapshot(force: true);
  }

  void togglePause() {
    if (_phase == RunPhase.running) {
      _phase = RunPhase.paused;
      _audio.pauseLoop();
    } else if (_phase == RunPhase.paused) {
      _phase = RunPhase.running;
      _audio.resumeLoop();
    }
    _publishSnapshot(force: true);
  }

  void setMoveInput(Offset input) {
    _moveInput = Vector2(input.dx, input.dy);
    if (_moveInput.length2 > 1) {
      _moveInput.normalize();
    }
  }

  void setAimInput(Offset input) {
    final next = Vector2(input.dx, input.dy);
    if (next.length2 < 0.04) {
      return;
    }
    _aimInput = next.normalized();
  }

  void clearMoveInput() {
    _moveInput = Vector2.zero();
  }

  void setFiring(bool isFiring) {
    _fireHeld = isFiring;
    if (isFiring) {
      shoot();
    }
  }

  void chooseReward(RunUpgradeId id) {
    if (_phase != RunPhase.reward) {
      return;
    }
    final choice = runUpgradeChoice(id);
    _appliedRunUpgrades.add(choice);
    _applyRunUpgrade(id);
    _pendingRewardChoices = const <RunUpgradeChoice>[];
    _phase = RunPhase.running;
    _screenShake = math.max(_screenShake, 0.18);
    _selectionFeedback();
    _publishSnapshot(force: true);
  }

  void shoot() {
    final player = _player;
    if (!isRunning || player == null || _shootCooldown > 0) {
      return;
    }

    final direction = _resolvedAimDirection(player.position);

    final fireInterval = _fireInterval;
    _shootCooldown = fireInterval;
    _metrics.shots += 1;
    player.kick = 0.12;

    final shot = ShotComponent(
      fromPlayer: true,
      damage: _bulletDamage,
      radius: _pilot.id == PilotId.lock ? 6.6 : 5.4,
      color: Color(_pilot.accentColor),
      velocity: direction * (_pilot.id == PilotId.lock ? 610 : 680),
    )..position = player.position + direction * 24;
    _bullets.add(shot);
    add(shot);
    _burst(player.position + direction * 20, Color(_pilot.accentColor), 5, 135);
    _screenShake = math.max(
      _screenShake,
      _pilot.id == PilotId.lock ? 0.12 : 0.06,
    );
    if (_shotFeedbackCooldown <= 0) {
      _shotFeedbackCooldown = 0.075;
      _lightFeedback();
    }
  }

  void dash() {
    final player = _player;
    if (!isRunning || player == null || _dashCooldown > 0) {
      return;
    }

    var direction = _moveInput.length2 > 0.05
        ? _moveInput.clone()
        : _aimInput.clone();
    if (direction.length2 == 0) {
      direction = Vector2(1, 0);
    }
    direction.normalize();

    final reflex = _profile.traitLevel(TraitId.reflex);
    final distance = 86 + reflex * 3.5;
    player.position += direction * distance;
    _clampPlayerToArena();
    _dashCooldown = math.max(
      0.55,
      _pilot.dashCooldown * (1 - reflex * 0.025) * _runDashCooldownMultiplier,
    );
    _metrics.dashes += 1;
    player.invulnerableTimer = math.max(
      player.invulnerableTimer,
      _pilot.id == PilotId.ghost ? 0.42 : 0.23,
    );
    _burst(player.position, Color(_pilot.secondaryColor), 18, 260);
    _screenShake = math.max(_screenShake, 0.16);
    _dashFeedback();
  }

  void activateAbility() {
    final player = _player;
    if (!isRunning || player == null || _abilityCooldown > 0) {
      return;
    }

    _abilityMaxCooldown = _abilityCooldownDuration;
    _abilityCooldown = _abilityMaxCooldown;

    switch (_pilot.id) {
      case PilotId.pulse:
        _activatePulse(player);
        break;
      case PilotId.lock:
        _activateLock(player);
        break;
      case PilotId.rage:
        _activateRage(player);
        break;
      case PilotId.ghost:
        _activateGhost(player);
        break;
    }

    _activeFeedback();
    _publishSnapshot(force: true);
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    _keysPressed = keysPressed;

    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.space) {
        _fireHeld = true;
        shoot();
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.shiftLeft ||
          event.logicalKey == LogicalKeyboardKey.shiftRight) {
        dash();
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.keyE ||
          event.logicalKey == LogicalKeyboardKey.enter) {
        activateAbility();
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        togglePause();
        return KeyEventResult.handled;
      }
    }
    if (event is KeyUpEvent && event.logicalKey == LogicalKeyboardKey.space) {
      _fireHeld = false;
      return KeyEventResult.handled;
    }

    return KeyEventResult.handled;
  }

  @override
  void update(double dt) {
    super.update(dt);

    _snapshotTimer -= dt;
    _screenShake = math.max(0, _screenShake - dt);
    _shotFeedbackCooldown = math.max(0, _shotFeedbackCooldown - dt);
    _impactFeedbackCooldown = math.max(0, _impactFeedbackCooldown - dt);
    _rageOverdriveTimer = math.max(0, _rageOverdriveTimer - dt);
    if (_phase != RunPhase.running) {
      _publishSnapshot();
      return;
    }

    if (_hitStopTimer > 0) {
      _hitStopTimer = math.max(0, _hitStopTimer - dt);
      _publishSnapshot();
      return;
    }

    _elapsed += dt;
    _metrics.timeAlive = _elapsed;
    _threat += dt * (0.034 + _wave * 0.002);
    _wave = 1 + (_elapsed ~/ 18);
    _shootCooldown = math.max(0, _shootCooldown - dt);
    _dashCooldown = math.max(0, _dashCooldown - dt);
    _abilityCooldown = math.max(0, _abilityCooldown - dt);
    _chainTimer = math.max(0, _chainTimer - dt);
    if (_chainTimer == 0) {
      _chain = 0;
    }

    _maybeOfferReward();
    if (_phase == RunPhase.reward) {
      _publishSnapshot(force: true);
      return;
    }

    _updateKeyboardMove();
    if (_fireHeld || _keysPressed.contains(LogicalKeyboardKey.space)) {
      shoot();
    }
    _updatePlayer(dt);
    _updateBullets(dt);
    _updateEnemies(dt);
    _updateHazards(dt);
    _handleCollisions();
    _updateSpawns(dt);
    _publishSnapshot();
  }

  @override
  void render(Canvas canvas) {
    canvas.save();
    if (_screenShake > 0) {
      final power = _screenShake * 18;
      canvas.translate(
        (_random.nextDouble() - 0.5) * power,
        (_random.nextDouble() - 0.5) * power,
      );
    }
    _renderBackground(canvas);
    super.render(canvas);
    canvas.restore();
  }

  double get _moveSpeed {
    final reflex = _profile.traitLevel(TraitId.reflex);
    final rageBonus = _pilot.id == PilotId.rage && _health <= 2 ? 1.12 : 1.0;
    final activeBonus = _rageOverdriveTimer > 0 ? 1.08 : 1.0;
    return _pilot.moveSpeed *
        (1 + reflex * 0.025) *
        rageBonus *
        _runMoveMultiplier *
        activeBonus;
  }

  double get _fireInterval {
    final precision = _profile.traitLevel(TraitId.precision);
    final lowHealthBoost = _pilot.id == PilotId.rage && _health <= 2
        ? 0.84
        : 1.0;
    final activeBoost = _rageOverdriveTimer > 0 ? 0.72 : 1.0;
    return math.max(0.16, _pilot.fireInterval * (1 - precision * 0.022)) *
        lowHealthBoost *
        _runFireIntervalMultiplier *
        activeBoost;
  }

  double get _bulletDamage {
    final precision = _profile.traitLevel(TraitId.precision);
    final rageBonus = _pilot.id == PilotId.rage && _health <= 2 ? 0.55 : 0.0;
    final activeBonus = _rageOverdriveTimer > 0 ? 0.42 : 0.0;
    return _pilot.bulletDamage +
        precision * 0.055 +
        rageBonus +
        _runDamageBonus +
        activeBonus;
  }

  double get _abilityCooldownDuration {
    final nerve = _profile.traitLevel(TraitId.nerve);
    final base = switch (_pilot.id) {
      PilotId.pulse => 7.0,
      PilotId.lock => 8.8,
      PilotId.rage => 9.0,
      PilotId.ghost => 8.0,
    };
    return math.max(5.8, base * (1 - nerve * 0.018));
  }

  double get _abilityCharge {
    if (_abilityCooldown <= 0) {
      return 1.0;
    }
    return (1 - _abilityCooldown / _abilityMaxCooldown)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  void _resetRunBonuses() {
    _runMoveMultiplier = 1.0;
    _runFireIntervalMultiplier = 1.0;
    _runDamageBonus = 0;
    _runDashCooldownMultiplier = 1.0;
    _runScoreMultiplier = 1.0;
    _runAimAssistBonus = 0;
    _runInvulnerableBonus = 0;
    _runHazardArmMultiplier = 1.0;
    _rageOverdriveTimer = 0;
    _runMaxHealthBonus = 0;
  }

  void _activatePulse(PlayerComponent player) {
    var direction = _moveInput.length2 > 0.05
        ? _moveInput.clone()
        : _aimInput.clone();
    if (direction.length2 == 0) {
      direction = Vector2(1, 0);
    }
    direction.normalize();

    final start = player.position.clone();
    player.position += direction * 118;
    _clampPlayerToArena();
    player.invulnerableTimer = math.max(player.invulnerableTimer, 0.34);
    _damageEnemiesInRadius(player.position, 1.15, 112);
    _burst(start, Color(_pilot.secondaryColor), 16, 250);
    _burst(player.position, Color(_pilot.accentColor), 26, 320);
    _screenShake = math.max(_screenShake, 0.24);
  }

  void _activateLock(PlayerComponent player) {
    final origin = player.position.clone();
    final direction = _resolvedAimDirection(origin);
    final end = origin + direction * 760;
    final color = Color(_pilot.accentColor);

    add(BeamComponent(start: origin, end: end, color: color));

    var hits = 0;
    for (final enemy in List<EnemyComponent>.from(_enemies)) {
      if (!_enemies.contains(enemy)) {
        continue;
      }
      final distance = _distanceToSegment(enemy.position, origin, end);
      if (distance <= enemy.radius + 22) {
        hits += 1;
        _damageEnemy(enemy, _bulletDamage * 2.35, player.position);
      }
    }

    _burst(hits == 0 ? end : origin + direction * 120, color, 18, 340);
    _screenShake = math.max(_screenShake, 0.34);
  }

  void _activateRage(PlayerComponent player) {
    _rageOverdriveTimer = math.max(_rageOverdriveTimer, 4.6);
    if (_health <= 2 && _health < _maxHealth) {
      _health += 1;
    }
    player.invulnerableTimer = math.max(player.invulnerableTimer, 0.26);
    _burst(player.position, Color(_pilot.accentColor), 30, 300);
    _screenShake = math.max(_screenShake, 0.3);
  }

  void _activateGhost(PlayerComponent player) {
    player.invulnerableTimer = math.max(player.invulnerableTimer, 1.65);
    _clearIncomingPressure(player.position, 250);
    _burst(player.position, Color(_pilot.secondaryColor), 34, 330);
    _screenShake = math.max(_screenShake, 0.18);
  }

  void _damageEnemiesInRadius(Vector2 origin, double damage, double radius) {
    for (final enemy in List<EnemyComponent>.from(_enemies)) {
      if (!_enemies.contains(enemy)) {
        continue;
      }
      if (enemy.position.distanceTo(origin) <= radius + enemy.radius) {
        _damageEnemy(enemy, damage, origin);
      }
    }
  }

  void _clearIncomingPressure(Vector2 origin, double radius) {
    for (final bullet in List<ShotComponent>.from(_bullets)) {
      if (bullet.fromPlayer) {
        continue;
      }
      if (bullet.position.distanceTo(origin) <= radius) {
        _burst(bullet.position, bullet.color, 5, 140);
        _removeBullet(bullet);
      }
    }

    for (final hazard in List<HazardComponent>.from(_hazards)) {
      if (hazard.position.distanceTo(origin) <= radius + hazard.radius * 0.35) {
        _hazards.remove(hazard);
        hazard.removeFromParent();
      }
    }
  }

  double _distanceToSegment(Vector2 point, Vector2 start, Vector2 end) {
    final segment = end - start;
    if (segment.length2 == 0) {
      return point.distanceTo(start);
    }
    final t = ((point - start).dot(segment) / segment.length2)
        .clamp(0.0, 1.0)
        .toDouble();
    final projection = start + segment * t;
    return point.distanceTo(projection);
  }

  void _maybeOfferReward() {
    if (_mirrorSpawned || _nextRewardIndex >= _rewardMilestones.length) {
      return;
    }
    if (_elapsed < _rewardMilestones[_nextRewardIndex]) {
      return;
    }

    _nextRewardIndex += 1;
    _pendingRewardChoices = _buildRewardOffer();
    _phase = RunPhase.reward;
    _fireHeld = false;
    _screenShake = math.max(_screenShake, 0.22);
    _rewardFeedback();
  }

  List<RunUpgradeChoice> _buildRewardOffer() {
    final usedIds = _appliedRunUpgrades.map((choice) => choice.id).toSet();
    final styleScores = _analyzer.score(_metrics).asMap();
    final pool = runUpgradeChoices.values
        .where((choice) => !usedIds.contains(choice.id))
        .toList();

    pool.sort((a, b) {
      final aScore = (styleScores[a.trait] ?? 0) + _random.nextDouble() * 3.5;
      final bScore = (styleScores[b.trait] ?? 0) + _random.nextDouble() * 3.5;
      return bScore.compareTo(aScore);
    });

    if (pool.length >= 3) {
      return List<RunUpgradeChoice>.unmodifiable(pool.take(3));
    }

    final fallback = runUpgradeChoices.values.toList()..shuffle(_random);
    return List<RunUpgradeChoice>.unmodifiable(
      <RunUpgradeChoice>[...pool, ...fallback].take(3),
    );
  }

  void _applyRunUpgrade(RunUpgradeId id) {
    switch (id) {
      case RunUpgradeId.quickReload:
        _runFireIntervalMultiplier *= 0.90;
        break;
      case RunUpgradeId.overchargedRounds:
        _runDamageBonus += 0.32;
        break;
      case RunUpgradeId.driftBoots:
        _runMoveMultiplier *= 1.09;
        break;
      case RunUpgradeId.phaseDash:
        _runDashCooldownMultiplier *= 0.86;
        break;
      case RunUpgradeId.medCharge:
        _runMaxHealthBonus += 1;
        _health = math.min(_maxHealth, _health + 1);
        break;
      case RunUpgradeId.chainReactor:
        _runScoreMultiplier *= 1.15;
        _chainTimer += 0.8;
        break;
      case RunUpgradeId.focusLens:
        _runAimAssistBonus += 0.10;
        break;
      case RunUpgradeId.nerveGuard:
        _runInvulnerableBonus += 0.14;
        break;
      case RunUpgradeId.staticField:
        _runHazardArmMultiplier *= 1.25;
        break;
    }
  }

  void _updateKeyboardMove() {
    var x = 0.0;
    var y = 0.0;
    if (_keysPressed.contains(LogicalKeyboardKey.keyA) ||
        _keysPressed.contains(LogicalKeyboardKey.arrowLeft)) {
      x -= 1;
    }
    if (_keysPressed.contains(LogicalKeyboardKey.keyD) ||
        _keysPressed.contains(LogicalKeyboardKey.arrowRight)) {
      x += 1;
    }
    if (_keysPressed.contains(LogicalKeyboardKey.keyW) ||
        _keysPressed.contains(LogicalKeyboardKey.arrowUp)) {
      y -= 1;
    }
    if (_keysPressed.contains(LogicalKeyboardKey.keyS) ||
        _keysPressed.contains(LogicalKeyboardKey.arrowDown)) {
      y += 1;
    }

    if (x != 0 || y != 0) {
      _moveInput = Vector2(x, y)..normalize();
      if (_moveInput.length2 > 0.05) {
        _aimInput = _moveInput.clone();
      }
    }
  }

  void _updatePlayer(double dt) {
    final player = _player;
    if (player == null) {
      return;
    }

    final movement = _moveInput.length2 > 0.05 ? _moveInput : Vector2.zero();
    player.position += movement * _moveSpeed * dt;
    _clampPlayerToArena();

    final nearest = _nearestEnemy();
    if (nearest != null && _aimInput.length2 < 0.05) {
      final toEnemy = nearest.position - player.position;
      if (toEnemy.length2 > 0) {
        _aimInput = toEnemy.normalized();
      }
    }
    final aim = _resolvedAimDirection(player.position);
    if (aim.length2 > 0) {
      player.angle = math.atan2(aim.y, aim.x);
    }
    player.updateTimers(dt);
  }

  void _updateBullets(double dt) {
    final bounds = arena.inflate(120);
    for (final bullet in List<ShotComponent>.from(_bullets)) {
      bullet.position += bullet.velocity * dt;
      bullet.life -= dt;
      if (bullet.life <= 0 || !bounds.contains(_toOffset(bullet.position))) {
        _removeBullet(bullet);
      }
    }
  }

  void _updateEnemies(double dt) {
    final player = _player;
    if (player == null) {
      return;
    }

    for (final enemy in List<EnemyComponent>.from(_enemies)) {
      final toPlayer = player.position - enemy.position;
      final distance = math.max(1.0, toPlayer.length);
      final direct = toPlayer / distance;
      final tangent = Vector2(-direct.y, direct.x);

      switch (enemy.type) {
        case EnemyType.stalker:
          enemy.position += direct * enemy.speed * dt;
          break;
        case EnemyType.orbiter:
          enemy.orbitPhase += dt * 2.2;
          enemy.position +=
              (direct * 0.62 + tangent * math.sin(enemy.orbitPhase) * 0.78) *
              enemy.speed *
              dt;
          break;
        case EnemyType.sniper:
          final desired = distance < 230 ? -direct : direct;
          enemy.position += desired * enemy.speed * 0.58 * dt;
          enemy.fireTimer -= dt;
          if (enemy.fireTimer <= 0 && distance < 620) {
            enemy.fireTimer = math.max(0.7, 1.55 - _threat * 0.045);
            _enemyShoot(enemy, direct);
          }
          break;
        case EnemyType.mirror:
          enemy.orbitPhase += dt * (enemy.phaseTwo ? 3.1 : 1.7);
          final mirrorMove = _moveInput.length2 > 0.1 ? _moveInput : direct;
          final strafe = tangent * math.sin(enemy.orbitPhase);
          final pressure = enemy.phaseTwo
              ? direct * 0.55 + strafe * 0.34 + mirrorMove * 0.58
              : direct * 0.42 + mirrorMove * 0.72;
          enemy.position +=
              pressure * enemy.speed * (enemy.phaseTwo ? 1.12 : 1.0) * dt;
          enemy.fireTimer -= dt;
          if (enemy.fireTimer <= 0) {
            enemy.fireTimer = enemy.phaseTwo ? 0.54 : 0.78;
            if (enemy.phaseTwo) {
              _mirrorVolley(enemy, direct);
            } else {
              _enemyShoot(enemy, direct);
            }
          }
          break;
      }

      enemy.pulse += dt;
      final clampedX = enemy.position.x.clamp(arena.left + 8, arena.right - 8);
      final clampedY = enemy.position.y.clamp(arena.top + 8, arena.bottom - 8);
      enemy.position = Vector2(clampedX.toDouble(), clampedY.toDouble());
    }
  }

  void _updateHazards(double dt) {
    for (final hazard in List<HazardComponent>.from(_hazards)) {
      hazard.age += dt;
      if (hazard.done) {
        _hazards.remove(hazard);
        hazard.removeFromParent();
      }
    }
  }

  void _handleCollisions() {
    final player = _player;
    if (player == null) {
      return;
    }

    for (final bullet in List<ShotComponent>.from(_bullets)) {
      if (bullet.fromPlayer) {
        for (final enemy in List<EnemyComponent>.from(_enemies)) {
          if (!_bullets.contains(bullet) || !_enemies.contains(enemy)) {
            continue;
          }
          final hitDistance = bullet.radius + enemy.radius;
          if (bullet.position.distanceTo(enemy.position) <= hitDistance) {
            _metrics.hits += 1;
            _removeBullet(bullet);
            _damageEnemy(enemy, bullet.damage, player.position);
          }
        }
      } else if (bullet.position.distanceTo(player.position) <=
          bullet.radius + player.radius) {
        _removeBullet(bullet);
        _damagePlayer(1);
      }
    }

    for (final enemy in List<EnemyComponent>.from(_enemies)) {
      if (enemy.position.distanceTo(player.position) <=
          enemy.radius + player.radius * 0.74) {
        _damagePlayer(enemy.type == EnemyType.mirror ? 2 : 1);
        final knock = (enemy.position - player.position);
        if (knock.length2 > 0) {
          knock.normalize();
          enemy.position += knock * 28;
        }
      }
    }

    for (final hazard in _hazards) {
      if (!hazard.active || hazard.hasHitPlayer) {
        continue;
      }
      if (hazard.hits(player.position, player.radius)) {
        hazard.hasHitPlayer = true;
        _damagePlayer(1);
      }
    }
  }

  void _updateSpawns(double dt) {
    _spawnTimer -= dt;
    _hazardTimer -= dt;

    if (!_mirrorSpawned && _elapsed >= _stage.surviveSeconds) {
      _mirrorSpawned = true;
      _spawnEnemy(forceType: EnemyType.mirror, elite: true);
      _burst(
        Vector2(arena.center.dx, arena.center.dy),
        const Color(0xFFB879FF),
        28,
        280,
      );
      _screenShake = math.max(_screenShake, 0.48);
      _bossFeedback();
      _spawnTimer = 1.6;
      _hazardTimer = 2.4;
      return;
    }

    if (_spawnTimer <= 0) {
      final mirrorPhaseTwo = _bossEnemy()?.phaseTwo == true;
      final bossPressure = _mirrorSpawned
          ? (mirrorPhaseTwo ? 0.18 : 0.34)
          : 0.0;
      final interval = math.max(
        _mirrorSpawned ? (mirrorPhaseTwo ? 0.78 : 0.92) : 0.52,
        1.42 - _threat * 0.075 - _wave * 0.025 + bossPressure,
      );
      _spawnTimer = interval;
      _spawnEnemy();
      if (!_mirrorSpawned && _random.nextDouble() < 0.12 + _wave * 0.012) {
        _spawnEnemy(elite: true);
      }
    }

    if (_hazardTimer <= 0) {
      final mirrorPhaseTwo = _bossEnemy()?.phaseTwo == true;
      _hazardTimer = mirrorPhaseTwo
          ? math.max(3.1, 6.2 - _wave * 0.28)
          : (_stage.id == StageId.staticCore
                ? math.max(3.25, 6.5 - _wave * 0.28)
                : math.max(3.9, 7.4 - _wave * 0.32));
      _spawnHazard();
    }
  }

  void _spawnEnemy({EnemyType? forceType, bool elite = false}) {
    if (size.x <= 0 || size.y <= 0) {
      return;
    }

    final type = forceType ?? _rollEnemyType();
    final edge = _random.nextInt(4);
    late Vector2 position;
    if (type == EnemyType.mirror) {
      position = Vector2(arena.center.dx, arena.top + 74);
    } else {
      switch (edge) {
        case 0:
          position = Vector2(_lerp(arena.left, arena.right), arena.top + 12);
          break;
        case 1:
          position = Vector2(arena.right - 12, _lerp(arena.top, arena.bottom));
          break;
        case 2:
          position = Vector2(_lerp(arena.left, arena.right), arena.bottom - 12);
          break;
        default:
          position = Vector2(arena.left + 12, _lerp(arena.top, arena.bottom));
      }
    }

    final level = 1 + _threat * 0.08 + _wave * 0.08;
    final enemy = EnemyComponent(
      type: type,
      elite: elite,
      hp: _enemyHp(type, elite, level),
      speed: _enemySpeed(type, elite, level),
      color: _enemyColor(type, elite),
    )..position = position;
    _enemies.add(enemy);
    add(enemy);
  }

  EnemyType _rollEnemyType() {
    final roll = _random.nextDouble();
    if (_elapsed > 22 && roll > 0.76) {
      return EnemyType.sniper;
    }
    if (_elapsed > 9 && roll > 0.48) {
      return EnemyType.orbiter;
    }
    return EnemyType.stalker;
  }

  double _enemyHp(EnemyType type, bool elite, double level) {
    final base = switch (type) {
      EnemyType.stalker => 2.0,
      EnemyType.orbiter => 2.35,
      EnemyType.sniper => 2.75,
      EnemyType.mirror => 10.6,
    };
    return base * (elite ? 1.6 : 1.0) + level * 0.32;
  }

  double _enemySpeed(EnemyType type, bool elite, double level) {
    final base = switch (type) {
      EnemyType.stalker => 102.0,
      EnemyType.orbiter => 118.0,
      EnemyType.sniper => 74.0,
      EnemyType.mirror => 154.0,
    };
    return base * (elite ? 1.12 : 1.0) + level * 2.2;
  }

  Color _enemyColor(EnemyType type, bool elite) {
    if (elite) {
      return const Color(0xFFFFD166);
    }
    return switch (type) {
      EnemyType.stalker => const Color(0xFFFF4D6D),
      EnemyType.orbiter => const Color(0xFF66E3FF),
      EnemyType.sniper => const Color(0xFFFF9F1C),
      EnemyType.mirror => const Color(0xFFB879FF),
    };
  }

  void _spawnHazard({Vector2? center, double? radius, Color? color}) {
    final margin = 72.0;
    final hazardColor = color ?? const Color(0xFFFF4D6D);
    if (center == null && radius == null && _stage.id == StageId.staticCore) {
      final vertical = _random.nextBool();
      final hazardCenter = vertical
          ? Vector2(
              _lerp(arena.left + margin, arena.right - margin),
              arena.center.dy,
            )
          : Vector2(
              arena.center.dx,
              _lerp(arena.top + margin, arena.bottom - margin),
            );
      final hazard = HazardComponent.rail(
        vertical: vertical,
        length: vertical ? arena.height - 42 : arena.width - 42,
        thickness: 30 + _wave.clamp(1, 5) * 2.0,
        color: hazardColor,
        armTime: 0.82 * _runHazardArmMultiplier,
      )..position = hazardCenter;
      _hazards.add(hazard);
      add(hazard);
      return;
    }

    final hazardCenter =
        center ??
        Vector2(
          _lerp(arena.left + margin, arena.right - margin),
          _lerp(arena.top + margin, arena.bottom - margin),
        );
    final hazardRadius = radius ?? _random.nextDouble() * 28 + 58;
    final hazard = HazardComponent(
      radius: hazardRadius,
      color: hazardColor,
      armTime: 0.95 * _runHazardArmMultiplier,
    )..position = hazardCenter;
    _hazards.add(hazard);
    add(hazard);
  }

  void _mirrorVolley(EnemyComponent enemy, Vector2 direction) {
    _enemyShoot(enemy, direction);
    _enemyShoot(enemy, _rotated(direction, -0.28));
    _enemyShoot(enemy, _rotated(direction, 0.28));
  }

  Vector2 _rotated(Vector2 direction, double radians) {
    final cos = math.cos(radians);
    final sin = math.sin(radians);
    return Vector2(
      direction.x * cos - direction.y * sin,
      direction.x * sin + direction.y * cos,
    );
  }

  void _enemyShoot(EnemyComponent enemy, Vector2 direction) {
    final shotColor = enemy.type == EnemyType.mirror && enemy.phaseTwo
        ? const Color(0xFFFF4DFF)
        : enemy.color;
    final shot = ShotComponent(
      fromPlayer: false,
      damage: 1,
      radius: enemy.type == EnemyType.mirror ? 6.2 : 5.2,
      color: shotColor,
      velocity: direction * (enemy.type == EnemyType.mirror ? 355 : 295),
    )..position = enemy.position + direction * (enemy.radius + 10);
    _bullets.add(shot);
    add(shot);
  }

  void _damageEnemy(
    EnemyComponent enemy,
    double damage,
    Vector2 playerPosition,
  ) {
    enemy.hp -= damage;
    enemy.flash = 0.16;
    _hitStopTimer = math.max(
      _hitStopTimer,
      enemy.type == EnemyType.mirror ? 0.035 : 0.018,
    );
    if (enemy.hp > 0) {
      if (enemy.type == EnemyType.mirror &&
          !enemy.phaseTwo &&
          enemy.hp <= enemy.maxHp * 0.5) {
        _enterMirrorPhaseTwo(enemy);
      }
      _burst(enemy.position, enemy.color, 3, 100);
      if (_impactFeedbackCooldown <= 0) {
        _impactFeedbackCooldown = 0.08;
        _hitFeedback();
      }
      return;
    }

    _metrics.kills += 1;
    if (enemy.position.distanceTo(playerPosition) < 96) {
      _metrics.pointBlankKills += 1;
    }

    _chain = _chainTimer > 0 ? _chain + 1 : 1;
    _chainTimer = 2.35;
    _metrics.longestChain = math.max(_metrics.longestChain, _chain);

    final aggression = _profile.traitLevel(TraitId.aggression);
    final chainBoost = math.min(8, _chain) * 0.17;
    final scoreGain =
        ((96 + _wave * 14 + enemy.maxHp * 9) *
                (1 + chainBoost + aggression * 0.025) *
                _runScoreMultiplier)
            .round();
    _score += scoreGain;
    _burst(
      enemy.position,
      enemy.color,
      enemy.type == EnemyType.mirror ? 34 : 16,
      230,
    );
    final killedMirror = enemy.type == EnemyType.mirror;
    _screenShake = math.max(_screenShake, killedMirror ? 0.62 : 0.2);
    if (killedMirror) {
      _bossBreakFeedback();
    } else {
      _killFeedback();
    }
    _enemies.remove(enemy);
    enemy.removeFromParent();
    if (killedMirror) {
      _completeRun();
    }
  }

  void _enterMirrorPhaseTwo(EnemyComponent enemy) {
    enemy.phaseTwo = true;
    enemy.fireTimer = math.min(enemy.fireTimer, 0.18);
    _hazardTimer = math.min(_hazardTimer, 1.1);
    _screenShake = math.max(_screenShake, 0.56);
    _burst(enemy.position, const Color(0xFFFF4DFF), 36, 340);
    _spawnHazard(
      center: enemy.position.clone(),
      radius: 86,
      color: const Color(0xFFB879FF),
    );
    _bossPhaseFeedback();
    _publishSnapshot(force: true);
  }

  void _damagePlayer(int amount) {
    final player = _player;
    if (!isRunning || player == null || player.invulnerableTimer > 0) {
      return;
    }

    final nerve = _profile.traitLevel(TraitId.nerve);
    _health -= amount;
    _metrics.damageTaken += amount;
    player.hitFlash = 0.22;
    player.invulnerableTimer = 0.78 + nerve * 0.02 + _runInvulnerableBonus;
    _burst(player.position, const Color(0xFFFF4D6D), 18, 190);
    _screenShake = math.max(_screenShake, 0.36);
    _hitStopTimer = math.max(_hitStopTimer, 0.045);
    _damageFeedback();

    if (_health <= 1 && _health > 0) {
      _metrics.closeCalls += 1;
    }
    if (_health <= 0) {
      _endRun();
    }
  }

  void _completeRun() {
    if (_phase == RunPhase.victory) {
      return;
    }
    _score += _stage.clearBonus + (_health * 240);
    _screenShake = math.max(_screenShake, 0.72);
    _hitStopTimer = math.max(_hitStopTimer, 0.08);
    _victoryFeedback();
    _finishRun(RunPhase.victory);
  }

  void _endRun() {
    if (_phase == RunPhase.ended) {
      return;
    }
    _failureFeedback();
    _finishRun(RunPhase.ended);
  }

  void _finishRun(RunPhase phase) {
    if (_phase == RunPhase.ended || _phase == RunPhase.victory) {
      return;
    }
    _phase = phase;
    _fireHeld = false;
    final upgrade = _analyzer.resolveUpgrade(
      metrics: _metrics,
      profile: _profile,
    );
    _lastUpgrade = upgrade;
    _profile = _profile.finishRun(score: _score, upgrade: upgrade);
    _progressStore.save(_profile);
    _publishSnapshot(force: true);
  }

  EnemyComponent? _nearestEnemy() {
    final player = _player;
    if (player == null || _enemies.isEmpty) {
      return null;
    }
    EnemyComponent? nearest;
    var nearestDistance = double.infinity;
    for (final enemy in _enemies) {
      final distance = enemy.position.distanceToSquared(player.position);
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearest = enemy;
      }
    }
    return nearest;
  }

  Vector2 _resolvedAimDirection(Vector2 origin) {
    var direction = _aimInput.length2 > 0.04
        ? _aimInput.clone()
        : Vector2(1, 0);
    if (direction.length2 == 0) {
      direction = Vector2(1, 0);
    }
    direction.normalize();

    final target = _bestAimTarget(origin, direction);
    if (target == null) {
      return direction;
    }

    final assisted = (target.position - origin);
    if (assisted.length2 == 0) {
      return direction;
    }
    assisted.normalize();
    final precision = _profile.traitLevel(TraitId.precision);
    final assistWeight = (0.52 + precision * 0.015 + _runAimAssistBonus)
        .clamp(0.52, 0.82)
        .toDouble();
    final mixed = direction * (1 - assistWeight) + assisted * assistWeight;
    if (mixed.length2 == 0) {
      return assisted;
    }
    return mixed.normalized();
  }

  EnemyComponent? _bestAimTarget(Vector2 origin, Vector2 direction) {
    EnemyComponent? best;
    var bestScore = double.negativeInfinity;
    for (final enemy in _enemies) {
      final toEnemy = enemy.position - origin;
      final distance = toEnemy.length;
      if (distance <= 0 || distance > 420) {
        continue;
      }
      final normalized = toEnemy / distance;
      final alignment = direction.dot(normalized);
      if (alignment < 0.18) {
        continue;
      }
      final bossBonus = enemy.type == EnemyType.mirror ? 0.36 : 0;
      final score = alignment * 2.4 + bossBonus - distance / 520;
      if (score > bestScore) {
        bestScore = score;
        best = enemy;
      }
    }
    return best;
  }

  void _removeBullet(ShotComponent bullet) {
    _bullets.remove(bullet);
    bullet.removeFromParent();
  }

  void _clearRun() {
    for (final enemy in _enemies) {
      enemy.removeFromParent();
    }
    for (final bullet in _bullets) {
      bullet.removeFromParent();
    }
    for (final hazard in _hazards) {
      hazard.removeFromParent();
    }
    _enemies.clear();
    _bullets.clear();
    _hazards.clear();
    _player?.removeFromParent();
    _player = null;
    _moveInput = Vector2.zero();
    _aimInput = Vector2(1, 0);
    _fireHeld = false;
    _hitStopTimer = 0;
    _screenShake = 0;
    _abilityCooldown = 0;
    _abilityMaxCooldown = _abilityCooldownDuration;
    _rageOverdriveTimer = 0;
    _shotFeedbackCooldown = 0;
    _impactFeedbackCooldown = 0;
    _keysPressed = <LogicalKeyboardKey>{};
  }

  void _clampPlayerToArena() {
    final player = _player;
    if (player == null) {
      return;
    }
    player.position = Vector2(
      player.position.x.clamp(arena.left + 18, arena.right - 18).toDouble(),
      player.position.y.clamp(arena.top + 18, arena.bottom - 18).toDouble(),
    );
  }

  void _burst(Vector2 origin, Color color, int count, double speed) {
    for (var i = 0; i < count; i++) {
      final angle = _random.nextDouble() * math.pi * 2;
      final velocity =
          Vector2(math.cos(angle), math.sin(angle)) *
          (speed * (0.25 + _random.nextDouble() * 0.75));
      add(
        ParticleComponent(
          color: color,
          velocity: velocity,
          radius: 1.8 + _random.nextDouble() * 3.0,
          life: 0.32 + _random.nextDouble() * 0.36,
        )..position = origin.clone(),
      );
    }
  }

  void _lightFeedback() {
    _audio.play(AudioCue.shot);
    HapticFeedback.selectionClick();
  }

  void _dashFeedback() {
    _audio.play(AudioCue.dash);
    HapticFeedback.mediumImpact();
    SystemSound.play(SystemSoundType.click);
  }

  void _selectionFeedback() {
    _audio.play(AudioCue.reward);
    HapticFeedback.selectionClick();
    SystemSound.play(SystemSoundType.click);
  }

  void _activeFeedback() {
    _audio.play(AudioCue.impact);
    HapticFeedback.mediumImpact();
    SystemSound.play(SystemSoundType.click);
  }

  void _rewardFeedback() {
    _audio.play(AudioCue.reward);
    HapticFeedback.mediumImpact();
    SystemSound.play(SystemSoundType.click);
  }

  void _hitFeedback() {
    _audio.play(AudioCue.hit);
    HapticFeedback.lightImpact();
  }

  void _killFeedback() {
    _audio.play(AudioCue.impact);
    HapticFeedback.mediumImpact();
    SystemSound.play(SystemSoundType.click);
  }

  void _damageFeedback() {
    _audio.play(AudioCue.impact);
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);
  }

  void _bossFeedback() {
    _audio.play(AudioCue.boss);
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);
  }

  void _bossPhaseFeedback() {
    _audio.play(AudioCue.boss);
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);
  }

  void _bossBreakFeedback() {
    _audio.play(AudioCue.impact);
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.click);
  }

  void _victoryFeedback() {
    _audio.stopLoop();
    _audio.play(AudioCue.victory);
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.click);
  }

  void _failureFeedback() {
    _audio.stopLoop();
    _audio.play(AudioCue.failure);
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);
  }

  void _publishSnapshot({bool force = false}) {
    if (!force && _snapshotTimer > 0) {
      return;
    }
    _snapshotTimer = 0.08;
    final health = math.max(0, _health);
    final heat = _fireInterval <= 0
        ? 1.0
        : (1 - (_shootCooldown / _fireInterval)).clamp(0.0, 1.0).toDouble();
    final boss = _bossEnemy();
    final stageProgress = _mirrorSpawned
        ? 1.0
        : (_elapsed / _stage.surviveSeconds).clamp(0.0, 1.0).toDouble();
    snapshot.value = RunSnapshot(
      phase: _phase,
      stage: _stage,
      objective: _objectiveText(boss),
      stageProgress: stageProgress,
      bossActive: boss != null,
      bossHealth: boss?.hp ?? 0,
      bossMaxHealth: boss?.maxHp ?? 0,
      bossEnraged: boss?.phaseTwo ?? false,
      rewardChoices: _pendingRewardChoices,
      runUpgrades: List<RunUpgradeChoice>.unmodifiable(_appliedRunUpgrades),
      stats: RunStats.fromMetrics(_metrics),
      pilot: _pilot,
      score: _score,
      bestScore: _profile.bestScore,
      health: health,
      maxHealth: _maxHealth,
      elapsed: _elapsed,
      wave: _wave,
      heat: heat,
      dashReady: _dashCooldown <= 0,
      abilityReady: _abilityCooldown <= 0,
      abilityCharge: _abilityCharge,
      threat: _threat,
      profile: _profile,
      styleScores: _analyzer.score(_metrics),
      lastUpgrade: _lastUpgrade,
    );
  }

  EnemyComponent? _bossEnemy() {
    for (final enemy in _enemies) {
      if (enemy.type == EnemyType.mirror) {
        return enemy;
      }
    }
    return null;
  }

  String _objectiveText(EnemyComponent? boss) {
    if (_phase == RunPhase.menu) {
      return 'Choose a pilot';
    }
    if (_phase == RunPhase.victory) {
      return '${_stage.name} cleared';
    }
    if (_phase == RunPhase.ended) {
      return 'Run failed';
    }
    if (boss?.phaseTwo == true) {
      return 'Break ${_stage.bossName}: Phase II';
    }
    if (boss != null || _mirrorSpawned) {
      return 'Break ${_stage.bossName}';
    }
    final remaining = math.max(0, _stage.surviveSeconds - _elapsed).ceil();
    return 'Survive ${remaining}s';
  }

  void _renderBackground(Canvas canvas) {
    final rect = Offset.zero & Size(size.x, size.y);
    final base = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          Color(0xFF05070C),
          Color(0xFF0D1622),
          Color(0xFF140D20),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, base);

    final gridPaint = Paint()
      ..color = const Color(0xFF203040).withValues(alpha: 0.34)
      ..strokeWidth = 1;
    const step = 34.0;
    for (var x = arena.left; x <= arena.right; x += step) {
      canvas.drawLine(Offset(x, arena.top), Offset(x, arena.bottom), gridPaint);
    }
    for (var y = arena.top; y <= arena.bottom; y += step) {
      canvas.drawLine(Offset(arena.left, y), Offset(arena.right, y), gridPaint);
    }

    final stageAccent = Color(_stage.accentColor);
    final stageSecondary = Color(_stage.secondaryColor);
    final border = Paint()
      ..color = stageAccent.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(arena, const Radius.circular(8)),
      border,
    );

    final glow = Paint()
      ..color = stageSecondary.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawRRect(
      RRect.fromRectAndRadius(arena.deflate(3), const Radius.circular(8)),
      glow,
    );
  }

  double _lerp(double min, double max) {
    return min + _random.nextDouble() * (max - min);
  }

  Offset _toOffset(Vector2 value) => Offset(value.x, value.y);
}

enum EnemyType { stalker, orbiter, sniper, mirror }

class PlayerComponent extends PositionComponent {
  PlayerComponent({required this.accent, required this.secondary})
    : super(size: Vector2.all(42), anchor: Anchor.center);

  final Color accent;
  final Color secondary;
  double radius = 18;
  double invulnerableTimer = 0;
  double hitFlash = 0;
  double kick = 0;

  void updateTimers(double dt) {
    invulnerableTimer = math.max(0, invulnerableTimer - dt);
    hitFlash = math.max(0, hitFlash - dt);
    kick = math.max(0, kick - dt);
  }

  @override
  void render(Canvas canvas) {
    final center = Offset(size.x / 2, size.y / 2);
    final body = Paint()
      ..color = hitFlash > 0
          ? const Color(0xFFFFFFFF)
          : accent.withValues(alpha: invulnerableTimer > 0 ? 0.58 : 1)
      ..style = PaintingStyle.fill;
    final shadow = Paint()
      ..color = secondary.withValues(alpha: 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);

    canvas.drawCircle(center, 18 + kick * 18, shadow);
    final path = Path()
      ..moveTo(size.x - 3, size.y / 2)
      ..lineTo(7, 7)
      ..lineTo(12, size.y / 2)
      ..lineTo(7, size.y - 7)
      ..close();
    canvas.drawPath(path, body);

    final core = Paint()..color = const Color(0xFF05070C);
    canvas.drawCircle(center, 5.5, core);
    if (invulnerableTimer > 0) {
      final ring = Paint()
        ..color = secondary.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawCircle(center, 21, ring);
    }
  }
}

class EnemyComponent extends PositionComponent {
  EnemyComponent({
    required this.type,
    required this.elite,
    required this.hp,
    required this.speed,
    required this.color,
  }) : maxHp = hp,
       radius = type == EnemyType.mirror ? 26 : (elite ? 21 : 17),
       super(
         size: Vector2.all(type == EnemyType.mirror ? 60 : (elite ? 46 : 38)),
         anchor: Anchor.center,
       );

  final EnemyType type;
  final bool elite;
  final double maxHp;
  final double speed;
  final Color color;
  final double radius;
  double hp;
  double fireTimer = 0.7;
  double flash = 0;
  double pulse = 0;
  double orbitPhase = 0;
  bool phaseTwo = false;

  @override
  void update(double dt) {
    super.update(dt);
    flash = math.max(0, flash - dt);
  }

  @override
  void render(Canvas canvas) {
    final center = Offset(size.x / 2, size.y / 2);
    final displayColor = type == EnemyType.mirror && phaseTwo
        ? const Color(0xFFFF4DFF)
        : color;
    final glow = Paint()
      ..color = displayColor.withValues(alpha: phaseTwo ? 0.36 : 0.24)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, phaseTwo ? 14 : 10);
    final fill = Paint()
      ..color = flash > 0 ? const Color(0xFFFFFFFF) : displayColor
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = const Color(0xFF05070C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    final pulseSpeed = phaseTwo ? 8 : 5;
    canvas.drawCircle(
      center,
      radius + math.sin(pulse * pulseSpeed) * 1.8,
      glow,
    );
    switch (type) {
      case EnemyType.stalker:
        canvas.drawCircle(center, radius, fill);
        canvas.drawCircle(center, radius, stroke);
        break;
      case EnemyType.orbiter:
        final path = Path();
        for (var i = 0; i < 6; i++) {
          final angle = -math.pi / 2 + i * math.pi / 3;
          final point = Offset(
            center.dx + math.cos(angle) * radius,
            center.dy + math.sin(angle) * radius,
          );
          if (i == 0) {
            path.moveTo(point.dx, point.dy);
          } else {
            path.lineTo(point.dx, point.dy);
          }
        }
        path.close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, stroke);
        break;
      case EnemyType.sniper:
        final rect = Rect.fromCenter(
          center: center,
          width: radius * 1.8,
          height: radius * 1.8,
        );
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(math.pi / 4);
        canvas.translate(-center.dx, -center.dy);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(4)),
          fill,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(4)),
          stroke,
        );
        canvas.restore();
        break;
      case EnemyType.mirror:
        final path = Path()
          ..moveTo(center.dx, center.dy - radius)
          ..lineTo(center.dx + radius, center.dy)
          ..lineTo(center.dx, center.dy + radius)
          ..lineTo(center.dx - radius, center.dy)
          ..close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, stroke);
        final inner = Paint()
          ..color = const Color(0xFF05070C).withValues(alpha: 0.62)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, radius * 0.35, inner);
        if (phaseTwo) {
          final slash = Paint()
            ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.74)
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(
            Offset(center.dx - radius * 0.42, center.dy + radius * 0.42),
            Offset(center.dx + radius * 0.42, center.dy - radius * 0.42),
            slash,
          );
        }
        break;
    }

    final hpWidth = size.x * (hp / maxHp).clamp(0.0, 1.0).toDouble();
    final hpPaint = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.72);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH((size.x - hpWidth) / 2, size.y - 3, hpWidth, 2),
        const Radius.circular(2),
      ),
      hpPaint,
    );
  }
}

class ShotComponent extends PositionComponent {
  ShotComponent({
    required this.fromPlayer,
    required this.damage,
    required this.radius,
    required this.color,
    required this.velocity,
  }) : super(size: Vector2.all(radius * 2), anchor: Anchor.center);

  final bool fromPlayer;
  final double damage;
  final double radius;
  final Color color;
  final Vector2 velocity;
  double life = 1.45;

  @override
  void render(Canvas canvas) {
    final center = Offset(size.x / 2, size.y / 2);
    final glow = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    final fill = Paint()..color = color;
    canvas.drawCircle(center, radius * 1.9, glow);
    canvas.drawCircle(center, radius, fill);
  }
}

class HazardComponent extends PositionComponent {
  HazardComponent({
    required this.radius,
    required this.color,
    required this.armTime,
  }) : vertical = false,
       length = radius * 2,
       thickness = radius * 2,
       super(size: Vector2.all(radius * 2), anchor: Anchor.center);

  HazardComponent.rail({
    required this.vertical,
    required this.length,
    required this.thickness,
    required this.color,
    required this.armTime,
  }) : radius = thickness / 2,
       super(
         size: vertical
             ? Vector2(thickness, length)
             : Vector2(length, thickness),
         anchor: Anchor.center,
       );

  final double radius;
  final bool vertical;
  final double length;
  final double thickness;
  final Color color;
  final double armTime;
  double age = 0;
  bool hasHitPlayer = false;

  bool get active => age >= armTime && age <= armTime + 0.5;
  bool get done => age > armTime + 0.7;

  bool get isRail => length > radius * 2.5;

  bool hits(Vector2 point, double playerRadius) {
    if (!isRail) {
      return position.distanceTo(point) <= radius;
    }
    final dx = (point.x - position.x).abs();
    final dy = (point.y - position.y).abs();
    if (vertical) {
      return dx <= thickness / 2 + playerRadius * 0.45 &&
          dy <= length / 2 + playerRadius;
    }
    return dy <= thickness / 2 + playerRadius * 0.45 &&
        dx <= length / 2 + playerRadius;
  }

  @override
  void render(Canvas canvas) {
    final center = Offset(size.x / 2, size.y / 2);
    final progress = (age / armTime).clamp(0.0, 1.0).toDouble();
    final stroke = Paint()
      ..color = color.withValues(alpha: active ? 0.9 : 0.22 + progress * 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = active ? 8 : 3;
    final fill = Paint()
      ..color = color.withValues(alpha: active ? 0.12 : 0.04)
      ..style = PaintingStyle.fill;

    if (isRail) {
      final railWidth = vertical ? thickness * progress : length * progress;
      final railHeight = vertical ? length * progress : thickness * progress;
      final rect = Rect.fromCenter(
        center: center,
        width: math.max(2, railWidth),
        height: math.max(2, railHeight),
      );
      final radius = Radius.circular(active ? 8 : 4);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), fill);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), stroke);
      return;
    }

    canvas.drawCircle(center, radius * progress, fill);
    canvas.drawCircle(center, radius * progress, stroke);
  }
}

class BeamComponent extends PositionComponent {
  BeamComponent({required this.start, required this.end, required this.color})
    : super(position: Vector2.zero(), size: Vector2.zero());

  final Vector2 start;
  final Vector2 end;
  final Color color;
  double life = 0.16;

  @override
  void update(double dt) {
    super.update(dt);
    life -= dt;
    if (life <= 0) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final alpha = (life / 0.16).clamp(0.0, 1.0).toDouble();
    final glow = Paint()
      ..color = color.withValues(alpha: 0.26 * alpha)
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    final core = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.9 * alpha)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(start.x, start.y), Offset(end.x, end.y), glow);
    canvas.drawLine(Offset(start.x, start.y), Offset(end.x, end.y), core);
  }
}

class ParticleComponent extends PositionComponent {
  ParticleComponent({
    required this.color,
    required this.velocity,
    required this.radius,
    required this.life,
  }) : maxLife = life,
       super(size: Vector2.all(radius * 2), anchor: Anchor.center);

  final Color color;
  final Vector2 velocity;
  final double radius;
  final double maxLife;
  double life;

  @override
  void update(double dt) {
    super.update(dt);
    position += velocity * dt;
    life -= dt;
    if (life <= 0) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final alpha = (life / maxLife).clamp(0.0, 1.0).toDouble();
    final paint = Paint()..color = color.withValues(alpha: alpha);
    canvas.drawCircle(Offset(size.x / 2, size.y / 2), radius * alpha, paint);
  }
}
