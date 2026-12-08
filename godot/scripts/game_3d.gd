extends Node3D

const MENU := 0
const PLAYING := 1
const PAUSED := 2
const WON := 3
const LOST := 4

const WEAPONS := {
	"TOMMY": {"label": "TOMMY / INK CARBINE", "damage": 23.0, "interval": 0.12, "mag": 32, "reserve": 160, "reload": 1.35, "range": 90.0, "color": Color(0.86, 0.76, 0.57)},
	"RIVETER": {"label": "RIVETER / HEAVY", "damage": 62.0, "interval": 0.56, "mag": 7, "reserve": 49, "reload": 1.65, "range": 78.0, "color": Color(0.93, 0.54, 0.29)},
	"INKSPRAYER": {"label": "INKSPRAYER / AUTO", "damage": 13.0, "interval": 0.075, "mag": 50, "reserve": 200, "reload": 1.8, "range": 62.0, "color": Color(0.73, 0.82, 0.62)},
	"SPOOLRIFLE": {"label": "SPOOLRIFLE / PRECISION", "damage": 78.0, "interval": 0.72, "mag": 6, "reserve": 48, "reload": 1.9, "range": 150.0, "color": Color(0.70, 0.82, 0.83)},
	"PAPERMAKER": {"label": "PAPERMAKER / BURST", "damage": 17.0, "interval": 0.09, "mag": 42, "reserve": 210, "reload": 1.55, "range": 82.0, "color": Color(0.82, 0.71, 0.49)},
	"INKSHOT": {"label": "INKSHOT / CLOSE RANGE", "damage": 96.0, "interval": 0.82, "mag": 5, "reserve": 40, "reload": 2.0, "range": 30.0, "color": Color(0.82, 0.46, 0.34)}
}

const PAPER := Color(0.78, 0.72, 0.59)
const PAPER_LIGHT := Color(0.91, 0.84, 0.68)
const CHARCOAL := Color(0.09, 0.075, 0.06)
const INK := Color(0.035, 0.028, 0.023)
const RUST := Color(0.43, 0.24, 0.13)

var state := MENU
var game_time := 0.0
var world_root: Node3D
var world_environment: WorldEnvironment
var flicker_lights: Array[Dictionary] = []
var ambience_player: AudioStreamPlayer
var spatial_ambience: AudioStreamPlayer3D
var ambient_caption_text := ""
var ambient_caption_timer := 0.0
var music_players: Array[AudioStreamPlayer] = []
var music_intensity := 0.0
var navigation_grid: AStarGrid2D
var navigation_grid_generation := 0
var ambient_event_timer := 0.0
var film_overlay: ColorRect
var player: CharacterBody3D
var player_visual: Node3D
var camera_pivot: Node3D
var camera: Camera3D
var flashlight: SpotLight3D
var gun_root: Node3D
var muzzle_flash: MeshInstance3D
var muzzle_light: OmniLight3D
var hud: Control
var online_client: Node
var online_panel: Control
var remote_player_nodes: Dictionary = {}
var network_hit_sequences: Dictionary = {}
var network_snapshot_timer := 0.0
var tone_material: ShaderMaterial
var outline_material: ShaderMaterial
var material_cache: Dictionary = {}
var enemies: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var grenades: Array[Dictionary] = []
var ink_particles: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var supply_pickups: Array[Dictionary] = []
var story_records: Array[Dictionary] = []
var collected_record_ids: Dictionary = {}
var active_story_record: Dictionary = {}
var has_saved_story := false
var saved_story_completed := false
var saved_story_level := 0
var saved_checkpoint_state: Dictionary = {}
var pending_checkpoint_restore := false
var story_defeated_enemy_ids: Dictionary = {}
var story_collected_pickup_ids: Dictionary = {}
var story_collected_supply_ids: Dictionary = {}
var persistent_story_spawn_enabled := true
var checkpoint_autosave_timer := 15.0
var field_tools: Array[Dictionary] = []
var tool_targets: Array[Dictionary] = []
var doors: Array[Dictionary] = []
var level_gate: AnimatableBody3D
var level_gate_label: Label3D
var level_gate_indicator: MeshInstance3D
var level_portal_surface: MeshInstance3D
var level_portal_area: Area3D
var level_gate_height := 0.0
var level_gate_base_y := 0.0
var gate_open_progress := 0.0
var has_service_wrench := false
var repaired_machines := 0
var tool_cache_unlocked := false
var loot_feedback := ""
var loot_feedback_timer := 0.0
var rig: Dictionary = {}
var camera_yaw := 0.0
var camera_pitch := -0.13
var mouse_sensitivity := 0.0024
var camera_fov_setting := 82.0
var brightness_setting := 1.0
var master_volume := 0.82
var music_volume := 0.68
var effects_volume := 0.82
var ambience_volume := 0.72
var ambience_captions_enabled := true
var fullscreen_enabled := false
var window_resolution_index := 1
var post_processing_enabled := true
var aiming := false
var invert_mouse_y := false
var head_bob_enabled := true
var is_crouched := false
var is_hiding := false
var hide_spots: Array[Vector3] = []
var pause_tab := "controls"
var pause_slider := ""
var awaiting_rebind_action := ""
const REMAPPABLE_ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "jump", "crouch", "reload", "grenade", "interact"]
const DEFAULT_KEY_BINDINGS := {"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A, "move_right": KEY_D, "jump": KEY_SPACE, "crouch": KEY_SHIFT, "reload": KEY_R, "grenade": KEY_Q, "interact": KEY_E}
const ACTION_LABELS := {"move_forward": "AVANZAR", "move_back": "RETROCEDER", "move_left": "IZQUIERDA", "move_right": "DERECHA", "jump": "SALTAR", "crouch": "AGACHARSE", "reload": "RECARGAR", "grenade": "GRANADA", "interact": "INTERACTUAR"}
const WINDOW_RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
var player_shape: CollisionShape3D
var view_arms: Array[Node3D] = []
var gun_rest_position := Vector3(0.34, -0.58, -0.86)
var gun_aim_position := Vector3(0.06, -0.22, -0.54)
var gun_rest_scale := 0.69
var gun_aim_scale := 0.77
var player_health := 100.0
var shield := 100.0
var shield_recharge_delay := 0.0
var fire_cooldown := 0.0
var reload_timer := 0.0
var grenade_count := 3
var current_weapon := "TOMMY"
var magazine := 32
var reserve_ammo := 160
var boss_active := false
var boss_unlocked := true
var final_boss_sequence_active := false
var final_boss_sequence_phase := 0
var final_boss_sequence_timer := 0.0
var final_boss_node: CharacterBody3D
var final_boss_enemy: Dictionary = {}
var finale_machine: Node3D
var finale_flash: MeshInstance3D
var finale_impact_position := Vector3.ZERO
var finale_boss_hang_start := Vector3.ZERO
var finale_boss_hang_end := Vector3.ZERO
var finale_machine_start := Vector3.ZERO
var finale_machine_end := Vector3.ZERO
var finale_shake_time := 0.0
var finale_bridge_sections: Array[StaticBody3D] = []
var finale_bridge_destroyed := false
var finale_press_impacted := false
var finale_boss_spawn_id := ""
var game_result := ""
var shot_flash_timer := 0.0
var recoil := 0.0
var hit_feedback_timer := 0.0
var hit_feedback_kill := false
var enemy_focus: Dictionary = {}
var score := 0
var game_mode := "story"
var selected_mode := "story"
var level_index := 0
var level_name := "EL TALLER DE TINTA"
var level_objective := "DETÉN AL CAPATAZ DE PRENSA"
var puzzle_nodes: Array[Dictionary] = []
var puzzle_progress := 0
var puzzle_required := 3
var exit_position := Vector3.ZERO
var exit_unlocked := false
var survival_wave := 0
var parkour_reels := 0
var parkour_reel_nodes: Array[Node3D] = []
var parkour_start := Vector3(0.0, 0.08, 30.0)
var last_safe_position := Vector3(0.0, 0.08, 25.0)
var last_safe_yaw := 0.0
var footstep_timer := 0.0
var forward_tap_window := 0.0
var sprint_latched := false
var sfx_streams: Dictionary = {}
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_player_cursor := 0
var explosion_sfx_cooldown := 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 991047
	_configure_input()
	_build_materials()
	_build_environment()
	_build_player()
	_load_settings()
	_load_story_progress()
	_build_audio()
	_apply_audio_mix()
	_spawn_story_level_content(0)
	last_safe_position = player.global_position
	last_safe_yaw = camera_yaw
	_create_film_overlay()
	_apply_graphics_settings()
	_create_hud()
	_create_multiplayer_services()
	_apply_audio_mix()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_schedule_navigation_grid()


func _exit_tree() -> void:
	if is_instance_valid(ambience_player):
		ambience_player.stop()
		ambience_player.stream = null
	for player_audio in sfx_players:
		if is_instance_valid(player_audio):
			player_audio.stop()
			player_audio.stream = null
	if is_instance_valid(spatial_ambience):
		spatial_ambience.stop()
		spatial_ambience.stream = null
	for record in story_records:
		var record_player: AudioStreamPlayer3D = record.get("playback")
		if is_instance_valid(record_player):
			record_player.stop()
			record_player.stream = null
	for music_player in music_players:
		if is_instance_valid(music_player):
			music_player.stop()
			music_player.stream = null
	sfx_players.clear()
	sfx_streams.clear()
	music_players.clear()


func _configure_input() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("jump", KEY_SPACE)
	_add_key_action("crouch", KEY_SHIFT)
	_add_key_action("reload", KEY_R)
	_add_key_action("grenade", KEY_Q)
	_add_key_action("interact", KEY_E)
	_add_key_action("pause", KEY_ESCAPE)
	_add_mouse_action("fire", MOUSE_BUTTON_LEFT)
	_add_mouse_action("aim", MOUSE_BUTTON_RIGHT)
	_load_key_bindings()


func _load_key_bindings() -> void:
	var config := ConfigFile.new()
	if config.load("user://inkbound_settings.cfg") != OK:
		return
	var bindings: Dictionary = config.get_value("controls", "key_bindings", {})
	for action in REMAPPABLE_ACTIONS:
		var keycode := int(bindings.get(action, -1))
		if keycode > 0:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_erase_events(action)
			InputMap.action_add_event(action, event)


func _key_for_action(action: String) -> int:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return int(event.physical_keycode)
	return 0


func _begin_rebind(action: String) -> void:
	if REMAPPABLE_ACTIONS.has(action):
		awaiting_rebind_action = action


func _apply_key_rebind(action: String, keycode: int) -> void:
	if not REMAPPABLE_ACTIONS.has(action) or keycode <= 0:
		return
	var previous_key := _key_for_action(action)
	var conflicting_action := ""
	for candidate in REMAPPABLE_ACTIONS:
		if candidate != action and _key_for_action(candidate) == keycode:
			conflicting_action = candidate
			break
	var new_event := InputEventKey.new()
	new_event.physical_keycode = keycode
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, new_event)
	if not conflicting_action.is_empty():
		var swapped_event := InputEventKey.new()
		swapped_event.physical_keycode = previous_key
		InputMap.action_erase_events(conflicting_action)
		InputMap.action_add_event(conflicting_action, swapped_event)
	awaiting_rebind_action = ""
	_save_settings()


func _reset_key_bindings() -> void:
	awaiting_rebind_action = ""
	for action in REMAPPABLE_ACTIONS:
		var event := InputEventKey.new()
		event.physical_keycode = int(DEFAULT_KEY_BINDINGS[action])
		InputMap.action_erase_events(action)
		InputMap.action_add_event(action, event)
	_save_settings()


func _add_key_action(action: StringName, keycode: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	InputMap.action_add_event(action, event)


func _add_mouse_action(action: StringName, button: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventMouseButton.new()
	event.button_index = button
	InputMap.action_add_event(action, event)


func _build_materials() -> void:
	var ink_shader := load("res://shaders/ink_toon.gdshader") as Shader
	tone_material = ShaderMaterial.new()
	tone_material.shader = ink_shader
	outline_material = ShaderMaterial.new()
	outline_material.shader = load("res://shaders/ink_outline.gdshader") as Shader
	var ground := _ink_material(Color(0.40, 0.35, 0.27), Color(0.07, 0.055, 0.043), 0.46)
	var wall := _ink_material(Color(0.57, 0.49, 0.37), Color(0.09, 0.075, 0.059), 0.26)
	var cream := _ink_material(PAPER, Color(0.10, 0.085, 0.067), 0.12)
	var ivory := _ink_material(PAPER_LIGHT, Color(0.13, 0.10, 0.075), 0.10)
	var dark := _ink_material(CHARCOAL, Color(0.012, 0.010, 0.009), 0.18)
	var rust := _ink_material(RUST, Color(0.055, 0.045, 0.032), 0.25)
	material_cache["ground"] = ground
	material_cache["wall"] = wall
	material_cache["cream"] = cream
	material_cache["ivory"] = ivory
	material_cache["paper"] = _ink_material(Color(0.88, 0.82, 0.69), Color(0.17, 0.13, 0.09), 0.07)
	material_cache["dark"] = dark
	material_cache["rust"] = rust
	material_cache["ink"] = _ink_material(INK, Color(0.004, 0.003, 0.002), 0.02)
	material_cache["eye"] = _emissive_material(Color(0.93, 0.76, 0.40), 0.32)
	material_cache["lamp"] = _emissive_material(Color(1.0, 0.67, 0.30), 1.2)
	material_cache["cold_lamp"] = _emissive_material(Color(0.64, 0.84, 0.77), 0.8)
	material_cache["red_lamp"] = _emissive_material(Color(0.85, 0.20, 0.12), 1.0)
	var liquid_material := ShaderMaterial.new()
	liquid_material.shader = load("res://shaders/ink_liquid.gdshader") as Shader
	liquid_material.set_shader_parameter("ink_color", Color(0.022, 0.016, 0.012, 1.0))
	material_cache["ink_liquid"] = liquid_material


func _ink_material(base: Color, ink_color: Color, stain: float) -> ShaderMaterial:
	var key := base.to_html(false) + ink_color.to_html(false) + str(stain)
	if material_cache.has(key):
		return material_cache[key]
	var material := ShaderMaterial.new()
	material.shader = tone_material.shader
	material.set_shader_parameter("base_color", base)
	material.set_shader_parameter("ink_color", ink_color)
	material.set_shader_parameter("stain_strength", stain)
	material.set_shader_parameter("grain_scale", 44.0)
	material_cache[key] = material
	return material


func _emissive_material(color: Color, strength: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = strength
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _build_environment() -> void:
	world_root = Node3D.new()
	world_root.name = "InkworksSet"
	add_child(world_root)
	world_environment = WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.10, 0.085, 0.067)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.67, 0.56, 0.42)
	environment.ambient_light_energy = 0.56
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.37, 0.31, 0.23)
	environment.fog_density = 0.012
	environment.glow_enabled = true
	environment.glow_intensity = 0.38
	environment.glow_strength = 0.62
	world_environment.environment = environment
	add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.name = "LateShowKeyLight"
	sun.rotation = Vector3(deg_to_rad(-53.0), deg_to_rad(-27.0), deg_to_rad(7.0))
	sun.light_color = Color(1.0, 0.77, 0.48)
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(deg_to_rad(-18.0), deg_to_rad(152.0), 0.0)
	fill.light_color = Color(0.48, 0.62, 0.61)
	fill.light_energy = 0.24
	add_child(fill)
	_create_inkworks_world()


func _create_inkworks_world() -> void:
	_create_static_box("ConcreteStage", Vector3(0.0, -0.3, 0.0), Vector3(78.0, 0.6, 82.0), material_cache["ground"], true)
	_create_static_box("Inkworks Ceiling", Vector3(0.0, 16.0, 0.0), Vector3(78.0, 0.8, 82.0), material_cache["dark"], true)
	for beam_z in range(-36, 37, 12):
		_create_mesh(world_root, BoxMesh.new(), Vector3(0.0, 15.45, float(beam_z)), Vector3(77.0, 0.28, 0.42), material_cache["rust"], false)
	_create_room_walls()
	_create_main_gate()
	exit_position = Vector3(0.0, 0.0, -34.0)
	_create_progress_gate(exit_position, 15.0, 7.2, "SALIDA / LABERINTO")
	_create_level_exit_marker(exit_position, "SALIDA / LABERINTO")
	_create_side_rooms()
	_create_stairs_and_loft()
	_create_hide_lockers()
	_create_press_machines()
	_create_pipes()
	_create_ink_pools()
	_create_scatter_props()
	_create_stage_lights()
	_create_world_wayfinding()
	_create_story_records()


func _create_world_wayfinding() -> void:
	for sign_data in [
		{"pos": Vector3(-34.0, 2.8, 31.0), "text": "ARCHIVO / 01"},
		{"pos": Vector3(34.0, 2.8, -4.0), "text": "UTILERIA / 02"},
		{"pos": Vector3(0.0, 2.8, -37.6), "text": "FONDO DE ESCENA"}
	]:
		var sign := Label3D.new()
		sign.text = sign_data["text"]
		sign.position = sign_data["pos"]
		sign.font_size = 30
		sign.pixel_size = 0.004
		sign.modulate = Color(0.86, 0.72, 0.49)
		world_root.add_child(sign)
	for i in range(8):
		var z := 31.0 - float(i) * 8.5
		_create_mesh(world_root, BoxMesh.new(), Vector3(0.0, 0.06, z), Vector3(0.42, 0.035, 1.8), material_cache["lamp"] if i % 2 == 0 else material_cache["rust"], false)


func _build_audio() -> void:
	for sound_name in ["shot", "shot_tommy", "shot_riveter", "shot_inksprayer", "shot_spoolrifle", "shot_papermaker", "shot_inkshot", "reload", "pickup", "puzzle", "error", "explosion", "footstep", "ambience", "distant_press", "ink_whisper", "music_calm", "music_tension", "record_sereno", "record_press", "record_vesper"]:
		var stream := load("res://assets/audio/" + sound_name + ".wav") as AudioStreamWAV
		if stream != null:
			stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
			sfx_streams[sound_name] = stream
	ambience_player = AudioStreamPlayer.new()
	ambience_player.name = "InkworksAmbience"
	ambience_player.stream = sfx_streams.get("ambience")
	ambience_player.volume_db = -22.0 + linear_to_db(maxf(ambience_volume, 0.001))
	if ambience_player.stream != null:
		(ambience_player.stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(ambience_player.stream as AudioStreamWAV).loop_begin = 0
		(ambience_player.stream as AudioStreamWAV).loop_end = (ambience_player.stream as AudioStreamWAV).data.size() / 2
	add_child(ambience_player)
	if ambience_player.stream != null:
		ambience_player.play()
	for i in range(6):
		var player_audio := AudioStreamPlayer.new()
		player_audio.name = "SfxVoice_%02d" % i
		add_child(player_audio)
		sfx_players.append(player_audio)
	for record in story_records:
		var record_player: AudioStreamPlayer3D = record["playback"]
		var record_data: Dictionary = record["data"]
		record_player.stream = sfx_streams.get(str(record_data["audio"]))
		record_player.volume_db = -7.0 + linear_to_db(maxf(effects_volume, 0.001))
	for music_name in ["music_calm", "music_tension"]:
		var music_stream := sfx_streams.get(music_name) as AudioStreamWAV
		if music_stream == null:
			continue
		music_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		music_stream.loop_begin = 0
		music_stream.loop_end = music_stream.data.size() / 4
		var music_player := AudioStreamPlayer.new()
		music_player.name = music_name.capitalize()
		music_player.stream = music_stream
		music_player.volume_db = -60.0
		add_child(music_player)
		music_players.append(music_player)
	spatial_ambience = AudioStreamPlayer3D.new()
	spatial_ambience.name = "DistantWorkshopEvents"
	spatial_ambience.unit_size = 7.0
	spatial_ambience.max_distance = 48.0
	spatial_ambience.volume_db = -15.0
	spatial_ambience.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(spatial_ambience)
	ambient_event_timer = rng.randf_range(11.0, 19.0)


func _start_dynamic_music() -> void:
	music_intensity = 0.0
	for music_player in music_players:
		if music_player.stream != null and not music_player.playing:
			music_player.play()


func _update_dynamic_music(delta: float) -> void:
	if music_players.size() < 2:
		return
	var target_intensity := 0.0
	if boss_active:
		target_intensity = 0.92
	for enemy in enemies:
		if not is_instance_valid(enemy["node"]):
			continue
		var distance: float = player.global_position.distance_to(enemy["node"].global_position)
		if str(enemy["ai_state"]) == "engage" and distance < 28.0:
			target_intensity = maxf(target_intensity, 0.68 if enemy["kind"] == "press_warden" else 0.48)
		elif float(enemy["search_timer"]) > 0.0 and distance < 18.0:
			target_intensity = maxf(target_intensity, 0.22)
	if player_health < 35.0:
		target_intensity = maxf(target_intensity, 0.36)
	music_intensity = move_toward(music_intensity, target_intensity, delta * 0.20)
	var calm_weight := lerpf(0.42, 0.10, music_intensity)
	var danger_weight := lerpf(0.001, 0.46, music_intensity)
	music_players[0].volume_db = -10.0 + linear_to_db(maxf(0.001, calm_weight)) + linear_to_db(maxf(music_volume, 0.001))
	music_players[1].volume_db = -11.0 + linear_to_db(maxf(0.001, danger_weight)) + linear_to_db(maxf(music_volume, 0.001))


func _load_story_progress() -> void:
	var config := ConfigFile.new()
	if config.load("user://inkbound_progress.cfg") == OK:
		var saved_ids: PackedStringArray = config.get_value("story", "records", PackedStringArray())
		for record_id in saved_ids:
			collected_record_ids[record_id] = true
		has_saved_story = bool(config.get_value("story", "has_checkpoint", false))
		saved_story_completed = bool(config.get_value("story", "completed", false))
		saved_story_level = clampi(int(config.get_value("story", "checkpoint_level", 0)), 0, 2)
		var checkpoint_value: Variant = config.get_value("story", "checkpoint_state", {})
		saved_checkpoint_state = checkpoint_value if checkpoint_value is Dictionary else {}
		for enemy_id in config.get_value("story", "defeated_enemies", PackedStringArray()):
			story_defeated_enemy_ids[str(enemy_id)] = true
		for pickup_id in config.get_value("story", "collected_pickups", PackedStringArray()):
			story_collected_pickup_ids[str(pickup_id)] = true
		for supply_id in config.get_value("story", "collected_supplies", PackedStringArray()):
			story_collected_supply_ids[str(supply_id)] = true
	_refresh_story_record_markers()


func _save_story_progress() -> void:
	var config := ConfigFile.new()
	config.load("user://inkbound_progress.cfg")
	var saved_ids := PackedStringArray()
	for record_id in collected_record_ids:
		saved_ids.append(str(record_id))
	config.set_value("story", "records", saved_ids)
	config.set_value("story", "has_checkpoint", has_saved_story)
	config.set_value("story", "completed", saved_story_completed)
	config.set_value("story", "checkpoint_level", saved_story_level)
	var defeated_ids := PackedStringArray()
	for enemy_id in story_defeated_enemy_ids:
		defeated_ids.append(str(enemy_id))
	config.set_value("story", "defeated_enemies", defeated_ids)
	var collected_pickup_ids := PackedStringArray()
	for pickup_id in story_collected_pickup_ids:
		collected_pickup_ids.append(str(pickup_id))
	config.set_value("story", "collected_pickups", collected_pickup_ids)
	var collected_supply_ids := PackedStringArray()
	for supply_id in story_collected_supply_ids:
		collected_supply_ids.append(str(supply_id))
	config.set_value("story", "collected_supplies", collected_supply_ids)
	if game_mode == "story" and is_instance_valid(player) and is_instance_valid(world_root):
		saved_checkpoint_state = {
			"position": player.global_position,
			"yaw": camera_yaw,
			"pitch": camera_pitch,
			"health": player_health,
			"shield": shield,
			"weapon": current_weapon,
			"magazine": magazine,
			"reserve": reserve_ammo,
			"grenades": grenade_count,
			"puzzle_progress": puzzle_progress,
			"repaired_machines": repaired_machines,
			"has_service_wrench": has_service_wrench,
			"tool_cache_unlocked": tool_cache_unlocked,
			"boss_unlocked": boss_unlocked,
			"boss_active": boss_active,
			"exit_unlocked": exit_unlocked,
			"finale_bridge_destroyed": finale_bridge_destroyed,
			"finale_press_impacted": finale_press_impacted,
			"final_boss_position": final_boss_node.global_position if is_instance_valid(final_boss_node) else Vector3.ZERO
		}
		var door_snapshots: Array[Dictionary] = []
		for door in doors:
			door_snapshots.append({"label": str(door["label"]), "open": bool(door["open"]), "angle": float(door["angle"])})
		saved_checkpoint_state["doors"] = door_snapshots
		var enemy_snapshots: Array[Dictionary] = []
		for enemy in enemies:
			var enemy_node: CharacterBody3D = enemy["node"]
			if not is_instance_valid(enemy_node):
				continue
			enemy_snapshots.append({
				"id": str(enemy["spawn_id"]),
				"position": enemy_node.global_position,
				"health": float(enemy["health"]),
				"shield": float(enemy["shield"]),
				"phase": float(enemy["phase"]),
				"fire": float(enemy["fire"]),
				"last_seen": enemy["last_seen"],
				"search_timer": float(enemy["search_timer"]),
				"ai_state": str(enemy["ai_state"])
			})
		saved_checkpoint_state["enemies"] = enemy_snapshots
		config.set_value("story", "checkpoint_state", saved_checkpoint_state)
	config.save("user://inkbound_progress.cfg")
	_refresh_story_record_markers()
	checkpoint_autosave_timer = 15.0


func _restore_story_checkpoint() -> void:
	if saved_checkpoint_state.is_empty():
		return
	var checkpoint: Dictionary = saved_checkpoint_state
	var saved_weapon := str(checkpoint.get("weapon", "TOMMY"))
	if WEAPONS.has(saved_weapon):
		current_weapon = saved_weapon
		magazine = clampi(int(checkpoint.get("magazine", WEAPONS[saved_weapon]["mag"])), 0, int(WEAPONS[saved_weapon]["mag"]))
		reserve_ammo = maxi(0, int(checkpoint.get("reserve", WEAPONS[saved_weapon]["reserve"])))
		_rebuild_weapon_model()
	player.global_position = checkpoint.get("position", parkour_start)
	player.velocity = Vector3.ZERO
	camera_yaw = float(checkpoint.get("yaw", 0.0))
	camera_pitch = float(checkpoint.get("pitch", -0.08))
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)
	player_health = clampf(float(checkpoint.get("health", 100.0)), 1.0, 100.0)
	shield = clampf(float(checkpoint.get("shield", 100.0)), 0.0, 100.0)
	grenade_count = maxi(0, int(checkpoint.get("grenades", 3)))
	puzzle_progress = clampi(int(checkpoint.get("puzzle_progress", 0)), 0, puzzle_required)
	repaired_machines = clampi(int(checkpoint.get("repaired_machines", 0)), 0, 2)
	has_service_wrench = bool(checkpoint.get("has_service_wrench", false))
	tool_cache_unlocked = false
	for tool in field_tools:
		if has_service_wrench and is_instance_valid(tool["node"]):
			tool["node"].queue_free()
	if has_service_wrench:
		field_tools.clear()
	for target in tool_targets:
		if int(target["index"]) < repaired_machines:
			target["repaired"] = true
			if is_instance_valid(target["indicator"]):
				target["indicator"].material_override = material_cache["lamp"]
			if is_instance_valid(target["valve"]):
				target["valve"].rotate_z(PI * 1.5)
	if bool(checkpoint.get("tool_cache_unlocked", false)):
		_unlock_tool_cache()
	boss_unlocked = bool(checkpoint.get("boss_unlocked", boss_unlocked))
	boss_active = bool(checkpoint.get("boss_active", false))
	if boss_active:
		for enemy in enemies:
			if enemy["kind"] == "press_warden":
				enemy["node"].visible = true
				enemy["node"].collision_layer = 2
				enemy["node"].set_meta("sleeping_boss", false)
	exit_unlocked = bool(checkpoint.get("exit_unlocked", false))
	for puzzle in puzzle_nodes:
		var completed := int(puzzle["index"]) < puzzle_progress
		puzzle["activated"] = completed
		puzzle["node"].scale = Vector3.ONE * (1.08 if completed else 1.0)
	for saved_door in checkpoint.get("doors", []):
		for door in doors:
			if str(door["label"]) != str(saved_door.get("label", "")):
				continue
			door["open"] = bool(saved_door.get("open", false))
			door["angle"] = float(saved_door.get("angle", 0.0))
			door["node"].rotation.y = door["angle"]
			_set_door_collision(door)
			break
	for saved_enemy in checkpoint.get("enemies", []):
		for enemy in enemies:
			if str(enemy["spawn_id"]) != str(saved_enemy.get("id", "")):
				continue
			var enemy_node: CharacterBody3D = enemy["node"]
			enemy_node.global_position = saved_enemy.get("position", enemy_node.global_position)
			enemy_node.velocity = Vector3.ZERO
			enemy["health"] = clampf(float(saved_enemy.get("health", enemy["health"])), 1.0, float(enemy["max_health"]))
			enemy["shield"] = clampf(float(saved_enemy.get("shield", enemy["shield"])), 0.0, float(enemy["max_shield"]))
			enemy["phase"] = float(saved_enemy.get("phase", enemy["phase"]))
			enemy["fire"] = maxf(0.0, float(saved_enemy.get("fire", enemy["fire"])))
			enemy["last_seen"] = saved_enemy.get("last_seen", enemy["last_seen"])
			enemy["search_timer"] = maxf(0.0, float(saved_enemy.get("search_timer", enemy["search_timer"])))
			enemy["ai_state"] = str(saved_enemy.get("ai_state", enemy["ai_state"]))
			_update_enemy_health_display(enemy)
			break
	if puzzle_progress >= puzzle_required:
		if level_index == 2:
			level_objective = "CARRETES LISTOS: DERROTA AL CAPATAZ"
		else:
			level_objective = "CARRETES LISTOS: AVANZA POR LA PUERTA"
	elif puzzle_progress > 0:
		level_objective = "CARRETE %d DE %d: BUSCA EL SIGUIENTE" % [puzzle_progress + 1, puzzle_required]
	if level_index == 2 and bool(checkpoint.get("finale_bridge_destroyed", false)):
		finale_bridge_destroyed = true
		_break_finale_bridge()
		for section in finale_bridge_sections:
			if is_instance_valid(section):
				section.position.y = -22.0
		level_objective = "CRUZA EL PUENTE DAÑADO Y ALCANZA EL PORTAL"
	elif level_index == 2 and bool(checkpoint.get("finale_press_impacted", false)):
		finale_press_impacted = true
		exit_unlocked = true
		level_objective = "CRUZA TODO EL PUENTE; LLEGANDO AL OTRO LADO SE DERRUMBARA"
		for i in range(enemies.size() - 1, -1, -1):
			if enemies[i]["kind"] != "press_warden":
				continue
			final_boss_enemy = enemies[i]
			final_boss_node = final_boss_enemy["node"]
			finale_boss_spawn_id = str(final_boss_enemy["spawn_id"])
			final_boss_node.global_position = checkpoint.get("final_boss_position", Vector3(0.0, 0.0, -49.0))
			final_boss_node.collision_layer = 0
			final_boss_node.collision_mask = 0
			final_boss_enemy["bar"].visible = false
			final_boss_enemy["visual"].rotation = Vector3.ZERO
			enemies.remove_at(i)
			if is_instance_valid(finale_machine):
				finale_machine.global_position = final_boss_node.global_position + Vector3(0.0, 2.5, 0.0)
			break


