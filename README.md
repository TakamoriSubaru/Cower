# Cower

A one-room arena fighter where fear is a weapon. Enemies feel brave or scared depending on their health, their friends and how frightening you are. Scare them enough and they drop their swords and run.

![Gameplay](docs/gameplay.gif)

| | |
|---|---|
| Engine | Godot 4.8, GDScript, Compatibility renderer |
| Genre | 2D top-down action |
| Platforms | Web, Windows, Linux |
| Length | Tutorial, 12 waves, 3 bosses |
| Languages | English, Indonesian |
| My role | Design and direction. Solo project, code written with Claude (AI) |
| Contact | github.com/TakamoriSubaru |

## How to run

1. Install Godot 4.8 (standard version).
2. In the Project Manager click **Import** and choose `project.godot`.
3. Press **F5**.

## Controls

WASD move, left click slash (third hit is heavy), Space dash, right click roar, Tab read minds, Esc pause, F11 or F fullscreen.

## The main mechanic

Each enemy runs a zero-order Sugeno fuzzy system with 3 inputs and 27 rules.

```
health, friends nearby, dread  ->  FuzzyNerve  ->  nerve 0..100  ->  mood  ->  behaviour
```

| Mood | What it does |
|---|---|
| Furious | Runs at you, shorter wind-up |
| Steady | Circles and waits for an opening |
| Shaken | Hangs back, archers miss, fights if cornered |
| Broken | Drops its weapon and runs for a gate |

This gives the player a choice. Three enemies spared restore one life. Killing one that is running spreads Dread, which scares the rest.

The mood changes the rules of each enemy, not only its speed:

- **Shields** block everything from the front while brave. Scare them and they lower it, or break the guard with a heavy third hit.
- **Captains** count as three friends, so everyone near them is braver.
- **Zealots** get the dread input flipped. The more feared you are, the harder they fight.

Three bosses, on waves 4, 8 and 12. Each calls for help at half health.

- **The Executioner** leaps to where you stand and sweeps an axe.
- **The Preacher** throws fans and rings of arrows and feeds on dread, so roaring at him backfires. Slash his arrows back.
- **The Warlord** charges, leaps and sweeps. He can be killed, or frightened until he runs.

Two modes: **One Mistake** (any hit kills you, double score) and **Six Lives**. You can retry the wave you died in.

After every second wave up to 10 you pick one of three upgrades. The results screen graphs how brave the enemies felt over the whole fight.

Press Tab in a fight to see the memberships, the rules that fired and the result, live.

![Mind View](docs/mind_view.png)

## Technical highlights

- **Fear as fuzzy logic.** 27 rules turn health, friends and dread into one value: [`fuzzy_nerve.gd`](scripts/ai/fuzzy_nerve.gd).
- **No flickering moods.** Each mood starts and ends at different values: `_update_mood()` in [`enemy.gd`](scripts/actors/enemy.gd).
- **AI you can see.** Mind View draws the live inputs and strongest rules: [`mind_view.gd`](scripts/ui/mind_view.gd).

The method is the same as in a paper I co-authored, "Shared Fuzzy Logic for Emotional NPC Behavior in Top-Down Games" ([code](https://github.com/TakamoriSubaru/Shared-Fuzzy-Logic-NPC-TopDown-Games)).

## Where things are

| File | What it does |
|---|---|
| `scripts/ai/fuzzy_nerve.gd` | The fuzzy system |
| `scripts/actors/enemy.gd` | Senses, mood, behaviour, drawing |
| `scripts/actors/player.gd` | Movement, slash, dash, roar |
| `scripts/world/world.gd` | Waves, Dread, score, hits |
| `scripts/world/waves.gd` | What each wave spawns |
| `scripts/world/tutorial.gd` | The playable tutorial, one lesson per step |
| `scripts/world/boons.gd` | The upgrades |
| `scripts/main.gd` | Switching between screens |
| `scripts/ui/` | HUD, Mind View, menus, results graph |
| `locale/text.csv` | All text, in both languages |
| `data/*.tres` | Enemy stats, editable in the Inspector |

Patterns used: Flyweight (one fuzzy system shared by every enemy), Object Pool (arrows and sound players), Observer (signals from World to HUD), State (enemy moods and actions, game screens), and data-driven enemy types and boss attacks.

## Tests

```
godot --headless -s tests/test_fuzzy_nerve.gd
```

Checks that memberships always sum to 1, and that more health, more friends or less dread always means more nerve.

## Credits

Fonts: Cinzel and Spectral (SIL Open Font License). Characters are drawn in code, the backgrounds are painted by the scripts in `tools/`, and all sound is synthesised. Code, art, sound and text were made with Claude (Anthropic), directed by me.
