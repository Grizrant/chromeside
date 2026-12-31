# Handoff for Claude Code

Written 2026-12-25.

The game was called Neon Lease and the city Vanta City until build 14. The owner renamed them to Chromeside and Lumina Nova on
2026-12-27, and the middle district from Neon Core to Chromeside Plaza (`LIST.C.n` in `districts.gd`; the owner wrote "Plasa"). The folder, the program (`NeonLease.x86_64`), the save file and its folder (`custom_user_dir_name` in `project.godot`) keep
the old name on purpose, so that older lives still load.

## Goal, in the owner's words
1. "make me a 3D life simulator game with a Cyberpunk theme"
2. "i like the mini games but i would like more veraity. less blocky grafiks"
3. "build it in godot, with upgraded graphics and fidelity. use what you can from this list of technology
   to help make it look professional and clean." (list: `Tech_Vocabulary.md`, a menu, nothing in it is mandatory)
4. Keep the game, assets and notes in one folder under `~/Projects`.

## Where things stand
The browser version (`../web/`) was ported to Godot with all venues, contacts, rules and eight minigames.

### Checked (Linux, Godot 4.8, software Vulkan)
- The project imports and starts.
- `tests/tour.tscn` calls the venue menus, contact actions, implants, courier job pick-up and all
  eight minigames directly, then saves and loads. No script errors.
- Screenshots of title, street and plaza views and every minigame were reviewed.

### On real computers
- Linux: the owner plays every build on a computer with an NVIDIA RTX 5070 Ti (KDE Wayland, 2560x1440). Frame rates are not measured
  systematically; since build 31 the log of each session holds them.
- Windows: build 22 was tried on a PC with graphics built into an AMD processor and got stuck on the loading picture, out of graphics memory.
  Build 32 has the fix. It runs in Wine; its result on that PC is not known yet, and Direct3D 12 is untested.

### Not checked
- Sound: every test runs on a dummy driver.
- Gamepad input, and winning every minigame by playing it.
- macOS.
- 2026-12-25: the owner's first build froze when they tabbed out of the window (KDE Wayland, NVIDIA RTX 5070 Ti).
  Suspected cause: v-sync blocking on a hidden window. V-sync is now off on Linux with a frame cap instead
  (`_limit_frames` in `main.gd`). It never reproduced on software Vulkan, so the fix needs more play time. Build 2 survived one 38-second tab-out there.

