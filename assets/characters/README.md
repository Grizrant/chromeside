# Characters

Rigged people: the five contacts in the core (`jinx`, `dex`, `mara`, `kaz`, `vee`), the seven in the districts (`bruno`, `nan`, `sora`,
`iris`, `linden`, `ada`, `tomas`), sixteen passers-by (`crowd_a` to `crowd_p`) and the four performers of the Velvet Circuit
(`revue_a` to `revue_d`). Each GLB has a 66-joint skeleton and four clips: Idle, Walk, Run and Talk with gestures.
The player is in `player/`, in parts: see "The player's clothes".

## Licence
- Bodies, hair, clothes and textures are derived from MakeHuman data released under CC0 1.0.
- The Walk and Run clips are retargeted from the CMU Graphics Lab Motion Capture Database. They may be
  used in a game that is sold, but the motion data may not be resold on its own.
  "The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with
  funding from NSF EIA-0196217."
- Full text: `LICENSE.txt`, copied from the npm package `ara3d-data` 1.4.0.

## Changing a character
The files in `source/` describe each person. Edit one, then export it with ara3d 0.34.0 (needs Node 20+;
`ARA3D_TELEMETRY=0` turns off its usage counts):

    ARA3D_TELEMETRY=0 npx ara3d@0.34.0 export --params source/kaz.json --animations walk,run,idle,talk_gestures --out .

Then run `python3 source/relax.py mara.glb mara.glb` (needs numpy) on women in a techwear jacket or tank
top (`mara`, `vee`, `crowd_b`, `crowd_f`, `crowd_h`, `crowd_n`, and the player's `female_top_techwear`, `_racer`, `_coat`, `_shearling`, `_tank`): the exported tops cling too tightly. The jackets need three passes.

The player's jog, run and sprint are not in the GLBs. `scripts/gait.gd` builds them for the skeleton when the
player loads; change the numbers at its top to restyle them, then run `tests/gait.gd`. Everyone else uses the Run clip.

`moves/` holds 28 more clips (wave, handshake, laugh, phone call and so on) that everybody shares. There are two libraries,
because the thumbs are built in two ways; `scripts/character.gd` picks the right one. They come from the same generator and
fall under the same licence. To make them again, export `player_female.json` and `player_male.json` with

    --animations idle,talk,talk_gestures,laugh,laugh_hard,wave,handshake,clap,cheer,point,thumbs_up,bow,pick_up,put_down,use_press,phone_call,texting,lean_wall,look_around,sweep,dance_groove,dance_bounce,sit_idle,sit_down,stand_up,carry_idle,board_write,dumbbell_curl,lie_down,sleep

into one folder and run `godot --headless --path . --script res://assets/characters/source/moves.gd -- THAT_FOLDER`.

The steps of the stage show are in `show_a` and `show_b`, made the same way from `--animations high_knees,strafe_left,strafe_right`
and with the word `show` after the folder.

`scripts/character.gd` finds the parts to recolour by material name (`TINTED`, and names starting with
"Neon"). Godot recreates the images beside the GLBs when it imports them.

## The player's clothes
`player/` holds 13 tops, 12 bottoms and 20 heads, one for every hairstyle, for each of two bodies. `scripts/character.gd` hangs a top and a head on the skeleton of
a bottom. To add one, copy a spec in `source/player/`, change the garments but not the body, and export it into a folder as above. Then:

    python3 source/split.py FOLDER/female_top_vest.glb player/female_top_vest.glb top
    python3 source/split.py FOLDER/female_low_kilt.glb player/female_low_kilt.glb low --tights

All parts of one body need the same body settings, or the seams open. Her body was given a clearer shape in build 17: change `proportions`,
`muscle`, `weight` or the `modifiers` in every `source/player/female_*.json` alike (the swimwear too) and export all of them again.
Before the split run `source/relax.py in.glb out.glb` on her exported tops, or the cloth clings to the body. With `fine` as a last word it
takes out small detail and keeps the shape: techwear once without and twice with it, racer, club, shoulder, tank and swimwear twice with
it, lace, coat and shearling once with it. It also lifts the edge of the lace top to the skin.
Do the same for `male_`. Tops are exported over plain trousers, bottoms under a tank top. Dye whatever takes the player's colour white.
Last, run `python3 source/share.py` on every model you added or exported again, passers-by included. It moves the pictures inside a model
to `textures/`, where models that use the same picture share one file. Keep the `.import` files there: they turn mipmaps on and compress the pictures for the graphics card.
A hairstyle: add it to `STYLES` in `source/hair.py` and to `HAIRS` in `scripts/state.gd`, then

    python3 source/hair.py FOLDER                 (writes the settings; export these with ara3d into FOLDER)
    python3 source/split.py FOLDER/female_head_bun.glb player/female_head_bun.glb head
    python3 source/share.py player/*_head_*.glb

The hair is exported in white and takes its colour in `scripts/character.gd` (`HAIR`). `scripts/headgear.gd` moves goggles and headphones
out to the hair, and lays long hair over the clothes, when somebody is dressed. Check with `tests/hair.gd`, and look at it over the racing
jacket, the oversized tee and the shearling jacket.

`split.py` cuts the body at one height, which every garment has to cover, and sorts garments into upper and lower by name (`LOW`).
`--tights` puts tights on the legs; for a passer-by in a skirt use the part `all`. Below the waist a
top is cut into surfaces named "... band", "... hem" and "... tail". When somebody is dressed, `scripts/fitting.gd`
compares every top with every bottom all round the trunk: what hangs outside moves out over what is under it, what is tucked in (`tucked`)
moves in behind the waistband, hidden parts are left out, and skin and undershirts sink below the cloth over them. A new skirt goes into
`SKIRTS` there (and `HIGH` when shirts belong inside it), a new shirt into `SHIRTS`, a new jacket with something under it into `JACKETS`,
and the names of its cloth into `CLOTH` in `character.gd`. `tests/fitting.gd` checks every top over every bottom.
After any change to a body, picture every top over every bottom against a bright background, standing and walking: gaps show up at once.

## Last step for every woman: smooth.py
After an export (and after `split.py` and `share.py` for the player's parts) run, from this folder:
`python3 source/smooth.py full player/female_top_*.glb`, and without the word `full` on the file of any other woman, such as `jinx.glb`.
The player's body has the fullest bust of the generator since build 20 (`breastSize` 1.0); `full` suits the smoothing to it, keeps skin
behind the cloth and sets beads back on it. Run it once per export.
The clothes are copies of the body's surface, so its relief and the point where its weave narrows show through them. This lays an even
curve over the chest, with even shading and weave. Without it a ring is visible in slanted light. Look at each top close up, lit from the side.
