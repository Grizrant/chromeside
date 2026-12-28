extends Node3D
## Sky, lighting, fog, post-processing, rain and graphics quality presets.

const SKY = preload("res://shaders/sky.gdshader")
const QUALITY_NAMES := ["Low", "Medium", "High", "Ultra"]

var env: Environment
var sky_mat: ShaderMaterial
var moon: DirectionalLight3D
var rain: GPUParticles3D
var splashes: GPUParticles3D
var probe: ReflectionProbe
var cam_attr: CameraAttributesPractical
var quality := 2
signal thunder(delay: float)

var ash: GPUParticles3D
## Lightning can be switched off in the settings.
var flashes := true
## Set while the player is inside: no rain, and dry floors.
var indoors := false
## The air of the district the focus is in: colour, how thick (0..1), and whether ash falls in any weather.
var haze := Color("8d7bff")
var thick := 0.0
var ashy := false
var _haze := Color("8d7bff")
var _thick := 0.0
var _flash := 0.0
var _next_bolt := 12.0
var _echo := -1.0
var _wet := 1.0
var _rain := 1.0

func build() -> void:
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = SKY
	var n := FastNoiseLite.new()
	n.frequency = 0.008
	n.fractal_octaves = 5
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.noise = n
	sky_mat.set_shader_parameter("noise", nt)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.95
	env.glow_bloom = 0.02
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.15
	env.ssr_max_steps = 72
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 2.0
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.8
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.4
	env.sdfgi_use_occlusion = true
	env.sdfgi_energy = 1.0
	env.fog_enabled = true
	env.fog_density = 0.0028
	env.fog_sky_affect = 0.15
	env.fog_height = 2.0
	env.fog_height_density = 0.02
	env.fog_aerial_perspective = 0.4
	env.volumetric_fog_density = 0.012
	env.volumetric_fog_albedo = Color(0.75, 0.75, 0.9)
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_gi_inject = 0.6
	env.volumetric_fog_anisotropy = 0.35
	env.adjustment_enabled = true
	# split toning: cold shadows, tungsten highlights
	var grade := GradientTexture1D.new()
	grade.gradient = Gradient.new()
	grade.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	grade.gradient.colors = PackedColorArray([Color(0.004, 0.012, 0.022), Color(0.5, 0.5, 0.492), Color(1.0, 0.985, 0.945)])
	env.adjustment_color_correction = grade
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	cam_attr = CameraAttributesPractical.new()
	cam_attr.auto_exposure_enabled = true
	cam_attr.auto_exposure_min_sensitivity = 90.0
	cam_attr.auto_exposure_max_sensitivity = 220.0
	cam_attr.auto_exposure_speed = 0.6
	cam_attr.dof_blur_amount = 0.06
	we.camera_attributes = cam_attr
	add_child(we)

	moon = DirectionalLight3D.new()
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	moon.directional_shadow_blend_splits = true
	moon.directional_shadow_max_distance = 140.0
	moon.light_angular_distance = 0.8
	add_child(moon)

	probe = ReflectionProbe.new()
	probe.position = Vector3(0, 6, 0)
	probe.size = Vector3(44, 20, 44)
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.intensity = 0.7
	add_child(probe)
	_build_rain()
	_build_ash()

func _build_rain() -> void:
	var drop := QuadMesh.new()
	drop.size = Vector2(0.014, 0.7)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.65, 0.75, 1.0, 0.22)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 1.5
	m.distance_fade_max_distance = 7.0
	drop.material = m
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(30, 0.5, 30)
	pm.direction = Vector3(0.08, -1, 0)
	pm.spread = 1.0
	pm.initial_velocity_min = 28.0
	pm.initial_velocity_max = 34.0
	pm.gravity = Vector3.ZERO
	rain = GPUParticles3D.new()
	rain.amount = 3500
	rain.lifetime = 0.75
	rain.preprocess = 1.0
	rain.process_material = pm
	rain.draw_pass_1 = drop
	rain.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 40, 80))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

	var ring := QuadMesh.new()
	ring.size = Vector2(0.05, 0.02)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0.7, 0.8, 1.0, 0.16)
	var dot := GradientTexture2D.new()
	dot.gradient = Gradient.new()
	dot.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	sm.albedo_texture = dot
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ring.material = sm
	var sp := ParticleProcessMaterial.new()
	sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sp.emission_box_extents = Vector3(18, 0.02, 18)
	sp.direction = Vector3.UP
	sp.spread = 50.0
	sp.initial_velocity_min = 0.6
	sp.initial_velocity_max = 1.4
	sp.gravity = Vector3(0, -9, 0)
	splashes = GPUParticles3D.new()
	splashes.amount = 500
	splashes.lifetime = 0.22
	splashes.process_material = sp
	splashes.draw_pass_1 = ring
	splashes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(splashes)

## Ash and dust that hang in the air when the rain stops.
func _build_ash() -> void:
	var fleck := QuadMesh.new()
	fleck.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.66, 0.58, 0.4)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.8
	m.distance_fade_max_distance = 3.0
	fleck.material = m
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18, 5, 18)
	pm.direction = Vector3(1, -0.15, 0.3)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0, -0.05, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	ash = GPUParticles3D.new()
	ash.amount = 350
	ash.lifetime = 9.0
	ash.preprocess = 9.0
	ash.process_material = pm
	ash.draw_pass_1 = fleck
	ash.visibility_aabb = AABB(Vector3(-28, -10, -28), Vector3(56, 20, 56))
	ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ash)

