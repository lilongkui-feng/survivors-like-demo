# Survivors Like Demo

A top-down wave survival game built with Godot 4, inspired by Vampire Survivors.

## Running Environment

- **Engine**: Godot 4.2+ (`.NET` or standard edition)
- **Resolution**: 640×360 viewport, stretched to fill window (pixel-perfect rendering)
- **Controls**:
  | Key | Action |
  |---|---|
  | WASD / Arrow keys | Move |
  | Enter / Space | Start game (main menu) |
  | Escape | Settings / Volume |

## Gameplay

Survive 180 seconds against waves of enemies, level up to gain upgrades, and defeat the boss.

**Timeline**:
| Time | Event |
|---|---|
| 0s | Spawn slimes |
| 30s | Bats join the pool |
| 57s | First elite wave (lull → warning → spawn → peak → breather) |
| 60s | Spores join the pool |
| 100s | Beetles join the pool |
| 117s | Second elite wave |
| 165s | **"BOSS APPROACHING!"** warning |
| 170s | **Molten Guardian** boss spawns; regular spawn rate ×0.15 |
| 180s | Boss enters **enrage** (faster attacks, more bullets) |

**Win condition**: Defeat the boss (Molten Guardian, 500 HP).
**Lose condition**: Player HP reaches 0.

**Upgrades** (choose 1 of 3 on level-up):
| ID | Name | Per Level | Max |
|---|---|---|---|
| damage | Damage Up | +5 damage | 5 |
| attack_speed | Attack Speed | +8% fire rate | 5 |
| move_speed | Move Speed | +15 speed | 5 |
| max_hp | Vitality | +20 max HP | 5 |
| pickup_range | Magnet | +30px pickup | 5 |
| penetration | Piercing | +1 pierce | 3 |
| projectile | Twin Spark | +1 bullet/volley | 3 |
| crit_rate | Crit Training | +5% crit chance | 5 |
| crit_damage | Burst Ember | +50% crit multiplier | 3 |
| regen | Ember Vitality | heal 2 HP/8s | 5 |
| shield | Emergency Shield | absorb 30 dmg/20s | 3 |

**Synergies** (unlock when both upgrades reach required levels):
| Synergy | Requirements | Effect |
|---|---|---|
| Fire Rain | Attack Speed Lv.3 + Twin Spark Lv.2 | Periodic fire bolts strike random enemies |
| Chain Explosion | Crit Training Lv.3 + Burst Ember Lv.2 | Crit kills chain-explode to nearby enemies |
| Ember Shield | Vitality Lv.2 + Emergency Shield Lv.2 | Shield cooldown 20s → 12s |

## Project Structure

```
project.godot
├── art/                    # Generated pixel-art assets
├── scenes/
│   ├── main.tscn           # Main game scene (root)
│   ├── main_menu.tscn      # Title screen
│   ├── player.tscn         # Player ship + weapon + camera
│   ├── bullet.tscn         # Player bullet
│   ├── enemy/              # Enemy scenes
│   │   ├── slime.tscn, bat.tscn, spore.tscn, beetle.tscn
│   │   ├── boss_molten_guardian.tscn
│   │   └── enemy_bullet.tscn
│   ├── items/              # XP orbs, event items
│   ├── particles/          # Death particle, crit explosion
│   ├── ui/                 # HUD, menus, panels
│   └── effects/            # Synergy effects (empty)
├── scripts/
│   ├── bullet/bullet.gd    # Player bullet logic (crit, damage numbers)
│   ├── components/         # Reusable components
│   │   ├── health_component.gd, screen_shake.gd
│   │   ├── damage_number.gd, crit_explosion.gd
│   │   ├── death_particles.gd, xp_orb.gd
│   │   ├── event_item.gd, elite_affix.gd
│   │   └── affix_*.gd     # Elite affixes (frenzy, pulse, summon)
│   ├── data/               # Data resources
│   │   ├── upgrade_data.gd, synergy_data.gd, enemy_data.gd
│   ├── enemy/              # Enemy AI + spawning
│   │   ├── enemy_base.gd, enemy_spore.gd
│   │   └── spawn_director.gd
│   ├── global/game_state.gd  # Singleton state manager
│   ├── player/player.gd, weapon.gd
│   └── ui/                 # UI scripts
│       ├── main_menu.gd, result_screen.gd
│       ├── upgrade_panel.gd, settings_panel.gd
│       ├── elite_warning.gd, synergy_notification.gd
│       └── chest_panel.gd, debug_overlay.gd, item_hint.gd
├── outputs/                # Exported builds
├── resources/              # Additional resources
└── art_generator.py        # Pixel art generation script
```

## Known Issues

1. **`get_node("/root/Main/...")`**: Spawn director and debug overlay hard-code the scene path. Works with the current scene tree but breaks if the Main node is renamed.
2. **No audio assets present**: Volume slider adjusts the Master bus; audio hooks exist but no SFX/BGM files are included (to avoid licensing issues).
3. **XP orbs pile up**: If the player avoids picking them up, orbs accumulate until the pickup-range upgrade is high enough.
4. **Boss HP bar**: Rendered as a `ProgressBar` inside a `CharacterBody2D` (world-space). On some display configurations it may appear slightly offset.
5. **Elite + boss overlap**: If an elite wave timing (117s) coincides with boss mechanics, the warnings stack. This is rare but possible under extreme time manipulation.
6. **Minimal mobile support**: Designed for keyboard input; no touch controls.

## Balance Notes

- ~80-110 kills expected by 180s, reaching Lv.12-18
- First elite at 60s is killable at Lv.5-7 in ~4-8s
- Second elite at 120s is easier (Lv.10-12, ~2-4s)
- Boss fight at 170s: well-upgraded players kill in 10-20s; under-upgraded struggle through enrage (30-45s)
- 180s enrage makes boss faster (+30%), charge harder (+30%), radial barrage fires 16 bullets instead of 12