func _refresh_story_record_markers() -> void:
	for record in story_records:
		var indicator: MeshInstance3D = record["status_light"]
		if is_instance_valid(indicator):
			var record_data: Dictionary = record.get("data", {})
			var record_id := str(record_data.get("id", ""))
			if record_id.is_empty():
				continue
			indicator.material_override = material_cache["lamp"] if collected_record_ids.has(record_id) else material_cache["red_lamp"]


func _create_story_records() -> void:
	story_records.clear()
	var entries := [
		{
			"id": "shift_log_01",
			"title": "REGISTRO DE TURNO / SERENO",
			"body": "La mezcla negra volvió a reaccionar con el sonido.\n\nAlguien silbó desde la prensa detenida; el taller\ncontestó desde un altavoz que no está conectado.\n\nDejé la lámpara encendida. No pienso bajar solo.",
			"audio": "record_sereno",
			"position": Vector3(-16.0, 0.0, 20.4)
		},
		{
			"id": "maintenance_log_03",
			"title": "MANTENIMIENTO / PRENSA 03",
			"body": "El rodillo imprime una figura que nadie dibujó.\n\nCada copia cambia un detalle: primero los ojos,\ndespués la postura, al final el uniforme. La tinta\nse seca si la máquina pierde presión.",
			"audio": "record_press",
			"position": Vector3(17.0, 0.0, -13.3)
		},
		{
			"id": "vesper_transcript_01",
			"title": "TRANSCRIPCIÓN / VESPER",
			"body": "Técnico: ¿Quién te enseñó ese nombre?\nVoz: Estaba escrito detrás del telón.\nTécnico: No hay nada detrás del telón.\n\n[La grabación continúa durante 11 segundos.\nSe oyen tres golpes desde el otro lado.]",
			"audio": "record_vesper",
			"position": Vector3(18.4, 0.0, -1.2)
		}
	]
	for entry in entries:
		var terminal := Node3D.new()
		terminal.name = "StoryRecord_" + str(entry["id"])
		terminal.position = entry["position"]
		world_root.add_child(terminal)
		_create_mesh(terminal, BoxMesh.new(), Vector3(0.0, 0.48, 0.0), Vector3(0.52, 0.96, 0.42), material_cache["dark"], true)
		_create_mesh(terminal, BoxMesh.new(), Vector3(0.0, 0.14, -0.02), Vector3(0.68, 0.10, 0.54), material_cache["rust"], true)
		var screen_material := _emissive_material(Color(0.84, 0.47, 0.21), 0.58)
		var screen := _create_mesh(terminal, BoxMesh.new(), Vector3(0.0, 0.83, -0.22), Vector3(0.40, 0.30, 0.05), screen_material, false)
		var status_light := _create_mesh(terminal, SphereMesh.new(), Vector3(0.0, 1.09, -0.22), Vector3(0.07, 0.07, 0.035), material_cache["cold_lamp"], false)
		var label := Label3D.new()
		label.text = "E  /  ARCHIVO"
		label.position = Vector3(0.0, 1.28, -0.24)
		label.font_size = 14
		label.pixel_size = 0.005
		label.modulate = Color(0.90, 0.76, 0.54)
		terminal.add_child(label)
		var playback := AudioStreamPlayer3D.new()
		playback.name = "TapePlayback"
		playback.stream = sfx_streams.get(str(entry["audio"]))
		playback.unit_size = 5.0
		playback.max_distance = 20.0
		playback.volume_db = -7.0 + linear_to_db(maxf(effects_volume, 0.001))
		playback.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		terminal.add_child(playback)
		story_records.append({"node": terminal, "data": entry, "screen": screen, "status_light": status_light, "playback": playback})


func _play_sfx(sound_name: String, volume_db: float = -4.0, pitch: float = 1.0) -> void:
	if not sfx_streams.has(sound_name) or sfx_players.is_empty():
		return
	if sound_name == "explosion":
		if explosion_sfx_cooldown > 0.0:
			return
		# Reuse one explosion cue at a time so simultaneous grenades cannot stack it.
		for voice in sfx_players:
			if voice.stream == sfx_streams[sound_name]:
				voice.stop()
		var explosion_stream := sfx_streams[sound_name] as AudioStreamWAV
		explosion_sfx_cooldown = maxf(0.8, explosion_stream.get_length())
	var audio_player := sfx_players[sfx_player_cursor]
	sfx_player_cursor = (sfx_player_cursor + 1) % sfx_players.size()
	audio_player.stop()
	audio_player.stream = sfx_streams[sound_name]
	audio_player.volume_db = volume_db + linear_to_db(maxf(effects_volume, 0.001))
	audio_player.pitch_scale = pitch
	audio_player.play()


func _spawn_story_level_content(index: int) -> void:
	level_index = index
	game_mode = "story"
	boss_active = false
	if index == 0:
		level_name = "EL TALLER DE TINTA"
		level_objective = "DETÉN AL CAPATAZ DE PRENSA"
		_spawn_enemy("smudge", Vector3(-5.5, 0.0, 12.0))
		_spawn_enemy("smudge", Vector3(6.0, 0.0, -3.0))
		_spawn_enemy("inkguard", Vector3(-8.0, 0.0, -12.0))
		_spawn_enemy("brute", Vector3(8.0, 0.0, -18.0))
		_spawn_enemy("press_warden", Vector3(0.0, 0.0, -31.0))
		_add_pickup("RIVETER", Vector3(-4.5, 0.1, 9.0))
		_add_pickup("INKSPRAYER", Vector3(4.7, 0.1, -4.0))
		_add_pickup("SPOOLRIFLE", Vector3(-24.0, 0.1, -20.0))
		_add_pickup("INKSHOT", Vector3(24.0, 0.1, 8.0))
	elif index == 1:
		level_name = "EL LABERINTO DE PAPEL"
		level_objective = "RECORRE EL LABERINTO Y ACTIVA CINCO CARRETES"
		_spawn_enemy("smudge", Vector3(-14.0, 0.0, 14.0))
		_spawn_enemy("inkguard", Vector3(14.0, 0.0, 0.0))
		_spawn_enemy("brute", Vector3(0.0, 0.0, -14.0))
		_add_pickup("PAPERMAKER", Vector3(-21.0, 0.1, 21.0))
		_add_pickup("SPOOLRIFLE", Vector3(21.0, 0.1, -21.0))
	else:
		level_name = "EL TEATRO DE LOS MECANISMOS"
		level_objective = "SUPERA LOS PASILLOS Y ACTIVA CINCO CARRETES"
		_spawn_enemy("smudge", Vector3(-20.0, 0.0, 2.0))
		_spawn_enemy("inkguard", Vector3(20.0, 0.0, -7.0))
		_spawn_enemy("brute", Vector3(16.0, 0.0, -26.0))
		_spawn_enemy("press_warden", Vector3(0.0, 0.0, -36.5))
		_add_pickup("PAPERMAKER", Vector3(-25.0, 0.1, 10.0))
		_add_pickup("INKSHOT", Vector3(24.0, 0.1, -17.0))


func _load_campaign_level(index: int, requested_mode: String = "story") -> void:
	persistent_story_spawn_enabled = requested_mode == "story"
	_schedule_navigation_grid()
	for record in story_records:
		if is_instance_valid(record["playback"]):
			record["playback"].stop()
			record["playback"].stream = null
	if world_root != null and is_instance_valid(world_root):
		world_root.queue_free()
	flicker_lights.clear()
	for player_audio in sfx_players:
		player_audio.stop()
	enemies.clear()
	shots.clear()
	grenades.clear()
	ink_particles.clear()
	pickups.clear()
	supply_pickups.clear()
	story_records.clear()
	active_story_record.clear()
	hide_spots.clear()
	parkour_reel_nodes.clear()
	puzzle_nodes.clear()
	puzzle_required = 5 if index == 1 or index == 2 else 3
	field_tools.clear()
	tool_targets.clear()
	doors.clear()
	has_service_wrench = false
	repaired_machines = 0
	tool_cache_unlocked = false
	puzzle_progress = 0
	loot_feedback = ""
	loot_feedback_timer = 0.0
	exit_unlocked = false
	boss_active = false
	boss_unlocked = index != 2
	level_gate = null
	level_gate_label = null
	level_gate_indicator = null
	level_portal_surface = null
	level_portal_area = null
	level_gate_height = 0.0
	level_gate_base_y = 0.0
	gate_open_progress = 0.0
	final_boss_sequence_active = false
	final_boss_sequence_phase = 0
	final_boss_sequence_timer = 0.0
	final_boss_node = null
	final_boss_enemy.clear()
	finale_machine = null
	finale_flash = null
	finale_boss_hang_start = Vector3.ZERO
	finale_boss_hang_end = Vector3.ZERO
	finale_shake_time = 0.0
	finale_bridge_sections.clear()
	finale_bridge_destroyed = false
	finale_press_impacted = false
	finale_boss_spawn_id = ""
	is_hiding = false
	is_crouched = false
	world_root = Node3D.new()
	world_root.name = "World_%02d" % (index + 1)
	add_child(world_root)
	if index == 0:
		_create_inkworks_world()
		parkour_start = Vector3(0.0, 0.08, 25.0)
	elif index == 1:
		_create_maze_world()
		parkour_start = Vector3(0.0, 0.08, 35.0)
	else:
		_create_theatre_world(requested_mode)
		parkour_start = Vector3(0.0, 0.08, 31.0)
	player.global_position = parkour_start
	player.velocity = Vector3.ZERO
	camera_yaw = 0.0
	camera_pitch = -0.08
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)
	var player_capsule := player_shape.shape as CapsuleShape3D
	player_capsule.height = 1.82
	player_shape.position.y = 0.91
	camera_pivot.position.y = 1.60
	player_health = 100.0
	shield = 100.0
	_spawn_story_level_content(index)
	game_mode = requested_mode
	if game_mode == "story":
		has_saved_story = true
		saved_story_level = index
		saved_story_completed = false
		if pending_checkpoint_restore:
			_restore_story_checkpoint()
			pending_checkpoint_restore = false
		else:
			_save_story_progress()
	if requested_mode != "story":
		exit_unlocked = true
	if requested_mode == "parkour":
		for enemy in enemies:
			enemy["node"].queue_free()
		enemies.clear()
		level_name = "DESAFIO: TEATRO DE LOS MECANISMOS"
		level_objective = "RECOGE LOS CINCO CARRETES DE LA ESCENA"
		parkour_reels = 0
	elif requested_mode == "survival":
		for enemy in enemies:
			enemy["node"].queue_free()
		enemies.clear()
		for pickup in pickups:
			pickup["node"].queue_free()
		pickups.clear()
		level_name = "SUPERVIVENCIA: TURNO DE NOCHE"
		level_objective = "SOBREVIVE A LAS OLEADAS DE TINTA"
	_play_sfx("puzzle", -7.0, 0.72)
	if requested_mode == "survival":
		survival_wave = 0
		_spawn_survival_wave()
	last_safe_position = player.global_position
	last_safe_yaw = camera_yaw


func _create_maze_world() -> void:
	var environment := world_environment.environment
	environment.background_color = Color(0.08, 0.085, 0.10)
	environment.fog_light_color = Color(0.23, 0.25, 0.31)
	environment.fog_density = 0.018
	var cells := 11
	var spacing := 7.0
	var half := float(cells) * spacing * 0.5
	var maze_span := float(cells) * spacing
	_create_static_box("Paper Maze Floor", Vector3(0.0, -0.3, 0.0), Vector3(maze_span + 20.0, 0.6, maze_span + 20.0), material_cache["ground"], true)
	_create_static_box("Paper Maze Ceiling", Vector3(0.0, 18.5, 0.0), Vector3(maze_span + 20.0, 0.8, maze_span + 20.0), material_cache["dark"], true)
	for beam_axis in [-1.0, 1.0]:
		_create_mesh(world_root, BoxMesh.new(), Vector3(beam_axis * (half + 8.0), 17.92, 0.0), Vector3(0.42, 0.26, maze_span + 18.0), material_cache["rust"], false)
	var visited: Array[bool] = []
	visited.resize(cells * cells)
	visited.fill(false)
	var passages: Dictionary = {}
	var stack: Array[int] = [cells * (cells - 1) + (cells >> 1)]
	visited[stack[0]] = true
	var directions := [Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1)]
	while not stack.is_empty():
		var current: int = stack.back()
		var row := int(current / cells)
		var column := current % cells
		var choices: Array[Vector2i] = []
		for direction in directions:
			var nr: int = row + direction.x
			var nc: int = column + direction.y
			if nr >= 0 and nr < cells and nc >= 0 and nc < cells and not visited[nr * cells + nc]:
				choices.append(direction)
		if choices.is_empty():
			stack.pop_back()
			continue
		choices.shuffle()
		var step: Vector2i = choices[0]
		var next_row := row + step.x
		var next_column := column + step.y
		var next_cell := next_row * cells + next_column
		var edge_a := mini(current, next_cell)
		var edge_b := maxi(current, next_cell)
		passages[str(edge_a) + ":" + str(edge_b)] = true
		visited[next_cell] = true
		stack.append(next_cell)
	var maze_wall: Material = material_cache["dark"]
	for row in range(cells):
		for column in range(cells - 1):
			var a := row * cells + column
			var b := a + 1
			if not passages.has(str(a) + ":" + str(b)):
				var wall_x := -half + float(column + 1) * spacing
				var wall_z := -half + (float(row) + 0.5) * spacing
				_create_static_box("Maze Vertical Fold", Vector3(wall_x, 1.75, wall_z), Vector3(0.28, 3.5, spacing), maze_wall, true)
	for row in range(cells - 1):
		for column in range(cells):
			var a := row * cells + column
			var b := a + cells
			if not passages.has(str(a) + ":" + str(b)):
				var wall_x := -half + (float(column) + 0.5) * spacing
				var wall_z := -half + float(row + 1) * spacing
				_create_static_box("Maze Horizontal Fold", Vector3(wall_x, 1.75, wall_z), Vector3(spacing, 3.5, 0.28), maze_wall, true)
	for side in [-1.0, 1.0]:
		_create_static_box("Maze Outer Wall", Vector3(side * (half + 1.0), 2.0, 0.0), Vector3(2.0, 4.0, maze_span + 2.0), material_cache["wall"], true)
	var gate_segment := (maze_span - 8.0) * 0.5
	var gate_center := gate_segment * 0.5 + 4.0
	for side in [-1.0, 1.0]:
		for gate_z in [half + 1.0, -half - 1.0]:
			_create_static_box("Maze Gate Wing", Vector3(side * gate_center, 2.0, gate_z), Vector3(gate_segment, 4.0, 2.0), material_cache["wall"], true)
	_add_pipe(Vector3(-half + 2.0, 3.8, 0.0), Vector3(half - 2.0, 3.8, 0.0), 0.12, material_cache["rust"])
	var start_cell := cells * (cells - 1) + (cells >> 1)
	var goal_cell := cells >> 1
	var queue: Array[int] = [start_cell]
	var parent: Dictionary = {start_cell: -1}
	var head := 0
	while head < queue.size():
		var cell_id: int = queue[head]
		head += 1
		var r := int(cell_id / cells)
		var c := cell_id % cells
		for direction in directions:
			var nr: int = r + direction.x
			var nc: int = c + direction.y
			if nr < 0 or nr >= cells or nc < 0 or nc >= cells:
				continue
			var next_id: int = nr * cells + nc
			var low := mini(cell_id, next_id)
			var high := maxi(cell_id, next_id)
			if passages.has(str(low) + ":" + str(high)) and not parent.has(next_id):
				parent[next_id] = cell_id
				queue.append(next_id)
	var route: Array[int] = []
	var cursor := goal_cell
	while cursor >= 0 and parent.has(cursor):
		route.push_front(cursor)
		cursor = int(parent[cursor])
	for puzzle_index in range(puzzle_required):
		var route_index := int(clampf(float(route.size() - 1) * float(puzzle_index + 1) / float(puzzle_required + 1), 1.0, float(route.size() - 2)))
		var route_cell: int = route[route_index]
		var r := int(route_cell / cells)
		var c := route_cell % cells
		var console_pos := Vector3(-half + (float(c) + 0.5) * spacing, 0.0, -half + (float(r) + 0.5) * spacing)
		_create_puzzle_console(puzzle_index, console_pos)
	exit_position = Vector3(0.0, 0.0, -half - 4.5)
	_create_progress_gate(Vector3(0.0, 0.0, -half - 1.0), 8.6, 3.6, "SALIDA / TEATRO")
	_create_level_exit_marker(exit_position, "SALIDA / TEATRO")
	for i in range(12):
		var x := rng.randf_range(-32.0, 32.0)
		var z := rng.randf_range(-32.0, 32.0)
		if absf(x) > 22.0 or absf(z) > 22.0:
			_add_ink_puddle(Vector3(x, 0.012, z), rng.randf_range(0.5, 1.7))
	_add_supply_pickup("health", Vector3(-half + spacing * 0.5, 0.10, half - spacing * 0.5))
	_add_supply_pickup("ammo", Vector3(half - spacing * 0.5, 0.10, -half + spacing * 0.5))
	_add_supply_pickup("grenades", Vector3(-half + spacing * 0.5, 0.10, -half + spacing * 0.5))
	_add_level_lights(Color(0.46, 0.65, 0.94), 0.8)


func _create_theatre_world(requested_mode: String = "story") -> void:
	var environment := world_environment.environment
	environment.background_color = Color(0.13, 0.055, 0.045)
	environment.fog_light_color = Color(0.40, 0.16, 0.13)
	environment.fog_density = 0.014
	var floor_mat: Material = material_cache["ground"]
	_create_static_box("Theatre Start Platform", Vector3(0.0, -0.3, 30.0), Vector3(72.0, 0.6, 24.0), floor_mat, true)
	_create_static_box("Theatre Ceiling", Vector3(0.0, 26.2, -11.0), Vector3(80.0, 0.8, 146.0), material_cache["dark"], true)
	for rail_x in range(-35, 36, 10):
		_create_mesh(world_root, BoxMesh.new(), Vector3(float(rail_x), 25.55, -11.0), Vector3(0.38, 0.38, 144.0), material_cache["rust"], false)
	for rail_z in range(-81, 50, 10):
		_create_mesh(world_root, BoxMesh.new(), Vector3(0.0, 25.55, float(rail_z)), Vector3(78.0, 0.38, 0.38), material_cache["rust"], false)
	if requested_mode in ["story", "coop"]:
		_create_static_box("Theatre Finale Approach", Vector3(0.0, -0.3, -27.0), Vector3(72.0, 0.6, 16.0), floor_mat, true)
		_create_static_box("Theatre Exit Island", Vector3(0.0, -0.3, -71.0), Vector3(72.0, 0.6, 18.0), floor_mat, true)
		_create_finale_bridge()
	else:
		_create_static_box("Theatre Finale Platform", Vector3(0.0, -0.3, -31.0), Vector3(72.0, 0.6, 20.0), floor_mat, true)
	for side in [-1.0, 1.0]:
		_create_static_box("Stage Wing Floor", Vector3(side * 26.0, -0.3, -1.0), Vector3(26.0, 0.6, 48.0), floor_mat, true)
		_create_static_box("Crimson Stage Wall", Vector3(side * 39.0, 5.0, 0.0), Vector3(1.5, 10.0, 105.0), material_cache["dark"], true)
		for curtain in [{"z": -31.0, "length": 24.0}, {"z": 0.0, "length": 24.0}, {"z": 31.0, "length": 14.0}]:
			_create_static_box("Parkour Safety Curtain", Vector3(side * 12.0, 1.8, float(curtain["z"])), Vector3(0.42, 3.6, float(curtain["length"])), material_cache["dark"], true)
		# Backstage switchbacks: each wing hides an ordered reel behind three tall dividers.
		_create_static_box("Backstage Maze Divider A", Vector3(side * 20.0, 2.0, -1.0), Vector3(0.48, 4.0, 26.0), material_cache["dark"], true)
		_create_static_box("Backstage Maze Divider B", Vector3(side * 27.0, 2.0, 8.0), Vector3(0.48, 4.0, 20.0), material_cache["rust"], true)
		_create_static_box("Backstage Maze Divider C", Vector3(side * 34.0, 2.0, -9.0), Vector3(0.48, 4.0, 20.0), material_cache["dark"], true)
		_create_mesh(world_root, BoxMesh.new(), Vector3(side * 26.0, 0.08, 15.5), Vector3(8.0, 0.14, 0.30), material_cache["lamp"], false)
		_create_mesh(world_root, BoxMesh.new(), Vector3(side * 31.0, 0.08, -19.8), Vector3(8.0, 0.14, 0.30), material_cache["lamp"], false)
		_create_static_box("Curtain Bridge", Vector3(side * 5.0, -0.02, -16.0), Vector3(18.0, 0.42, 3.2), material_cache["rust"], true)
	_spawn_finale_ink_press(Vector3(0.0, 21.5, -36.5))
	_create_static_box("Theatre Backdrop Left", Vector3(-22.5, 8.0, -42.0), Vector3(35.0, 16.0, 2.0), material_cache["rust"], true)
	_create_static_box("Theatre Backdrop Right", Vector3(22.5, 8.0, -42.0), Vector3(35.0, 16.0, 2.0), material_cache["rust"], true)
	_create_static_box("Theatre Backdrop Lintel", Vector3(0.0, 14.0, -42.0), Vector3(10.0, 4.0, 2.0), material_cache["rust"], true)
	for i in range(13):
		var fraction := float(i) / 12.0
		var x := sin(float(i) * 0.86) * 3.0
		var z := lerpf(20.0, -22.0, fraction)
		var y := 0.28 + float(i % 3) * 0.18
		var size := Vector3(4.7, 0.48, 3.5)
		_create_static_box("Parkour Ink Slab %02d" % i, Vector3(x, y, z), size, material_cache["rust"] if i % 2 == 0 else material_cache["cream"], true)
		_create_mesh(world_root, BoxMesh.new(), Vector3(x, y + 0.27, z), Vector3(4.25, 0.06, 3.1), material_cache["lamp"] if i % 3 == 0 else material_cache["dark"], false)
		if i in [1, 3, 6, 9, 11]:
			_add_parkour_reel(Vector3(x, y + 0.70, z))
	for i in range(8):
		var x := -28.0 + float(i) * 8.0
		_create_mesh(world_root, BoxMesh.new(), Vector3(x, 6.0, -39.7), Vector3(0.22, 12.0, 0.45), material_cache["lamp"] if i % 2 == 0 else material_cache["rust"], false)
	for i in range(5):
		_create_mesh(world_root, CylinderMesh.new(), Vector3(-24.0 + float(i) * 12.0, 5.5, 31.0), Vector3(0.34, 11.0, 0.34), material_cache["dark"], true)
		_create_mesh(world_root, SphereMesh.new(), Vector3(-24.0 + float(i) * 12.0, 10.0, 31.0), Vector3(0.7, 0.7, 0.7), material_cache["lamp"] if i % 2 == 0 else material_cache["red_lamp"], false)
	exit_position = Vector3(0.0, 0.0, -74.0) if requested_mode in ["story", "coop"] else Vector3(0.0, 0.0, -40.0)
	_create_progress_gate(Vector3(0.0, 0.0, -38.5), 9.6, 8.0, "SALIDA DEL TEATRO")
	_create_puzzle_console(0, Vector3(-31.0, 0.0, -19.5))
	_create_puzzle_console(1, Vector3(31.0, 0.0, -19.5))
	_create_puzzle_console(2, Vector3(-7.0, 0.0, -28.0))
	_create_puzzle_console(3, Vector3(0.0, 0.0, -28.0))
	_create_puzzle_console(4, Vector3(7.0, 0.0, -28.0))
	_add_supply_pickup("health", Vector3(-29.0, 0.10, 30.0))
	_add_supply_pickup("ammo", Vector3(30.0, 0.10, -29.0))
	_add_supply_pickup("grenades", Vector3(-30.0, 0.10, -29.0))
	_create_level_exit_marker(exit_position, "SALIDA / FIN DE HISTORIA")
	_add_level_lights(Color(1.0, 0.32, 0.22), 1.0)


func _create_finale_bridge() -> void:
	var bridge_z := -49.0
	for side in [-1.0, 1.0]:
		_create_fallable_finale_bridge_piece("Bridge Side Walkway", Vector3(side * 2.05, -0.12, bridge_z), Vector3(1.25, 0.34, 29.4), material_cache["rust"], true)
		_create_fallable_finale_bridge_piece("Bridge Guard Post", Vector3(side * 2.88, 0.95, bridge_z), Vector3(0.24, 1.9, 29.2), material_cache["dark"], true)
		_create_fallable_finale_bridge_piece("Bridge Handrail", Vector3(side * 2.88, 1.92, bridge_z), Vector3(0.32, 0.20, 29.2), material_cache["rust"], true)
	for section_index in range(18):
		var section_z := -35.65 - float(section_index) * 1.6
		var body := StaticBody3D.new()
		body.name = "BridgeCenterDeck_%02d" % section_index
		body.position = Vector3(0.0, -0.10, section_z)
		body.collision_layer = 1
		body.collision_mask = 1
		world_root.add_child(body)
		_create_mesh(body, BoxMesh.new(), Vector3.ZERO, Vector3(2.9, 0.30, 1.65), material_cache["cream"], true)
		var collision := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.9, 0.30, 1.65)
		collision.shape = box
		body.add_child(collision)
		body.set_meta("fall_origin", body.position)
		finale_bridge_sections.append(body)
	_create_fallable_finale_bridge_piece("Bridge Underside Beam", Vector3(0.0, -1.35, bridge_z), Vector3(5.3, 0.28, 0.34), material_cache["dark"], false)


func _create_fallable_finale_bridge_piece(piece_name: String, pos: Vector3, size: Vector3, piece_material: Material, has_collision: bool) -> void:
	var body := StaticBody3D.new()
	body.name = piece_name
	body.position = pos
	body.collision_layer = 1 if has_collision else 0
	body.collision_mask = 1 if has_collision else 0
	world_root.add_child(body)
	_create_mesh(body, BoxMesh.new(), Vector3.ZERO, size, piece_material, false)
	if has_collision:
		var collision := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		collision.shape = box
		body.add_child(collision)
	body.set_meta("fall_origin", body.position)
	finale_bridge_sections.append(body)


func _create_puzzle_console(index: int, pos: Vector3) -> void:
	var console := Node3D.new()
	console.name = "ReelConsole_%02d" % index
	console.position = pos
	world_root.add_child(console)
	_create_mesh(console, BoxMesh.new(), Vector3(0.0, 0.7, 0.0), Vector3(1.25, 1.4, 0.9), material_cache["dark"], true)
	_create_mesh(console, CylinderMesh.new(), Vector3(0.0, 1.5, -0.12), Vector3(0.58, 0.18, 0.58), material_cache["rust"], true, Vector3(PI * 0.5, 0.0, 0.0))
	_create_mesh(console, SphereMesh.new(), Vector3(0.0, 1.08, -0.48), Vector3(0.22, 0.22, 0.12), material_cache["cold_lamp"], false)
	var label := Label3D.new()
	label.text = "CARRETE %02d / %02d  •  E" % [index + 1, puzzle_required]
	label.position = Vector3(0.0, 2.05, 0.0)
	label.font_size = 21
	label.pixel_size = 0.005
	label.modulate = Color(0.83, 0.76, 0.60)
	console.add_child(label)
	puzzle_nodes.append({"node": console, "index": index, "activated": false})