## Architecture
| File | Role |
|---|---|
| `scripts/main.gd` | Loop, input, follow camera, interaction, ties everything together |
| `scripts/state.gd` | Save data and rules (time, needs, rent, skills) |
| `scripts/logbook.gd` | The log of a session (`logs/chromeside-<date>_<time>.log` beside the save): system, places, menus, frame rate, memory, errors, freezes and how it ended. `main.book.note("…")` adds a line; never write the name of the character or a full path into it. The build number is `config/version` in `project.godot`: raise it with every build. Test: `tests/logbook.tscn` |
| `scripts/venues.gd` | Menu contents and their effects, contacts, goals |
| `scripts/minigames.gd` | Nine games as inner classes of one `Game` base. `brief()` holds the instructions and must cost nothing, `setup()` begins the game (see `show_game` and `begin_game` in `ui.gd`), `auto()` is the result when minigames are switched off |
| `scripts/ui.gd` | HUD, sheets, title and settings, and the shared look (`_make_theme`, `_dress`, `_primary` for the main button of a screen). A sheet stands in one of three ways (`_stand`): "side", a panel along the right edge, for every place and person; "page", the whole screen, for a sheet with a `page` key (map, goals, settings share the bar of `_tabs`; `side_box` is the second column); "mid" for minigames and their instructions |
| `scripts/widgets.gd` | The parts these are made of: colours (one accent, one alarm, whites; add no others), drawn icons, key caps, menu entries, switches, lists. Nothing depends on signs a font may lack |
| `scripts/city_map.gd` | The small map, the city map and its legend. Names look for a free spot |
| `scripts/city.gd` | Procedural city, decides what goes where; `PLACES` holds venue positions. One random generator throws the whole city, so a change in the middle would move every later door: new things are built last, with a seed of their own (`DICE` here and `TAKEN` in `districts.gd` skip what used to be built); `solids` is the collision list |
| `scripts/districts.gd` | The seven districts around the core. `MAP` places them, `LIST` holds the look of each (colours, shapes, rooms, signs, air, metro and activity spots), and one function per landmark block builds it with the functions of `city.gd` |
| `scripts/city_kit.gd` | The props. Collects parts and merges them per block, all weathered finishes in one material and all neon in another; `blockers` stop people but not the camera, `overhead` the reverse. New round shapes come from `mesh_lib.gd`: `turned` (lathe), `swept` (profile along a line), `plate`, `scallop`. Do not take random numbers from the city's generator for looks, or doors move. |
| `shaders/facade.gdshaderinc` | Shared by `building` (walls, windows) and `shopfront` (street level); per-building data comes in as instance uniforms |
| `scripts/revue.gd` | The stage show of the Velvet Circuit: `MARKS` and `STEPS` say who stands where and dances what in each of its parts, `update` keeps it on the beat of the music |
| `scripts/interior.gd` | One room at a time, built on entry far outside the city (`SPOT`) and dropped on leaving; `PLANS` lists sizes and finishes, one function per kind furnishes it, `_station` marks a spot with a menu. A station with a `stage` (`_sleeper`, `_wardrobe`) is acted out alone; `_cabin` is a bed out of sight for rooms that rent them out |
| `shaders/room`, `shaders/window` | Inside walls and floors; the city seen through a window |
| `scripts/character.gd` | Loads a rigged person, recolours it and picks its animation |
| `scripts/scenes.gd` | Acts out what the player picks with someone: walking up, greeting, the scene for each menu entry (`FOR`), the things handed over, the side camera. The menu is hidden while it plays; the choice takes effect afterwards. `stage` is the bed or wardrobe the player uses alone: `_night` is sleeping, `_wear` changing clothes |
| `scripts/romance.gd` | What each contact says when flirting, as a partner and on an evening out |
| `scripts/smalltalk.gd` | Small groups that greet, take turns to talk, laugh and part. Used by the crowd in `traffic.gd` |
| `scripts/gait.gd` | Builds the player's jog, run and sprint for a skeleton, with feet that stay planted |
| `scripts/traffic.gd` | Flying cars and crowd. Both are recycled around the player; standing groups (`city.hangouts`, doormen) exist only near the player |
| `scripts/weather.gd` | Environment, day/night, rain, quality presets |
| `scripts/audio.gd` | Synthesised sound and music |
| `scripts/mesh_lib.gd` | Cached bevelled meshes and materials |

Collision is a hand-rolled AABB test (`City.blocked`), not Godot physics. `City.around(point)` returns only the boxes near a point;
it is filled at the end of `build()`, so add solids before that.
Saves go to `user://neon_lease.json`. `fit` is the last whole outfit (older saves lack it and get techwear), `top`, `low` and `lc` (colour of the bottom) are what was picked since; always ask `State.worn`. `mini` is false when minigames are off. `drops` counts parcels delivered on time. `cult` is {on, flock, last} for The Last Order. A parcel's `to` can be "#" and the id of a door. `love` holds the spark per contact and `with` the partner. `seen` lists visited districts (older saves lack it); a parcel for a district has `to` = "@" and its letter. `city` is the build whose city layout the save knows (`State.CITY`). `x`/`z` are always a street position; the optional key `in` names the room the player was in. The tour uses a separate `user://tour_save.json`.

## Test commands
Run from the project folder. `godot` is your Godot 4.8 binary. The game starts in fullscreen; add `--windowed` for tests with a window.
F11 is remembered in `user://window.cfg`, apart from the save.

    godot --headless --path . --import
    godot --path . res://tests/tour.tscn              # screenshots + menus + games, into /tmp/shots
    godot --path . res://tests/tour.tscn -- quick     # four world screenshots only
    godot --path . res://tests/tour.tscn -- games     # menus and games, 3D off, fast

