class_name Settings
extends RefCounted
## Player settings saved to user://settings.cfg: FPS counter, frame cap and
## graphics quality. apply() pushes them into the engine and the world.

const PATH := "user://settings.cfg"
const FPS_CAPS := [30, 60, 90, 120, 144, 0] # 0 = unlimited
const QUALITIES := ["Low", "Medium", "High"]

static var show_fps := false
static var fps_cap := 60
static var quality := 1
static var _loaded := false


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	show_fps = bool(cfg.get_value("display", "show_fps", false))
	fps_cap = int(cfg.get_value("display", "fps_cap", 60))
	quality = clampi(int(cfg.get_value("display", "quality", 1)), 0, 2)


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display", "show_fps", show_fps)
	cfg.set_value("display", "fps_cap", fps_cap)
	cfg.set_value("display", "quality", quality)
	cfg.save(PATH)


static func cap_text() -> String:
	return "Unlimited" if fps_cap == 0 else "%d" % fps_cap


static func next_cap() -> void:
	var i := FPS_CAPS.find(fps_cap)
	fps_cap = FPS_CAPS[(i + 1) % FPS_CAPS.size()]
	save()


static func next_quality() -> void:
	quality = (quality + 1) % QUALITIES.size()
	save()


## Applies the frame cap and quality to the running game.
static func apply(tree: SceneTree) -> void:
	load_settings()
	Engine.max_fps = fps_cap
	# V-Sync stays on (no tearing) unless the player wants unlimited frames.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if fps_cap == 0 else DisplayServer.VSYNC_ENABLED)
	var vp := tree.root
	vp.msaa_3d = Viewport.MSAA_DISABLED if quality == 0 else Viewport.MSAA_2X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if quality == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.scaling_3d_scale = 0.8 if quality == 0 else 1.0
	for node in tree.get_nodes_in_group("world_env"):
		var env := (node as WorldEnvironment).environment
		env.ssao_enabled = quality >= 1
		env.ssil_enabled = quality >= 2
		env.ssr_enabled = quality >= 2
		env.volumetric_fog_enabled = quality >= 2
		env.glow_enabled = quality >= 1
	for node in tree.get_nodes_in_group("shadow_lights"):
		(node as Light3D).shadow_enabled = quality >= 1 and (quality >= 2 or int(node.get_meta("shadow_rank", 0)) < 3)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if quality < 2 else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if quality < 2 else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