func _create_level_exit_marker(pos: Vector3, marker_text: String) -> void:
	for side in [-1.0, 1.0]:
		_create_mesh(world_root, BoxMesh.new(), pos + Vector3(side * 3.2, 2.2, 0.0), Vector3(0.35, 4.4, 0.55), material_cache["rust"], true)
		_create_mesh(world_root, SphereMesh.new(), pos + Vector3(side * 3.2, 4.3, 0.0), Vector3(0.44, 0.44, 0.44), material_cache["lamp"], false)
	var portal_material := StandardMaterial3D.new()
	portal_material.albedo_color = Color(0.20, 0.72, 0.82, 0.40)
	portal_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	portal_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	portal_material.emission_enabled = true
	portal_material.emission = Color(0.20, 0.78, 0.92)
	portal_material.emission_energy_multiplier = 1.1
	var portal_mesh := PlaneMesh.new()
	portal_mesh.size = Vector2(5.7, 3.8)
	level_portal_surface = _create_mesh(world_root, portal_mesh, pos + Vector3(0.0, 2.0, -0.28), Vector3.ONE, portal_material, false, Vector3(PI * 0.5, 0.0, 0.0))
	level_portal_surface.name = "LevelPortalSurface"
	level_portal_surface.visible = false
	var portal_area := Area3D.new()
	portal_area.name = "LevelTransitionPortal"
	portal_area.position = pos + Vector3(0.0, 1.9, -1.2)
	portal_area.collision_layer = 0
	portal_area.collision_mask = 1
	portal_area.monitoring = true
	var portal_shape := CollisionShape3D.new()
	var portal_box := BoxShape3D.new()
	portal_box.size = Vector3(5.6, 3.8, 2.0)
	portal_shape.shape = portal_box
	portal_area.add_child(portal_shape)
	portal_area.body_entered.connect(_on_exit_portal_body_entered)
	world_root.add_child(portal_area)
	level_portal_area = portal_area
	var sign := Label3D.new()
	sign.text = marker_text
	sign.position = pos + Vector3(0.0, 4.5, 0.0)
	sign.font_size = 28
	sign.pixel_size = 0.004
	sign.modulate = Color(0.92, 0.74, 0.48)
	world_root.add_child(sign)


func _add_parkour_reel(pos: Vector3) -> void:
	var reel := Node3D.new()
	reel.position = pos
	world_root.add_child(reel)
	_create_mesh(reel, TorusMesh.new(), Vector3.ZERO, Vector3(0.48, 0.48, 0.48), material_cache["lamp"], false, Vector3(PI * 0.5, 0.0, 0.0))
	_create_mesh(reel, CylinderMesh.new(), Vector3.ZERO, Vector3(0.20, 0.34, 0.20), material_cache["cream"], true, Vector3(PI * 0.5, 0.0, 0.0))
	parkour_reel_nodes.append(reel)


func _add_level_lights(color: Color, energy: float) -> void:
	for i in range(8):
		var light := OmniLight3D.new()
		light.position = Vector3(-28.0 + float(i % 4) * 18.5, 6.0, -32.0 + float(i / 4) * 64.0)
		light.light_color = color if i % 2 == 0 else Color(0.79, 0.69, 0.51)
		light.light_energy = energy
		light.omni_range = 18.0
		light.shadow_enabled = i == 2
		world_root.add_child(light)


func _spawn_survival_wave() -> void:
	survival_wave += 1
	var count := mini(3 + survival_wave, 11)
	for i in range(count):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := rng.randf_range(-24.0, 24.0)
		var kind := "smudge"
		if survival_wave >= 2 and i % 3 == 0:
			kind = "inkguard"
		if survival_wave >= 4 and i % 5 == 0:
			kind = "brute"
		_spawn_enemy(kind, Vector3(side * rng.randf_range(12.0, 25.0), 0.0, z))
	level_objective = "OLEADA %02d   /   ELIMINA A TODOS" % survival_wave
	_play_sfx("error", -8.0, 0.65)


func _handle_menu_click(point: Vector2) -> void:
	if Rect2(74.0, 520.0, 198.0, 58.0).has_point(point):
		selected_mode = "story"
	elif Rect2(290.0, 520.0, 198.0, 58.0).has_point(point):
		selected_mode = "survival"
	elif Rect2(506.0, 520.0, 198.0, 58.0).has_point(point):
		selected_mode = "parkour"
	elif Rect2(520.0, 610.0, 184.0, 82.0).has_point(point):
		if has_saved_story and not saved_story_completed:
			_continue_story()
	elif Rect2(74.0, 610.0, 430.0, 82.0).has_point(point):
		_start_run()


func _create_room_walls() -> void:
	var wall_mat: Material = material_cache["wall"]
	var north_opening := 17.0
	var north_wing_width := (78.0 - north_opening) * 0.5
	for side in [-1.0, 1.0]:
		_create_static_box("NorthWallWing", Vector3(side * (north_opening * 0.5 + north_wing_width * 0.5), 5.5, -40.0), Vector3(north_wing_width, 11.0, 1.2), wall_mat, true)
	_create_static_box("SouthWall", Vector3(0.0, 5.5, 40.0), Vector3(78.0, 11.0, 1.2), wall_mat, true)
	_create_static_box("WestWall", Vector3(-38.5, 5.5, 0.0), Vector3(1.2, 11.0, 80.0), wall_mat, true)
	_create_static_box("EastWall", Vector3(38.5, 5.5, 0.0), Vector3(1.2, 11.0, 80.0), wall_mat, true)
	for side in [-1.0, 1.0]:
		for i in range(7):
			var z := 27.0 - float(i) * 10.6
			_create_mesh(world_root, BoxMesh.new(), Vector3(side * 35.9, 4.8, z), Vector3(0.85, 9.6, 0.95), material_cache["dark"], true)
			_create_mesh(world_root, BoxMesh.new(), Vector3(side * 35.28, 4.9, z - 0.7), Vector3(0.16, 8.7, 0.14), material_cache["rust"], false)
	for z in [-32.0, -21.0, -10.0, 1.0, 12.0, 23.0, 34.0]:
		_create_mesh(world_root, BoxMesh.new(), Vector3(0.0, 10.6, z), Vector3(74.0, 0.4, 0.55), material_cache["dark"], true)
		_create_mesh(world_root, BoxMesh.new(), Vector3(0.0, 10.2, z + 0.38), Vector3(74.0, 0.16, 0.12), material_cache["rust"], false)
	var sign := Label3D.new()
	sign.text = "MERIDIAN  /  INKWORKS   •   SERVICE HALL 09"
	sign.position = Vector3(0.0, 7.8, -39.25)
	sign.font_size = 42
	sign.pixel_size = 0.004
	sign.modulate = Color(0.84, 0.73, 0.53)
	world_root.add_child(sign)
	var warning := Label3D.new()
	warning.text = "KEEP THE PRESS RUNNING"
	warning.position = Vector3(-35.7, 5.8, 5.0)
	warning.rotation.y = PI * 0.5
	warning.font_size = 35
	warning.pixel_size = 0.003
	warning.modulate = Color(0.73, 0.58, 0.38)
	world_root.add_child(warning)


func _create_main_gate() -> void:
	var gate_pos := Vector3(0.0, 0.0, -34.0)
	for side in [-1.0, 1.0]:
		_create_mesh(world_root, BoxMesh.new(), gate_pos + Vector3(side * 8.8, 5.8, 0.0), Vector3(3.2, 11.6, 2.5), material_cache["dark"], true)
		_create_mesh(world_root, BoxMesh.new(), gate_pos + Vector3(side * 8.8, 8.9, 0.0), Vector3(4.1, 1.0, 3.2), material_cache["rust"], true)
		_create_mesh(world_root, CylinderMesh.new(), gate_pos + Vector3(side * 8.8, 2.4, -0.3), Vector3(1.75, 2.2, 1.75), material_cache["cream"], true, Vector3(PI * 0.5, 0.0, 0.0))
	_create_mesh(world_root, BoxMesh.new(), gate_pos + Vector3(0.0, 10.7, 0.0), Vector3(20.5, 1.6, 3.8), material_cache["rust"], true)
	_create_mesh(world_root, BoxMesh.new(), gate_pos + Vector3(0.0, 5.3, 0.85), Vector3(12.0, 0.45, 0.25), material_cache["lamp"], false)
	for i in range(5):
		var x := -6.0 + float(i) * 3.0
		_create_mesh(world_root, BoxMesh.new(), gate_pos + Vector3(x, 4.0, 1.0), Vector3(0.18, 7.2, 0.22), material_cache["rust"], false)
	exit_position = gate_pos
	_create_progress_gate(gate_pos, 17.0, 7.2, "SALIDA / LABERINTO")
	_create_level_exit_marker(exit_position, "SALIDA / LABERINTO")


func _create_progress_gate(pos: Vector3, width: float, height: float, label_text: String) -> void:
	var body := AnimatableBody3D.new()
	body.name = "CampaignExitGate"
	body.position = pos + Vector3(0.0, height * 0.5, 0.0)
	body.sync_to_physics = true
	body.collision_layer = 1
	body.collision_mask = 1
	world_root.add_child(body)
	_create_mesh(body, BoxMesh.new(), Vector3.ZERO, Vector3(width, height, 0.68), material_cache["dark"], false)
	for panel_x in [-1.0, 1.0]:
		_create_mesh(body, BoxMesh.new(), Vector3(panel_x * width * 0.31, 0.0, -0.36), Vector3(0.18, height * 0.88, 0.08), material_cache["rust"], false)
	_create_mesh(body, BoxMesh.new(), Vector3(0.0, 0.0, -0.39), Vector3(width * 0.72, 0.16, 0.08), material_cache["lamp"], false)
	var gate_collision := CollisionShape3D.new()
	var gate_shape := BoxShape3D.new()
	gate_shape.size = Vector3(width, height, 0.72)
	gate_collision.shape = gate_shape
	body.add_child(gate_collision)
	level_gate = body
	level_gate_height = height
	level_gate_base_y = body.position.y
	gate_open_progress = 0.0
	var status := Label3D.new()
	status.name = "GateStatus"
	status.text = "SELLO ACTIVO  /  JEFE EN PIE"
	status.position = pos + Vector3(0.0, height + 1.35, 0.0)
	status.font_size = 24
	status.pixel_size = 0.004
	status.modulate = Color(0.89, 0.72, 0.48)
	world_root.add_child(status)
	level_gate_label = status
	level_gate_indicator = _create_mesh(world_root, SphereMesh.new(), pos + Vector3(0.0, height + 0.72, -0.2), Vector3(0.3, 0.3, 0.3), material_cache["red_lamp"], false)


func _update_progress_gate(delta: float) -> void:
	var should_open := exit_unlocked if game_mode == "story" else (parkour_reels >= 5 if game_mode == "parkour" else true)
	var portal_should_open := should_open and (level_index != 2 or finale_bridge_destroyed)
	if level_gate != null and is_instance_valid(level_gate):
		var gate_speed := 3.0 if level_index == 2 and final_boss_sequence_active and final_boss_sequence_phase == 0 else 0.85
		gate_open_progress = move_toward(gate_open_progress, 1.0 if should_open else 0.0, delta * gate_speed)
		level_gate.position.y = level_gate_base_y + (level_gate_height + 0.9) * gate_open_progress
	if is_instance_valid(level_gate_label):
		level_gate_label.text = "PORTAL ABIERTO  /  CRUZA" if should_open else "SALIDA SELLADA  /  COMPLETA EL OBJETIVO"
	if is_instance_valid(level_gate_indicator):
		level_gate_indicator.material_override = material_cache["lamp"] if should_open else material_cache["red_lamp"]
	if is_instance_valid(level_portal_surface):
		level_portal_surface.visible = portal_should_open
	if is_instance_valid(level_portal_area):
		level_portal_area.monitoring = portal_should_open


func _on_exit_portal_body_entered(body: Node3D) -> void:
	if body == player and state == PLAYING:
		_activate_exit_portal()


func _activate_exit_portal() -> void:
	if game_mode == "coop":
		if not bool(online_client.is_host) or not exit_unlocked:
			return
		if level_index < 2:
			_load_campaign_level(level_index + 1, "coop")
		else:
			state = WON
			game_result = "LA ESCUADRA HA TERMINADO LA HISTORIA"
			online_client.end_room()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if state == WON else Input.MOUSE_MODE_CAPTURED
		return
	if game_mode == "story":
		if not exit_unlocked:
			return
		if level_index == 2 and not finale_bridge_destroyed:
			return
		if level_index < 2:
			_load_campaign_level(level_index + 1, "story")
		else:
			state = WON
			game_result = "LA HISTORIA HA TERMINADO"
			saved_story_completed = true
			has_saved_story = false
			_save_story_progress()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_create_victory_lamps(exit_position)
	elif game_mode == "parkour" and parkour_reels >= 5:
		state = WON
		game_result = "LA ESCENA HA TERMINADO"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _create_side_rooms() -> void:
	var quarters := Vector3(-18.5, 0.0, 18.0)
	var kitchen := Vector3(18.5, 0.0, -14.0)
	var left_vault := Vector3(-16.5, 0.0, 0.0)
	var right_vault := Vector3(16.5, 0.0, 0.0)
	_create_room(quarters, 1.0, "CUARTO DEL SERENO")
	_create_room(kitchen, -1.0, "COCINA DE TURNO")
	_create_room(left_vault, 1.0, "BOVEDA CAFE / MUNICIONES")
	_create_room(right_vault, -1.0, "BOVEDA CAFE / ARCHIVO")
	_decorate_watchman_room(quarters)
	_decorate_shift_kitchen(kitchen)
	_decorate_vault_room(left_vault, false)
	_decorate_vault_room(right_vault, true)
	_add_supply_pickup("ammo", left_vault + Vector3(-1.5, 0.1, 1.1))
	_add_pickup("PAPERMAKER", right_vault + Vector3(1.0, 0.1, -1.2))
	_add_tool_pickup("LLAVE DE SERVICIO", Vector3(-21.4, 0.05, 16.8))
	_create_repair_station("GENERADOR DEL CUARTO", Vector3(-17.0, 0.0, 14.6), 0)
	_create_repair_station("CALDERA DE LA COCINA", Vector3(22.3, 0.0, -10.3), 1)
	_create_tool_cache(Vector3(16.9, 0.0, -17.0))


func _decorate_vault_room(center: Vector3, archive: bool) -> void:
	var rack_x := -3.55 if not archive else 3.55
	for shelf_row in range(3):
		var shelf_y := 0.72 + float(shelf_row) * 0.82
		_create_mesh(world_root, BoxMesh.new(), center + Vector3(rack_x, shelf_y, 0.0), Vector3(0.48, 0.12, 3.3), material_cache["rust"], false)
		for container in range(5):
			var z := -1.32 + float(container) * 0.66
			if archive:
				_create_mesh(world_root, BoxMesh.new(), center + Vector3(rack_x - 0.15, shelf_y + 0.30, z), Vector3(0.46, 0.54, 0.44), material_cache["cream"] if (container + shelf_row) % 2 == 0 else material_cache["dark"], false, Vector3(0.0, float(container % 2) * 0.08, 0.0))
			else:
				_create_mesh(world_root, CylinderMesh.new(), center + Vector3(rack_x - 0.16, shelf_y + 0.30, z), Vector3(0.25, 0.56, 0.25), material_cache["cream"] if container % 2 == 0 else material_cache["rust"], false)
	_create_mesh(world_root, BoxMesh.new(), center + Vector3(0.0, 0.64, 0.0), Vector3(2.2, 0.18, 1.15), material_cache["dark"], false)
	for side in [-1.0, 1.0]:
		_create_mesh(world_root, BoxMesh.new(), center + Vector3(side * 0.88, 0.32, 0.0), Vector3(0.12, 0.64, 0.12), material_cache["rust"], false)
	for crate_index in range(3):
		var stack_pos := center + Vector3(-0.5 + float(crate_index % 2) * 0.72, 0.36 + float(crate_index / 2) * 0.72, -2.7 + float(crate_index % 2) * 0.3)
		_create_mesh(world_root, BoxMesh.new(), stack_pos, Vector3(0.82, 0.68, 0.72), material_cache["rust"], false, Vector3(0.0, float(crate_index % 2) * 0.12, 0.0))
	var title := Label3D.new()
	title.text = "ARCHIVO DE SUMINISTROS" if archive else "MUNICION / RECARGA"
	title.position = center + Vector3(0.0, 2.9, -4.45)
	title.font_size = 22
	title.pixel_size = 0.004
	title.modulate = Color(0.9, 0.73, 0.48)
	world_root.add_child(title)
	_add_ink_puddle(center + Vector3(2.4, 0.025, 2.8), 0.7)


func _decorate_watchman_room(center: Vector3) -> void:
	# Bed, cot frame and folded blanket give the side room a clear residential silhouette.
	var bed := center + Vector3(-1.2, 0.0, -1.5)
	_create_static_box("Sereno bed frame", bed + Vector3(0.0, 0.42, 0.0), Vector3(3.2, 0.32, 2.1), material_cache["rust"], false)
	_create_mesh(world_root, BoxMesh.new(), bed + Vector3(0.0, 0.69, 0.0), Vector3(2.95, 0.24, 1.92), material_cache["cream"], true)
	_create_mesh(world_root, BoxMesh.new(), bed + Vector3(0.0, 0.84, 0.43), Vector3(2.0, 0.10, 0.85), material_cache["rust"], true, Vector3(0.02, 0.0, -0.03))
	_create_mesh(world_root, BoxMesh.new(), bed + Vector3(0.0, 0.84, -0.72), Vector3(1.0, 0.18, 0.56), material_cache["ivory"], false)
	for side in [-1.0, 1.0]:
		_create_mesh(world_root, BoxMesh.new(), bed + Vector3(side * 1.38, 0.12, 0.0), Vector3(0.16, 0.65, 0.16), material_cache["dark"], true)
	# Locker, bedside table, stacked books and a service lamp.
	var trunk := center + Vector3(-3.85, 0.72, 2.5)
	_create_static_box("Sereno travel trunk", trunk, Vector3(1.55, 1.36, 1.05), material_cache["dark"], false)
	_create_mesh(world_root, BoxMesh.new(), trunk + Vector3(0.0, 0.69, 0.0), Vector3(1.68, 0.11, 1.12), material_cache["rust"], true)
	_create_mesh(world_root, BoxMesh.new(), trunk + Vector3(0.0, 0.0, -0.55), Vector3(0.34, 0.46, 0.08), material_cache["cream"], false)
	var nightstand := center + Vector3(-3.05, 0.57, -2.7)
	_create_static_box("Bedside cabinet", nightstand, Vector3(1.25, 1.1, 1.05), material_cache["rust"], false)
	_create_mesh(world_root, BoxMesh.new(), nightstand + Vector3(0.0, 0.06, -0.55), Vector3(0.94, 0.36, 0.06), material_cache["dark"], false)
	_create_mesh(world_root, CylinderMesh.new(), nightstand + Vector3(0.0, 1.00, 0.0), Vector3(0.12, 0.48, 0.12), material_cache["dark"], true)
	_create_mesh(world_root, SphereMesh.new(), nightstand + Vector3(0.0, 1.30, 0.0), Vector3(0.42, 0.36, 0.42), material_cache["lamp"], false)
	var books := [Vector3(-0.42, 0.12, -0.12), Vector3(-0.33, 0.22, -0.12), Vector3(-0.24, 0.32, -0.12)]
	for i in range(books.size()):
		_create_mesh(world_root, BoxMesh.new(), nightstand + books[i], Vector3(0.54, 0.14, 0.38), material_cache["cream"] if i % 2 == 0 else material_cache["dark"], true, Vector3(0.0, 0.08 * float(i), 0.0))
	# A small writing desk and chair make the room feel used rather than staged.
	var desk := center + Vector3(2.5, 0.94, 2.6)
	_create_static_box("Sereno writing desk", desk, Vector3(3.4, 0.18, 1.35), material_cache["rust"], false)
	for side in [-1.0, 1.0]:
		for depth in [-1.0, 1.0]:
			_create_mesh(world_root, BoxMesh.new(), desk + Vector3(side * 1.42, -0.46, depth * 0.48), Vector3(0.16, 0.92, 0.16), material_cache["dark"], true)
	for i in range(3):
		_create_mesh(world_root, BoxMesh.new(), desk + Vector3(-1.05 + float(i) * 0.22, 0.13 + float(i % 2) * 0.02, -0.18), Vector3(0.82, 0.035, 0.57), material_cache["paper"], false, Vector3(0.0, float(i) * 0.11, 0.0))
	_create_mesh(world_root, CylinderMesh.new(), desk + Vector3(0.90, 0.25, 0.0), Vector3(0.18, 0.44, 0.18), material_cache["cream"], true)
	var chair := center + Vector3(2.5, 0.48, 4.0)
	_create_mesh(world_root, BoxMesh.new(), chair, Vector3(1.0, 0.18, 0.95), material_cache["dark"], true)
	_create_mesh(world_root, BoxMesh.new(), chair + Vector3(0.0, 0.62, 0.42), Vector3(1.0, 1.1, 0.16), material_cache["rust"], true)
	for side in [-1.0, 1.0]:
		_create_mesh(world_root, BoxMesh.new(), chair + Vector3(side * 0.38, -0.32, 0.0), Vector3(0.12, 0.7, 0.12), material_cache["cream"], true)
	# A bookcase, wall clock and handwritten shift note add depth to the walls.
	var shelf := center + Vector3(-4.52, 1.65, -0.15)
	_create_static_box("Sereno bookcase", shelf, Vector3(0.52, 3.2, 3.4), material_cache["dark"], false)
	for level in range(4):
		_create_mesh(world_root, BoxMesh.new(), shelf + Vector3(0.30, -1.22 + float(level) * 0.78, 0.0), Vector3(0.18, 0.10, 3.0), material_cache["rust"], false)
		for book in range(5):
			var book_z := -1.18 + float(book) * 0.48
			_create_mesh(world_root, BoxMesh.new(), shelf + Vector3(0.27, -0.91 + float(level) * 0.78, book_z), Vector3(0.23, 0.48, 0.33), material_cache["cream"] if (book + level) % 2 == 0 else material_cache["rust"], true, Vector3(0.0, rng.randf_range(-0.08, 0.08), 0.0))
	var clock := center + Vector3(4.35, 2.7, -2.8)
	_create_mesh(world_root, CylinderMesh.new(), clock, Vector3(0.76, 0.14, 0.76), material_cache["cream"], true, Vector3(PI * 0.5, 0.0, 0.0))
	_create_mesh(world_root, CylinderMesh.new(), clock + Vector3(0.0, 0.0, -0.09), Vector3(0.62, 0.05, 0.62), material_cache["dark"], false, Vector3(PI * 0.5, 0.0, 0.0))
	var note := Label3D.new()
	note.text = "TURNO DE NOCHE\nNO ABRIR EL SOTANO"
	note.position = center + Vector3(4.30, 2.2, 1.0)
	note.font_size = 18
	note.pixel_size = 0.004
	note.modulate = Color(0.88, 0.75, 0.53)
	world_root.add_child(note)
	_add_ink_puddle(center + Vector3(1.0, 0.025, 3.6), 1.1)


func _decorate_shift_kitchen(center: Vector3) -> void:
	# A long serving table and chairs create a separate, lived-in silhouette.
	var table := center + Vector3(1.0, 0.86, 1.9)
	_create_static_box("Kitchen serving table", table, Vector3(4.2, 0.18, 1.55), material_cache["rust"], false)
	for side in [-1.0, 1.0]:
		for depth in [-1.0, 1.0]:
			_create_mesh(world_root, BoxMesh.new(), table + Vector3(side * 1.78, -0.42, depth * 0.58), Vector3(0.16, 0.84, 0.16), material_cache["dark"], true)
	for side in [-1.0, 1.0]:
		for row in range(2):
			var chair := table + Vector3(side * 2.45, -0.34, -0.38 + float(row) * 0.82)
			_create_mesh(world_root, BoxMesh.new(), chair, Vector3(0.88, 0.16, 0.72), material_cache["dark"], true)
			_create_mesh(world_root, BoxMesh.new(), chair + Vector3(side * 0.32, 0.52, 0.0), Vector3(0.14, 0.95, 0.72), material_cache["cream"], true)
			for foot in [-1.0, 1.0]:
				_create_mesh(world_root, BoxMesh.new(), chair + Vector3(side * -0.25, -0.34, foot * 0.23), Vector3(0.10, 0.68, 0.10), material_cache["rust"], false)
	# Crockery and a dented kettle on the table.
	for item in range(4):
		var x := -1.35 + float(item) * 0.82
		_create_mesh(world_root, CylinderMesh.new(), table + Vector3(x, 0.18, -0.24), Vector3(0.20, 0.12, 0.20), material_cache["cream"], true)
		_create_mesh(world_root, CylinderMesh.new(), table + Vector3(x, 0.32, -0.24), Vector3(0.09, 0.19, 0.09), material_cache["dark"], true)
	_create_mesh(world_root, CylinderMesh.new(), table + Vector3(0.35, 0.31, 0.28), Vector3(0.35, 0.48, 0.35), material_cache["dark"], true)
	_create_mesh(world_root, TorusMesh.new(), table + Vector3(0.68, 0.34, 0.28), Vector3(0.18, 0.10, 0.18), material_cache["rust"], true, Vector3(PI * 0.5, 0.0, 0.0))
	# A stove with four burners, wall cupboards and a crockery shelf.
	var stove := center + Vector3(3.75, 0.68, -2.2)
	_create_static_box("Kitchen stove", stove, Vector3(1.45, 1.35, 2.2), material_cache["dark"], false)
	_create_mesh(world_root, BoxMesh.new(), stove + Vector3(-0.76, 0.15, 0.0), Vector3(0.12, 1.0, 2.3), material_cache["rust"], true)
	for side in [-1.0, 1.0]:
		for depth in [-1.0, 1.0]:
			_create_mesh(world_root, CylinderMesh.new(), stove + Vector3(side * 0.37, 0.76, depth * 0.66), Vector3(0.26, 0.10, 0.26), material_cache["rust"], true)
	for i in range(3):
		var cupboard := center + Vector3(1.0 + float(i) * 1.05, 2.75, -4.05)
		_create_mesh(world_root, BoxMesh.new(), cupboard, Vector3(0.95, 1.2, 0.52), material_cache["dark"], true)
		_create_mesh(world_root, BoxMesh.new(), cupboard + Vector3(0.0, 0.0, 0.28), Vector3(0.84, 1.08, 0.08), material_cache["rust"], false)
		_create_mesh(world_root, SphereMesh.new(), cupboard + Vector3(0.30, 0.0, 0.36), Vector3(0.08, 0.08, 0.08), material_cache["lamp"], false)
	var shelf := center + Vector3(4.05, 2.0, 0.0)
	_create_mesh(world_root, BoxMesh.new(), shelf, Vector3(0.56, 3.8, 3.6), material_cache["dark"], true)
	for row in range(3):
		_create_mesh(world_root, BoxMesh.new(), shelf + Vector3(0.34, -1.0 + float(row) * 1.05, 0.0), Vector3(0.2, 0.12, 3.1), material_cache["rust"], true)
		for jar in range(4):
			var jar_z := -1.12 + float(jar) * 0.72
			_create_mesh(world_root, CylinderMesh.new(), shelf + Vector3(0.25, -0.60 + float(row) * 1.05, jar_z), Vector3(0.20, 0.52, 0.20), material_cache["cream"] if (row + jar) % 2 == 0 else material_cache["rust"], true)
			_create_mesh(world_root, CylinderMesh.new(), shelf + Vector3(0.25, -0.31 + float(row) * 1.05, jar_z), Vector3(0.23, 0.08, 0.23), material_cache["dark"], true)
	var menu := Label3D.new()
	menu.text = "MENU\nSOPA / CAFE / TINTA"
	menu.position = center + Vector3(-0.2, 3.15, -4.30)
	menu.font_size = 20
	menu.pixel_size = 0.004
	menu.modulate = Color(0.84, 0.71, 0.49)
	world_root.add_child(menu)
	_add_pipe(center + Vector3(-2.9, 3.5, -4.1), center + Vector3(3.6, 3.5, -4.1), 0.075, material_cache["rust"])
	_add_ink_puddle(center + Vector3(-2.6, 0.025, -2.7), 0.9)


func _add_tool_pickup(label_text: String, pos: Vector3) -> void:
	var tool_node := Node3D.new()
	tool_node.name = "ServiceWrenchPickup"
	tool_node.position = pos
	world_root.add_child(tool_node)
	# Stylized wrench silhouette assembled from simple, readable parts.
	_create_mesh(tool_node, CylinderMesh.new(), Vector3(0.0, 0.32, 0.0), Vector3(0.10, 0.75, 0.10), material_cache["cream"], true, Vector3(0.0, 0.0, -0.56))
	_create_mesh(tool_node, TorusMesh.new(), Vector3(-0.19, 0.63, 0.0), Vector3(0.23, 0.09, 0.23), material_cache["rust"], true, Vector3(PI * 0.5, 0.0, 0.0))
	_create_mesh(tool_node, TorusMesh.new(), Vector3(0.18, 0.01, 0.0), Vector3(0.15, 0.07, 0.15), material_cache["rust"], true, Vector3(PI * 0.5, 0.0, 0.0))
	var prompt := Label3D.new()
	prompt.text = label_text + "   [E]"
	prompt.position = Vector3(0.0, 1.0, 0.0)
	prompt.font_size = 20
	prompt.pixel_size = 0.005
	prompt.modulate = Color(0.92, 0.72, 0.39)
	tool_node.add_child(prompt)
	field_tools.append({"node": tool_node, "tool": "service_wrench"})


