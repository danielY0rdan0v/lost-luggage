class_name MatKit
extends RefCounted
## Procedural PBR materials built from noise, so the game ships with no
## third-party textures and no licensing questions.

static var _cache := {}


static func noise_tex(freq: float, octaves: int, normal: bool, seed_: int = 1, size: int = 512, bump: float = 4.0) -> NoiseTexture2D:
	var key := "%s_%s_%s_%s_%s_%s" % [freq, octaves, normal, seed_, size, bump]
	if _cache.has(key):
		return _cache[key]
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = octaves
	n.seed = seed_
	var t := NoiseTexture2D.new()
	t.width = size
	t.height = size
	t.seamless = true
	t.noise = n
	t.as_normal_map = normal
	t.bump_strength = bump
	t.generate_mipmaps = true
	_cache[key] = t
	return t


static func pbr(color: Color, rough: float, metal: float = 0.0, normal_amount: float = 0.0, normal_freq: float = 0.05, uv_scale: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if normal_amount > 0.0:
		m.normal_enabled = true
		m.normal_texture = noise_tex(normal_freq, 4, true)
		m.normal_scale = normal_amount
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * uv_scale
	return m


## Grimy surfaces: a noise color ramp gives dirt and wear variation.
static func grimy(color: Color, rough: float, variation: float, uv_scale: float, normal_amount: float = 0.3, metal: float = 0.0, freq: float = 0.012) -> StandardMaterial3D:
	var m := pbr(Color.WHITE, rough, metal, normal_amount, 0.08, uv_scale)
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = 5
	n.seed = 3
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.noise = n
	var g := Gradient.new()
	g.set_color(0, color.darkened(variation))
	g.set_color(1, color.lightened(variation * 0.4))
	t.color_ramp = g
	t.generate_mipmaps = true
	m.albedo_texture = t
	m.roughness_texture = noise_tex(0.03, 3, false, 9)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * uv_scale
	return m


static func emissive(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m