The screenshot path `/tmp/shots` is set at the top of `tests/tour.gd`; change it on Windows.

    godot --headless --path . --script res://tests/walk.gd    # every venue and contact reachable, no place to get stuck
    godot --headless --fixed-fps 30 --path . --script res://tests/steps.gd    # feet stay put, and glasses reach the lips
    godot --headless --path . --script res://tests/dance.gd                 # every dance: no sliding feet, no jumps
    godot --headless --fixed-fps 60 --path . res://tests/controls.tscn     # real key presses: turning, walking, the camera; -- film=DIR saves pictures
    godot --headless --path . --script res://tests/fitting.gd # every top over every bottom, both bodies: nothing comes through
    godot --headless --path . --script res://tests/tips.gd    # stat tooltips agree with the rules
    godot --headless --path . --script res://tests/saves.gd   # round trip, damaged file, old save (prints two expected JSON errors)
    godot --headless --fixed-fps 20 --path . res://tests/scenes.tscn   # acts out every scene: menu hidden, hands meet, nobody stuck. Pictures: see its first lines
    # the same in five parts, side by side: add  -- part=a  (b, rooms, cuts, evening)
    godot --headless --path . --script res://tests/gait.gd    # running clips: feet do not slide, land close together, knees bend
    godot --path . res://tests/walkabout.tscn                 # real key presses: acceleration, walls, lightning switch
    godot --path . res://tests/views.tscn -- noodle,day out=/tmp/shots   # city pictures with draw calls; q=0..3 sets the preset

    godot --headless --path . --script res://tests/rooms.gd   # every interior: every spot and the way out can be walked to
    godot --path . res://tests/doors.tscn                     # in and out by key press, saving, collapsing and quitting from inside
    godot --path . res://tests/views.tscn -- in-club,of-temple out=/tmp/shots   # in-<room kind or venue>, of-<building shape>

    godot --path . res://tests/districts.tscn                 # every district: metro, activity, parcel, crowd, map, saves

    godot --headless --fixed-fps 30 --path . res://tests/menus.tscn        # title and menus with a real mouse, keyboard and gamepad, at four screen sizes
    godot --path . --windowed --resolution 1600x900 res://tests/screens.tscn -- out=/tmp/ui back=/tmp/ui-back.png   # pictures of every screen; the first run only draws the city behind them

    godot --headless --path . res://tests/work.tscn           # minigames off, a parcel to every address, The Last Order

`scripts/business.gd` lists the businesses a player can own: door, name, price, income. The doors are ordinary ones of the city whose room and sign
are swapped in `_way_in`, so every other door stays where it was. `scripts/fronts.gd` hangs the large emblem over each, last of all and without the
city's random numbers; its rooms are at the end of `interior.gd`; the rules are in `state.gd` (`buy`, `_pay_out`) and `venues.gd` (`_business`).
Tests: `_businesses` in `tests/work.gd`, `tests/scenes.tscn -- part=own`. Pictures: `tests/views.tscn -- front-tea,front-tea-day,in-tea`.
`scripts/gambling.gd` holds the four games of the Loaded Die (`City.LED` leads an ordinary door to it); `minigames.gd` hands every id with a ":" to it,
such as `cards:50`. Run `tests/odds.gd` after changing a rule or a number: it plays thousands of games and checks what comes back.
`scripts/tables.gd` acts out what those games and the lever have decided: cards, dice, cups, rats, reels, chips and the hands. A table in `interior.gd`
(`_gamble`, `join_table`, `close_table`) is made anew for every game. The camera of each is its `cam`, seen from the table; z points to the player.
`scripts/skyline.gd` and the `skyline_*` shaders are the city outside the Skyline Loft; `GLASS` in `interior.gd` lists the openings. What the telescope finds
is in `SIGHTS`.

    godot --headless --path . --script res://tests/odds.gd                   # the four gambling games: odds, pay, the daily limit
    godot --headless --fixed-fps 20 --path . res://tests/tables.tscn         # every gambling table and slot machine: shown is what is paid; walking away
    godot --headless --fixed-fps 20 --path . res://tests/beds.tscn           # both bodies in every bed; pictures: see its first lines