func _create_repair_station(label_text: String, pos: Vector3, index: int) -> void:
	var station := Node3D.new()
	station.name = "RepairStation_%02d" % index
	station.position = pos
	world_root.add_child(station)
	_create_mesh(station, BoxMesh.new(), Vector3(0.0, 1.02, 0.0), Vector3(0.85, 1.8, 0.48), material_cache["dark"], true)
	_create_mesh(station, BoxMesh.new(), Vector3(0.0, 1.18, -0.27), Vector3(0.58, 0.46, 0.10), material_cache["rust"], false)
	var indicator := _create_mesh(station, SphereMesh.new(), Vector3(0.0, 1.55, -0.35), Vector3(0.19, 0.19, 0.12), material_cache["red_lamp"], false)
	var valve := _create_mesh(station, TorusMesh.new(), Vector3(0.0, 2.08, -0.08), Vector3(0.36, 0.10, 0.36), material_cache["cream"], true, Vector3(PI * 0.5, 0.0, 0.0))
	var label := Label3D.new()
	label.text = label_text
	label.position = Vector3(0.0, 2.55, 0.0)
	label.font_size = 17
	label.pixel_size = 0.004
	label.modulate = Color(0.84, 0.72, 0.53)
	station.add_child(label)
	tool_targets.append({"node": station, "indicator": indicator, "valve": valve, "label": label_text, "repaired": false, "index": index})


func _create_tool_cache(pos: Vector3) -> void:
	var cabinet := StaticBody3D.new()
	cabinet.name = "LockedToolCabinet"
	cabinet.position = pos + Vector3.ZERO
	cabinet.collision_layer = 1
	cabinet.collision_mask = 1
	world_root.add_child(cabinet)
	_create_mesh(cabinet, BoxMesh.new(), Vector3(0.0, 1.12, 0.0), Vector3(1.7, 2.2, 0.9), material_cache["dark"], true)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.7, 2.2, 0.9)
	collision.shape = shape
	collision.position = Vector3(0.0, 1.12, 0.0)
	cabinet.add_child(collision)
	var cache_door := Node3D.new()
	cache_door.position = pos + Vector3(-0.91, 1.14, 0.0)
	world_root.add_child(cache_door)
	_create_mesh(cache_door, BoxMesh.new(), Vector3.ZERO, Vector3(0.10, 1.94, 0.72), material_cache["rust"], true)
	var indicator := _create_mesh(world_root, SphereMesh.new(), pos + Vector3(-0.99, 1.1, -0.24), Vector3(0.10, 0.10, 0.10), material_cache["red_lamp"], false)
	var label := Label3D.new()
	label.text = "RESERVA\nDOS CIERRES"
	label.position = pos + Vector3(-1.03, 2.45, 0.0)
	label.rotation.y = PI * 0.5
	label.font_size = 18
	label.pixel_size = 0.004
	label.modulate = Color(0.87, 0.73, 0.49)
	world_root.add_child(label)
	tool_targets.append({"node": world_root, "indicator": indicator, "valve": null, "label": "ARMARIO DE RESERVA", "repaired": true, "cabinet": cabinet, "cache_door": cache_door, "label_node": label, "position": pos, "index": 2})


func _create_room_door(room_name: String, entry_x: float, center_z: float, width: float, entrance_side: float) -> void:
	var pivot := Node3D.new()
	pivot.name = room_name.replace(" ", "_") + "DoorPivot"
	pivot.position = Vector3(entry_x, 0.0, center_z - width * 0.5)
	world_root.add_child(pivot)
	var body := AnimatableBody3D.new()
	body.name = "HingedDoorBody"
	body.sync_to_physics = true
	body.collision_layer = 1
	body.collision_mask = 1
	pivot.add_child(body)
	var door_size := Vector3(0.18, 3.05, width)
	var door_mesh := BoxMesh.new()
	door_mesh.size = door_size
	_create_mesh(body, door_mesh, Vector3(0.0, 1.55, width * 0.5), Vector3.ONE, material_cache["rust"], true)
	_create_mesh(body, BoxMesh.new(), Vector3(0.0, 1.55, width * 0.5), Vector3(0.07, 0.82, width * 0.72), material_cache["dark"], false)
	_create_mesh(body, BoxMesh.new(), Vector3(0.0, 0.50, width * 0.5), Vector3(0.08, 0.12, width * 0.84), material_cache["cream"], false)
	_create_mesh(body, BoxMesh.new(), Vector3(0.0, 2.60, width * 0.5), Vector3(0.08, 0.12, width * 0.84), material_cache["cream"], false)
	_create_mesh(body, SphereMesh.new(), Vector3(-0.12, 1.52, width * 0.84), Vector3(0.13, 0.13, 0.13), material_cache["lamp"], false)
	var shape := BoxShape3D.new()
	shape.size = door_size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 1.55, width * 0.5)
	collision.disabled = false
	body.add_child(collision)
	# A closed leaf spans the doorway; opening swings it parallel to the wall.
	var open_angle := entrance_side * PI * 0.5
	pivot.rotation.y = 0.0
	doors.append({"node": pivot, "collision": collision, "open": false, "angle": 0.0, "open_angle": open_angle, "label": room_name})


func _create_room(center: Vector3, entrance_side: float, room_name: String) -> void:
	var half_x := 5.2
	var half_z := 4.7
	var wall_height := 3.8
	var wall_y := wall_height * 0.5
	var wall_thickness := 0.38
	_create_static_box(room_name + " floor", center + Vector3(0.0, 0.055, 0.0), Vector3(half_x * 2.0, 0.11, half_z * 2.0), material_cache["ground"], false)
	_create_static_box(room_name + " back wall", center + Vector3(-entrance_side * half_x, wall_y, 0.0), Vector3(wall_thickness, wall_height, half_z * 2.0), material_cache["wall"], true)
	_create_static_box(room_name + " north wall", center + Vector3(0.0, wall_y, -half_z), Vector3(half_x * 2.0, wall_height, wall_thickness), material_cache["wall"], true)
	_create_static_box(room_name + " south wall", center + Vector3(0.0, wall_y, half_z), Vector3(half_x * 2.0, wall_height, wall_thickness), material_cache["wall"], true)
	var doorway := 3.2
	var section_length := (half_z * 2.0 - doorway) * 0.5
	var entry_x := center.x + entrance_side * half_x
	for side in [-1.0, 1.0]:
		var z_offset: float = side * (doorway * 0.5 + section_length * 0.5)
		_create_static_box(room_name + " doorway wing", Vector3(entry_x, wall_y, center.z + z_offset), Vector3(wall_thickness, wall_height, section_length), material_cache["wall"], true)
		_create_mesh(world_root, BoxMesh.new(), Vector3(entry_x, 0.08, center.z + z_offset), Vector3(0.55, 0.14, section_length - 0.2), material_cache["rust"], false)
	_create_static_box(room_name + " lintel", Vector3(entry_x, 3.48, center.z), Vector3(wall_thickness, 0.64, doorway), material_cache["dark"], true)
	for side in [-1.0, 1.0]:
		_create_mesh(world_root, BoxMesh.new(), Vector3(entry_x, 1.8, center.z + side * (doorway * 0.5)), Vector3(0.56, 3.7, 0.26), material_cache["rust"], true)
		_create_mesh(world_root, SphereMesh.new(), Vector3(entry_x - entrance_side * 0.08, 3.48, center.z + side * (doorway * 0.5)), Vector3(0.11, 0.11, 0.11), material_cache["lamp"], false)
	_create_room_door(room_name, entry_x, center.z, doorway, entrance_side)
	# A partial ceiling keeps the rooms sheltered while letting the first-person camera read the space.
	_create_mesh(world_root, BoxMesh.new(), center + Vector3(-entrance_side * 0.75, 4.05, 0.0), Vector3(8.8, 0.35, 9.4), material_cache["dark"], true)
	_create_mesh(world_root, BoxMesh.new(), center + Vector3(0.0, 0.45, 0.0), Vector3(0.34, 0.9, 0.36), material_cache["cream"], true)
	_create_mesh(world_root, BoxMesh.new(), center + Vector3(-entrance_side * 1.4, 1.05, -1.0), Vector3(2.4, 0.18, 1.3), material_cache["rust"], true)
	_create_mesh(world_root, BoxMesh.new(), center + Vector3(-entrance_side * 1.4, 1.55, -1.5), Vector3(0.18, 0.85, 0.18), material_cache["dark"], true)
	_create_mesh(world_root, BoxMesh.new(), center + Vector3(-entrance_side * 1.4, 1.55, -0.5), Vector3(0.18, 0.85, 0.18), material_cache["dark"], true)
	_create_mesh(world_root, CylinderMesh.new(), center + Vector3(-entrance_side * 3.2, 1.05, 2.2), Vector3(0.44, 2.1, 0.44), material_cache["cream"], true)
	_create_mesh(world_root, CylinderMesh.new(), center + Vector3(-entrance_side * 3.2, 1.88, 2.2), Vector3(0.48, 0.16, 0.48), material_cache["rust"], true)
	var sign := Label3D.new()
	sign.text = "// " + room_name + " //"
	sign.position = Vector3(entry_x - entrance_side * 0.25, 3.02, center.z - 1.6)
	sign.font_size = 27
	sign.pixel_size = 0.004
	sign.modulate = Color(0.84, 0.71, 0.49)
	world_root.add_child(sign)
	_add_pipe(center + Vector3(entrance_side * 4.2, 3.52, -4.0), center + Vector3(entrance_side * 4.2, 3.52, 4.0), 0.08, material_cache["rust"])
	var lamp := OmniLight3D.new()
	lamp.position = center + Vector3(0.0, 3.15, 0.0)
	lamp.light_color = Color(1.0, 0.72, 0.43)
	lamp.light_energy = 0.68
	lamp.omni_range = 7.0
	world_root.add_child(lamp)


func _create_stairs_and_loft() -> void:
	var start_z := 9.0
	var finish_z := -0.8
	var rise := 3.25
	var angle := atan(rise / (start_z - finish_z))
	var center := Vector3(-8.2, rise * 0.5, (start_z + finish_z) * 0.5)
	var ramp_size := Vector3(3.25, 0.26, start_z - finish_z + 0.5)
	_create_rotated_static_box("Walkable stair ramp", center, ramp_size, Vector3(angle, 0.0, 0.0), material_cache["dark"])
	for step in range(12):
		var fraction := float(step) / 11.0
		var z := lerpf(start_z - 0.25, finish_z + 0.25, fraction)
		var y := 0.18 + rise * fraction
		_create_mesh(world_root, BoxMesh.new(), Vector3(-8.2, y, z), Vector3(3.7, 0.12, 0.88), material_cache["cream"], true)
		_create_mesh(world_root, BoxMesh.new(), Vector3(-8.2, y - 0.08, z - 0.37), Vector3(3.45, 0.08, 0.12), material_cache["rust"], false)
	_create_static_box("Upper stair landing", Vector3(-8.2, rise - 0.13, -2.2), Vector3(8.0, 0.26, 5.6), material_cache["ground"], true)
	for side in [-1.0, 1.0]:
		_create_mesh(world_root, BoxMesh.new(), Vector3(-8.2 + side * 2.0, 2.15, 3.8), Vector3(0.16, 3.9, 10.0), material_cache["rust"], true, Vector3(angle, 0.0, 0.0))
		_create_mesh(world_root, CylinderMesh.new(), Vector3(-8.2 + side * 2.0, 3.95, -1.3), Vector3(0.11, 0.65, 0.11), material_cache["cream"], true)
	_create_static_box("Upper landing rail", Vector3(-8.2, rise + 0.72, -4.55), Vector3(8.0, 1.45, 0.18), material_cache["dark"], true)
	for step in range(7):
		var x := -11.3 + float(step) * 1.0
		_create_mesh(world_root, BoxMesh.new(), Vector3(x, rise + 0.32, -4.35), Vector3(0.12, 0.66, 0.16), material_cache["cream"], false)
	_add_ink_puddle(Vector3(-8.2, rise + 0.02, -2.2), 1.25)


func _create_rotated_static_box(label: String, pos: Vector3, size: Vector3, rotation: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	body.rotation = rotation
	body.collision_layer = 1
	body.collision_mask = 1
	world_root.add_child(body)
	var mesh := BoxMesh.new()
	mesh.size = size
	_create_mesh(body, mesh, Vector3.ZERO, Vector3.ONE, material, true)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)


func _create_hide_lockers() -> void:
	hide_spots.clear()
	for i in range(3):
		var data: Dictionary = [{"side": -1.0, "z": 9.0}, {"side": 1.0, "z": -6.0}, {"side": -1.0, "z": -29.0}][i]
		var side: float = data["side"]
		var z: float = data["z"]
		var cabinet := Vector3(side * 32.5, 1.52, z)
		# Open-front steel vaults with shelves and visible supplies instead of solid empty boxes.
		_create_static_box("Vault back", cabinet + Vector3(side * 1.08, 0.0, 0.0), Vector3(0.22, 3.05, 1.65), material_cache["dark"], true)
		for depth in [-1.0, 1.0]:
			_create_static_box("Vault side", cabinet + Vector3(0.0, 0.0, depth * 0.73), Vector3(2.16, 3.05, 0.19), material_cache["dark"], true)
		_create_static_box("Vault roof", cabinet + Vector3(0.0, 1.43, 0.0), Vector3(2.16, 0.19, 1.65), material_cache["dark"], true)
		_create_static_box("Vault base", cabinet + Vector3(0.0, -1.43, 0.0), Vector3(2.16, 0.19, 1.65), material_cache["rust"], true)
		for shelf_level in range(2):
			_create_mesh(world_root, BoxMesh.new(), cabinet + Vector3(-side * 0.05, -0.42 + float(shelf_level) * 0.88, 0.0), Vector3(1.82, 0.10, 1.30), material_cache["rust"], true)
		var door := Node3D.new()
		door.position = Vector3(cabinet.x - side * 1.16, cabinet.y - 1.28, z - 0.62)
		door.rotation.y = -side * 1.18
		world_root.add_child(door)
		_create_mesh(door, BoxMesh.new(), Vector3(0.0, 1.27, 0.62), Vector3(0.12, 2.55, 1.25), material_cache["rust"], true)
		_create_mesh(door, BoxMesh.new(), Vector3(-side * 0.08, 1.27, 0.62), Vector3(0.07, 1.05, 0.82), material_cache["dark"], false)
		_create_mesh(door, SphereMesh.new(), Vector3(-side * 0.16, 1.28, 1.05), Vector3(0.14, 0.14, 0.14), material_cache["lamp"], false)
		var label := Label3D.new()
		label.text = ["MUNICIONES", "BOTIQUIN", "BOMBAS"][i]
		label.position = cabinet + Vector3(-side * 1.26, 0.98, -0.52)
		label.rotation.y = side * PI * 0.5
		label.font_size = 22
		label.pixel_size = 0.004
		label.modulate = Color(0.84, 0.72, 0.53)
		world_root.add_child(label)
		var item_pos := Vector3(cabinet.x + side * 0.25, 0.10, z)
		var supply_kind: String = ["ammo", "health", "grenades"][i]
		_add_supply_pickup(supply_kind, item_pos)
		for prop_index in range(2):
			var prop_pos := cabinet + Vector3(-side * 0.18, -0.18 + float(prop_index) * 0.48, -0.38 + float(prop_index) * 0.76)
			_create_mesh(world_root, CylinderMesh.new(), prop_pos, Vector3(0.22, 0.38, 0.22), material_cache["cream"] if i == 1 else material_cache["rust"], true)
		hide_spots.append(Vector3(side * 30.6, 0.0, z))


func _add_supply_pickup(kind: String, pos: Vector3) -> void:
	var supply_id := "L%d_%s_%.1f_%.1f_%.1f" % [level_index, kind, pos.x, pos.y, pos.z]
	if game_mode == "story" and persistent_story_spawn_enabled and story_collected_supply_ids.has(supply_id):
		return
	var supply := Node3D.new()
	supply.name = "Supply_" + kind
	supply.position = pos
	world_root.add_child(supply)
	var label_text := "CAJA DE MUNICION"
	if kind == "health":
		label_text = "BOTIQUIN"
	elif kind == "grenades":
		label_text = "BOMBAS DE TINTA"
	if kind == "health":
		_create_mesh(supply, BoxMesh.new(), Vector3(0.0, 0.28, 0.0), Vector3(0.54, 0.44, 0.42), material_cache["cream"], true)
		_create_mesh(supply, BoxMesh.new(), Vector3(0.0, 0.29, -0.22), Vector3(0.11, 0.32, 0.06), material_cache["rust"], false)
		_create_mesh(supply, BoxMesh.new(), Vector3(0.0, 0.29, -0.22), Vector3(0.28, 0.10, 0.06), material_cache["rust"], false)
	elif kind == "grenades":
		for side in [-1.0, 1.0]:
			_create_mesh(supply, SphereMesh.new(), Vector3(side * 0.20, 0.24, 0.0), Vector3(0.25, 0.31, 0.25), material_cache["dark"], true)
			_create_mesh(supply, CylinderMesh.new(), Vector3(side * 0.20, 0.48, 0.0), Vector3(0.11, 0.12, 0.11), material_cache["lamp"], false)
	else:
		_create_mesh(supply, BoxMesh.new(), Vector3(0.0, 0.20, 0.0), Vector3(0.70, 0.28, 0.48), material_cache["rust"], true)
		for row in range(3):
			_create_mesh(supply, CylinderMesh.new(), Vector3(-0.22 + float(row) * 0.22, 0.43, 0.0), Vector3(0.08, 0.27, 0.08), material_cache["cream"], false)
	var prompt := Label3D.new()
	prompt.text = label_text + "  [E]"
	prompt.position = Vector3(0.0, 0.92, 0.0)
	prompt.font_size = 18
	prompt.pixel_size = 0.005
	prompt.modulate = Color(0.89, 0.76, 0.54)
	supply.add_child(prompt)
	_create_mesh(supply, TorusMesh.new(), Vector3(0.0, 0.04, 0.0), Vector3(0.65, 0.07, 0.65), material_cache["lamp"], false)
	supply_pickups.append({"node": supply, "kind": kind, "supply_id": supply_id, "phase": rng.randf_range(0.0, TAU), "base_y": pos.y})


func _create_press_machines() -> void:
	for side in [-1.0, 1.0]:
		for i in range(4):
			var z := 24.0 - float(i) * 15.5
			var x: float = float(side) * (27.0 - float(i % 2) * 1.2)
			var base := Vector3(x, 0.0, z)
			_create_mesh(world_root, BoxMesh.new(), base + Vector3(0.0, 2.6, 0.0), Vector3(8.0, 5.2, 7.8), material_cache["rust"], true)
			_create_mesh(world_root, BoxMesh.new(), base + Vector3(-side * 0.7, 5.25, 0.0), Vector3(6.8, 0.55, 6.4), material_cache["cream"], true)
			_create_mesh(world_root, BoxMesh.new(), base + Vector3(0.0, 7.15, 0.0), Vector3(4.2, 3.3, 3.4), material_cache["dark"], true)
			_create_mesh(world_root, CylinderMesh.new(), base + Vector3(0.0, 7.3, -1.78), Vector3(0.72, 0.5, 0.72), material_cache["lamp"], false, Vector3(PI * 0.5, 0.0, 0.0))
			_create_mesh(world_root, CylinderMesh.new(), base + Vector3(0.0, 3.4, -4.02), Vector3(2.8, 0.48, 2.8), material_cache["dark"], true, Vector3(PI * 0.5, 0.0, 0.0))
			for tooth in range(12):
				var angle := TAU * float(tooth) / 12.0
				var gear_pos := base + Vector3(cos(angle) * 1.55, 3.4 + sin(angle) * 1.55, -4.18)
				_create_mesh(world_root, BoxMesh.new(), gear_pos, Vector3(0.42, 0.72, 0.34), material_cache["cream"], true, Vector3(0.0, 0.0, -angle))
			_create_mesh(world_root, BoxMesh.new(), base + Vector3(0.0, 0.35, 0.0), Vector3(9.0, 0.7, 8.4), material_cache["dark"], true)
			_add_ink_puddle(base + Vector3(0.0, 0.06, -5.0), 2.8 + float(i % 2) * 0.6)


func _create_pipes() -> void:
	for side in [-1.0, 1.0]:
		for level in range(3):
			var y := 8.1 - float(level) * 2.45
			var radius := 0.30 if level == 0 else 0.18
			var start := Vector3(side * 33.5, y, 33.0)
			var finish := Vector3(side * 33.5, y, -35.0)
			_add_pipe(start, finish, radius, material_cache["dark"])
			for z in [20.0, 2.0, -16.0, -31.0]:
				_add_pipe(Vector3(side * 33.5, y, z), Vector3(side * 26.0, y, z), radius * 0.78, material_cache["rust"])
	for x in [-24.0, -12.0, 12.0, 24.0]:
		_add_pipe(Vector3(x, 10.1, 31.0), Vector3(x, 10.1, -31.0), 0.14, material_cache["rust"])


func _add_pipe(from: Vector3, to: Vector3, radius: float, material: Material) -> void:
	var diff := to - from
	var pipe := CylinderMesh.new()
	pipe.top_radius = radius
	pipe.bottom_radius = radius
	pipe.height = diff.length()
	_create_mesh(world_root, pipe, (from + to) * 0.5, Vector3.ONE, material, true, Quaternion(Vector3.UP, diff.normalized()).get_euler())


func _create_ink_pools() -> void:
	for i in range(19):
		var x := rng.randf_range(-30.0, 30.0)
		var z := rng.randf_range(-31.0, 32.0)
		var radius := rng.randf_range(0.4, 2.2)
		_add_ink_puddle(Vector3(x, 0.012 + float(i) * 0.0001, z), radius)


func _add_ink_puddle(pos: Vector3, radius: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 0.96
	mesh.height = 0.018
	var mat: Material = material_cache["ink_liquid"]
	_create_mesh(world_root, mesh, pos, Vector3(rng.randf_range(0.65, 1.3), 1.0, rng.randf_range(0.65, 1.4)), mat, false)
	for drop in range(randi_range(2, 6)):
		var angle := rng.randf_range(0.0, TAU)
		var distance := radius * rng.randf_range(0.55, 1.3)
		var blob := SphereMesh.new()
		blob.radius = 0.12
		blob.height = 0.24
		_create_mesh(world_root, blob, pos + Vector3(cos(angle) * distance, 0.015, sin(angle) * distance), Vector3(rng.randf_range(0.7, 1.4), 0.08, rng.randf_range(0.6, 1.2)), mat, false)


func _create_scatter_props() -> void:
	for i in range(12):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := 29.0 - float(i) * 5.1
		var crate_pos := Vector3(side * rng.randf_range(12.0, 20.0), 0.7, z)
		var size := Vector3(rng.randf_range(1.0, 2.2), rng.randf_range(0.9, 1.6), rng.randf_range(1.0, 2.0))
		_create_mesh(world_root, BoxMesh.new(), crate_pos, size, material_cache["cream"] if i % 3 == 0 else material_cache["rust"], true, Vector3(0.0, rng.randf_range(-0.28, 0.28), 0.0))
		for slat in range(3):
			var y := crate_pos.y - size.y * 0.30 + float(slat) * size.y * 0.30
			_create_mesh(world_root, BoxMesh.new(), crate_pos + Vector3(0.0, y - crate_pos.y, -size.z * 0.51), Vector3(size.x * 0.86, 0.055, 0.09), material_cache["dark"], false)
	for i in range(6):
		var pos := Vector3(-15.0 + float(i) * 6.0, 1.5, 17.0 - float(i % 2) * 5.0)
		_create_mesh(world_root, CylinderMesh.new(), pos, Vector3(0.8, 2.8, 0.8), material_cache["dark"], true)
		_create_mesh(world_root, CylinderMesh.new(), pos + Vector3(0.0, 1.1, 0.0), Vector3(0.88, 0.18, 0.88), material_cache["rust"], true)
		_create_mesh(world_root, CylinderMesh.new(), pos + Vector3(0.0, -1.1, 0.0), Vector3(0.88, 0.18, 0.88), material_cache["rust"], true)
		_create_mesh(world_root, SphereMesh.new(), pos + Vector3(0.0, 0.0, -0.42), Vector3(0.34, 0.42, 0.10), material_cache["lamp"], false)
	_create_catwalk()


func _create_catwalk() -> void:
	for side in [-1.0, 1.0]:
		_create_mesh(world_root, BoxMesh.new(), Vector3(side * 27.0, 8.0, 4.0), Vector3(9.0, 0.35, 51.0), material_cache["dark"], true)
		for i in range(10):
			var z := 28.0 - float(i) * 5.2
			_create_mesh(world_root, BoxMesh.new(), Vector3(side * 27.0, 7.75, z), Vector3(8.0, 0.12, 0.11), material_cache["rust"], false)
		for z in [-18.0, 2.0, 22.0]:
			_create_mesh(world_root, BoxMesh.new(), Vector3(side * 27.0, 3.95, z), Vector3(0.35, 8.1, 0.35), material_cache["dark"], true)


func _create_stage_lights() -> void:
	for i in range(7):
		var z := 28.0 - float(i) * 9.2
		var light := OmniLight3D.new()
		light.position = Vector3(0.0, 9.1, z)
		light.light_color = Color(1.0, 0.68, 0.37) if i % 2 == 0 else Color(0.73, 0.78, 0.57)
		light.light_energy = 0.75 if i % 2 == 0 else 0.42
		light.omni_range = 13.0
		light.shadow_enabled = i == 2 or i == 5
		world_root.add_child(light)
		var bulb := SphereMesh.new()
		bulb.radius = 0.13
		bulb.height = 0.26
		_create_mesh(world_root, bulb, light.position + Vector3(0.0, -0.55, 0.0), Vector3.ONE, material_cache["lamp"] if i % 2 == 0 else material_cache["cold_lamp"], false)
		if i == 1 or i == 5:
			flicker_lights.append({"light": light, "energy": light.light_energy, "phase": rng.randf_range(0.0, TAU), "strength": 0.24})
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var fixture_pos := Vector3(side * 37.55, 8.1, 12.0 - float(i) * 30.0)
		_create_mesh(world_root, BoxMesh.new(), fixture_pos, Vector3(0.18, 0.55, 0.92), material_cache["red_lamp"], false)
		var emergency := OmniLight3D.new()
		emergency.name = "RedEmergencyBeacon_%d" % i
		emergency.position = Vector3(side * 36.9, 8.1, 12.0 - float(i) * 30.0)
		emergency.light_color = Color(1.0, 0.14, 0.085)
		emergency.light_energy = 0.78
		emergency.omni_range = 10.0
		emergency.shadow_enabled = false
		world_root.add_child(emergency)
		flicker_lights.append({"light": emergency, "energy": emergency.light_energy, "phase": rng.randf_range(0.0, TAU), "strength": 0.42})


func _update_stage_lights() -> void:
	for i in range(flicker_lights.size() - 1, -1, -1):
		var entry: Dictionary = flicker_lights[i]
		var light: OmniLight3D = entry["light"]
		if not is_instance_valid(light):
			flicker_lights.remove_at(i)
			continue
		var phase := game_time + float(entry["phase"])
		var variation := sin(phase * 7.1) * 0.055 + sin(phase * 17.7) * 0.025
		var outage := 0.22 if sin(phase * 0.31) > 0.996 else 1.0
		light.light_energy = float(entry["energy"]) * maxf(0.18, 1.0 + variation * float(entry["strength"]) * 5.0) * outage


func _create_static_box(label: String, pos: Vector3, size: Vector3, material: Material, collider: bool) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 1
	world_root.add_child(body)
	var mesh := BoxMesh.new()
	mesh.size = size
	_create_mesh(body, mesh, Vector3.ZERO, Vector3.ONE, material, true)
	if collider:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)