## One soft double pulse, then thunder a little later.
func _lightning(dt: float) -> void:
	_flash = maxf(0.0, _flash - dt * (3.0 if _flash > 0.45 else 0.9))
	if _echo >= 0.0:
		_echo -= dt
		if _echo < 0.0 and _flash > 0.0:
			_flash = 0.8
	_next_bolt -= dt
	if _next_bolt < 0.0:
		_next_bolt = randf_range(18, 50)
		if _rain > 0.6:
			if flashes:
				_flash = 1.0
				_echo = 0.4
			thunder.emit(randf_range(0.8, 3.5))

func wet() -> float:
	return _wet

func apply_quality(q: int) -> void:
	quality = clampi(q, 0, 3)
	var vp := get_viewport()
	env.ssao_enabled = quality >= 1
	env.ssr_enabled = quality >= 1
	env.ssil_enabled = quality >= 2
	env.sdfgi_enabled = quality >= 2
	env.volumetric_fog_enabled = quality >= 2
	env.ssr_max_steps = 128 if quality == 3 else 64
	env.sdfgi_cascades = 6 if quality == 3 else 4
	probe.visible = quality >= 2
	moon.shadow_enabled = quality >= 1
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if quality < 2 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.use_taa = quality >= 2
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if quality == 0 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = clampf(900.0 / maxf(vp.size.y, 1.0), 0.4, 0.67) if quality == 0 else 1.0 # never far above 900 lines, on a 4K screen too
	rain.amount = [1000, 2000, 3500, 6000][quality]

## hour is 0..24, raining picks the weather, focus is where the rain follows.
func update(dt: float, hour: float, raining: bool, focus: Vector3) -> void:
	var light := clampf(sin((hour - 6.0) / 12.0 * PI), 0.0, 1.0)
	var edge := clampf(1.0 - minf(absf(hour - 6.5), absf(hour - 18.5)) / 2.0, 0.0, 1.0)
	# smog: rust and violet at night, a brown-grey lid by day
	var zen := Color("0a0d1a").lerp(Color("565d6c"), light * 0.9).lerp(Color("2c1a34"), edge * 0.7)
	var hor := Color("38243f").lerp(Color("a89c8a"), light * 0.9).lerp(Color("c25a3c"), edge * 0.8)
	sky_mat.set_shader_parameter("zenith", zen)
	sky_mat.set_shader_parameter("horizon", hor)
	sky_mat.set_shader_parameter("city_glow", Color("9a3a4a").lerp(Color("82735e"), light))
	sky_mat.set_shader_parameter("star_amount", 1.0 - light)
	_rain = move_toward(_rain, 1.0 if raining else 0.0, dt * 0.25)
	_wet = move_toward(_wet, 1.0 if raining else 0.45, dt * 0.05)
	sky_mat.set_shader_parameter("cloud_amount", 0.6 + 0.4 * _rain)
	RenderingServer.global_shader_parameter_set("night_amount", 1.0 - light * 0.8)
	RenderingServer.global_shader_parameter_set("wetness", 0.0 if indoors else _wet)
	RenderingServer.global_shader_parameter_set("rain_amount", _rain)
	RenderingServer.global_shader_parameter_set("wind", 0.1 if indoors else 0.35 + 0.65 * _rain)

	# the sun by day, the moon by night, on one shadow-casting light
	if light > 0.02:
		moon.rotation = Vector3(-0.15 - light * 0.95, (hour - 12.0) / 12.0 * 2.2, 0)
		moon.light_color = Color("ff9a6a").lerp(Color("fff1dc"), light)
		moon.light_energy = 0.3 + light * 0.9
	else:
		moon.rotation = Vector3(-0.75, 0.55, 0)
		moon.light_color = Color("8aa0ff")
		moon.light_energy = 0.35
	_lightning(dt)
	sky_mat.set_shader_parameter("flash", _flash)
	moon.light_energy += _flash * 1.4
	env.adjustment_saturation = 1.08 - light * 0.1
	_haze = _haze.lerp(haze, 1.0 - exp(-dt * 0.8))
	_thick = lerpf(_thick, thick, 1.0 - exp(-dt * 0.8))
	var tint := _haze * (0.22 + 0.4 * light)
	env.fog_light_color = hor.lerp(zen, 0.4).lerp(tint, _thick * 0.6)
	env.fog_density = 0.0028 * (1.0 + _thick)
	env.volumetric_fog_emission = hor.lerp(tint, _thick) * 0.012
	env.volumetric_fog_density = (0.008 + 0.006 * _rain) * (1.0 - 0.45 * light) * (1.0 + 0.4 * _thick)
	env.ambient_light_energy = 1.9 - light * 0.9

	rain.global_position = focus + Vector3(0, 20, 0)
	splashes.global_position = focus + Vector3(0, 0.25, 0)
	ash.global_position = focus + Vector3(0, 4, 0)
	ash.emitting = (_rain < 0.3 or ashy) and not indoors
	rain.emitting = _rain > 0.3 and not indoors
	splashes.emitting = rain.emitting
	for p in [rain, splashes, ash]:
		p.visible = not indoors
	moon.visible = not indoors
