# One Shot: Nerve Runner

A Flutter + Flame arcade prototype built around short, high-pressure runs.

## Core Loop

- Pick a pilot.
- Choose an arena and survive until The Mirror arrives.
- Shoot with one clean angle at a time.
- Defeat the mini boss or die trying.
- Choose mid-run upgrades at pressure checkpoints.
- Earn a trait upgrade and retry with a profile that reflects how you played.

## Pilots

- Pulse: fast reflex play with Vector Surge.
- Lock: slower, heavier precision shots with Deadeye Line.
- Rage: stronger under low-health pressure with Blood Circuit.
- Ghost: dash-heavy evasive play with Phase Veil.

## Tech

- Flutter app shell.
- Flame game loop and components.
- Shared preferences for local progress.
- Supabase Flutter backend sync for player profile progress.
- Flame Audio for arena loops and event cues.
- Procedural neon visuals, no external art dependency for the first playable build.

## Current Slice

- Neon Alley and Static Core arenas with different hazard pressure.
- The Mirror mini boss.
- Victory state with clear bonus.
- Aim assist, hold-to-fire touch input, hit pause, and screen shake.
- Three mid-run reward drafts before the boss.
- Haptic and system feedback for shots, dashes, hits, boss arrival, rewards, victory, and failure.
- Balanced early waves, hazard pacing, reward strength, and Mirror health for a cleaner first playable difficulty curve.
- Signature active skill per pilot, available from touch controls or the `E` key.
- The Mirror now enters a Phase II pattern under 50% health with faster volleys, sharper movement, and a pressure hazard.
- Arena audio loops plus shot, dash, impact, reward, boss, victory, and failure cues.
- End-run stats for kills, accuracy, chain, time, and chosen run build.

## Next Build Targets

- Add audio/haptics settings.
- Add a Supabase-backed leaderboard screen.

## Supabase

The app initializes Supabase with the project URL and publishable key provided for
this prototype. Local progress remains the fallback, and cloud sync is best-effort
against `public.one_shot_profiles`.

Run `supabase/schema.sql` in the Supabase SQL editor before expecting cloud
progress to persist.

You can override the checked-in prototype values at launch:

```sh
flutter run \
  --dart-define=NEXT_PUBLIC_SUPABASE_URL=your-url \
  --dart-define=NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=your-publishable-key
```