func _create_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, scale: Vector3, material: Material, outlined: bool = true, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	if outlined and outline_material != null:
		var stroke := MeshInstance3D.new()
		stroke.mesh = mesh
		stroke.material_override = outline_material
		stroke.position = pos
		stroke.rotation = rotation
		stroke.scale = scale
		stroke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(stroke)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.rotation = rotation
	instance.scale = scale
	instance.material_override = material
	parent.add_child(instance)
	return instance


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Pathfinder"
	player.position = Vector3(0.0, 0.08, 25.0)
	player.collision_layer = 1
	player.collision_mask = 1
	player.floor_snap_length = 0.42
	player.floor_max_angle = deg_to_rad(48.0)
	add_child(player)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.39
	capsule.height = 1.82
	player_shape = CollisionShape3D.new()
	player_shape.shape = capsule
	player_shape.position.y = 0.91
	player.add_child(player_shape)
	player_visual = Node3D.new()
	player_visual.name = "InkIllustrationRig"
	player.add_child(player_visual)
	rig = _build_character_illustration(player_visual, true, false, 1.0, "hero")
	player_visual.visible = false
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0.0, 1.60, 0.0)
	player.add_child(camera_pivot)
	camera = Camera3D.new()
	camera.name = "ShoulderCamera"
	camera.position = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	camera.fov = 82.0
	camera.current = true
	camera_pivot.add_child(camera)
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)
	flashlight = SpotLight3D.new()
	flashlight.name = "PocketSearchlight"
	flashlight.position = Vector3(0.0, 0.0, -0.2)
	flashlight.rotation = Vector3.ZERO
	flashlight.light_color = Color(1.0, 0.86, 0.64)
	flashlight.light_energy = 3.0
	flashlight.spot_range = 21.0
	flashlight.spot_angle = 42.0
	# The key and two stage spots cast shadows; leaving this camera light unshadowed
	# avoids another moving shadow map on the compatibility renderer.
	flashlight.shadow_enabled = false
	camera.add_child(flashlight)
	_build_first_person_arms()
	_build_weapon_model()
	var muzzle_mesh := SphereMesh.new()
	muzzle_mesh.radius = 0.19
	muzzle_mesh.height = 0.38
	muzzle_flash = _create_mesh(gun_root, muzzle_mesh, Vector3(0.0, 0.0, -1.0), Vector3(0.55, 0.55, 1.5), material_cache["lamp"], false)
	muzzle_flash.visible = false
	muzzle_light = OmniLight3D.new()
	muzzle_light.position = Vector3(0.0, 0.0, -1.0)
	muzzle_light.light_color = Color(1.0, 0.65, 0.34)
	muzzle_light.light_energy = 0.0
	muzzle_light.omni_range = 5.0
	gun_root.add_child(muzzle_light)


func _build_character_illustration(parent: Node3D, hero: bool, boss: bool, size: float, kind: String = "hero") -> Dictionary:
	var model := Node3D.new()
	model.name = "IllustratedBody"
	model.scale = Vector3.ONE * size
	parent.add_child(model)
	var is_brute := kind == "brute"
	var is_inkguard := kind == "inkguard"
	var coat: Material = material_cache["cream"] if hero else material_cache["dark"]
	var trim: Material = material_cache["rust"] if hero else material_cache["wall"]
	var glove: Material = material_cache["ivory"] if hero else material_cache["cream"]
	if boss:
		coat = material_cache["dark"]
		trim = material_cache["rust"]
		glove = material_cache["rust"]
	var body := CapsuleMesh.new()
	body.radius = (0.45 if is_brute else (0.31 if is_inkguard else 0.35)) if not boss else 0.66
	body.height = (1.24 if is_brute else (1.28 if is_inkguard else 1.12)) if not boss else 2.0
	var torso_scale := Vector3(1.32, 1.08, 1.12) if is_brute else (Vector3(0.82, 1.17, 0.82) if is_inkguard else Vector3(1.1, 1.0, 0.88))
	var body_node := _create_mesh(model, body, Vector3(0.0, 0.95 if not boss else 1.55, 0.0), torso_scale, coat, true)
	var bib := BoxMesh.new()
	bib.size = Vector3(0.45, 0.52, 0.10) if not boss else Vector3(0.91, 0.88, 0.18)
	_create_mesh(model, bib, Vector3(0.0, 1.06 if not boss else 1.72, -0.318 if not boss else -0.60), Vector3.ONE, trim, true)
	var head := SphereMesh.new()
	head.radius = (0.27 if is_inkguard else (0.34 if is_brute else 0.30)) if not boss else 0.62
	head.height = head.radius * 2.0 if not boss else 1.24
	var head_node := _create_mesh(model, head, Vector3(0.0, 1.78 if not boss else 3.15, 0.0), Vector3(0.92, 1.0, 0.90) if is_inkguard else Vector3(1.05, 1.0, 0.92), glove, true)
	var face := SphereMesh.new()
	face.radius = 0.205 if not boss else 0.42
	face.height = 0.40 if not boss else 0.78
	_create_mesh(model, face, Vector3(0.0, 1.76 if not boss else 3.12, -0.238 if not boss else -0.49), Vector3(1.0, 1.18, 0.36), material_cache["ink"], true)
	var eye_sides := [0.0] if is_inkguard else [-1.0, 1.0]
	for eye_side in eye_sides:
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = (0.082 if is_inkguard else (0.040 if is_brute else 0.048)) if not boss else 0.09
		eye_mesh.height = eye_mesh.radius * 2.0
		_create_mesh(model, eye_mesh, Vector3(eye_side * (0.0 if is_inkguard else (0.105 if is_brute else (0.078 if not boss else 0.17))), 1.80 if not boss else 3.15, -0.307 if not boss else -0.64), Vector3(1.0, 1.0, 0.58), material_cache["eye"] if hero else material_cache["red_lamp"], false)
	var collar := CylinderMesh.new()
	collar.top_radius = 0.18 if not boss else 0.32
	collar.bottom_radius = 0.23 if not boss else 0.40
	collar.height = 0.22 if not boss else 0.35
	_create_mesh(model, collar, Vector3(0.0, 1.43 if not boss else 2.55, 0.0), Vector3.ONE, material_cache["dark"], true)
	var arm_length := (0.76 if is_brute else (0.88 if is_inkguard else 0.69)) if not boss else 1.25
	var arm_radius := (0.22 if is_brute else (0.105 if is_inkguard else 0.13)) if not boss else 0.27
	var arm_pivots: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var shoulder := SphereMesh.new()
		shoulder.radius = (0.31 if is_brute else (0.19 if is_inkguard else 0.24)) if not boss else 0.46
		shoulder.height = shoulder.radius * 2.0
		_create_mesh(model, shoulder, Vector3(side * (0.43 if not boss else 0.86), 1.32 if not boss else 2.18, 0.0), Vector3(1.0, 1.08, 1.0), trim, true)
		var arm_pivot := Node3D.new()
		arm_pivot.position = Vector3(side * (0.48 if not boss else 0.95), 1.25 if not boss else 2.12, 0.0)
		model.add_child(arm_pivot)
		var arm := CapsuleMesh.new()
		arm.radius = arm_radius
		arm.height = arm_length
		_create_mesh(arm_pivot, arm, Vector3(0.0, -arm_length * 0.38, -0.02), Vector3(1.0, 1.0, 1.0), coat, true, Vector3(0.0, 0.0, side * -0.12))
		var hand := SphereMesh.new()
		hand.radius = 0.19 if not boss else 0.34
		hand.height = hand.radius * 2.0
		_create_mesh(arm_pivot, hand, Vector3(0.0, -arm_length * 0.79, -0.06), Vector3(1.0, 0.86, 0.82), glove, true)
		arm_pivots.append(arm_pivot)
	var leg_pivots: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var leg_pivot := Node3D.new()
		leg_pivot.position = Vector3(side * (0.19 if not boss else 0.39), 0.62 if not boss else 1.0, 0.0)
		model.add_child(leg_pivot)
		var leg := CapsuleMesh.new()
		leg.radius = (0.19 if is_brute else (0.12 if is_inkguard else 0.15)) if not boss else 0.27
		leg.height = (0.64 if is_brute else (0.82 if is_inkguard else 0.68)) if not boss else 1.0
		_create_mesh(leg_pivot, leg, Vector3(0.0, -0.30 if not boss else -0.42, 0.0), Vector3(1.05, 1.0, 0.90), coat, true)
		var boot := BoxMesh.new()
		boot.size = Vector3(0.35, 0.20, 0.50) if not boss else Vector3(0.63, 0.28, 0.75)
		_create_mesh(leg_pivot, boot, Vector3(0.0, -0.65 if not boss else -0.93, -0.11), Vector3.ONE, material_cache["dark"], true)
		leg_pivots.append(leg_pivot)
	if boss:
		_create_mesh(model, BoxMesh.new(), Vector3(0.0, 2.42, 0.18), Vector3(1.85, 0.62, 1.35), material_cache["rust"], true)
		for side in [-1.0, 1.0]:
			_create_mesh(model, CylinderMesh.new(), Vector3(side * 0.78, 2.52, -0.31), Vector3(0.48, 0.22, 0.48), material_cache["cream"], true, Vector3(PI * 0.5, 0.0, 0.0))
			_create_mesh(model, CylinderMesh.new(), Vector3(side * 1.12, 2.35, 0.18), Vector3(0.22, 0.8, 0.22), material_cache["rust"], true)
		for i in range(8):
			var angle := TAU * float(i) / 8.0
			_create_mesh(model, BoxMesh.new(), Vector3(cos(angle) * 0.84, 2.44 + sin(angle) * 0.84, -0.44), Vector3(0.19, 0.31, 0.16), material_cache["cream"], true, Vector3(0.0, 0.0, -angle))
		_create_mesh(model, SphereMesh.new(), Vector3(0.0, 2.43, -0.61), Vector3(0.27, 0.27, 0.12), material_cache["lamp"], false)
	else:
		var tie := BoxMesh.new()
		tie.size = Vector3(0.13, 0.50, 0.06)
		_create_mesh(model, tie, Vector3(0.0, 1.02, -0.385), Vector3.ONE, material_cache["rust"], false)
		if is_inkguard:
			_create_mesh(model, CylinderMesh.new(), Vector3(0.0, 2.05, 0.02), Vector3(0.10, 0.55, 0.10), material_cache["dark"], true)
			_create_mesh(model, SphereMesh.new(), Vector3(0.0, 2.34, 0.02), Vector3(0.18, 0.18, 0.18), material_cache["red_lamp"], false)
		elif is_brute:
			_create_mesh(model, BoxMesh.new(), Vector3(0.0, 1.02, -0.405), Vector3(0.68, 0.42, 0.15), material_cache["rust"], true)
			for side in [-1.0, 1.0]:
				_create_mesh(model, CylinderMesh.new(), Vector3(side * 0.37, 1.18, -0.27), Vector3(0.17, 0.38, 0.17), material_cache["dark"], true, Vector3(0.0, 0.0, PI * 0.5))
		for button_index in range(3):
			var button := SphereMesh.new()
			button.radius = 0.035
			button.height = 0.07
			_create_mesh(model, button, Vector3(0.0, 1.19 - float(button_index) * 0.17, -0.402), Vector3.ONE, material_cache["lamp"], false)
	return {"model": model, "arms": arm_pivots, "legs": leg_pivots, "body": body_node, "head": head_node}


func _build_weapon_model() -> void:
	gun_root = Node3D.new()
	gun_root.name = "FirstPersonCarbine"
	gun_root.position = gun_rest_position
	gun_root.scale = Vector3.ONE * gun_rest_scale
	camera.add_child(gun_root)
	_rebuild_weapon_model()


func _rebuild_weapon_model() -> void:
	for child in gun_root.get_children():
		if child == muzzle_flash or child == muzzle_light:
			continue
		child.queue_free()
	var barrel_length := 0.60
	var body_width := 0.22
	var mag_size := Vector3(0.12, 0.22, 0.18)
	if current_weapon == "RIVETER":
		barrel_length = 0.82
		body_width = 0.31
		mag_size = Vector3(0.24, 0.27, 0.28)
	elif current_weapon == "INKSPRAYER":
		barrel_length = 0.48
		body_width = 0.28
		mag_size = Vector3(0.21, 0.34, 0.25)
	elif current_weapon == "SPOOLRIFLE":
		barrel_length = 1.12
		body_width = 0.23
		mag_size = Vector3(0.12, 0.25, 0.20)
	elif current_weapon == "PAPERMAKER":
		barrel_length = 0.73
		body_width = 0.26
		mag_size = Vector3(0.18, 0.29, 0.22)
	elif current_weapon == "INKSHOT":
		barrel_length = 0.40
		body_width = 0.36
		mag_size = Vector3(0.24, 0.28, 0.30)
	_create_mesh(gun_root, BoxMesh.new(), Vector3(0.0, 0.0, -0.20), Vector3(body_width * 0.92, 0.15, 0.52), material_cache["dark"], true)
	_create_mesh(gun_root, BoxMesh.new(), Vector3(0.0, 0.085, -0.20), Vector3(body_width * 0.82, 0.052, 0.34), material_cache["rust"], true)
	_create_mesh(gun_root, BoxMesh.new(), Vector3(0.0, -0.12, -0.13), mag_size, material_cache["rust"], true)
	_create_mesh(gun_root, CylinderMesh.new(), Vector3(0.0, 0.0, -0.34 - barrel_length * 0.5), Vector3(0.06, barrel_length, 0.06), material_cache["dark"], true, Vector3(PI * 0.5, 0.0, 0.0))
	_create_mesh(gun_root, CylinderMesh.new(), Vector3(0.0, 0.0, -0.38 - barrel_length), Vector3(0.075, 0.12, 0.075), material_cache["rust"], true, Vector3(PI * 0.5, 0.0, 0.0))
	_create_mesh(gun_root, BoxMesh.new(), Vector3(0.0, 0.125, -0.18), Vector3(0.09, 0.045, 0.16), material_cache["lamp"], false)
	_create_mesh(gun_root, BoxMesh.new(), Vector3(0.0, 0.01, 0.15), Vector3(0.19, 0.10, 0.20), material_cache["dark"], true)
	_create_mesh(gun_root, BoxMesh.new(), Vector3(0.0, 0.155, -0.19), Vector3(0.07, 0.055, 0.08), material_cache["dark"], true)
	_create_mesh(gun_root, SphereMesh.new(), Vector3(0.0, 0.16, -0.20), Vector3(0.045, 0.045, 0.025), material_cache["cold_lamp"], false)
	if current_weapon == "SPOOLRIFLE":
		_create_mesh(gun_root, CylinderMesh.new(), Vector3(0.0, 0.18, -0.20), Vector3(0.12, 0.48, 0.12), material_cache["dark"], true)
		_create_mesh(gun_root, BoxMesh.new(), Vector3(0.0, 0.31, -0.20), Vector3(0.17, 0.11, 0.18), material_cache["lamp"], false)
	if current_weapon == "INKSHOT":
		for side in [-1.0, 1.0]:
			_create_mesh(gun_root, CylinderMesh.new(), Vector3(side * 0.11, 0.0, -0.43), Vector3(0.06, 0.55, 0.06), material_cache["cream"], true, Vector3(PI * 0.5, 0.0, 0.0))
	if current_weapon == "RIVETER":
		# Exposed flywheel and side piston make the heavy single-shot weapon legible.
		_create_mesh(gun_root, CylinderMesh.new(), Vector3(0.0, 0.17, -0.21), Vector3(0.13, 0.38, 0.13), material_cache["dark"], true)
		_create_mesh(gun_root, TorusMesh.new(), Vector3(0.0, 0.17, -0.21), Vector3(0.18, 0.045, 0.18), material_cache["lamp"], false)
		_create_mesh(gun_root, CylinderMesh.new(), Vector3(0.20, 0.04, -0.18), Vector3(0.075, 0.39, 0.075), material_cache["rust"], true, Vector3(0.0, 0.0, PI * 0.5))
		_create_mesh(gun_root, BoxMesh.new(), Vector3(0.20, -0.12, -0.18), Vector3(0.18, 0.10, 0.24), material_cache["cream"], true)
	if current_weapon == "INKSPRAYER":
		# A visible ink canister and feed hose distinguish the continuous sprayer.
		_create_mesh(gun_root, CylinderMesh.new(), Vector3(0.17, 0.05, 0.02), Vector3(0.15, 0.36, 0.15), material_cache["ink"], true)
		_create_mesh(gun_root, TorusMesh.new(), Vector3(0.17, 0.05, 0.02), Vector3(0.18, 0.055, 0.18), material_cache["rust"], true)
		_create_mesh(gun_root, CylinderMesh.new(), Vector3(0.17, -0.05, -0.24), Vector3(0.045, 0.42, 0.045), material_cache["cream"], true, Vector3(PI * 0.5, 0.0, 0.0))
	if current_weapon == "PAPERMAKER":
		# Twin paper-feed rollers and an upright guide mark the burst weapon.
		for side in [-1.0, 1.0]:
			_create_mesh(gun_root, CylinderMesh.new(), Vector3(side * 0.13, 0.11, -0.12), Vector3(0.085, 0.28, 0.085), material_cache["cream"], true)
			_create_mesh(gun_root, TorusMesh.new(), Vector3(side * 0.13, 0.11, -0.12), Vector3(0.105, 0.025, 0.105), material_cache["lamp"], false)
		_create_mesh(gun_root, BoxMesh.new(), Vector3(0.0, 0.24, -0.34), Vector3(0.31, 0.12, 0.20), material_cache["rust"], true)
	if is_instance_valid(muzzle_flash):
		var muzzle_position := Vector3(0.0, 0.0, -0.41 - barrel_length)
		muzzle_flash.position = muzzle_position
		muzzle_light.position = muzzle_position


func _build_first_person_arms() -> void:
	view_arms.clear()
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "SupportArm" if side < 0.0 else "WeaponArm"
		arm.position = Vector3(-0.16 if side < 0.0 else 0.30, -0.52, -0.52)
		arm.scale = Vector3.ONE * 0.60
		arm.set_meta("rest_position", arm.position)
		camera.add_child(arm)
		var sleeve := CapsuleMesh.new()
		sleeve.radius = 0.12
		sleeve.height = 0.66
		_create_mesh(arm, sleeve, Vector3(0.0, -0.13, -0.10), Vector3(1.0, 1.0, 1.0), material_cache["cream"], true, Vector3(0.54, 0.0, side * -0.48))
		var cuff := CylinderMesh.new()
		cuff.top_radius = 0.13
		cuff.bottom_radius = 0.145
		cuff.height = 0.12
		_create_mesh(arm, cuff, Vector3(0.0, -0.06, -0.32), Vector3.ONE, material_cache["rust"], true, Vector3(PI * 0.5, 0.0, 0.0))
		var hand := SphereMesh.new()
		hand.radius = 0.125
		hand.height = 0.24
		_create_mesh(arm, hand, Vector3(0.0, 0.0, -0.38), Vector3(1.0, 0.86, 0.76), material_cache["ivory"], true)
		view_arms.append(arm)


func _spawn_enemy(kind: String, pos: Vector3) -> void:
	var spawn_id := "L%d_%s_%.1f_%.1f_%.1f" % [level_index, kind, pos.x, pos.y, pos.z]
	if game_mode == "story" and persistent_story_spawn_enabled and story_defeated_enemy_ids.has(spawn_id):
		return
	var boss := kind == "press_warden"
	var size := 1.0
	var health := 120.0
	var shield_value := 60.0
	match kind:
		"inkguard":
			health = 175.0
			shield_value = 130.0
		"brute":
			health = 330.0
			shield_value = 110.0
			size = 1.3
		"press_warden":
			health = 1850.0
			shield_value = 1100.0
			size = 1.55
	var body := CharacterBody3D.new()
	body.name = kind.capitalize().replace("_", " ")
	body.position = pos
	body.collision_layer = 2
	body.collision_mask = 1
	body.add_to_group("ink_enemies")
	world_root.add_child(body)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42 * size
	capsule.height = 1.95 * size
	shape.shape = capsule
	shape.position.y = 0.96 * size
	body.add_child(shape)
	var visual := Node3D.new()
	visual.position.y = 0.03
	body.add_child(visual)
	var enemy_rig := _build_character_illustration(visual, false, boss, size, kind)
	var bar_root := Node3D.new()
	bar_root.name = "InkHealthDisplay"
	bar_root.position = Vector3(0.0, 2.70 * size, 0.0)
	body.add_child(bar_root)
	var bar_width := 2.0 if boss else 1.12
	var health_label := Label3D.new()
	health_label.name = "OpponentNameAndHealth"
	health_label.text = "%s  /  100%%" % kind.to_upper().replace("_", " ")
	health_label.position = Vector3(0.0, 0.34, 0.0)
	health_label.font_size = 18 if boss else 14
	health_label.pixel_size = 0.006
	health_label.modulate = Color(0.92, 0.82, 0.65)
	bar_root.add_child(health_label)
	_create_mesh(bar_root, BoxMesh.new(), Vector3(0.0, 0.0, 0.0), Vector3(bar_width, 0.12, 0.06), material_cache["dark"], false)
	var health_fill := _create_mesh(bar_root, BoxMesh.new(), Vector3.ZERO, Vector3(bar_width - 0.08, 0.075, 0.075), _emissive_material(Color(0.75, 0.28, 0.20), 0.45), false)
	var shield_fill := _create_mesh(bar_root, BoxMesh.new(), Vector3(0.0, 0.14, 0.01), Vector3(bar_width - 0.08, 0.055, 0.075), _emissive_material(Color(0.81, 0.77, 0.58), 0.42), false)
	enemies.append({"node": body, "visual": visual, "rig": enemy_rig, "bar": bar_root, "health_label": health_label, "health_fill": health_fill, "shield_fill": shield_fill, "bar_width": bar_width - 0.08, "kind": kind, "spawn_id": spawn_id, "health": health, "max_health": health, "shield": shield_value, "max_shield": shield_value, "fire": rng.randf_range(0.7, 2.2), "melee": 0.0, "phase": rng.randf_range(0.0, 6.0), "stun": 0.0, "shield_wait": 0.0, "size": size, "blocked_time": 0.0, "sidestep_time": 0.0, "sidestep_sign": 1.0, "spawn_position": pos, "last_seen": pos, "search_timer": 0.0, "patrol_phase": rng.randf_range(0.0, TAU), "ai_state": "patrol", "navigation_timer": 0.0, "navigation_path": PackedVector2Array(), "navigation_index": 0, "navigation_goal_x": INF, "navigation_goal_z": INF})
	if boss:
		boss_active = false
		body.position = pos
		# It wakes when the player reaches the end of the inkworks hall.
		body.visible = false
		body.collision_layer = 0
		body.set_meta("sleeping_boss", true)


func _add_pickup(weapon: String, pos: Vector3) -> void:
	var pickup_id := "L%d_%s_%.1f_%.1f_%.1f" % [level_index, weapon, pos.x, pos.y, pos.z]
	if game_mode == "story" and persistent_story_spawn_enabled and story_collected_pickup_ids.has(pickup_id):
		return
	var pickup := Node3D.new()
	pickup.name = weapon + "Pickup"
	pickup.position = pos
	world_root.add_child(pickup)
	var gun_color: Color = WEAPONS[weapon]["color"]
	_create_mesh(pickup, BoxMesh.new(), Vector3(0.0, 0.25, 0.0), Vector3(0.78, 0.16, 0.27), material_cache["dark"], true)
	_create_mesh(pickup, BoxMesh.new(), Vector3(-0.08, 0.36, 0.03), Vector3(0.38, 0.12, 0.34), material_cache["rust"], true)
	_create_mesh(pickup, CylinderMesh.new(), Vector3(0.38, 0.25, 0.0), Vector3(0.055, 0.30, 0.055), material_cache["cream"], true, Vector3(PI * 0.5, 0.0, 0.0))
	_create_mesh(pickup, TorusMesh.new(), Vector3(0.0, 0.12, 0.0), Vector3(0.54, 0.08, 0.54), _emissive_material(gun_color, 0.42), false, Vector3(PI * 0.5, 0.0, 0.0))
	if weapon == "SPOOLRIFLE":
		_create_mesh(pickup, CylinderMesh.new(), Vector3(-0.04, 0.48, 0.0), Vector3(0.11, 0.28, 0.11), material_cache["cream"], true)
	elif weapon == "INKSHOT":
		for side in [-1.0, 1.0]:
			_create_mesh(pickup, CylinderMesh.new(), Vector3(0.25, 0.25, side * 0.09), Vector3(0.045, 0.35, 0.045), material_cache["cream"], true, Vector3(PI * 0.5, 0.0, 0.0))
	elif weapon == "PAPERMAKER" or weapon == "INKSPRAYER":
		_create_mesh(pickup, CylinderMesh.new(), Vector3(-0.16, 0.20, 0.10), Vector3(0.16, 0.19, 0.16), material_cache["rust"], true)
	var label := Label3D.new()
	label.text = weapon + "   [E]"
	label.position = Vector3(0.0, 0.9, 0.0)
	label.font_size = 24
	label.pixel_size = 0.005
	label.modulate = gun_color
	pickup.add_child(label)
	pickups.append({"node": pickup, "weapon": weapon, "pickup_id": pickup_id, "phase": rng.randf_range(0.0, TAU)})


func _create_film_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var film := ColorRect.new()
	film.name = "InkFilmGrade"
	film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var film_material := ShaderMaterial.new()
	film_material.shader = load("res://shaders/ink_film.gdshader") as Shader
	film.material = film_material
	layer.add_child(film)
	film_overlay = film


func _apply_graphics_settings() -> void:
	if is_instance_valid(film_overlay):
		film_overlay.visible = post_processing_enabled
	if world_environment != null and world_environment.environment != null:
		world_environment.environment.glow_enabled = post_processing_enabled
		world_environment.environment.adjustment_enabled = true
		world_environment.environment.adjustment_brightness = brightness_setting
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_enabled else DisplayServer.WINDOW_MODE_WINDOWED)
		if not fullscreen_enabled:
			DisplayServer.window_set_size(WINDOW_RESOLUTIONS[clampi(window_resolution_index, 0, WINDOW_RESOLUTIONS.size() - 1)])


func _create_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	hud = Control.new()
	hud.name = "InkHud"
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.set_script(load("res://scripts/hud_3d.gd"))
	hud.set("game", self)
	layer.add_child(hud)


func _create_multiplayer_services() -> void:
	online_client = Node.new()
	online_client.name = "FirebaseMultiplayer"
	online_client.set_script(load("res://scripts/firebase_multiplayer.gd"))
	add_child(online_client)
	online_client.room_changed.connect(_on_online_room_changed)
	online_client.room_started.connect(_start_online_campaign)
	var layer := CanvasLayer.new()
	layer.name = "OnlineAccountLayer"
	layer.layer = 5
	add_child(layer)
	online_panel = Control.new()
	online_panel.name = "OnlineAccountPanel"
	online_panel.set_script(load("res://scripts/multiplayer_panel.gd"))
	layer.add_child(online_panel)
	online_panel.call("configure", self, online_client)


func _start_online_campaign() -> void:
	if state != MENU or not online_client.is_connected_to_room():
		return
	state = PLAYING
	selected_mode = "story"
	game_mode = "coop"
	pending_checkpoint_restore = false
	_load_campaign_level(0, "coop")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_start_dynamic_music()


func _on_online_room_changed(room: Dictionary) -> void:
	if room.is_empty():
		_clear_remote_players()
		return
	if room.get("status", "") == "finished" and game_mode == "coop":
		state = WON
		game_result = "LA ESCUADRA HA TERMINADO LA HISTORIA"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	var room_state: Variant = room.get("state", {})
	if not room_state is Dictionary or str(room_state.get("engine", "")) != "godot":
		return
	if room.get("status", "") == "playing" and state == MENU:
		_start_online_campaign()
	if state != PLAYING or game_mode != "coop":
		return
	_sync_remote_players(room.get("members", {}))
	if online_client.is_host:
		_apply_remote_enemy_hits(room.get("members", {}))
	else:
		_apply_shared_game_state(room_state)


func _sync_remote_players(members: Variant) -> void:
	if not members is Dictionary or not is_instance_valid(world_root):
		return
	var keep: Dictionary = {}
	for uid_value in members:
		var uid := str(uid_value)
		var member: Variant = members[uid_value]
		if uid == online_client.user_id or not member is Dictionary or not bool(member.get("online", true)):
			continue
		keep[uid] = true
		var avatar_data: Dictionary = remote_player_nodes.get(uid, {})
		if avatar_data.is_empty() or not is_instance_valid(avatar_data.get("node")):
			avatar_data = _create_remote_player(uid, str(member.get("name", "Compañero")))
		var target := Vector3(float(member.get("x", 0.0)), float(member.get("y", 0.08)), float(member.get("z", 0.0)))
		avatar_data["target"] = target
		avatar_data["yaw"] = float(member.get("rotationY", 0.0))
		avatar_data["label"].text = str(member.get("name", "Compañero"))
		remote_player_nodes[uid] = avatar_data
	for uid in remote_player_nodes.keys():
		if not keep.has(str(uid)):
			var data: Dictionary = remote_player_nodes[uid]
			if is_instance_valid(data.get("node")):
				data["node"].queue_free()
			remote_player_nodes.erase(uid)


func _create_remote_player(uid: String, display_name: String) -> Dictionary:
	var avatar := Node3D.new()
	avatar.name = "RemotePlayer_" + uid
	world_root.add_child(avatar)
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.42
	body_mesh.height = 1.65
	_create_mesh(avatar, body_mesh, Vector3(0.0, 0.86, 0.0), Vector3.ONE, material_cache["rust"], false)
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.25
	head_mesh.height = 0.5
	_create_mesh(avatar, head_mesh, Vector3(0.0, 1.82, 0.0), Vector3.ONE, material_cache["cream"], false)
	var label := Label3D.new()
	label.name = "PlayerName"
	label.text = display_name
	label.position = Vector3(0.0, 2.25, 0.0)
	label.font_size = 20
	label.pixel_size = 0.006
	label.modulate = Color(0.86, 0.76, 0.58)
	avatar.add_child(label)
	return {"node": avatar, "label": label, "target": avatar.position, "yaw": 0.0}


