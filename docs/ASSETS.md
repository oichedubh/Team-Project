# Assets: Gatewarden

Kept up to date by Steve (`steve-art-sound`). All the art and sound is **original**: drawn or synthesised from scratch by the scripts in `tools/`, with no downloaded art or samples. The one thing from outside is a free font, Exo 2, used in The Tower (see Licences). To rebuild everything, run from the repository root (needs Python 3 with Pillow and numpy, plus ffmpeg for the music):

```
python3 tools/art/make_art.py
python3 tools/sound/make_sounds.py
python3 tools/sound/make_music.py
python3 tools/sound/make_menu_music.py
```

All files live inside the Godot project, so in Godot they are under `res://assets/...`.

## Style

- **Look**: flat storybook cartoon, bold dark-purple outlines (`#2B2340`), medieval fantasy, nothing gory.
- **Facing**: heroes face **right**, monsters face **left**. Every frame has the character's feet on the same line (y = 178 of 192), so frames never jump.
- **Sizes**: heroes and normal monsters are 192 × 192 per frame; bosses are 288 × 288 (1.5× bigger).

| Colour | Hex | Used for |
|--------|-----|----------|
| Outline | `#2B2340` | every outline |
| Royal blue / steel | `#2F5BC9` / `#B9C3CF` | Knight |
| Forest green / leather | `#3E8E4A` / `#8A5A3B` | Ranger |
| Purple / gold | `#7A4CC2` / `#FFC93C` | Alchemist |
| Gold | `#FFC93C` | coins, crowns, cooldown ring |
| Wood | `#A56B3F` | buttons, health-bar frames |
| Parchment | `#F7E9C8` | panels |

## Images (`game/assets/images/`)

### Heroes: `heroes/hero_<class>_sheet.png`
`hero_knight_sheet.png`, `hero_ranger_sheet.png`, `hero_alchemist_sheet.png`. Each is **1152 × 192: 6 frames of 192 × 192**, in this order:

| Frame | 0 | 1 | 2 | 3 | 4 | 5 |
|-------|---|---|---|---|---|---|
| Animation | idle | idle | attack (wind-up) | attack (strike) | hurt (white flash) | hurt |

The Ranger's strike frame shows the arrow flying; the Alchemist's shows the flask in the air.

### Monsters: `monsters/<type>_sheet.png` and `monsters/boss_<name>_sheet.png`
| Waves | Monster sheet (960 × 192) | Boss sheet (1440 × 288) |
|-------|---------------------------|-------------------------|
| 1–10 | `goblin_sheet.png` | `boss_goblin_chief_sheet.png` |
| 11–20 | `wolf_sheet.png` | `boss_alpha_wolf_sheet.png` |
| 21–30 | `bog_troll_sheet.png` | `boss_troll_king_sheet.png` |
| 31–40 | `stone_golem_sheet.png` | `boss_golem_lord_sheet.png` |

Each sheet has **5 frames**: 0 idle, 1 idle, 2 attack, 3 hurt (white flash), 4 beaten (puff of smoke).

From wave 41 the four types repeat "with a darker tint": no extra files needed, just set the sprite's `modulate` to something like `Color(0.7, 0.7, 0.85)` (and darker again for the next cycle).

### Effects, items and icons
| File | Size | What it's for |
|------|------|---------------|
| `fx/smoke_puff_sheet.png` | 768 × 192, 4 frames | Smoke puff that grows and fades when a monster is beaten (play once, about 12 fps) |
| `items/coin.png` | 32 × 32 | Gold coin for the top bar and drops |
| `items/coin_spin_sheet.png` | 128 × 32, 4 frames | Spinning coin for drops |
| `icons/icon_mighty_swing.png` | 64 × 64 | Knight's signature power |
| `icons/icon_hunters_focus.png` | 64 × 64 | Ranger's signature power |
| `icons/icon_fire_flask.png` | 64 × 64 | Alchemist's signature power |
| `icons/icon_stone_ward.png` | 64 × 64 | Stone Ward |
| `icons/icon_lucky_charm.png` | 64 × 64 | Lucky Charm |
| `icons/icon_power.png`, `icon_toughness.png`, `icon_speed.png` | 64 × 64 | Stat upgrade buttons |