The Chromewire (the network map under the city, all eight districts since build 28): `DISTRICTS` in `scripts/wire_map.gd` says for each district which part of the city it
covers, where its nodes, gates, wires and firewalls are and what it pays, and `CHAIN` in which order they come; the finished city is turned into bare boxes. `scripts/wire.gd` is the
place itself. It extends `interior.gd` and stands in for a room, so walking, the camera and E work as indoors, while `room_id` stays the room with the terminal and saves lead back there.
`scripts/wire_lock.gd` is its lock, `dive`, `cross` (gates) and `surface` in `main.gd` are the ways in, on and out, `chromewire` in `venues.gd` is the menu of the tables.
Save key `wire` (optional): {day, open, root} for the Slums as in build 25, `in` with the same for the others by letter, `woke` with the letters of the terminals that are awake.
To change a district, edit its entry in `DISTRICTS`; its table stands in its room (`_wire_table` in `interior.gd`), and what its nodes do is in `venues.gd` (`st.wired(node, letter)`). Twists are
classes in `scripts/wire_twists.gd`; a district lists the ones it has under `twists`, with their settings beside it. The wire test says when something stands in a wall or on a doorstep. Keep gates on an open street, and not behind a firewall on the side one arrives at.

    godot --headless --fixed-fps 30 --path . res://tests/wire.tscn    # the whole run and the chain, in parts with -- part=levels, chain, six or run; pictures: see its first lines

`scripts/vending.gd` places the vending machines after everything else, without the city's random numbers. `_fits` keeps them off the road
and away from doors, contacts and other things to do; `city.vendors` lists them.

Run `rooms.gd` after changing an interior. Run `walk.gd` after moving or adding anything solid.

Streets that are built over are listed in `SHUT_EAST` and `SHUT_SOUTH` in `districts.gd`. `_join` fills them last, so the doors
that saves name stay the same. Run `walk.gd` and `tests/districts.tscn` after changing the lists.

`room.seats` in the Velvet Circuit are two free chairs at one table, for the player and company: `Interior.sitting(seat)` is where
a person stands who sits in one, and `_show` in `scenes.gd` shows how to sit down, stay and get up.

`LED` in `city.gd` makes an ordinary door lead to a room of its own without moving any other door (The Last Order uses it).

The rooms behind its hall are one more room (`cloister` in `interior.gd`) with the address of the hall and `/back` at the end (`BACK` in `main.gd`); a station
with `to` is a door inside. `order.gd` has the people, the errands and the rules, `order_desk.gd` the menus; it is all kept under `cult` in the save.
`_house`, `see_off` and `_let_in` put members into the room and let them walk in and out. Test: `tests/order.tscn` headless at `--fixed-fps 30`.

An evening out: a room with a table for two calls `_booth` (seats, a place to stand, the camera) and has a line in `OUT`
(`venues.gd`). `_out` in `scenes.gd` brings both there, `evening` is the menu, and `part` gets them up again however it ends.
`Person.seated` keeps the legs in the sitting pose under any clip.

The player is put together from three files in `assets/characters/player/`: `female_low_*` (skeleton, legs, shoes), `female_top_*` and
`female_head_*` (one per hairstyle). A new top or bottom: see "The player's clothes" in `assets/characters/README.md`, then add it to `TOPS` or `LOWS`
(`state.gd`) and name what takes the colour in `TINTED` or `CLOTH` (`character.gd`).

## Suggested next steps, in order
1. Play it on the owner's machine. Record frame rate per preset and tune `weather.gd` `apply_quality`.
2. Check the sound mix (rain, hum, music levels in `audio.gd`).
3. Done 2026-12-25: rigged glTF characters, see `assets/characters/README.md`. Checked on software
   Vulkan only, so their cost on a real GPU is unknown. Compared with the capsule people, sampled
   views had 9-26% more draw calls and 16-29% fewer triangles.
4. Done 2026-12-25 (build 5): props are merged per block, buildings are occluders, small things fade out by distance.
   Low, Medium, High and Ultra scale that distance (`city_kit.gd` `set_reach`).
5. Ask the owner what they want next. Ideas offered so far: apartment decorating, story quests.
   Done in build 7: 12 building shapes (`SHAPES` in `city.gd`) and an interior behind every door.
6. Linux export preset added 2026-12-25 (`godot --headless --path . --export-release Linux build/NeonLease.x86_64`). Windows preset added 2026-12-28 (`--export-release Windows build/Chromeside.exe`, 64-bit; raise `file_version` in `export_presets.cfg` with each build).

## Packages
- `notes/package/README-Linux.txt` and `README-Windows.txt` (CRLF) are the README.txt files that ship with the game. Change them when the controls change.
- Memory, measured 2026-12-28 with software drawing: the game's own data is about 170 MB; textures and meshes make up the rest. Entering the first room adds about 490 MB of textures that stay (the same in builds 19 and 20), trying on all 20 hairstyles about 140 MB. A viewport with another `msaa_3d` than the main one costs extra pipelines and memory at the start.