func _update_remote_player_nodes(delta: float) -> void:
	for data_value in remote_player_nodes.values():
		var data: Dictionary = data_value
		var avatar: Node3D = data["node"]
		if not is_instance_valid(avatar):
			continue
		avatar.position = avatar.position.lerp(data["target"], clampf(delta * 12.0, 0.0, 1.0))
		avatar.rotation.y = lerp_angle(avatar.rotation.y, float(data["yaw"]), clampf(delta * 10.0, 0.0, 1.0))


func _clear_remote_players() -> void:
	for data_value in remote_player_nodes.values():
		var data: Dictionary = data_value
		if is_instance_valid(data.get("node")):
			data["node"].queue_free()
	remote_player_nodes.clear()


func _apply_remote_enemy_hits(members: Variant) -> void:
	if not members is Dictionary:
		return
	for uid_value in members:
		var uid := str(uid_value)
		if uid == online_client.user_id:
			continue
		var member: Variant = members[uid_value]
		if not member is Dictionary:
			continue
		var hit_sequence := int(member.get("hitSeq", 0))
		if hit_sequence <= int(network_hit_sequences.get(uid, 0)):
			continue
		network_hit_sequences[uid] = hit_sequence
		var target_id := str(member.get("hitTarget", ""))
		for enemy_index in range(enemies.size()):
			if str(enemies[enemy_index]["spawn_id"]) == target_id:
				var enemy_node: Node3D = enemies[enemy_index]["node"]
				_damage_enemy(enemy_index, clampf(float(member.get("hitDamage", 0.0)), 1.0, 80.0), enemy_node.global_position + Vector3.UP)
				break


func _update_network_sync(delta: float) -> void:
	if game_mode != "coop" or not online_client.is_connected_to_room():
		return
	online_client.update_local_state(player.global_position, camera_yaw, player_health)
	if not online_client.is_host:
		return
	network_snapshot_timer -= delta
	if network_snapshot_timer > 0.0:
		return
	network_snapshot_timer = 0.30
	var shared_enemies: Dictionary = {}
	for enemy in enemies:
		var enemy_node: Node3D = enemy["node"]
		if not is_instance_valid(enemy_node):
			continue
		shared_enemies[str(enemy["spawn_id"])] = {
			"kind": str(enemy["kind"]),
			"x": enemy_node.global_position.x,
			"y": enemy_node.global_position.y,
			"z": enemy_node.global_position.z,
			"health": float(enemy["health"]),
			"shield": float(enemy["shield"])
		}
	online_client.publish_game_state({
		"gameMode": "coop",
		"engine": "godot",
			"levelIndex": level_index,
			"puzzleProgress": puzzle_progress,
			"bossUnlocked": boss_unlocked,
			"exitUnlocked": exit_unlocked,
			"enemies": shared_enemies,
			"bossSequenceActive": final_boss_sequence_active,
			"bossSequencePhase": final_boss_sequence_phase,
			"bossSequenceTimer": final_boss_sequence_timer,
			"bossPosition": final_boss_node.global_position if is_instance_valid(final_boss_node) else Vector3.ZERO,
			"pressPosition": finale_machine.global_position if is_instance_valid(finale_machine) else Vector3.ZERO,
			"pressImpacted": finale_press_impacted,
			"bridgeDestroyed": finale_bridge_destroyed,
			"impactPosition": finale_impact_position
		})


func _smooth_shared_enemy_positions(delta: float) -> void:
	for enemy in enemies:
		if not enemy.has("network_target"):
			continue
		var node: Node3D = enemy["node"]
		if is_instance_valid(node):
			node.global_position = node.global_position.lerp(enemy["network_target"], clampf(delta * 10.0, 0.0, 1.0))


func _apply_shared_game_state(shared: Dictionary) -> void:
	var shared_level := clampi(int(shared.get("levelIndex", level_index)), 0, 2)
	if shared_level != level_index:
		_load_campaign_level(shared_level, "coop")
		state = PLAYING
	puzzle_progress = clampi(int(shared.get("puzzleProgress", puzzle_progress)), 0, puzzle_required)
	boss_unlocked = bool(shared.get("bossUnlocked", boss_unlocked))
	exit_unlocked = bool(shared.get("exitUnlocked", exit_unlocked))
	var shared_enemies: Variant = shared.get("enemies", {})
	var known: Dictionary = {}
	if shared_enemies is Dictionary:
		for spawn_id_value in shared_enemies:
			var spawn_id := str(spawn_id_value)
			known[spawn_id] = true
			var shared_enemy: Variant = shared_enemies[spawn_id_value]
			if not shared_enemy is Dictionary:
				continue
			for enemy in enemies:
				if str(enemy["spawn_id"]) != spawn_id:
					continue
				enemy["network_target"] = Vector3(float(shared_enemy.get("x", 0.0)), float(shared_enemy.get("y", 0.0)), float(shared_enemy.get("z", 0.0)))
				enemy["health"] = maxf(0.0, float(shared_enemy.get("health", enemy["health"])))
				enemy["shield"] = maxf(0.0, float(shared_enemy.get("shield", enemy["shield"])))
				_update_enemy_health_display(enemy)
				break
		for i in range(enemies.size() - 1, -1, -1):
			if not known.has(str(enemies[i]["spawn_id"])):
				if is_instance_valid(enemies[i]["node"]):
					enemies[i]["node"].queue_free()
				enemies.remove_at(i)
	var sequence_active := bool(shared.get("bossSequenceActive", false))
	if sequence_active and not final_boss_sequence_active:
		for enemy in enemies:
			if enemy["kind"] == "press_warden":
				final_boss_enemy = enemy
				final_boss_node = enemy["node"]
				final_boss_node.collision_layer = 0
				final_boss_node.collision_mask = 0
				enemy["finale_sequence"] = true
				final_boss_sequence_active = true
				break
	if sequence_active:
		final_boss_sequence_phase = int(shared.get("bossSequencePhase", final_boss_sequence_phase))
		final_boss_sequence_timer = float(shared.get("bossSequenceTimer", final_boss_sequence_timer))
		finale_impact_position = shared.get("impactPosition", finale_impact_position)
		if is_instance_valid(final_boss_node):
			final_boss_node.global_position = shared.get("bossPosition", final_boss_node.global_position)
			final_boss_enemy["visual"].rotation = Vector3.ZERO
		if is_instance_valid(finale_machine):
			finale_machine.global_position = shared.get("pressPosition", finale_machine.global_position)
	if bool(shared.get("pressImpacted", false)) and not finale_press_impacted:
		finale_impact_position = shared.get("impactPosition", finale_impact_position)
		finale_boss_hang_end = finale_impact_position
		_detonate_finale_ink_press()
	if bool(shared.get("bridgeDestroyed", false)) and not finale_bridge_destroyed:
		finale_bridge_destroyed = true
		_break_finale_bridge()
		for section in finale_bridge_sections:
			if is_instance_valid(section):
				section.position.y = -22.0
		if is_instance_valid(final_boss_node):
			final_boss_node.queue_free()
			final_boss_node = null
		if is_instance_valid(finale_machine):
			finale_machine.queue_free()
			finale_machine = null


func _unhandled_input(event: InputEvent) -> void:
	if state == PAUSED and not awaiting_rebind_action.is_empty():
		if event is InputEventKey and event.pressed and not event.echo:
			if event.physical_keycode == KEY_ESCAPE:
				awaiting_rebind_action = ""
			else:
				_apply_key_rebind(awaiting_rebind_action, event.physical_keycode)
		return
	if event.is_action_pressed("pause"):
		if state == PLAYING:
			if game_mode == "story":
				_save_story_progress()
			state = PAUSED
			pause_tab = "controls"
			pause_slider = ""
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif state == PAUSED:
			state = PLAYING
			pause_slider = ""
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ENTER:
		if state == MENU or state == WON or state == LOST:
			_start_run()
		elif state == PAUSED:
			state = PLAYING
			pause_slider = ""
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if event is InputEventKey and event.pressed and not event.echo and state == MENU:
		if event.keycode == KEY_1:
			selected_mode = "story"
		elif event.keycode == KEY_2:
			selected_mode = "survival"
		elif event.keycode == KEY_3:
			selected_mode = "parkour"
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if state == MENU:
			_handle_menu_click(event.position)
		elif state == PAUSED:
			_handle_pause_click(event.position)
		elif state == WON or state == LOST:
			_start_run()
		return
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pause_slider = ""
		return
	if event is InputEventMouseMotion and state == PAUSED and not pause_slider.is_empty():
		_update_pause_slider(event.position.x)
		return
	if event is InputEventMouseMotion and state == PLAYING and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and (not final_boss_sequence_active or final_boss_sequence_phase == 0):
		camera_yaw -= event.relative.x * mouse_sensitivity
		var vertical_look: float = -event.relative.y if not invert_mouse_y else event.relative.y
		camera_pitch = clampf(camera_pitch + vertical_look * mouse_sensitivity, -0.48, 0.36)
		camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)
	if state != PLAYING:
		return
	if event.is_action_pressed("jump") and player.is_on_floor():
		player.velocity.y = 7.2
		_play_sfx("footstep", -10.0, 1.45)
	if event is InputEventKey and event.pressed and not event.echo and event.is_action_pressed("move_forward"):
		if forward_tap_window > 0.0:
			sprint_latched = true
		else:
			forward_tap_window = 0.32
	if event.is_action_pressed("crouch"):
		_toggle_crouch()
	if event.is_action_pressed("grenade"):
		_throw_grenade()
	if event.is_action_pressed("reload"):
		_start_reload()
	if event.is_action_pressed("interact"):
		_try_pickup()


func _start_run() -> void:
	if state == MENU:
		state = PLAYING
		game_mode = selected_mode
		if selected_mode == "survival":
			_load_campaign_level(0, "survival")
		elif selected_mode == "parkour":
			_load_campaign_level(2, "parkour")
		else:
			game_mode = "story"
			level_index = 0
			story_defeated_enemy_ids.clear()
			story_collected_pickup_ids.clear()
			story_collected_supply_ids.clear()
			saved_checkpoint_state.clear()
			has_saved_story = true
			saved_story_completed = false
			saved_story_level = 0
			_save_story_progress()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_start_dynamic_music()
	else:
		get_tree().reload_current_scene()


func _continue_story() -> void:
	if not has_saved_story or saved_story_completed:
		return
	state = PLAYING
	selected_mode = "story"
	game_mode = "story"
	pending_checkpoint_restore = true
	_load_campaign_level(saved_story_level, "story")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_start_dynamic_music()


func _handle_pause_click(point: Vector2) -> void:
	var center_x := get_viewport().get_visible_rect().size.x * 0.5
	pause_slider = ""
	if pause_tab == "controls":
		var columns := [center_x - 315.0, center_x - 95.0, center_x + 125.0]
		if Rect2(center_x - 125.0, 546.0, 250.0, 38.0).has_point(point):
			_reset_key_bindings()
			return
		for i in range(REMAPPABLE_ACTIONS.size()):
			var rect := Rect2(columns[i % 3], 371.0 + float(i / 3) * 60.0, 190.0, 48.0)
			if rect.has_point(point):
				_begin_rebind(REMAPPABLE_ACTIONS[i])
				return
	if Rect2(center_x - 350.0, 275.0, 210.0, 58.0).has_point(point):
		pause_tab = "controls"
	elif Rect2(center_x - 105.0, 275.0, 210.0, 58.0).has_point(point):
		pause_tab = "settings"
	elif Rect2(center_x + 140.0, 275.0, 210.0, 58.0).has_point(point):
		pause_tab = "audio"
	elif Rect2(center_x - 350.0, 658.0, 210.0, 56.0).has_point(point):
		_resume_from_pause()
	elif Rect2(center_x - 105.0, 658.0, 210.0, 56.0).has_point(point):
		_restart_current_level()
	elif Rect2(center_x + 140.0, 658.0, 210.0, 56.0).has_point(point):
		_return_to_main_menu()
	elif pause_tab == "settings" and Rect2(center_x - 285.0, 405.0, 260.0, 30.0).has_point(point):
		pause_slider = "sensitivity"
		_update_pause_slider(point.x)
	elif pause_tab == "settings" and Rect2(center_x - 285.0, 487.0, 260.0, 30.0).has_point(point):
		pause_slider = "fov"
		_update_pause_slider(point.x)
	elif pause_tab == "settings" and Rect2(center_x - 285.0, 569.0, 260.0, 30.0).has_point(point):
		pause_slider = "brightness"
		_update_pause_slider(point.x)
	elif pause_tab == "settings" and Rect2(center_x + 35.0, 380.0, 260.0, 38.0).has_point(point):
		invert_mouse_y = not invert_mouse_y
		_save_settings()
	elif pause_tab == "settings" and Rect2(center_x + 35.0, 430.0, 260.0, 38.0).has_point(point):
		head_bob_enabled = not head_bob_enabled
		_save_settings()
	elif pause_tab == "settings" and Rect2(center_x + 35.0, 480.0, 260.0, 38.0).has_point(point):
		fullscreen_enabled = not fullscreen_enabled
		_apply_graphics_settings()
		_save_settings()
	elif pause_tab == "settings" and Rect2(center_x + 35.0, 530.0, 260.0, 38.0).has_point(point):
		post_processing_enabled = not post_processing_enabled
		_apply_graphics_settings()
		_save_settings()
	elif pause_tab == "settings" and Rect2(center_x + 35.0, 580.0, 260.0, 38.0).has_point(point):
		window_resolution_index = (window_resolution_index + 1) % WINDOW_RESOLUTIONS.size()
		_apply_graphics_settings()
		_save_settings()
	elif pause_tab == "audio":
		if Rect2(center_x - 180.0, 405.0, 360.0, 16.0).has_point(point):
			pause_slider = "master_volume"
		elif Rect2(center_x - 180.0, 470.0, 360.0, 16.0).has_point(point):
			pause_slider = "music_volume"
		elif Rect2(center_x - 180.0, 535.0, 360.0, 16.0).has_point(point):
			pause_slider = "effects_volume"
		elif Rect2(center_x - 180.0, 600.0, 360.0, 16.0).has_point(point):
			pause_slider = "ambience_volume"
		elif Rect2(center_x - 95.0, 615.0, 190.0, 34.0).has_point(point):
			ambience_captions_enabled = not ambience_captions_enabled
			_save_settings()
		if not pause_slider.is_empty():
			_update_pause_slider(point.x)


func _resume_from_pause() -> void:
	state = PLAYING
	pause_slider = ""
	awaiting_rebind_action = ""
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _restart_current_level() -> void:
	if game_mode == "story":
		var level_prefix := "L%d_" % level_index
		for ids in [story_defeated_enemy_ids, story_collected_pickup_ids, story_collected_supply_ids]:
			for item_id in ids.keys():
				if str(item_id).begins_with(level_prefix):
					ids.erase(item_id)
		pending_checkpoint_restore = false
	elif game_mode == "survival":
		score = 0
	state = PLAYING
	pause_slider = ""
	awaiting_rebind_action = ""
	_load_campaign_level(level_index, game_mode)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_start_dynamic_music()


func _return_to_main_menu() -> void:
	if game_mode == "story":
		_save_story_progress()
	selected_mode = game_mode
	state = MENU
	pause_slider = ""
	awaiting_rebind_action = ""
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene()


func _update_pause_slider(pointer_x: float) -> void:
	var center_x := get_viewport().get_visible_rect().size.x * 0.5
	var amount := clampf((pointer_x - (center_x - 285.0)) / 260.0, 0.0, 1.0) if pause_slider in ["sensitivity", "fov", "brightness"] else clampf((pointer_x - (center_x - 180.0)) / 360.0, 0.0, 1.0)
	if pause_slider == "sensitivity":
		mouse_sensitivity = lerpf(0.0010, 0.0070, amount)
	elif pause_slider == "fov":
		camera_fov_setting = lerpf(60.0, 100.0, amount)
		camera.fov = camera_fov_setting
	elif pause_slider == "brightness":
		brightness_setting = lerpf(0.65, 1.35, amount)
		_apply_graphics_settings()
	elif pause_slider == "master_volume":
		master_volume = amount
	elif pause_slider == "music_volume":
		music_volume = amount
	elif pause_slider == "effects_volume":
		effects_volume = amount
	elif pause_slider == "ambience_volume":
		ambience_volume = amount
	_apply_audio_mix()
	_save_settings()


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load("user://inkbound_settings.cfg") != OK:
		return
	mouse_sensitivity = float(config.get_value("controls", "sensitivity", mouse_sensitivity))
	invert_mouse_y = bool(config.get_value("controls", "invert_y", false))
	head_bob_enabled = bool(config.get_value("video", "head_bob", true))
	camera_fov_setting = float(config.get_value("video", "field_of_view", camera_fov_setting))
	brightness_setting = clampf(float(config.get_value("video", "brightness", brightness_setting)), 0.65, 1.35)
	fullscreen_enabled = bool(config.get_value("video", "fullscreen", fullscreen_enabled))
	post_processing_enabled = bool(config.get_value("video", "post_processing", post_processing_enabled))
	window_resolution_index = clampi(int(config.get_value("video", "resolution_index", window_resolution_index)), 0, WINDOW_RESOLUTIONS.size() - 1)
	master_volume = clampf(float(config.get_value("audio", "master_volume", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(config.get_value("audio", "music_volume", music_volume)), 0.0, 1.0)
	effects_volume = clampf(float(config.get_value("audio", "effects_volume", effects_volume)), 0.0, 1.0)
	ambience_volume = clampf(float(config.get_value("audio", "ambience_volume", ambience_volume)), 0.0, 1.0)
	ambience_captions_enabled = bool(config.get_value("audio", "ambience_captions", ambience_captions_enabled))
	if camera != null:
		camera.fov = camera_fov_setting


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("controls", "sensitivity", mouse_sensitivity)
	config.set_value("controls", "invert_y", invert_mouse_y)
	config.set_value("video", "head_bob", head_bob_enabled)
	config.set_value("video", "field_of_view", camera_fov_setting)
	config.set_value("video", "brightness", brightness_setting)
	config.set_value("video", "fullscreen", fullscreen_enabled)
	config.set_value("video", "post_processing", post_processing_enabled)
	config.set_value("video", "resolution_index", window_resolution_index)
	var key_bindings := {}
	for action in REMAPPABLE_ACTIONS:
		key_bindings[action] = _key_for_action(action)
	config.set_value("controls", "key_bindings", key_bindings)
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "effects_volume", effects_volume)
	config.set_value("audio", "ambience_volume", ambience_volume)
	config.set_value("audio", "ambience_captions", ambience_captions_enabled)
	config.save("user://inkbound_settings.cfg")


func _apply_master_volume() -> void:
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		AudioServer.set_bus_volume_db(master_bus, linear_to_db(maxf(master_volume, 0.001)))


func _apply_audio_mix() -> void:
	_apply_master_volume()
	if is_instance_valid(ambience_player):
		ambience_player.volume_db = -22.0 + linear_to_db(maxf(ambience_volume, 0.001))
	if is_instance_valid(spatial_ambience):
		spatial_ambience.volume_db = -15.0 + linear_to_db(maxf(ambience_volume, 0.001))
	if music_players.size() >= 2:
		var calm_weight := lerpf(0.42, 0.10, music_intensity)
		var danger_weight := lerpf(0.001, 0.46, music_intensity)
		music_players[0].volume_db = -10.0 + linear_to_db(maxf(0.001, calm_weight)) + linear_to_db(maxf(music_volume, 0.001))
		music_players[1].volume_db = -11.0 + linear_to_db(maxf(0.001, danger_weight)) + linear_to_db(maxf(music_volume, 0.001))
	for record in story_records:
		if is_instance_valid(record["playback"]):
			record["playback"].volume_db = -7.0 + linear_to_db(maxf(effects_volume, 0.001))


func _update_ambient_events(delta: float) -> void:
	ambient_caption_timer = maxf(0.0, ambient_caption_timer - delta)
	if spatial_ambience == null or not sfx_streams.has("distant_press") or not sfx_streams.has("ink_whisper"):
		return
	ambient_event_timer = maxf(0.0, ambient_event_timer - delta)
	if ambient_event_timer > 0.0:
		return
	var event_names := ["distant_press", "ink_whisper"]
	var event_name: String = event_names[rng.randi_range(0, event_names.size() - 1)]
	var offset := Vector3(rng.randf_range(-18.0, 18.0), rng.randf_range(1.2, 3.0), rng.randf_range(-18.0, 18.0))
	if Vector2(offset.x, offset.z).length() < 9.0:
		offset.x += 12.0
	spatial_ambience.global_position = player.global_position + offset
	spatial_ambience.stream = sfx_streams[event_name]
	spatial_ambience.pitch_scale = rng.randf_range(0.88, 1.12)
	spatial_ambience.volume_db = rng.randf_range(-19.0, -13.0) + linear_to_db(maxf(ambience_volume, 0.001))
	spatial_ambience.play()
	ambient_caption_text = "[A lo lejos: una prensa mecánica retumba.]" if event_name == "distant_press" else "[Un susurro de tinta se desliza por el estudio.]"
	ambient_caption_timer = 4.0
	ambient_event_timer = rng.randf_range(18.0, 34.0)


func _toggle_crouch() -> void:
	if is_hiding:
		return
	is_crouched = not is_crouched
	var capsule := player_shape.shape as CapsuleShape3D
	capsule.height = 1.30 if is_crouched else 1.82
	player_shape.position.y = 0.65 if is_crouched else 0.91
	camera_pivot.position.y = 1.14 if is_crouched else 1.60


func _physics_process(delta: float) -> void:
	game_time += delta
	_update_stage_lights()
	explosion_sfx_cooldown = maxf(0.0, explosion_sfx_cooldown - delta)
	if state != PLAYING:
		if state == WON or state == LOST:
			for music_player in music_players:
				music_player.volume_db = move_toward(music_player.volume_db, -60.0, delta * 8.0)
		return
	if game_mode == "story":
		checkpoint_autosave_timer -= delta
		if checkpoint_autosave_timer <= 0.0:
			_save_story_progress()
	_update_ambient_events(delta)
	loot_feedback_timer = maxf(0.0, loot_feedback_timer - delta)
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	shot_flash_timer = maxf(0.0, shot_flash_timer - delta)
	hit_feedback_timer = maxf(0.0, hit_feedback_timer - delta)
	recoil = move_toward(recoil, 0.0, delta * 5.5)
	shield_recharge_delay = maxf(0.0, shield_recharge_delay - delta)
	if shield_recharge_delay <= 0.0:
		shield = minf(100.0, shield + delta * 14.0)
	forward_tap_window = maxf(0.0, forward_tap_window - delta)
	if reload_timer > 0.0:
		reload_timer -= delta
		if reload_timer <= 0.0:
			var magazine_size: int = int(WEAPONS[current_weapon]["mag"])
			var needed := magazine_size - magazine
			var loaded := mini(needed, reserve_ammo)
			magazine += loaded
			reserve_ammo -= loaded
	aiming = Input.is_action_pressed("aim")
	var move_x := Input.get_axis("move_left", "move_right")
	var move_z := Input.get_axis("move_back", "move_forward")
	if final_boss_sequence_active and final_boss_sequence_phase >= 1:
		move_x = 0.0
		move_z = 0.0
	if not Input.is_action_pressed("move_forward"):
		sprint_latched = false
	var forward := Vector3(-sin(camera_yaw), 0.0, -cos(camera_yaw))
	var right := Vector3(cos(camera_yaw), 0.0, -sin(camera_yaw))
	var move_direction := (right * move_x + forward * move_z).normalized()
	if is_hiding:
		move_direction = Vector3.ZERO
	var speed := 3.2 if is_crouched else (6.2 if aiming else 9.2)
	if sprint_latched and move_z > 0.0 and not aiming:
		speed = 12.4 if not is_crouched else speed
	if final_boss_sequence_active and final_boss_sequence_phase == 0:
		speed = minf(speed, 8.2)
	player.velocity.x = move_toward(player.velocity.x, move_direction.x * speed, delta * 32.0)
	player.velocity.z = move_toward(player.velocity.z, move_direction.z * speed, delta * 32.0)
	if not player.is_on_floor():
		player.velocity.y -= 22.0 * delta
	player.move_and_slide()
	if player.is_on_floor() and player.global_position.y > -4.0:
		last_safe_position = player.global_position
		last_safe_yaw = camera_yaw
	if player.global_position.y < -5.0:
		_respawn_after_fall()
		return
	footstep_timer -= delta
	if player.is_on_floor() and Vector2(player.velocity.x, player.velocity.z).length() > 2.0 and footstep_timer <= 0.0:
		_play_sfx("footstep", -16.0, rng.randf_range(0.82, 1.14))
		footstep_timer = 0.40 if not is_crouched else 0.58
	_update_player_pose(move_direction, delta)
	if Input.is_action_pressed("fire") and fire_cooldown <= 0.0 and reload_timer <= 0.0 and not final_boss_sequence_active:
		_fire_weapon()
	_update_target()
	_update_enemies(delta)
	_update_remote_player_nodes(delta)
	_update_network_sync(delta)
	_update_final_boss_sequence(delta)
	_check_finale_bridge_crossing()
	_update_finale_camera_shake(delta)
	_update_dynamic_music(delta)
	_update_shots(delta)
	_update_grenades(delta)
	_update_particles(delta)
	_update_pickups(delta)
	_update_supply_pickups(delta)
	_update_field_tools(delta)
	_update_doors(delta)
	_update_progress_gate(delta)
	_update_parkour_reels(delta)
	if game_mode == "survival" and enemies.is_empty():
		_spawn_survival_wave()
	if shot_flash_timer <= 0.0:
		muzzle_flash.visible = false
		muzzle_light.light_energy = 0.0
	if player_health <= 0.0:
		state = LOST
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _respawn_after_fall() -> void:
	player.global_position = last_safe_position
	player.velocity = Vector3.ZERO
	camera_yaw = last_safe_yaw
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)
	is_hiding = false
	is_crouched = false
	var capsule := player_shape.shape as CapsuleShape3D
	capsule.height = 1.82
	player_shape.position.y = 0.91
	camera_pivot.position.y = 1.60
	gun_root.visible = true
	player_health = maxf(1.0, player_health - 12.0)
	loot_feedback = "CAÍDA: REGRESASTE AL ÚLTIMO SUELO FIRME  •  -12 VIDA"
	loot_feedback_timer = 2.8
	_play_sfx("error", -6.0, 0.7)
	if game_mode == "story":
		_save_story_progress()


func _update_player_pose(move_direction: Vector3, delta: float) -> void:
	var moving := Vector2(player.velocity.x, player.velocity.z).length()
	var bob := sin(game_time * 12.0) * minf(moving * 0.0015, 0.026) if head_bob_enabled else 0.0
	if is_hiding:
		bob = 0.0
	camera_pivot.position.y = (1.14 if is_crouched else 1.60) + bob
	var step := sin(game_time * 10.0) * clampf(moving / 9.0, 0.0, 1.0) * 0.035
	for arm in view_arms:
		var rest_position: Vector3 = arm.get_meta("rest_position")
		arm.position = rest_position + Vector3(0.0, step * 0.48 - recoil * 0.025, 0.0)
		arm.rotation.x = recoil * 0.07
	var aim_weight := 1.0 if aiming else 0.0
	var reload_duration := float(WEAPONS[current_weapon]["reload"])
	var reload_progress := clampf(1.0 - reload_timer / reload_duration, 0.0, 1.0)
	var reload_swing := sin(reload_progress * PI) if reload_timer > 0.0 else 0.0
	var target_position := gun_rest_position.lerp(gun_aim_position, aim_weight)
	target_position.y += step - recoil * 0.10 - reload_swing * 0.08
	target_position.z += recoil * 0.17 + reload_swing * 0.06
	gun_root.position = gun_root.position.lerp(target_position, minf(delta * 12.0, 1.0))
	gun_root.rotation.x = lerp_angle(gun_root.rotation.x, -camera_pitch * 0.18 + recoil * 0.24 - reload_swing * 0.10, delta * 12.0)
	gun_root.rotation.z = lerp_angle(gun_root.rotation.z, reload_swing * 0.46, delta * 9.0)
	var target_scale := lerpf(gun_rest_scale, gun_aim_scale, aim_weight)
	gun_root.scale = gun_root.scale.lerp(Vector3.ONE * target_scale, minf(delta * 10.0, 1.0))
	var target_fov := camera_fov_setting - (8.0 if aiming else 0.0)
	camera.fov = lerpf(camera.fov, target_fov, minf(delta * 8.0, 1.0))
	if is_hiding:
		gun_root.visible = false
	else:
		gun_root.visible = true


func _update_target() -> void:
	# Never clear the tracked AI dictionary itself: enemy_focus may have pointed
	# at the same dictionary last frame, which erased its node and state fields.
	enemy_focus = {}
	var aim_hit := _aim_query()
	if aim_hit.is_empty():
		return
	var collider: Object = aim_hit["collider"]
	if collider is Node3D and collider.is_in_group("ink_enemies"):
		for enemy in enemies:
			if enemy["node"] == collider and float(enemy["health"]) > 0.0:
				enemy_focus = enemy.duplicate()
				return