### Background and UI
| File | Size | What it's for |
|------|------|---------------|
| `background/gate_background.png` | 1280 × 720 | Full-screen backdrop: village gate on the left (the hero stands in front of it), dark forest on the right (monsters come from there). The upgrade panel can sit on top of the right side. |
| `ui/button_normal.png`, `_hover`, `_pressed`, `_disabled` | 96 × 48 | Wooden buttons. Use as `StyleBoxTexture` with texture margins of 12 px so they stretch to any size. |
| `ui/panel_parchment.png` | 96 × 96 | Parchment panel: `NinePatchRect` with patch margins of 24 px |
| `ui/healthbar_under.png`, `healthbar_frame.png` | 200 × 24 | Health bar background and wooden frame (`TextureProgressBar` under / over) |
| `ui/healthbar_fill_hero.png` (green), `_fill_monster` (red), `_fill_boss` (purple) | 200 × 24 | Health bar fill (`TextureProgressBar` progress) |
| `ui/cooldown_ring_under.png`, `cooldown_ring_fill.png` | 80 × 80 | Cooldown ring round a 64 px power icon: `TextureProgressBar` with Fill Mode **Clockwise** |

## Sounds (`game/assets/sounds/`)

All effects are 16-bit mono WAV at 44.1 kHz. Music is OGG Vorbis.

