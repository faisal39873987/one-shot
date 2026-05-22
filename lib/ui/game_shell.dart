import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../game/models.dart';
import '../game/nerve_runner_game.dart';

class GameShell extends StatefulWidget {
  const GameShell({super.key});

  @override
  State<GameShell> createState() => _GameShellState();
}

class _GameShellState extends State<GameShell> {
  late final NerveRunnerGame _game;

  @override
  void initState() {
    super.initState();
    _game = NerveRunnerGame();
  }

  @override
  void dispose() {
    _game.disposeAudio();
    _game.snapshot.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05070C),
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: GameWidget<NerveRunnerGame>(game: _game, autofocus: true),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 0.92,
                    colors: <Color>[
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.28),
                      Colors.black.withValues(alpha: 0.58),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ValueListenableBuilder<RunSnapshot>(
            valueListenable: _game.snapshot,
            builder: (context, snapshot, _) {
              return Stack(
                children: <Widget>[
                  _Hud(snapshot: snapshot),
                  if (snapshot.phase == RunPhase.running)
                    _TouchControls(game: _game, snapshot: snapshot),
                  if (snapshot.phase == RunPhase.menu)
                    _MenuOverlay(game: _game, snapshot: snapshot),
                  if (snapshot.phase == RunPhase.reward)
                    _RewardOverlay(game: _game, snapshot: snapshot),
                  if (snapshot.phase == RunPhase.paused)
                    _PauseOverlay(game: _game, snapshot: snapshot),
                  if (snapshot.phase == RunPhase.ended ||
                      snapshot.phase == RunPhase.victory)
                    _EndOverlay(game: _game, snapshot: snapshot),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  const _Hud({required this.snapshot});

  final RunSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final accent = Color(snapshot.pilot.accentColor);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                _HudBlock(
                  label: 'SCORE',
                  value: snapshot.score.toString(),
                  accent: accent,
                ),
                const SizedBox(width: 8),
                _HudBlock(
                  label: 'BEST',
                  value: snapshot.bestScore.toString(),
                  accent: const Color(0xFFFFD166),
                ),
                const Spacer(),
                _PilotChip(snapshot: snapshot),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(child: _HealthBar(snapshot: snapshot)),
                const SizedBox(width: 10),
                _MiniMeter(
                  icon: Icons.local_fire_department,
                  value: snapshot.heat,
                  color: const Color(0xFFFF9F1C),
                ),
                const SizedBox(width: 8),
                _MiniMeter(
                  icon: Icons.auto_awesome,
                  value: snapshot.abilityCharge,
                  color: Color(snapshot.pilot.secondaryColor),
                ),
                const SizedBox(width: 8),
                _DashPill(ready: snapshot.dashReady, accent: accent),
              ],
            ),
            const SizedBox(height: 8),
            _ObjectiveStrip(snapshot: snapshot),
            const Spacer(),
            Align(
              alignment: Alignment.centerLeft,
              child: _StyleStack(snapshot: snapshot),
            ),
          ],
        ),
      ),
    );
  }
}

class _HudBlock extends StatelessWidget {
  const _HudBlock({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 86),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: _panelDecoration(accent.withValues(alpha: 0.38)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              color: accent,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              height: 1.05,
            ),
          ),
        ],
      ),
    );
  }
}

class _PilotChip extends StatelessWidget {
  const _PilotChip({required this.snapshot});