func _aim_query(max_distance: float = -1.0) -> Dictionary:
	if camera == null:
		return {}
	var screen := get_viewport().get_visible_rect().size * 0.5
	var origin := camera.project_ray_origin(screen)
	var direction := camera.project_ray_normal(screen)
	var distance := float(WEAPONS[current_weapon]["range"]) if max_distance < 0.0 else max_distance
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * distance)
	query.exclude = [player.get_rid()]
	query.collision_mask = 3
	var exact_hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not exact_hit.is_empty() and exact_hit["collider"] is Node3D and exact_hit["collider"].is_in_group("ink_enemies"):
		return exact_hit
	# A narrow capsule assist covers the gap between an enemy's visible silhouette
	# and its physics capsule, while the second ray still prevents hits through walls.
	var best_hit: Dictionary = {}
	var best_distance := distance
	for enemy in enemies:
		var enemy_node: CharacterBody3D = enemy["node"]
		if not is_instance_valid(enemy_node) or float(enemy["health"]) <= 0.0 or not enemy_node.visible:
			continue
		var size := float(enemy["size"])
		var radius := 0.42 * size
		var body_height := 1.95 * size
		var along_ray := (enemy_node.global_position + Vector3(0.0, 0.96 * size, 0.0) - origin).dot(direction)
		if along_ray <= 0.0 or along_ray > distance or along_ray > best_distance:
			continue
		var closest_point := origin + direction * along_ray
		var axis_y := clampf(closest_point.y, enemy_node.global_position.y + radius, enemy_node.global_position.y + body_height - radius)
		var target := Vector3(enemy_node.global_position.x, axis_y, enemy_node.global_position.z)
		var horizontal_error := Vector2(closest_point.x - target.x, closest_point.z - target.z).length()
		if horizontal_error > radius + 0.12:
			continue
		var target_query := PhysicsRayQueryParameters3D.create(origin, target)
		target_query.exclude = [player.get_rid()]
		target_query.collision_mask = 3
		var target_hit := get_world_3d().direct_space_state.intersect_ray(target_query)
		if not target_hit.is_empty() and target_hit.get("collider") == enemy_node:
			best_hit = target_hit
			best_distance = along_ray
	if not best_hit.is_empty():
		return best_hit
	return exact_hit


func _fire_weapon() -> void:
	if magazine <= 0:
		_start_reload()
		return
	var data: Dictionary = WEAPONS[current_weapon]
	magazine -= 1
	fire_cooldown = float(data["interval"])
	recoil = 1.0 if current_weapon == "RIVETER" else 0.36
	shot_flash_timer = 0.065
	var shot_sound := "shot_" + current_weapon.to_lower()
	if not sfx_streams.has(shot_sound):
		shot_sound = "shot"
	_play_sfx(shot_sound, -5.0 if current_weapon == "INKSHOT" else -9.0, rng.randf_range(0.82, 1.06) if current_weapon in ["RIVETER", "INKSHOT", "SPOOLRIFLE"] else rng.randf_range(1.02, 1.22))
	muzzle_flash.visible = true
	muzzle_light.light_energy = 2.5 if current_weapon != "RIVETER" else 5.0
	for enemy in enemies:
		var enemy_node: Node3D = enemy["node"]
		if is_instance_valid(enemy_node) and enemy_node.global_position.distance_to(player.global_position) < 40.0:
			enemy["last_seen"] = player.global_position
			enemy["search_timer"] = maxf(float(enemy["search_timer"]), 5.0)
			enemy["ai_state"] = "investigate"
	var hit := _aim_query()
	if hit.is_empty():
		var origin := camera.global_position
		var direction := camera.project_ray_normal(get_viewport().get_visible_rect().size * 0.5)
		_spawn_ink_splatter(origin + direction * 25.0, Vector3.UP, 2)
		return
	var collider: Object = hit["collider"]
	if collider is Node3D and collider.is_in_group("ink_enemies"):
		for i in range(enemies.size() - 1, -1, -1):
			if enemies[i]["node"] == collider:
				if game_mode == "coop" and online_client.is_connected_to_room() and not online_client.is_host:
					online_client.report_enemy_hit(str(enemies[i]["spawn_id"]), float(data["damage"]))
					hit_feedback_timer = 0.18
				else:
					_damage_enemy(i, float(data["damage"]), hit["position"])
				break
	else:
		_spawn_ink_splatter(hit["position"], hit["normal"], 4)


func _start_reload() -> void:
	if reload_timer > 0.0 or magazine >= int(WEAPONS[current_weapon]["mag"]) or reserve_ammo <= 0:
		return
	reload_timer = float(WEAPONS[current_weapon]["reload"])
	_play_sfx("reload", -9.0, rng.randf_range(0.92, 1.08))


func _spawn_enemy_shot(enemy: Dictionary, direction: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.32
	var glowing := _emissive_material(Color(0.96, 0.48, 0.20), 1.8)
	var node := _create_mesh(world_root, mesh, enemy["node"].global_position + Vector3(0.0, 1.25 * float(enemy["size"]), 0.0), Vector3.ONE, glowing, false)
	shots.append({"node": node, "velocity": direction * (16.0 if enemy["kind"] != "press_warden" else 19.0), "life": 4.0, "damage": 11.0 if enemy["kind"] != "brute" else 17.0})
	_spawn_ink_splatter(node.global_position, direction, 2, true)


func _update_enemies(delta: float) -> void:
	if game_mode == "coop" and online_client != null and online_client.is_connected_to_room() and not online_client.is_host:
		_smooth_shared_enemy_positions(delta)
		return
	for i in range(enemies.size() - 1, -1, -1):
		var enemy: Dictionary = enemies[i]
		var node: CharacterBody3D = enemy["node"]
		if not is_instance_valid(node):
			enemies.remove_at(i)
			continue
		if bool(enemy.get("finale_sequence", false)):
			_update_final_boss_chase(enemy, delta)
			continue
		if enemy["kind"] == "press_warden" and not boss_active:
			if player.global_position.z < -12.0 and (level_index != 2 or boss_unlocked):
				boss_active = true
				node.visible = true
				node.collision_layer = 2
				node.set_meta("sleeping_boss", false)
			else:
				continue
		enemy["phase"] = float(enemy["phase"]) + delta
		enemy["fire"] = maxf(0.0, float(enemy["fire"]) - delta)
		enemy["melee"] = maxf(0.0, float(enemy["melee"]) - delta)
		enemy["stun"] = maxf(0.0, float(enemy["stun"]) - delta)
		enemy["attack_pose"] = maxf(0.0, float(enemy.get("attack_pose", 0.0)) - delta)
		enemy["shield_wait"] = maxf(0.0, float(enemy["shield_wait"]) - delta)
		if float(enemy["shield_wait"]) <= 0.0:
			enemy["shield"] = minf(float(enemy["max_shield"]), float(enemy["shield"]) + delta * 8.0)
		_update_enemy_health_display(enemy)
		var to_player: Vector3 = player.global_position - node.global_position
		var flat := Vector3(to_player.x, 0.0, to_player.z)
		var distance := flat.length()
		var sees_player := not is_hiding and distance < 40.0 and _enemy_has_line_of_sight(node, float(enemy["size"]))
		if sees_player:
			enemy["last_seen"] = player.global_position
			enemy["search_timer"] = 4.8 if enemy["kind"] != "press_warden" else 6.5
			enemy["ai_state"] = "engage"
		else:
			enemy["search_timer"] = maxf(0.0, float(enemy["search_timer"]) - delta)
			enemy["ai_state"] = "investigate" if float(enemy["search_timer"]) > 0.0 else "patrol"
		var movement_target: Vector3 = player.global_position
		if not sees_player:
			if float(enemy["search_timer"]) > 0.0:
				movement_target = enemy["last_seen"]
			else:
				var patrol_angle := float(enemy["phase"]) * 0.28 + float(enemy["patrol_phase"])
				movement_target = enemy["spawn_position"] + Vector3(cos(patrol_angle) * 1.8, 0.0, sin(patrol_angle) * 1.8)
		var to_movement_target := movement_target - node.global_position
		var movement_flat := Vector3(to_movement_target.x, 0.0, to_movement_target.z)
		var movement_distance := movement_flat.length()
		var actively_hunting := sees_player or float(enemy["search_timer"]) > 0.0
		if navigation_grid != null and actively_hunting and movement_distance > 1.0:
			movement_target = _navigation_target_for_enemy(enemy, node, movement_target, delta)
			to_movement_target = movement_target - node.global_position
			movement_flat = Vector3(to_movement_target.x, 0.0, to_movement_target.z)
			movement_distance = movement_flat.length()
		var speed := 3.2
		if enemy["kind"] == "inkguard":
			speed = 2.55
		elif enemy["kind"] == "brute":
			speed = 4.0 if sin(float(enemy["phase"]) * 0.9) > 0.60 else 1.75
		elif enemy["kind"] == "press_warden":
			speed = 2.15 if sin(float(enemy["phase"]) * 0.55) > 0.35 else 1.15
		if enemy["ai_state"] == "patrol":
			speed = 0.78
		elif enemy["ai_state"] == "investigate":
			speed *= 0.86
		var stop_distance := 3.5 if enemy["kind"] == "press_warden" else 2.4
		var should_advance := float(enemy["stun"]) <= 0.0 and movement_distance > (stop_distance if sees_player else (0.9 if actively_hunting else 0.16))
		if should_advance:
			var direction := movement_flat.normalized()
			if float(enemy["sidestep_time"]) > 0.0:
				enemy["sidestep_time"] = maxf(0.0, float(enemy["sidestep_time"]) - delta)
				var sidestep := Vector3(-direction.z, 0.0, direction.x) * float(enemy["sidestep_sign"])
				# Keep a forward component while escaping corners so the AI does not
				# circle one obstacle forever or repeatedly push into the same wall.
				direction = (direction * 0.58 + sidestep * 0.82).normalized()
			elif enemy["kind"] == "inkguard":
				var strafe := Vector3(-direction.z, 0.0, direction.x) * signf(sin(float(enemy["phase"]) * 1.3))
				direction = (direction * (0.30 if distance > 7.0 else -0.22) + strafe * 0.92).normalized()
			direction = _enemy_steering_direction(node, direction, float(enemy["size"]))
			node.velocity.x = direction.x * speed
			node.velocity.z = direction.z * speed
		else:
			node.velocity.x = move_toward(node.velocity.x, 0.0, delta * 8.0)
			node.velocity.z = move_toward(node.velocity.z, 0.0, delta * 8.0)
		if not node.is_on_floor():
			node.velocity.y -= 22.0 * delta
		var position_before_move := node.global_position
		node.move_and_slide()
		if should_advance:
			var displacement := Vector2(node.global_position.x - position_before_move.x, node.global_position.z - position_before_move.z).length()
			if displacement < maxf(0.003, delta * 0.12):
				enemy["blocked_time"] = float(enemy["blocked_time"]) + delta
				if float(enemy["blocked_time"]) >= 0.35 and float(enemy["sidestep_time"]) <= 0.0:
					enemy["sidestep_sign"] = -float(enemy["sidestep_sign"])
					enemy["sidestep_time"] = 1.10
					enemy["blocked_time"] = 0.0
			else:
				enemy["blocked_time"] = 0.0
		var face_direction := movement_flat
		if face_direction.length_squared() > 0.01:
			enemy["visual"].rotation.y = atan2(-face_direction.x, -face_direction.z)
		var rig_data: Dictionary = enemy["rig"]
		var legs: Array = rig_data["legs"]
		var motion_speed := Vector2(node.velocity.x, node.velocity.z).length()
		var stride := clampf(motion_speed * 0.16, 0.0, 0.72)
		var step := sin(float(enemy["phase"]) * (9.5 if enemy["kind"] != "press_warden" else 5.5)) * stride
		legs[0].rotation.x = step
		legs[1].rotation.x = -step
		var arms: Array = rig_data["arms"]
		var attack_weight := clampf(float(enemy["attack_pose"]) / 0.38, 0.0, 1.0)
		var hurt_weight := clampf(float(enemy["stun"]) / 0.12, 0.0, 1.0)
		arms[0].rotation.x = -step * 0.58 - attack_weight * 0.62 + hurt_weight * 0.28
		arms[1].rotation.x = step * 0.48 + attack_weight * 0.28 - hurt_weight * 0.22
		var rig_model: Node3D = rig_data["model"]
		rig_model.position.y = sin(float(enemy["phase"]) * 6.5) * (0.03 + stride * 0.045)
		rig_model.rotation.z = clampf(-node.velocity.x * 0.025, -0.13, 0.13) + sin(float(enemy["phase"]) * 3.0) * 0.035 + hurt_weight * sin(float(enemy["phase"]) * 38.0) * 0.12
		rig_model.rotation.x = attack_weight * 0.06 - stride * 0.025
		if sees_player and distance < 24.0 and float(enemy["fire"]) <= 0.0:
			var attack_dir := (player.global_position + Vector3(0.0, 1.0, 0.0) - (node.global_position + Vector3(0.0, 1.35 * float(enemy["size"]), 0.0))).normalized()
			_spawn_enemy_shot(enemy, attack_dir)
			enemy["fire"] = 1.35 if enemy["kind"] != "press_warden" else 0.82
			enemy["attack_pose"] = 0.38
		if sees_player and distance < 1.75 * float(enemy["size"]) and float(enemy["melee"]) <= 0.0:
			_hurt_player(12.0 if enemy["kind"] != "brute" else 19.0)
			enemy["melee"] = 1.1
			enemy["attack_pose"] = 0.42


func _start_final_boss_sequence(enemy: Dictionary) -> void:
	if final_boss_sequence_active:
		return
	final_boss_sequence_active = true
	final_boss_sequence_phase = 0
	final_boss_sequence_timer = 0.0
	final_boss_node = enemy["node"]
	final_boss_enemy = enemy
	finale_boss_spawn_id = str(enemy["spawn_id"])
	if final_boss_node.global_position.z < player.global_position.z:
		final_boss_node.global_position = Vector3(clampf(player.global_position.x, -30.0, 30.0), 0.0, player.global_position.z + 4.0)
	final_boss_node.velocity = Vector3.ZERO
	if is_instance_valid(finale_machine):
		finale_machine.global_position = final_boss_node.global_position + Vector3(0.0, 21.5, 0.0)
	enemy["finale_sequence"] = true
	enemy["health"] = 1.0
	enemy["shield"] = 0.0
	enemy["stun"] = 0.0
	exit_unlocked = true
	level_objective = "¡CORRE! LLEVA AL CAPATAZ HASTA LA MITAD DEL PUENTE"
	var health_label: Label3D = enemy["health_label"]
	health_label.text = "EL CAPATAZ  /  ¡CORRE!"
	health_label.modulate = Color(1.0, 0.32, 0.19)
	loot_feedback = "¡CORRE!  EL CAPATAZ TODAVÍA TE PERSIGUE"
	loot_feedback_timer = 4.4
	_play_sfx("error", -2.0, 0.58)


func _update_final_boss_chase(enemy: Dictionary, delta: float) -> void:
	var node: CharacterBody3D = enemy["node"]
	if not is_instance_valid(node) or final_boss_sequence_phase != 0:
		return
	var to_player := player.global_position - node.global_position
	var flat := Vector3(to_player.x, 0.0, to_player.z)
	var distance := flat.length()
	if distance > 1.25:
		var direction := _enemy_steering_direction(node, flat.normalized(), float(enemy["size"]))
		node.velocity.x = direction.x * 9.6
		node.velocity.z = direction.z * 9.6
		enemy["visual"].rotation.y = atan2(-direction.x, -direction.z)
	else:
		node.velocity.x = move_toward(node.velocity.x, 0.0, delta * 10.0)
		node.velocity.z = move_toward(node.velocity.z, 0.0, delta * 10.0)
	if not node.is_on_floor():
		node.velocity.y -= 22.0 * delta
	node.move_and_slide()
	if is_instance_valid(finale_machine):
		finale_machine.global_position.x = move_toward(finale_machine.global_position.x, clampf(node.global_position.x, -34.0, 34.0), delta * 9.6)
		finale_machine.global_position.z = move_toward(finale_machine.global_position.z, clampf(node.global_position.z, -70.0, 38.0), delta * 9.6)
	var rig_data: Dictionary = enemy["rig"]
	var legs: Array = rig_data["legs"]
	var run_cycle := sin(final_boss_sequence_timer * 15.0) * 0.72
	legs[0].rotation.x = run_cycle
	legs[1].rotation.x = -run_cycle
	rig_data["model"].position.y = absf(run_cycle) * 0.08


func _update_final_boss_sequence(delta: float) -> void:
	if not final_boss_sequence_active or state != PLAYING:
		return
	final_boss_sequence_timer += delta
	if final_boss_sequence_phase == 0 and is_instance_valid(final_boss_node):
		var player_mid_bridge := player.global_position.z <= -47.0 and player.global_position.z >= -59.0
		var boss_mid_bridge := final_boss_node.global_position.z <= -44.0 and final_boss_node.global_position.z >= -61.0
		var chase_distance := Vector2(player.global_position.x - final_boss_node.global_position.x, player.global_position.z - final_boss_node.global_position.z).length()
		if player_mid_bridge and boss_mid_bridge and chase_distance <= 9.0:
			final_boss_sequence_phase = 1
			final_boss_sequence_timer = 0.0
			finale_impact_position = final_boss_node.global_position
			finale_impact_position.x = clampf(finale_impact_position.x, -2.6, 2.6)
			finale_impact_position.z = clampf(finale_impact_position.z, -57.0, -46.0)
			final_boss_node.global_position = finale_impact_position
			finale_boss_hang_start = finale_impact_position
			finale_boss_hang_end = finale_impact_position
			finale_machine_start = finale_impact_position + Vector3(0.0, 21.5, 0.0)
			finale_machine_end = finale_impact_position + Vector3(0.0, 2.5, 0.0)
			_spawn_finale_ink_press(finale_machine_start)
			loot_feedback = "¡LA PRENSA SOBRE EL CAPATAZ!"
			loot_feedback_timer = 2.1
			_play_sfx("error", -1.0, 0.42)
	elif final_boss_sequence_phase == 1:
		var lift_progress := clampf(final_boss_sequence_timer / 1.35, 0.0, 1.0)
		if is_instance_valid(final_boss_node):
			final_boss_node.global_position = finale_boss_hang_start
			final_boss_enemy["visual"].rotation = Vector3.ZERO
			_aim_camera_at(final_boss_node.global_position + Vector3(0.0, 0.8, 0.0), delta)
		if lift_progress >= 1.0:
			final_boss_sequence_phase = 2
			final_boss_sequence_timer = 0.0
			loot_feedback = "LA PRENSA SE SUELTA"
			loot_feedback_timer = 1.4
	elif final_boss_sequence_phase == 2:
		var fall_progress := clampf(final_boss_sequence_timer / 1.2, 0.0, 1.0)
		if is_instance_valid(finale_machine):
			var eased_fall := fall_progress * fall_progress * fall_progress
			finale_machine.global_position = finale_machine_start.lerp(finale_machine_end, eased_fall)
		if is_instance_valid(final_boss_node):
			_aim_camera_at(final_boss_node.global_position + Vector3(0.0, 0.8, 0.0), delta)
		if fall_progress >= 1.0:
			final_boss_sequence_phase = 3
			final_boss_sequence_timer = 0.0
			finale_shake_time = 1.7
			_play_sfx("reload", -1.0, 0.52)
	elif final_boss_sequence_phase == 3 and final_boss_sequence_timer >= 0.48:
		_detonate_finale_ink_press()
		final_boss_sequence_phase = 4
		final_boss_sequence_timer = 0.0
	elif final_boss_sequence_phase == 4:
		if is_instance_valid(final_boss_node):
			final_boss_node.global_position = finale_boss_hang_end
			final_boss_enemy["visual"].rotation = Vector3.ZERO
			_aim_camera_at(final_boss_node.global_position + Vector3(0.0, 0.5, 0.0), delta)
		if is_instance_valid(finale_flash):
			var flash_scale := 0.25 + maxf(0.0, 0.42 - final_boss_sequence_timer) * 9.0
			finale_flash.scale = Vector3.ONE * flash_scale
		if final_boss_sequence_timer >= 3.2:
			final_boss_sequence_active = false
			final_boss_sequence_phase = 0
			final_boss_sequence_timer = 0.0
			finale_press_impacted = true
			exit_unlocked = true
			level_objective = "CRUZA TODO EL PUENTE; LLEGANDO AL OTRO LADO SE DERRUMBARA"
			camera_yaw = 0.0
			camera_pitch = -0.08
			camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)
			loot_feedback = "¡CRUZA EL PUENTE LARGO!"
			loot_feedback_timer = 5.0
			_save_story_progress()
	elif final_boss_sequence_phase == 5:
		var collapse_progress := clampf(final_boss_sequence_timer / 1.8, 0.0, 1.0)
		for section in finale_bridge_sections:
			if is_instance_valid(section):
				var bridge_origin: Vector3 = section.get_meta("fall_origin")
				section.position = bridge_origin + Vector3(0.0, -22.0 * collapse_progress, 0.0)
		if is_instance_valid(final_boss_node):
			final_boss_node.global_position = finale_impact_position + Vector3(0.0, -20.0 * collapse_progress, 0.0)
			final_boss_enemy["visual"].rotation = Vector3.ZERO
		if is_instance_valid(finale_machine):
			finale_machine.global_position = finale_machine_end + Vector3(0.0, -23.0 * collapse_progress, 0.0)
		if final_boss_sequence_timer >= 1.8:
			_finish_final_boss_sequence()


func _spawn_finale_ink_press(start_position: Vector3) -> void:
	if is_instance_valid(finale_machine):
		finale_machine.global_position = start_position
		finale_machine.visible = true
		return
	finale_machine = Node3D.new()
	finale_machine.name = "FallingInkPress"
	finale_machine.position = start_position
	world_root.add_child(finale_machine)
	_create_mesh(finale_machine, BoxMesh.new(), Vector3(0.0, 0.15, 0.0), Vector3(9.2, 2.6, 4.4), material_cache["dark"], true)
	_create_mesh(finale_machine, BoxMesh.new(), Vector3(0.0, -1.42, 0.0), Vector3(8.5, 0.42, 3.8), material_cache["rust"], true)
	_create_mesh(finale_machine, BoxMesh.new(), Vector3(0.0, -1.72, 0.0), Vector3(7.7, 0.18, 3.2), material_cache["lamp"], false)
	for side in [-1.0, 1.0]:
		_create_mesh(finale_machine, CylinderMesh.new(), Vector3(side * 3.3, 0.0, 0.0), Vector3(0.82, 4.9, 0.82), material_cache["rust"], true, Vector3(0.0, 0.0, PI * 0.5))
		_create_mesh(finale_machine, BoxMesh.new(), Vector3(side * 4.65, -0.15, 0.0), Vector3(0.34, 3.5, 3.8), material_cache["cream"], true)
	for i in range(7):
		var x := -3.6 + float(i) * 1.2
		_create_mesh(finale_machine, BoxMesh.new(), Vector3(x, 1.48, 0.0), Vector3(0.12, 0.30, 3.8), material_cache["red_lamp"] if i % 2 == 0 else material_cache["lamp"], false)
	for side in [-1.0, 1.0]:
		_create_mesh(finale_machine, CylinderMesh.new(), Vector3(side * 1.65, -3.35, 0.0), Vector3(0.055, 4.8, 0.055), material_cache["rust"], false)
		_create_mesh(finale_machine, CylinderMesh.new(), Vector3(side * 3.9, 2.85, 0.0), Vector3(0.07, 2.8, 0.07), material_cache["rust"], false)
	_create_mesh(finale_machine, BoxMesh.new(), Vector3(0.0, 4.00, 0.0), Vector3(8.2, 0.24, 0.32), material_cache["rust"], false)

func _detonate_finale_ink_press() -> void:
	finale_press_impacted = true
	if is_instance_valid(final_boss_node):
		for i in range(enemies.size() - 1, -1, -1):
			if enemies[i]["node"] == final_boss_node:
				enemies.remove_at(i)
				break
		final_boss_node.global_position = finale_boss_hang_end
		final_boss_node.velocity = Vector3.ZERO
		final_boss_node.collision_layer = 0
		final_boss_node.collision_mask = 0
		final_boss_enemy["bar"].visible = false
		final_boss_enemy["visual"].rotation = Vector3.ZERO
	finale_flash = _create_mesh(world_root, SphereMesh.new(), finale_boss_hang_end + Vector3(0.0, -0.4, 0.0), Vector3.ONE * 0.25, _emissive_material(Color(1.0, 0.58, 0.21), 2.4), false)
	finale_flash.name = "FinaleInkBlast"
	for i in range(34):
		var direction := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.2, 1.25), rng.randf_range(-1.0, 1.0)).normalized()
		_spawn_ink_splatter(finale_boss_hang_end + Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.5, 1.5)), direction, 2, true)
	_play_sfx("explosion", -1.5, 0.58)
	loot_feedback = "SILENCIO"
	loot_feedback_timer = 0.8


func _break_finale_bridge() -> void:
	for section in finale_bridge_sections:
		if not is_instance_valid(section):
			continue
		section.collision_layer = 0
		section.collision_mask = 0
		for child in section.get_children():
			if child is CollisionShape3D:
				child.set_deferred("disabled", true)


func _check_finale_bridge_crossing() -> void:
	if game_mode not in ["story", "coop"] or level_index != 2 or not finale_press_impacted or finale_bridge_destroyed or final_boss_sequence_active:
		return
	if game_mode == "coop" and not online_client.is_host:
		return
	if player.global_position.z <= -65.0 and absf(player.global_position.x) <= 4.8:
		final_boss_sequence_active = true
		final_boss_sequence_phase = 5
		final_boss_sequence_timer = 0.0
		finale_bridge_destroyed = true
		_break_finale_bridge()
		finale_shake_time = 1.8
		loot_feedback = "¡EL PUENTE SE DESPLOMA!"
		loot_feedback_timer = 2.0
		_play_sfx("reload", -1.0, 0.48)


func _finish_final_boss_sequence() -> void:
	final_boss_sequence_active = false
	boss_active = false
	finale_bridge_destroyed = true
	finale_press_impacted = false
	exit_unlocked = true
	state = PLAYING
	level_objective = "CRUZA EL PUENTE DAÑADO Y ALCANZA EL PORTAL"
	player.velocity = Vector3.ZERO
	camera_yaw = 0.0
	camera_pitch = -0.08
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)
	if is_instance_valid(final_boss_node):
		if game_mode == "story" and not finale_boss_spawn_id.is_empty():
			story_defeated_enemy_ids[finale_boss_spawn_id] = true
		final_boss_node.queue_free()
		final_boss_node = null
	if is_instance_valid(finale_machine):
		finale_machine.queue_free()
		finale_machine = null
	for section in finale_bridge_sections:
		if is_instance_valid(section):
			section.queue_free()
	finale_bridge_sections.clear()
	loot_feedback = "CRUZA EL PUENTE. EL CAPATAZ CAYÓ AL VACÍO."
	loot_feedback_timer = 5.0
	_save_story_progress()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _update_finale_camera_shake(delta: float) -> void:
	if finale_shake_time > 0.0:
		finale_shake_time = maxf(0.0, finale_shake_time - delta)
		camera.rotation.z = sin(game_time * 48.0) * finale_shake_time * 0.06
	else:
		camera.rotation.z = 0.0


func _aim_camera_at(target: Vector3, delta: float) -> void:
	var direction := (target - camera.global_position).normalized()
	var target_yaw := atan2(-direction.x, -direction.z)
	var target_pitch := asin(clampf(direction.y, -0.98, 0.98))
	var blend := clampf(delta * 4.5, 0.0, 1.0)
	camera_yaw = lerp_angle(camera_yaw, target_yaw, blend)
	camera_pitch = lerpf(camera_pitch, target_pitch, blend)
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)


func _enemy_steering_direction(node: CharacterBody3D, desired: Vector3, size: float) -> Vector3:
	if desired.length_squared() < 0.001:
		return Vector3.ZERO
	var origin := node.global_position + Vector3(0.0, 0.92 * size, 0.0)
	var probe_length := 1.75 * size
	var forward_query := PhysicsRayQueryParameters3D.create(origin, origin + desired * probe_length)
	forward_query.exclude = [node.get_rid()]
	forward_query.collision_mask = 1
	if get_world_3d().direct_space_state.intersect_ray(forward_query).is_empty():
		return desired
	var offsets := [0.55, -0.55, 1.02, -1.02, 1.52, -1.52, 2.20, -2.20, PI]
	var best_direction := desired
	var best_score := -INF
	for angle in offsets:
		var candidate := desired.rotated(Vector3.UP, float(angle)).normalized()
		var query := PhysicsRayQueryParameters3D.create(origin, origin + candidate * probe_length)
		query.exclude = [node.get_rid()]
		query.collision_mask = 1
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		var clearance := 1.0
		if not hit.is_empty():
			clearance = origin.distance_to(hit["position"]) / probe_length
		var score_value := candidate.dot(desired) * 1.15 + clearance * 0.9
		if score_value > best_score:
			best_score = score_value
			best_direction = candidate
	return best_direction


func _schedule_navigation_grid() -> void:
	navigation_grid_generation += 1
	navigation_grid = null
	call_deferred("_build_navigation_grid_after_sync", navigation_grid_generation)