| File | Length | When it plays |
|------|--------|---------------|
| `sword_clang.wav` | 0.6 s | Knight's normal hit |
| `arrow_thwip.wav` | 0.25 s | Ranger's normal hit |
| `hit_thwack.wav` | 0.18 s | Alchemist's normal hit, and the click "cheer" hit |
| `monster_grunt.wav` | 0.3 s | A monster hits the hero |
| `smoke_poof.wav` | 0.45 s | A monster is beaten and vanishes |
| `coin_clink.wav` | 0.35 s | Coins dropped / collected |
| `upgrade_ding.wav` | 0.8 s | An upgrade or power is bought |
| `boss_war_horn.wav` | 2.2 s | A boss wave starts |
| `mighty_swing.wav` | 0.6 s | Mighty Swing fires |
| `hunters_focus_hum.wav` | 0.8 s | Hunter's Focus starts |
| `fire_flask.wav` | 0.9 s | Fire Flask hits |
| `stone_ward_shimmer.wav` | 1.0 s | Stone Ward goes up |
| `away_fanfare.wav` | 2.2 s | "While you were away" pop-up opens |
| `music_village_loop.ogg` | 16 s | Background music: lute, drone and hand drum, 120 bpm. In the Import tab tick **Loop** and click Reimport. Play at about −8 dB so effects stand out. |
| `music_menu_loop.ogg` | 69 s | Menu music (start menu and title screen): an original, gentle fantasy waltz. Flute melody over harp and soft strings with hall reverb, D minor turning to F major, 3/4 at 84 bpm, stereo. Loop is ticked in its Import settings. `Sound.play_music("menu")` plays it at −14 dB (it's mixed louder than the village loop). |

Tip: hits happen every second or so, so give the hit sounds a little random pitch (`pitch_scale` between 0.9 and 1.1) so they don't sound repetitive.

## Licences
All the art and sound is made by the scripts in `tools/` for this project. One third-party asset is used:

| Asset | Used in | Made by | Source | Licence |
|-------|---------|---------|--------|---------|
| `game/assets/fonts/exo2.ttf` (Exo 2 font) | Game 5: The Tower | The Exo 2 Project Authors | https://github.com/google/fonts/tree/main/ofl/exo2 | SIL Open Font Licence 1.1: free to use and share in a game, but the licence text must stay with it (`exo2_OFL.txt`) and the font can't be sold by itself |

## Gear and inventory icons

Made by `python3 tools/art/make_item_icons.py` (it reuses `make_art.py`'s drawing helpers), all 64 × 64:

- `items/gear_<type>.png` for main_weapon, offhand, helm, shoulder, chest, bracers, gloves, belt, pants, boots, cape, ring, amulet, trinket.
- `items/bag.png`: an inventory bag.
- `icons/inv_sort.png`, `icons/inv_equip_best.png`, `icons/inv_sell.png`: the inventory's quick buttons.

## Side menu and skill icons

Made by `python3 tools/art/make_menu_icons.py` (same helpers), all 64 × 64:

- `icons/menu_<id>.png` for combat, character, equipment, class, mission, blacksmith, professions, achievements, glossary, settings.
- `icons/menu_lock.png`: the padlock on locked menu buttons and skill slots.
- `icons/skill_default_attack.png`: the Default attack slot on the Character screen.

## Game 2: Snake

Made by `python3 tools/art/make_snake_art.py`:

- `ui/snake_box.png` (608 × 360): Snake's picture on box 2 of the start menu, a green snake and an apple on a chequered lawn.

The board itself (lawn, snake, apple) is drawn in code by `game/scripts/snake_board.gd`, in the same colours. Snake reuses Gatewarden's sounds: `coin_clink` (apple), `hit_thwack` (crash), `upgrade_ding` (buttons and new best), `away_fanfare` (filling the board), and the `village` music loop.

## Game 3: Brick Smash

Made by `python3 tools/art/make_bricks_art.py`:

- `ui/bricks_box.png` (608 × 360): Brick Smash's picture on box 3 of the start menu, rows of coloured bricks with a gap knocked out, the ball and the gold paddle.

The play area itself (walls, bricks, paddle, ball, shattering pieces) is drawn in code by `game/scripts/bricks_board.gd`, in the same colours. Brick Smash reuses Gatewarden's sounds: `hit_thwack` (brick breaks), `sword_clang` (tough brick cracks), `arrow_thwip` (paddle), `smoke_poof` (ball lost), `away_fanfare` (level cleared), `stone_ward_shimmer` (catching a power-up), `coin_clink` (catching an extra ball), `upgrade_ding` (buttons and new best), and the `village` music loop. The power-up capsules are drawn in code too.

## Game 4: Runestack

Made by `python3 tools/art/make_runestack_art.py`:

- `ui/runestack_box.png` (608 × 360): Runestack's picture on box 4 of the start menu, runestones stacked in a torch-lit stone well with a row glowing as it clears.

The well and stones themselves are drawn in code by `game/scripts/runestack_board.gd`, in the same colours and with the same seven made-up runes (amber, rose quartz, jade, lapis, copper, amethyst, moonstone), plus grey cracked rubble squares.

Made by `python3 tools/sound/make_runestack_sounds.py` (all synthesised, no samples):

- `sounds/runestack_turn.wav`: a short wooden tick when a stone turns (also Hold).
- `sounds/runestack_land.wav`: a soft stone clack when a stone settles.
- `sounds/runestack_clear.wav`: a bright chime when rows clear.
- `sounds/runestack_four.wav`: a bigger rising chime for four rows at once.
- `sounds/runestack_rubble.wav`: a low grinding rumble when a rubble row pushes up.
- `sounds/music_runestack_loop.ogg`: Runestack's music, an original cheerful puzzle tune in A minor (marimba lead, harp arpeggios, bass and light drums, 132 BPM, 16 bars, about 29 s, loops).

Runestack also reuses Gatewarden's `upgrade_ding` (buttons and level up), `hit_thwack` (game over) and `away_fanfare` (new best score).

## Game 5: The Tower

Made by `python3 tools/art/make_tower_art.py`:

- `ui/tower_box.png` (608 × 360): The Tower's picture on box 5 of the start menu, the glowing eight-sided tower in its range ring with shapes closing in.

The play area (tower, enemies, bolts, bursts) is drawn in code by `game/scripts/tower_board.gd`, in the same colours.

Made by `python3 tools/sound/make_tower_sounds.py` (all synthesised, no samples):

- `sounds/tower_shot.wav`: a soft, short zap when the tower shoots.
- `sounds/tower_pop.wav`: a bubbly pop when an enemy bursts.
- `sounds/tower_hurt.wav`: a low thud when the tower is hit.
- `sounds/music_tower_loop.ogg`: The Tower's music, an original calm space tune in D minor (warm chords, pulsing bass, sparse bells, 100 BPM, 16 bars, about 38 s, loops).

The Tower also reuses Gatewarden's `upgrade_ding` (buttons and upgrades), `boss_war_horn` (an Overlord arrives), `smoke_poof` (the tower falls), `stone_ward_shimmer` (Second wind) and `away_fanfare` (new best wave, a card found, research done).

## Game 6: Polyglow

Made by `python3 tools/art/make_polyglow_art.py`:

- `ui/polyglow_box.png` (608 × 360): Polyglow's picture on box 6 of the start menu, the seven neon shapes with a beam going off.

The board, shapes, special pieces and effects are drawn in code by `game/scripts/polyglow_board.gd`, in the same colours. The boxes, buttons, font and little icons are The Tower's (`tower_ui.gd`, `tower_neon.gd`, `tower_icon.gd`).

Made by `python3 tools/sound/make_polyglow_sounds.py` (all synthesised, no samples):

- `sounds/polyglow_swap.wav`: a quick soft slide when two pieces swap.
- `sounds/polyglow_nope.wav`: two dull low notes when a swap matches nothing.
- `sounds/polyglow_pop_1.wav` to `polyglow_pop_5.wav`: a glassy chord when pieces burst, a step higher for each match in a chain.
- `sounds/polyglow_blast.wav`: a sweep and thump when a Beam or Nova goes off.
- `sounds/polyglow_prism.wav`: a shimmering run when a Prism goes off.
- `sounds/music_polyglow_loop.ogg`: Polyglow's music, an original bright synth tune in E minor (rolling arpeggio, warm chords, bells, light drums, 112 BPM, 16 bars, about 34 s, loops).

Polyglow also reuses `upgrade_ding` (a new Endless stage), `away_fanfare` (level cleared, new best) and `hit_thwack` (out of moves).

## Game 7: Lanternmoor

All in `images/rpg/` unless it says otherwise. Original art made for this game.

Made in Blender by `tools/art/rpg3d/render.py`. Everything is a small 3D model written as code, lit by one sun from the left and turned into a flat picture. The top of that file says how to run it.

- `ground_town.webp` (2304 × 2112) and `ground_moor.webp` (2304 × 1536): the whole ground of each map, with every shadow on it. Make them again after changing a map's ground or moving a prop.
- `prop_*.png`: buildings, trees, stalls, lamps and so on. The bottom middle stands on the map.
- `walk_*.png` (144 × 288): the hero and nine townsfolk, 3 steps across and 4 directions down (down, left, right, up), 48 × 72 each.
- `monster_*.png` and `map_*.png`: each monster, large for battles and small for the map.
- `battle_moor.png` (1280 × 720): the battle background.

Made with an AI image tool (OpenAI's GPT Image 2.5, in Figma), from a written description only:

- `portrait_hero.png` (856 × 1399): the hero. Afterwards the background was cut out, and her hair, arms, hands and the top of her armour were repainted by script.

Made by `python3 tools/art/make_rpg_menu_art.py` (drawings written as code), in `images/rpg/ui/`:

- `panel.svg` (108 × 108): the blue panel with a copper frame. The corners stay as they are and the middle repeats.
- `button.svg`, `button_lit.svg`, `button_off.svg` (200 × 56): the main menu's banners.
- `icons.svg` (320 × 320): 25 icons, 64 × 64 each, for items, skills, equipment and the menu.

Made by `python3 tools/art/make_rpg_box.py`:

- `ui/rpg_box.png` (608 × 360): the picture on box 7 of the start menu, from the town and the portrait.

Made by `python3 tools/sound/make_rpg_sounds.py` (all synthesised, no samples):

- `sounds/music_rpg_town_loop.ogg`: a gentle walking tune in G major (88 BPM, 16 bars, about 44 s, loops).
- `sounds/music_rpg_battle_loop.ogg`: a driving battle tune in D minor (144 BPM, 16 bars, about 27 s, loops).

Sound effects are Gatewarden's. The font is Alegreya (`fonts/alegreya_*.woff2`), free under the SIL Open Font License (`fonts/alegreya_OFL.txt`), from the `@fontsource/alegreya` package.