  final RunSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final accent = Color(snapshot.pilot.accentColor);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: _panelDecoration(accent.withValues(alpha: 0.36)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.auto_awesome, size: 16, color: accent),
          const SizedBox(width: 7),
          Text(
            snapshot.pilot.name.toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
          ),
          const SizedBox(width: 8),
          Text(
            'W${snapshot.wave}',
            style: TextStyle(
              color: accent,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _HealthBar extends StatelessWidget {
  const _HealthBar({required this.snapshot});

  final RunSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final accent = Color(snapshot.pilot.secondaryColor);
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: _panelDecoration(accent.withValues(alpha: 0.28)),
      child: Row(
        children: List<Widget>.generate(snapshot.maxHealth, (index) {
          final active = index < snapshot.health;
          return Expanded(
            child: Container(
              height: 9,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: active
                    ? (snapshot.health <= 1 ? const Color(0xFFFF4D6D) : accent)
                    : Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(2),
                boxShadow: active
                    ? <BoxShadow>[
                        BoxShadow(
                          color: accent.withValues(alpha: 0.36),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _MiniMeter extends StatelessWidget {
  const _MiniMeter({
    required this.icon,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 70,
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: _panelDecoration(color.withValues(alpha: 0.25)),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 7),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                minHeight: 7,
                value: value.clamp(0.0, 1.0).toDouble(),
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashPill extends StatelessWidget {
  const _DashPill({required this.ready, required this.accent});

  final bool ready;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 36,
      decoration: _panelDecoration(
        (ready ? accent : Colors.white).withValues(alpha: ready ? 0.32 : 0.12),
      ),
      child: Icon(Icons.bolt, size: 19, color: ready ? accent : Colors.white38),
    );
  }
}

class _ObjectiveStrip extends StatelessWidget {
  const _ObjectiveStrip({required this.snapshot});

  final RunSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final accent = Color(snapshot.pilot.accentColor);
    final bossProgress = snapshot.bossMaxHealth <= 0
        ? 0.0
        : (snapshot.bossHealth / snapshot.bossMaxHealth)
              .clamp(0.0, 1.0)
              .toDouble();
    final progress = snapshot.bossActive
        ? bossProgress
        : snapshot.stageProgress.clamp(0.0, 1.0).toDouble();
    final color = snapshot.bossActive ? const Color(0xFFB879FF) : accent;
    final objectiveColor = snapshot.bossEnraged
        ? const Color(0xFFFF4DFF)
        : color;

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: _panelDecoration(objectiveColor.withValues(alpha: 0.28)),
      child: Row(
        children: <Widget>[
          Icon(
            snapshot.bossEnraged
                ? Icons.warning
                : (snapshot.bossActive ? Icons.dangerous : Icons.route),
            size: 17,
            color: objectiveColor,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      snapshot.stage.name.toUpperCase(),
                      style: TextStyle(
                        color: objectiveColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        snapshot.objective,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    minHeight: 5,
                    value: progress,
                    color: objectiveColor,
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StyleStack extends StatelessWidget {
  const _StyleStack({required this.snapshot});

  final RunSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    if (snapshot.phase == RunPhase.menu) {
      return const SizedBox.shrink();
    }
    final scores = snapshot.styleScores.asMap();
    final maxScore = math.max(1.0, scores.values.fold<double>(0, math.max));
    return Container(
      width: 168,
      padding: const EdgeInsets.all(10),
      decoration: _panelDecoration(
        const Color(0xFF66E3FF).withValues(alpha: 0.2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: TraitId.values.map((trait) {
          final value = (scores[trait] ?? 0) / maxScore;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 68,
                  child: Text(
                    traitLabel(trait).toUpperCase(),
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: _traitColor(trait),
                    ),
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      minHeight: 5,
                      value: value.clamp(0.0, 1.0).toDouble(),
                      color: _traitColor(trait),
                      backgroundColor: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _TouchControls extends StatefulWidget {
  const _TouchControls({required this.game, required this.snapshot});

  final NerveRunnerGame game;
  final RunSnapshot snapshot;

  @override
  State<_TouchControls> createState() => _TouchControlsState();
}

class _TouchControlsState extends State<_TouchControls> {
  Offset _stick = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final accent = Color(widget.snapshot.pilot.accentColor);
    final secondary = Color(widget.snapshot.pilot.secondaryColor);
    return SafeArea(
      child: Stack(
        children: <Widget>[
          Positioned(
            left: 18,
            bottom: 18,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (details) => _updateStick(details.localPosition),
              onPanUpdate: (details) => _updateStick(details.localPosition),
              onPanEnd: (_) => _resetStick(),
              onPanCancel: _resetStick,
              child: _Joystick(stick: _stick, accent: accent),
            ),
          ),
          Positioned(
            right: 20,
            bottom: 30,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _RoundControlButton(
                      icon: Icons.auto_awesome,
                      color: widget.snapshot.abilityReady
                          ? accent
                          : Colors.white.withValues(alpha: 0.28),
                      onTap: widget.game.activateAbility,
                      size: 54,
                    ),
                    const SizedBox(height: 10),
                    _RoundControlButton(
                      icon: Icons.bolt,
                      color: widget.snapshot.dashReady
                          ? secondary
                          : Colors.white.withValues(alpha: 0.28),
                      onTap: widget.game.dash,
                      size: 58,
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (_) => widget.game.setFiring(true),
                  onTapUp: (_) => widget.game.setFiring(false),
                  onTapCancel: () => widget.game.setFiring(false),
                  onPanStart: (details) {
                    _updateAim(details.localPosition, 82);
                    widget.game.setFiring(true);
                  },
                  onPanUpdate: (details) =>
                      _updateAim(details.localPosition, 82),
                  onPanEnd: (_) => widget.game.setFiring(false),
                  onPanCancel: () => widget.game.setFiring(false),
                  child: _RoundControlButtonShell(
                    size: 82,
                    color: accent,
                    child: const Icon(
                      Icons.radio_button_checked,
                      color: Colors.white,
                      size: 34,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _updateStick(Offset localPosition) {
    final center = const Offset(68, 68);
    final delta = localPosition - center;
    final limited = _limit(delta, 42);
    setState(() => _stick = limited);
    widget.game.setMoveInput(Offset(limited.dx / 42, limited.dy / 42));
    if (limited.distance > 8) {
      widget.game.setAimInput(Offset(limited.dx / 42, limited.dy / 42));
    }
  }

  void _resetStick() {
    setState(() => _stick = Offset.zero);
    widget.game.clearMoveInput();
  }

  void _updateAim(Offset localPosition, double size) {
    final center = Offset(size / 2, size / 2);
    final delta = localPosition - center;
    if (delta.distance > 4) {
      widget.game.setAimInput(Offset(delta.dx / 40, delta.dy / 40));
    }
  }

  Offset _limit(Offset value, double maxDistance) {
    if (value.distance <= maxDistance) {
      return value;
    }
    final angle = math.atan2(value.dy, value.dx);
    return Offset(math.cos(angle) * maxDistance, math.sin(angle) * maxDistance);
  }
}

class _Joystick extends StatelessWidget {
  const _Joystick({required this.stick, required this.accent});

  final Offset stick;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 136,
      height: 136,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Container(
            width: 124,
            height: 124,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.34),
              border: Border.all(color: accent.withValues(alpha: 0.46)),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: accent.withValues(alpha: 0.18),
                  blurRadius: 18,
                ),
              ],
            ),
          ),
          Transform.translate(
            offset: stick,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.82),
                border: Border.all(color: Colors.white.withValues(alpha: 0.56)),
              ),
              child: const Icon(
                Icons.control_camera,
                color: Colors.black,
                size: 21,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuOverlay extends StatelessWidget {
  const _MenuOverlay({required this.game, required this.snapshot});

  final NerveRunnerGame game;
  final RunSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final accent = Color(snapshot.pilot.accentColor);
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    'ONE SHOT',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: _responsiveTitleSize(context),
                      fontWeight: FontWeight.w900,
                      height: 0.92,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'NERVE RUNNER',
                    style: TextStyle(
                      color: accent,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 18),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth > 720 ? 4 : 2;
                      return GridView.count(
                        crossAxisCount: columns,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: columns == 4 ? 1.08 : 1.42,
                        children: pilotSpecs.values.map((pilot) {
                          return _PilotCard(
                            pilot: pilot,
                            selected: pilot.id == snapshot.pilot.id,
                            profile: snapshot.profile,
                            onTap: () => game.selectPilot(pilot.id),
                          );
                        }).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  _StageSelector(game: game, snapshot: snapshot),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: game.startRun,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('START RUN'),
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.black,
                      minimumSize: const Size(210, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StageSelector extends StatelessWidget {
  const _StageSelector({required this.game, required this.snapshot});

  final NerveRunnerGame game;
  final RunSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: stageSpecs.values.map((stage) {
        return _StageChip(
          stage: stage,
          selected: stage.id == snapshot.stage.id,
          onTap: () => game.selectStage(stage.id),
        );
      }).toList(),
    );
  }
}

class _StageChip extends StatelessWidget {
  const _StageChip({
    required this.stage,
    required this.selected,
    required this.onTap,
  });

  final StageSpec stage;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Color(stage.accentColor);
    final secondary = Color(stage.secondaryColor);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 220,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: selected ? 0.52 : 0.32),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? accent : Colors.white.withValues(alpha: 0.14),
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Icon(_stageIcon(stage.id), color: accent, size: 20),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      stage.name.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      stage.pressureLabel.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: secondary,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PilotCard extends StatelessWidget {
  const _PilotCard({
    required this.pilot,
    required this.selected,
    required this.profile,
    required this.onTap,
  });

  final PilotSpec pilot;
  final bool selected;
  final GameProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Color(pilot.accentColor);
    final secondary = Color(pilot.secondaryColor);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: selected ? 0.54 : 0.34),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? accent : Colors.white.withValues(alpha: 0.14),
              width: selected ? 2 : 1,
            ),
            boxShadow: selected
                ? <BoxShadow>[
                    BoxShadow(
                      color: accent.withValues(alpha: 0.28),
                      blurRadius: 18,
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: <Color>[accent, secondary],
                      ),
                    ),
                    child: Icon(
                      _pilotIcon(pilot.id),
                      color: Colors.black,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      pilot.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                pilot.callSign,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                pilot.description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.68),
                  height: 1.2,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                pilot.activeName.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: secondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              Row(
                children: TraitId.values.map((trait) {
                  return Expanded(
                    child: Container(
                      height:
                          5 + profile.traitLevel(trait).clamp(0, 6).toDouble(),
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: _traitColor(trait).withValues(
                          alpha:
                              0.28 +
                              profile.traitLevel(trait).clamp(0, 5).toDouble() *
                                  0.12,
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({required this.game, required this.snapshot});

  final NerveRunnerGame game;
  final RunSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return _ModalPanel(
      accent: Color(snapshot.pilot.accentColor),
      title: 'PAUSED',
      subtitle: snapshot.pilot.name,
      children: <Widget>[
        _ActionButton(
          icon: Icons.play_arrow,
          label: 'RESUME',
          color: Color(snapshot.pilot.accentColor),
          onTap: game.togglePause,
        ),
        const SizedBox(height: 10),
        _ActionButton(
          icon: Icons.grid_view,
          label: 'PILOTS',
          color: const Color(0xFF66E3FF),
          onTap: game.openMenu,
        ),
      ],
    );
  }
}

class _RewardOverlay extends StatelessWidget {
  const _RewardOverlay({required this.game, required this.snapshot});

  final NerveRunnerGame game;
  final RunSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final accent = Color(snapshot.pilot.accentColor);
    final choices = snapshot.rewardChoices;
    return SafeArea(
      child: Center(
        child: Container(
          width: math.min(MediaQuery.sizeOf(context).width - 28, 760),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF070A10).withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: accent.withValues(alpha: 0.55)),
            boxShadow: <BoxShadow>[
              BoxShadow(color: accent.withValues(alpha: 0.22), blurRadius: 28),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'CHOOSE AN EDGE',
                style: TextStyle(
                  color: accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'MID-RUN UPGRADE',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 620;
                  final cards = choices.map((choice) {
                    return _RewardCard(
                      choice: choice,
                      onTap: () => game.chooseReward(choice.id),
                    );
                  }).toList();
                  if (wide) {
                    return Row(
                      children: cards
                          .map(
                            (card) => Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                ),
                                child: card,
                              ),
                            ),
                          )
                          .toList(),
                    );
                  }
                  return Column(
                    children: cards
                        .map(
                          (card) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: card,
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RewardCard extends StatelessWidget {
  const _RewardCard({required this.choice, required this.onTap});

  final RunUpgradeChoice choice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Color(choice.color);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 156),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.42),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.58)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color,
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: color.withValues(alpha: 0.25),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: Icon(
                      _rewardIcon(choice.id),
                      color: Colors.black,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      choice.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                choice.effectLabel.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                choice.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 12,
                  height: 1.24,
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: Icon(Icons.arrow_forward, color: color, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EndOverlay extends StatelessWidget {
  const _EndOverlay({required this.game, required this.snapshot});

  final NerveRunnerGame game;
  final RunSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final upgrade = snapshot.lastUpgrade;
    final accent = Color(snapshot.pilot.accentColor);
    final victory = snapshot.phase == RunPhase.victory;
    return _ModalPanel(
      accent: accent,
      title: victory ? 'NEON CLEARED' : 'RUN ENDED',
      subtitle: victory
          ? '${snapshot.score} SCORE  +  ${snapshot.stage.clearBonus} CLEAR'
          : '${snapshot.score} SCORE',
      children: <Widget>[
        if (upgrade != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: _panelDecoration(
              _traitColor(upgrade.trait).withValues(alpha: 0.35),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.trending_up,
                      color: _traitColor(upgrade.trait),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${upgrade.label.toUpperCase()} LV ${upgrade.newLevel}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  upgrade.reason,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        _StatsGrid(snapshot: snapshot),
        if (snapshot.runUpgrades.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          _RunBuildChips(upgrades: snapshot.runUpgrades),
        ],
        const SizedBox(height: 14),
        _ActionButton(
          icon: Icons.replay,
          label: 'RETRY',
          color: accent,
          onTap: game.restartRun,
        ),
        const SizedBox(height: 10),
        _ActionButton(
          icon: Icons.grid_view,
          label: 'PILOTS',
          color: const Color(0xFF66E3FF),
          onTap: game.openMenu,
        ),
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.snapshot});

  final RunSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final stats = snapshot.stats;
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            _StatTile(
              width: itemWidth,
              label: 'KILLS',
              value: stats.kills.toString(),
            ),
            _StatTile(
              width: itemWidth,
              label: 'ACCURACY',
              value: '${(stats.accuracy * 100).round()}%',
            ),
            _StatTile(
              width: itemWidth,
              label: 'CHAIN',
              value: stats.longestChain.toString(),
            ),
            _StatTile(
              width: itemWidth,
              label: 'TIME',
              value: '${stats.timeAlive.round()}s',
            ),
          ],
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.width,
    required this.label,
    required this.value,
  });

  final double width;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: _panelDecoration(
        const Color(0xFF66E3FF).withValues(alpha: 0.18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.52),
              fontSize: 9,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _RunBuildChips extends StatelessWidget {
  const _RunBuildChips({required this.upgrades});

  final List<RunUpgradeChoice> upgrades;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: upgrades.map((upgrade) {
          final color = Color(upgrade.color);
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withValues(alpha: 0.38)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(_rewardIcon(upgrade.id), size: 13, color: color),
                const SizedBox(width: 5),
                Text(
                  upgrade.tag.toUpperCase(),
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ModalPanel extends StatelessWidget {
  const _ModalPanel({
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final Color accent;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Container(
          width: math.min(MediaQuery.sizeOf(context).width - 36, 380),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF070A10).withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: accent.withValues(alpha: 0.54)),
            boxShadow: <BoxShadow>[
              BoxShadow(color: accent.withValues(alpha: 0.22), blurRadius: 24),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                title,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 18),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton.icon(
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(label),
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
        ),
      ),
    );
  }
}

class _RoundControlButton extends StatelessWidget {
  const _RoundControlButton({
    required this.icon,
    required this.color,
    required this.onTap,
    required this.size,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: _RoundControlButtonShell(
        size: size,
        color: color,
        child: Icon(icon, color: Colors.black, size: size * 0.43),
      ),
    );
  }
}

class _RoundControlButtonShell extends StatelessWidget {
  const _RoundControlButtonShell({
    required this.size,
    required this.color,
    required this.child,
  });

  final double size;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.86),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.42),
          width: 2,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(color: color.withValues(alpha: 0.28), blurRadius: 20),
        ],
      ),
      child: Center(child: child),
    );
  }
}

BoxDecoration _panelDecoration(Color color) {
  return BoxDecoration(
    color: Colors.black.withValues(alpha: 0.42),
    borderRadius: BorderRadius.circular(8),
    border: Border.all(color: color),
  );
}

Color _traitColor(TraitId trait) {
  switch (trait) {
    case TraitId.reflex:
      return const Color(0xFF12E6B8);
    case TraitId.precision:
      return const Color(0xFFFFD166);
    case TraitId.aggression:
      return const Color(0xFFFF4D6D);
    case TraitId.nerve:
      return const Color(0xFFB879FF);
  }
}

IconData _pilotIcon(PilotId id) {
  switch (id) {
    case PilotId.pulse:
      return Icons.flash_on;
    case PilotId.lock:
      return Icons.center_focus_strong;
    case PilotId.rage:
      return Icons.whatshot;
    case PilotId.ghost:
      return Icons.blur_on;
  }
}

IconData _stageIcon(StageId id) {
  switch (id) {
    case StageId.neonAlley:
      return Icons.grid_4x4;
    case StageId.staticCore:
      return Icons.electric_bolt;
  }
}

IconData _rewardIcon(RunUpgradeId id) {
  switch (id) {
    case RunUpgradeId.quickReload:
      return Icons.speed;
    case RunUpgradeId.overchargedRounds:
      return Icons.radio_button_checked;
    case RunUpgradeId.driftBoots:
      return Icons.directions_run;
    case RunUpgradeId.phaseDash:
      return Icons.bolt;
    case RunUpgradeId.medCharge:
      return Icons.add_circle;
    case RunUpgradeId.chainReactor:
      return Icons.link;
    case RunUpgradeId.focusLens:
      return Icons.center_focus_strong;
    case RunUpgradeId.nerveGuard:
      return Icons.shield;
    case RunUpgradeId.staticField:
      return Icons.radar;
  }
}

double _responsiveTitleSize(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  if (width < 390) {
    return 42;
  }
  if (width < 720) {
    return 58;
  }
  return 72;
}