func _build_navigation_grid_after_sync(generation: int) -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if generation != navigation_grid_generation or not is_inside_tree():
		return
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, Vector2i(45, 45))
	grid.cell_size = Vector2(2.0, 2.0)
	grid.offset = Vector2(-44.0, -44.0)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	grid.update()
	var space := get_world_3d().direct_space_state
	var clearance := SphereShape3D.new()
	clearance.radius = 0.50
	for z in range(45):
		for x in range(45):
			if generation != navigation_grid_generation:
				return
			var cell := Vector2i(x, z)
			var world_xz := Vector2(-44.0 + float(x) * 2.0, -44.0 + float(z) * 2.0)
			var floor_query := PhysicsRayQueryParameters3D.create(Vector3(world_xz.x, 2.5, world_xz.y), Vector3(world_xz.x, -0.18, world_xz.y))
			floor_query.collision_mask = 1
			floor_query.exclude = [player.get_rid()]
			var floor_hit := space.intersect_ray(floor_query)
			if floor_hit.is_empty():
				grid.set_point_solid(cell)
				continue
			var obstacle_query := PhysicsShapeQueryParameters3D.new()
			obstacle_query.shape = clearance
			obstacle_query.transform = Transform3D(Basis(), Vector3(world_xz.x, 1.0, world_xz.y))
			obstacle_query.collision_mask = 1
			obstacle_query.exclude = [player.get_rid()]
			if not space.intersect_shape(obstacle_query, 1).is_empty():
				grid.set_point_solid(cell)
		if z % 5 == 4:
			await get_tree().process_frame
			if generation != navigation_grid_generation or not is_inside_tree():
				return
	navigation_grid = grid


func _nearest_open_navigation_id(position: Vector3) -> Vector2i:
	if navigation_grid == null:
		return Vector2i(-1, -1)
	var base := Vector2i(roundi((position.x + 44.0) / 2.0), roundi((position.z + 44.0) / 2.0))
	for radius in range(5):
		for z_offset in range(-radius, radius + 1):
			for x_offset in range(-radius, radius + 1):
				if maxi(absi(x_offset), absi(z_offset)) != radius:
					continue
				var candidate: Vector2i = base + Vector2i(x_offset, z_offset)
				if navigation_grid.is_in_boundsv(candidate) and not navigation_grid.is_point_solid(candidate):
					return candidate
	return Vector2i(-1, -1)


func _navigation_target_for_enemy(enemy: Dictionary, node: CharacterBody3D, destination: Vector3, delta: float) -> Vector3:
	enemy["navigation_timer"] = maxf(0.0, float(enemy.get("navigation_timer", 0.0)) - delta)
	var goal_changed := Vector2(destination.x - float(enemy.get("navigation_goal_x", INF)), destination.z - float(enemy.get("navigation_goal_z", INF))).length() > 2.5
	if float(enemy["navigation_timer"]) <= 0.0 or goal_changed or enemy["navigation_path"].is_empty():
		var start_id := _nearest_open_navigation_id(node.global_position)
		var end_id := _nearest_open_navigation_id(destination)
		var path_points := PackedVector2Array()
		if start_id.x >= 0 and end_id.x >= 0:
			path_points = navigation_grid.get_point_path(start_id, end_id, true)
		enemy["navigation_path"] = path_points
		enemy["navigation_index"] = 1 if path_points.size() > 1 else 0
		enemy["navigation_goal_x"] = destination.x
		enemy["navigation_goal_z"] = destination.z
		enemy["navigation_timer"] = 0.55
	var path: PackedVector2Array = enemy["navigation_path"]
	var path_index := int(enemy["navigation_index"])
	while path_index < path.size():
		var waypoint := Vector3(path[path_index].x, node.global_position.y, path[path_index].y)
		if Vector2(node.global_position.x - waypoint.x, node.global_position.z - waypoint.z).length() > 0.82:
			break
		path_index += 1
	enemy["navigation_index"] = path_index
	if path_index < path.size():
		return Vector3(path[path_index].x, destination.y, path[path_index].y)
	return destination


func _enemy_has_line_of_sight(node: CharacterBody3D, size: float) -> bool:
	var origin := node.global_position + Vector3(0.0, 1.20 * size, 0.0)
	var target := player.global_position + Vector3(0.0, 1.0, 0.0)
	var query := PhysicsRayQueryParameters3D.create(origin, target)
	query.exclude = [node.get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.get("collider") == player


func _update_enemy_health_display(enemy: Dictionary) -> void:
	var bar: Node3D = enemy["bar"]
	bar.global_rotation = camera.global_rotation
	bar.visible = enemy["node"].visible and enemy["node"].global_position.distance_to(camera.global_position) < 58.0
	var width: float = enemy["bar_width"]
	var health_ratio := clampf(float(enemy["health"]) / float(enemy["max_health"]), 0.0, 1.0)
	var shield_ratio := clampf(float(enemy["shield"]) / float(enemy["max_shield"]), 0.0, 1.0)
	var health_fill: MeshInstance3D = enemy["health_fill"]
	var health_label: Label3D = enemy["health_label"]
	health_label.text = "%s  /  %d%%" % [str(enemy["kind"]).to_upper().replace("_", " "), roundi(health_ratio * 100.0)]
	health_fill.scale.x = maxf(0.001, health_ratio)
	health_fill.position.x = -(1.0 - health_ratio) * width * 0.5
	var shield_fill: MeshInstance3D = enemy["shield_fill"]
	shield_fill.scale.x = maxf(0.001, shield_ratio)
	shield_fill.position.x = -(1.0 - shield_ratio) * width * 0.5


func _damage_enemy(index: int, damage: float, at: Vector3) -> void:
	if index < 0 or index >= enemies.size():
		return
	hit_feedback_timer = 0.18
	hit_feedback_kill = false
	var enemy: Dictionary = enemies[index]
	if bool(enemy.get("finale_sequence", false)):
		return
	var remaining := damage
	if float(enemy["shield"]) > 0.0:
		var absorbed := minf(float(enemy["shield"]), remaining)
		enemy["shield"] = float(enemy["shield"]) - absorbed
		remaining -= absorbed
		enemy["shield_wait"] = 4.2
		_spawn_ink_splatter(at, Vector3.UP, 8, true)
	if remaining > 0.0:
		enemy["health"] = float(enemy["health"]) - remaining
		enemy["stun"] = 0.12
		_spawn_ink_splatter(at, Vector3.UP, 11)
	if enemy["health"] <= 0.0:
		if game_mode in ["story", "coop"] and level_index == 2 and enemy["kind"] == "press_warden":
			_start_final_boss_sequence(enemy)
			return
		hit_feedback_timer = 0.42
		hit_feedback_kill = true
		var node: Node3D = enemy["node"]
		var pos := node.global_position
		for piece in range(26 if enemy["kind"] == "press_warden" else 13):
			_spawn_ink_splatter(pos + Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(0.4, 2.5), rng.randf_range(-1.2, 1.2)), Vector3(rng.randf_range(-1.0, 1.0), 1.0, rng.randf_range(-1.0, 1.0)), 1)
		if game_mode == "story":
			story_defeated_enemy_ids[str(enemy["spawn_id"])] = true
		enemies.remove_at(index)
		node.queue_free()
		score += 100 if enemy["kind"] != "press_warden" else 1000
		_play_sfx("explosion" if enemy["kind"] == "press_warden" else "pickup", -12.0, 0.68 if enemy["kind"] == "press_warden" else 0.82)
		if enemy["kind"] != "press_warden" and rng.randf() < 0.28:
			var drop_weapon: String = ["PAPERMAKER", "INKSHOT", "SPOOLRIFLE"][rng.randi_range(0, 2)]
			_add_pickup(drop_weapon, pos + Vector3(0.0, 0.12, 0.0))
		if enemy["kind"] == "press_warden":
			if game_mode == "story":
				exit_unlocked = true
				level_objective = "JEFE DERROTADO: VE A LA PUERTA Y PULSA E"
			else:
				state = WON
				game_result = "EL ESTUDIO VUELVE A ESTAR EN SILENCIO" if game_mode == "story" else "PRESS WARDEN DISABLED"
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				_create_victory_lamps(pos)
		if game_mode == "story":
			_save_story_progress()


func _hurt_player(damage: float) -> void:
	if is_hiding:
		return
	shield_recharge_delay = 3.0
	var remaining := damage
	var absorbed := minf(shield, remaining)
	shield -= absorbed
	remaining -= absorbed
	if remaining > 0.0:
		player_health = maxf(0.0, player_health - remaining)
	_spawn_ink_splatter(player.global_position + Vector3(0.0, 1.1, 0.0), Vector3.UP, 7, true)
	if player_health <= 0.0:
		state = LOST
		game_result = "THE INK TOOK THE SIGNAL"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _update_shots(delta: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var shot: Dictionary = shots[i]
		var node: MeshInstance3D = shot["node"]
		if not is_instance_valid(node):
			shots.remove_at(i)
			continue
		var old := node.global_position
		node.global_position += shot["velocity"] * delta
		shot["life"] = float(shot["life"]) - delta
		if node.global_position.distance_to(player.global_position + Vector3(0.0, 1.0, 0.0)) < 0.72:
			_hurt_player(float(shot["damage"]))
			node.queue_free()
			shots.remove_at(i)
		elif float(shot["life"]) <= 0.0 or node.global_position.length() > 120.0:
			node.queue_free()
			shots.remove_at(i)
		else:
			var ray := PhysicsRayQueryParameters3D.create(old, node.global_position)
			ray.exclude = [player.get_rid()]
			ray.collision_mask = 1
			if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				node.queue_free()
				shots.remove_at(i)


func _throw_grenade() -> void:
	if grenade_count <= 0:
		return
	grenade_count -= 1
	var grenade := RigidBody3D.new()
	grenade.name = "InkBomb"
	grenade.mass = 0.65
	grenade.collision_layer = 1
	grenade.collision_mask = 1
	var shape := CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = 0.20
	shape.shape = sphere_shape
	grenade.add_child(shape)
	var mesh := SphereMesh.new()
	mesh.radius = 0.20
	mesh.height = 0.40
	_create_mesh(grenade, mesh, Vector3.ZERO, Vector3.ONE, material_cache["ink"], true)
	_create_mesh(grenade, SphereMesh.new(), Vector3(0.0, 0.11, -0.05), Vector3(0.30, 0.18, 0.22), material_cache["lamp"], false)
	grenade.position = player.global_position + Vector3(0.0, 1.35, 0.0)
	world_root.add_child(grenade)
	var direction := -camera.global_transform.basis.z
	grenade.linear_velocity = direction * 11.5 + Vector3(0.0, 5.5, 0.0)
	grenade.angular_velocity = Vector3(4.0, 7.0, 2.0)
	grenades.append({"node": grenade, "fuse": 1.65})


func _update_grenades(delta: float) -> void:
	for i in range(grenades.size() - 1, -1, -1):
		var grenade: Dictionary = grenades[i]
		grenade["fuse"] = float(grenade["fuse"]) - delta
		if not is_instance_valid(grenade["node"]):
			grenades.remove_at(i)
			continue
		if float(grenade["fuse"]) <= 0.0:
			_play_sfx("explosion", -5.0, rng.randf_range(0.88, 1.12))
			var pos: Vector3 = grenade["node"].global_position
			for enemy_index in range(enemies.size() - 1, -1, -1):
				var enemy_pos: Vector3 = enemies[enemy_index]["node"].global_position + Vector3(0.0, 1.0, 0.0)
				var distance := pos.distance_to(enemy_pos)
				if distance < 6.2:
					_damage_enemy(enemy_index, 175.0 * (1.0 - distance / 7.0), enemy_pos)
			for splash in range(22):
				_spawn_ink_splatter(pos + Vector3(rng.randf_range(-2.2, 2.2), rng.randf_range(0.0, 2.8), rng.randf_range(-2.2, 2.2)), Vector3(rng.randf_range(-1.0, 1.0), 1.0, rng.randf_range(-1.0, 1.0)), 1)
			grenade["node"].queue_free()
			grenades.remove_at(i)


func _spawn_ink_splatter(pos: Vector3, normal: Vector3, amount: int, pale: bool = false) -> void:
	var tint := Color(0.83, 0.70, 0.45) if pale else Color(0.035, 0.026, 0.018)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 1.0
	mat.emission_enabled = pale
	mat.emission = tint if pale else Color.BLACK
	mat.emission_energy_multiplier = 0.38 if pale else 0.0
	for i in range(amount):
		var drop := SphereMesh.new()
		drop.radius = rng.randf_range(0.035, 0.12)
		drop.height = drop.radius * 2.0
		var node := MeshInstance3D.new()
		node.mesh = drop
		node.material_override = mat
		node.position = pos
		world_root.add_child(node)
		var velocity := Vector3(rng.randf_range(-3.6, 3.6), rng.randf_range(0.5, 5.0), rng.randf_range(-3.6, 3.6))
		if pale:
			velocity *= 0.48
		ink_particles.append({"node": node, "velocity": velocity, "life": rng.randf_range(0.36, 1.0), "floor_splat": not pale})


func _update_particles(delta: float) -> void:
	for i in range(ink_particles.size() - 1, -1, -1):
		var particle: Dictionary = ink_particles[i]
		var node: MeshInstance3D = particle["node"]
		if not is_instance_valid(node):
			ink_particles.remove_at(i)
			continue
		particle["life"] = float(particle["life"]) - delta
		particle["velocity"] += Vector3(0.0, -13.0 * delta, 0.0)
		node.position += particle["velocity"] * delta
		if node.position.y < 0.07 and bool(particle["floor_splat"]):
			node.position.y = 0.04
			node.scale = Vector3(1.6, 0.26, 1.4)
			particle["velocity"] = Vector3.ZERO
		if float(particle["life"]) <= 0.0:
			node.queue_free()
			ink_particles.remove_at(i)


func _update_pickups(delta: float) -> void:
	for pickup in pickups:
		var node: Node3D = pickup["node"]
		if is_instance_valid(node):
			pickup["phase"] = float(pickup["phase"]) + delta
			node.position.y = 0.12 + sin(float(pickup["phase"]) * 2.2) * 0.11


func _update_field_tools(delta: float) -> void:
	for tool_entry in field_tools:
		var node: Node3D = tool_entry["node"]
		if is_instance_valid(node):
			node.rotate_y(delta * 1.25)
			node.position.y = 0.05 + sin(game_time * 2.5) * 0.10


func _update_supply_pickups(delta: float) -> void:
	for supply in supply_pickups:
		var node: Node3D = supply["node"]
		if is_instance_valid(node):
			supply["phase"] = float(supply["phase"]) + delta
			node.rotate_y(delta * 0.45)
			node.position.y = float(supply["base_y"]) + sin(float(supply["phase"]) * 2.0) * 0.06


func _update_doors(delta: float) -> void:
	for door in doors:
		var node: Node3D = door["node"]
		if not is_instance_valid(node):
			continue
		var target_angle: float = door["open_angle"] if bool(door["open"]) else 0.0
		door["angle"] = move_toward(float(door["angle"]), target_angle, delta * 2.8)
		node.rotation.y = float(door["angle"])
		_set_door_collision(door)


func _set_door_collision(door: Dictionary) -> void:
	var collision := door["collision"] as CollisionShape3D
	if is_instance_valid(collision):
		collision.disabled = bool(door["open"]) or absf(float(door["angle"])) > 0.12


func _try_door_interaction() -> bool:
	var nearest_index := -1
	var nearest_distance := 2.8
	for i in range(doors.size()):
		var door: Dictionary = doors[i]
		var node: Node3D = door["node"]
		if not is_instance_valid(node):
			continue
		var distance := player.global_position.distance_to(node.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_index = i
	if nearest_index < 0:
		return false
	var door_to_toggle: Dictionary = doors[nearest_index]
	if bool(door_to_toggle["open"]) and nearest_distance < 2.0:
		return true
	door_to_toggle["open"] = not bool(door_to_toggle["open"])
	_set_door_collision(door_to_toggle)
	_play_sfx("reload", -10.0, 0.62)
	return true


func _try_pickup() -> void:
	if not active_story_record.is_empty():
		active_story_record.clear()
		return
	if is_hiding:
		is_hiding = false
		gun_root.visible = true
		return
	if _try_door_interaction():
		return
	if _try_supply_interaction():
		return
	if _try_tool_interaction():
		return
	if _try_puzzle_interaction():
		return
	if _try_story_record_interaction():
		return
	var closest := -1
	var nearest := 2.6
	for i in range(pickups.size()):
		var pickup: Dictionary = pickups[i]
		var distance: float = player.global_position.distance_to(pickup["node"].global_position)
		if distance < nearest:
			nearest = distance
			closest = i
	var nearest_hide := 99.0
	for spot in hide_spots:
		nearest_hide = minf(nearest_hide, player.global_position.distance_to(spot))
	if nearest_hide < 1.8 and (closest < 0 or nearest_hide < nearest):
		is_hiding = true
		is_crouched = false
		var capsule := player_shape.shape as CapsuleShape3D
		capsule.height = 1.82
		player_shape.position.y = 0.91
		camera_pivot.position.y = 1.48
		gun_root.visible = false
		player.velocity = Vector3.ZERO
		return
	if closest >= 0:
		var pickup: Dictionary = pickups[closest]
		current_weapon = pickup["weapon"]
		magazine = int(WEAPONS[current_weapon]["mag"])
		reserve_ammo = int(WEAPONS[current_weapon]["reserve"])
		if game_mode == "story":
			story_collected_pickup_ids[str(pickup["pickup_id"])] = true
		_rebuild_weapon_model()
		_play_sfx("pickup", -5.0, rng.randf_range(0.92, 1.13))
		pickup["node"].queue_free()
		pickups.remove_at(closest)
		_start_reload()
		if game_mode == "story":
			_save_story_progress()
		return
	if exit_unlocked and player.global_position.distance_to(exit_position) < 4.0 and game_mode in ["story", "coop"]:
		_activate_exit_portal()
		return
	if game_mode == "parkour" and parkour_reels >= 5 and player.global_position.distance_to(exit_position) < 5.0:
		_activate_exit_portal()


func _try_supply_interaction() -> bool:
	var nearest_index := -1
	var nearest_distance := 2.8
	for i in range(supply_pickups.size()):
		var supply: Dictionary = supply_pickups[i]
		var node: Node3D = supply["node"]
		if not is_instance_valid(node):
			continue
		var distance := player.global_position.distance_to(node.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_index = i
	if nearest_index < 0:
		return false
	var supply: Dictionary = supply_pickups[nearest_index]
	var kind: String = supply["kind"]
	if game_mode == "story":
		story_collected_supply_ids[str(supply["supply_id"])] = true
	if kind == "health":
		player_health = minf(100.0, player_health + 38.0)
		shield = minf(100.0, shield + 24.0)
		loot_feedback = "BOTIQUIN: +38 VIDA / +24 ESCUDO"
	elif kind == "grenades":
		grenade_count += 2
		loot_feedback = "RESERVA: +2 BOMBAS DE TINTA"
	else:
		reserve_ammo += 72
		loot_feedback = "CAJA DE MUNICION: +72 CARTUCHOS"
	loot_feedback_timer = 2.5
	var node: Node3D = supply["node"]
	if is_instance_valid(node):
		node.queue_free()
	supply_pickups.remove_at(nearest_index)
	_play_sfx("pickup", -3.0, rng.randf_range(0.95, 1.12))
	if game_mode == "story":
		_save_story_progress()
	return true


func _try_tool_interaction() -> bool:
	var closest_tool := -1
	var tool_distance := 2.5
	for i in range(field_tools.size()):
		var entry: Dictionary = field_tools[i]
		var node: Node3D = entry["node"]
		if not is_instance_valid(node):
			continue
		var distance := player.global_position.distance_to(node.global_position)
		if distance < tool_distance:
			tool_distance = distance
			closest_tool = i
	if closest_tool >= 0:
		has_service_wrench = true
		var tool_node: Node3D = field_tools[closest_tool]["node"]
		if is_instance_valid(tool_node):
			tool_node.queue_free()
		field_tools.remove_at(closest_tool)
		_play_sfx("pickup", -4.0, 1.12)
		if game_mode == "story":
			_save_story_progress()
		return true

	var closest_target := -1
	var target_distance := 2.8
	for i in range(tool_targets.size()):
		var target: Dictionary = tool_targets[i]
		if int(target["index"]) >= 2 or bool(target["repaired"]):
			continue
		var node: Node3D = target["node"]
		var distance := player.global_position.distance_to(node.global_position)
		if distance < target_distance:
			target_distance = distance
			closest_target = i
	if closest_target < 0:
		return false
	if not has_service_wrench:
		_play_sfx("error", -8.0, 0.82)
		return true
	var station: Dictionary = tool_targets[closest_target]
	station["repaired"] = true
	repaired_machines += 1
	var indicator: MeshInstance3D = station["indicator"]
	indicator.material_override = material_cache["lamp"]
	var valve: MeshInstance3D = station["valve"]
	valve.rotate_z(PI * 1.5)
	var station_node: Node3D = station["node"]
	_spawn_ink_splatter(station_node.global_position + Vector3(0.0, 1.2, 0.0), Vector3.UP, 16, true)
	_play_sfx("puzzle", -3.0, 0.85 + float(repaired_machines) * 0.18)
	if repaired_machines >= 2:
		_unlock_tool_cache()
	if game_mode == "story":
		_save_story_progress()
	return true


func _unlock_tool_cache() -> void:
	if tool_cache_unlocked:
		return
	tool_cache_unlocked = true
	for target in tool_targets:
		if int(target["index"]) != 2:
			continue
		for part_name in ["cabinet", "cache_door", "label_node", "indicator"]:
			var part: Node = target[part_name]
			if is_instance_valid(part):
				part.queue_free()
		_add_pickup("SPOOLRIFLE", target["position"] + Vector3(-0.9, 0.1, 0.0))
		break
	_play_sfx("puzzle", -1.0, 1.25)


func _try_puzzle_interaction() -> bool:
	if game_mode == "parkour":
		return false
	var nearest_index := -1
	var nearest_distance := 2.8
	for i in range(puzzle_nodes.size()):
		var puzzle: Dictionary = puzzle_nodes[i]
		if bool(puzzle["activated"]):
			continue
		var distance: float = player.global_position.distance_to(puzzle["node"].global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_index = i
	if nearest_index >= 0:
		var puzzle: Dictionary = puzzle_nodes[nearest_index]
		if int(puzzle["index"]) == puzzle_progress:
			puzzle["activated"] = true
			puzzle["node"].scale = Vector3.ONE * 1.08
			puzzle_progress += 1
			_play_sfx("puzzle", -4.0, 0.86 + float(puzzle_progress) * 0.08)
			if puzzle_progress >= puzzle_required:
				if level_index == 2:
					boss_unlocked = true
					level_objective = "CARRETES LISTOS: DERROTA AL CAPATAZ"
				else:
					exit_unlocked = true
					level_objective = "CARRETES LISTOS: AVANZA POR LA PUERTA"
			else:
				level_objective = "CARRETE %d DE %d: BUSCA EL SIGUIENTE" % [puzzle_progress + 1, puzzle_required]
			if game_mode == "story":
				_save_story_progress()
		else:
			puzzle_progress = 0
			for entry in puzzle_nodes:
				entry["activated"] = false
				entry["node"].scale = Vector3.ONE
			level_objective = "ORDEN INCORRECTO: VUELVE A EMPEZAR"
			_play_sfx("error", -4.0, 0.85)
			if game_mode == "story":
				_save_story_progress()
		return true
	return false


func _try_story_record_interaction() -> bool:
	if game_mode != "story":
		return false
	var nearest_record: Dictionary = {}
	var nearest_distance := 2.7
	for record in story_records:
		var terminal: Node3D = record["node"]
		if not is_instance_valid(terminal):
			continue
		var distance := player.global_position.distance_to(terminal.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_record = record
	if nearest_record.is_empty():
		return false
	active_story_record = nearest_record["data"]
	var active_record_id := str(active_story_record.get("id", ""))
	if active_record_id.is_empty():
		active_story_record.clear()
		return false
	for record in story_records:
		var record_data: Dictionary = record.get("data", {})
		if str(record_data.get("id", "")) != active_record_id and is_instance_valid(record["playback"]):
			record["playback"].stop()
	var record_player: AudioStreamPlayer3D = nearest_record["playback"]
	if is_instance_valid(record_player) and record_player.stream != null and not record_player.playing:
		record_player.volume_db = -7.0 + linear_to_db(maxf(effects_volume, 0.001))
		record_player.play()
	var record_id := active_record_id
	if not collected_record_ids.has(record_id):
		collected_record_ids[record_id] = true
		_save_story_progress()
		_play_sfx("puzzle", -5.0, 1.12)
	else:
		_play_sfx("pickup", -8.0, 0.9)
	return true


func _update_parkour_reels(delta: float) -> void:
	if game_mode != "parkour":
		return
	for i in range(parkour_reel_nodes.size() - 1, -1, -1):
		var reel := parkour_reel_nodes[i]
		if not is_instance_valid(reel):
			parkour_reel_nodes.remove_at(i)
			continue
		reel.rotate_y(delta * 1.6)
		if player.global_position.distance_to(reel.global_position) < 1.15:
			parkour_reels += 1
			_play_sfx("pickup", -4.0, 1.0 + float(parkour_reels) * 0.06)
			reel.queue_free()
			parkour_reel_nodes.remove_at(i)
			level_objective = "CARRETES DE ESCENA: %d / 5" % parkour_reels
			if parkour_reels >= 5:
				level_objective = "LOS CINCO CARRETES: REGRESA AL TELÓN"


func get_context_prompt() -> String:
	if not active_story_record.is_empty():
		return "E  /  CERRAR REGISTRO"
	if is_hiding:
		return "E  /  SALIR DEL ESCONDITE"
	for door in doors:
		var door_node: Node3D = door["node"]
		if is_instance_valid(door_node) and player.global_position.distance_to(door_node.global_position) < 2.8:
			if bool(door["open"]):
				return "PUERTA ABIERTA  /  DEJA LIBRE EL PASO" if player.global_position.distance_to(door_node.global_position) < 2.0 else "E  /  CERRAR PUERTA"
			return "E  /  ABRIR PUERTA"
	for tool_entry in field_tools:
		var tool_node: Node3D = tool_entry["node"]
		if is_instance_valid(tool_node) and player.global_position.distance_to(tool_node.global_position) < 2.8:
			return "E  /  RECOGER LLAVE DE SERVICIO"
	for target in tool_targets:
		if int(target["index"]) >= 2 or bool(target["repaired"]):
			continue
		var station: Node3D = target["node"]
		if player.global_position.distance_to(station.global_position) < 2.8:
			return "E  /  REPARAR %s" % str(target["label"]) if has_service_wrench else "FALTA LLAVE DE SERVICIO"
	for supply in supply_pickups:
		var supply_node: Node3D = supply["node"]
		if is_instance_valid(supply_node) and player.global_position.distance_to(supply_node.global_position) < 2.8:
			var supply_label := "CAJA DE MUNICION"
			if supply["kind"] == "health":
				supply_label = "BOTIQUIN"
			elif supply["kind"] == "grenades":
				supply_label = "BOMBAS DE TINTA"
			return "E  /  RECOGER " + supply_label
	if game_mode != "parkour":
		for puzzle in puzzle_nodes:
			if not bool(puzzle["activated"]) and player.global_position.distance_to(puzzle["node"].global_position) < 2.8:
				return "E  /  ACTIVAR CARRETE %d (%d/%d)" % [int(puzzle["index"]) + 1, puzzle_progress, puzzle_required]
	if game_mode == "story":
		for record in story_records:
			var terminal: Node3D = record["node"]
			if is_instance_valid(terminal) and player.global_position.distance_to(terminal.global_position) < 2.7:
				var record_data: Dictionary = record.get("data", {})
				var record_id := str(record_data.get("id", ""))
				if record_id.is_empty():
					continue
				return "E  /  LEER REGISTRO  •  ARCHIVADO" if collected_record_ids.has(record_id) else "E  /  LEER REGISTRO"
	if game_mode in ["story", "coop"] and player.global_position.distance_to(exit_position) < 4.0:
		if exit_unlocked:
			if level_index == 0:
				return "PORTAL ABIERTO  /  CRUZA AL LABERINTO"
			if level_index == 1:
				return "PORTAL ABIERTO  /  CRUZA AL TEATRO"
			return "PORTAL ABIERTO  /  TERMINAR LA HISTORIA"
		if level_index == 1:
			return "SALIDA CERRADA  /  ACTIVA LOS CINCO CARRETES"
		if level_index == 2 and not boss_unlocked:
			return "SALIDA CERRADA  /  ACTIVA LOS CINCO CARRETES"
		return "SALIDA CERRADA  /  DERROTA AL CAPATAZ"
	if game_mode == "parkour" and player.global_position.distance_to(exit_position) < 5.0:
		return "PORTAL ABIERTO  /  CRUZA PARA TERMINAR" if parkour_reels >= 5 else "RECOGE LOS CARRETES: %d / 5" % parkour_reels
	var pickup_distance := 99.0
	var pickup_name := ""
	for pickup in pickups:
		var distance: float = player.global_position.distance_to(pickup["node"].global_position)
		if distance < pickup_distance:
			pickup_distance = distance
			pickup_name = str(pickup["weapon"])
	var hide_distance := 99.0
	for spot in hide_spots:
		hide_distance = minf(hide_distance, player.global_position.distance_to(spot))
	if hide_distance < 2.3 and hide_distance < pickup_distance:
		return "E  /  ESCONDERSE"
	if pickup_distance < 2.8:
		return "E  /  RECOGER " + pickup_name
	return ""


func _create_victory_lamps(center: Vector3) -> void:
	for side in [-1.0, 1.0]:
		var light := OmniLight3D.new()
		light.position = center + Vector3(side * 4.0, 5.0, 0.0)
		light.light_color = Color(0.78, 0.90, 0.58)
		light.light_energy = 2.0
		light.omni_range = 15.0
		world_root.add_child(light)
