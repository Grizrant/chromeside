# From the vocabulary list: what is used

| Area | In the game |
|---|---|
| Lighting | SDFGI (High, Ultra), sky image-based lighting, directional sun/moon, spot and omni practicals, emissive neon, time of day |
| Shadows | Cascaded shadow maps with blending, soft shadows, SSAO, screen-space indirect light |
| Reflections | Screen-space reflections, one box-projected reflection probe at the plaza |
| Materials | PBR, clear coat, rim light, procedural grime and grain normals, wet puddles with rain ripples |
| Geometry | Bevelled and chamfered meshes, instanced foliage, distance-faded lights, interior-mapped windows |
| Atmosphere | Custom sky with clouds, stars and moon, height fog, volumetric fog, rain and splash particles |
| Camera and post | AgX tone mapping, auto exposure, bloom, colour adjustment, depth of field (title), vignette, chromatic aberration, grain, smoothing, shake |
| Anti-aliasing | MSAA, TAA, FXAA (Low and Medium), FSR upscaling (Low) |
| Animation | Skeletal walk, run, idle and talk clips, cross-faded and matched to ground speed. The player's jog, run and sprint are built in code with leg inverse kinematics (`scripts/gait.gd`), and footstep sounds play when a foot lands. Shared interaction clips, with arm inverse kinematics so that hands meet, and heads that turn to look (`character.gd`) |
| Audio | Synthesised ambience and adaptive music, reverb bus, 3D positional car hum with Doppler |

Not used: hardware ray tracing and path tracing, Nanite/Lumen-style systems, DLSS, XeSS
(engine features Godot does not offer out of the box), and terrain and destruction (nothing here needs them).

# From the Tech_Terms sheet (build 5, 2026-12-25)

| Term | In the game |
|---|---|
| Global illumination, ambient occlusion | SDFGI, SSIL and SSAO as before; neon and screens now feed the bounce light |
| Volumetric fog and light shafts | Thinner by day, lamp cones, searchlights over the skyline |
| Reflections, PBR materials | Puddles, gutters, oil, steel covers, dirty glass; one weathering shader for all props |
| Post-processing and colour grading | Split toning, smog palette by hour |
| Temporal upscaling, scalability profiles | FSR on Low; presets also scale draw distance |
| Dithered LOD transitions, distance, frustum and occlusion culling | Fading visibility ranges; buildings are occluders |
| Instancing, HLODs | Props merged per block instead of drawn one by one |
| PCG, layer blending | Seeded rules place buildings, bays, clutter; grime, rust, cracks and repairs layer in shaders |
| Wind system | One global wind for cables, lanterns, washing and steam |
| Day/night, weather, Niagara VFX | Lightning and thunder, steam, ash in dry smog |
| Acceleration curves, camera collision, interaction highlight | Eased start and stop; camera stays out of bridges and stall roofs; the ring you stand at grows |
| Camera shake, rumble with an off switch | Settings: "Shake, rumble and lightning" |
| Surface footsteps, spatial audio, occlusion, reverb zones, adaptive music | Stone, road, wet, at 60% of their first loudness since build 35 (`STEP_DB`); echo in lanes; club beat muffled behind walls |
| Atomic, versioned saves | Written beside the save, then swapped in; previous copy kept as `.bak` |

Left out: Nanite, virtual shadow maps, contact shadows (not in Godot), level streaming and object pooling (one small map),
motion matching, motion warping, root motion, foot IK (needs new animation data), rebindable controls, button prompts,
localisation, NavMesh routines (worth a build of their own), and jumping, foliage, terrain, seasons and multiplayer terms.
