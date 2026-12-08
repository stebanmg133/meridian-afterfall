extends Node2D

const VIEW_W := 1600.0
const VIEW_H := 900.0
const MAP_W := 5600.0
const FLOOR_Y := 742.0
const GRAVITY := 1900.0
const PLAYER_SPEED := 365.0
const JUMP_SPEED := -765.0

const STATE_MENU := 0
const STATE_PLAY := 1
const STATE_PAUSE := 2
const STATE_WIN := 3
const STATE_LOSE := 4

const INK := Color(0.018, 0.034, 0.052, 0.94)
const PANEL_BLUE := Color(0.10, 0.56, 0.76)
const CYAN := Color(0.33, 0.91, 1.0)
const LIME := Color(0.74, 1.0, 0.42)
const AMBER := Color(1.0, 0.65, 0.27)
const RED := Color(1.0, 0.28, 0.25)

const WEAPON_DATA := {
	"AR-8": {"name": "AR-8 / RIFLE", "damage": 22.0, "interval": 0.105, "mag": 36, "reserve": 180, "reload": 1.38, "speed": 1450.0, "life": 1.6, "spread": 0.018, "color": Color(0.47, 0.92, 1.0), "kind": "ballistic"},
	"PULSE": {"name": "PULSE / SIDEARM", "damage": 34.0, "interval": 0.29, "mag": 12, "reserve": 72, "reload": 1.05, "speed": 1190.0, "life": 1.75, "spread": 0.006, "color": Color(0.49, 0.68, 1.0), "kind": "energy"},
	"CARBINE": {"name": "VX-4 / CARBINE", "damage": 68.0, "interval": 0.52, "mag": 8, "reserve": 64, "reload": 1.55, "speed": 1850.0, "life": 1.85, "spread": 0.002, "color": Color(0.69, 1.0, 0.54), "kind": "energy"},
	"REPEATER": {"name": "REPEATER / PLASMA", "damage": 15.0, "interval": 0.07, "mag": 52, "reserve": 208, "reload": 1.8, "speed": 900.0, "life": 1.8, "spread": 0.028, "color": Color(1.0, 0.48, 0.24), "kind": "plasma"}
}

var game_state := STATE_MENU
var elapsed := 0.0
var camera_x := 0.0
var camera_shake := 0.0
var shake_offset := Vector2.ZERO
var player_pos := Vector2(250.0, FLOOR_Y)
var player_velocity := Vector2.ZERO
var player_grounded := true
var player_facing := 1.0
var player_health := 100.0
var player_shield := 100.0
var shield_wait := 0.0
var player_flash := 0.0
var aim_dir := Vector2.RIGHT
var aim_target := Vector2(650.0, 600.0)
var fire_timer := 0.0
var reload_timer := 0.0
var grenade_count := 3
var current_weapon := "AR-8"
var unlocked_weapons: Array[String] = ["AR-8"]
var magazines := {"AR-8": 36, "PULSE": 12, "CARBINE": 8, "REPEATER": 52}
var reserves := {"AR-8": 180, "PULSE": 72, "CARBINE": 64, "REPEATER": 208}
var enemies: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var grenades: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var damage_text: Array[Dictionary] = []
var platforms: Array[Dictionary] = []
var environment_props: Array[Dictionary] = []
var font_ui: Font
var font_title: Font
var panel_style: StyleBoxTexture
var crosshair_texture: Texture2D
var background_planet: Texture2D
var boss_seen := false
var boss_defeated := false
var kills := 0
var menu_button := Rect2(72.0, 628.0, 372.0, 76.0)
var nearby_pickup := -1
var hit_marker_timer := 0.0
var reload_flash := 0.0


func _ready() -> void:
	_configure_controls()
	_build_environment()
	font_ui = load("res://assets/kenney_ui/Font/Kenney Future Narrow.ttf") as Font
	font_title = load("res://assets/kenney_ui/Font/Kenney Future.ttf") as Font
	crosshair_texture = load("res://assets/kenney_ui/PNG/Blue/Default/crosshair_color_a.png") as Texture2D
	background_planet = load("res://assets/kenney_planets/planet07.png") as Texture2D
	panel_style = StyleBoxTexture.new()
	panel_style.texture = load("res://assets/kenney_ui/PNG/Blue/Default/button_square_header_large_rectangle_screws.png") as Texture2D
	panel_style.texture_margin_left = 18.0
	panel_style.texture_margin_right = 18.0
	panel_style.texture_margin_top = 14.0
	panel_style.texture_margin_bottom = 14.0
	panel_style.modulate_color = Color(0.30, 0.52, 0.65, 0.95)
	_reset_run()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_process(true)


func _configure_controls() -> void:
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("jump", KEY_SPACE)
	_add_key_action("reload", KEY_R)
	_add_key_action("grenade", KEY_Q)
	_add_key_action("interact", KEY_E)
	_add_key_action("pause", KEY_ESCAPE)
	_add_mouse_action("fire", MOUSE_BUTTON_LEFT)
	_add_mouse_action("aim", MOUSE_BUTTON_RIGHT)
	_add_mouse_action("weapon_next", MOUSE_BUTTON_WHEEL_DOWN)
	_add_mouse_action("weapon_prev", MOUSE_BUTTON_WHEEL_UP)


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


func _build_environment() -> void:
	platforms = [
		{"x": 880.0, "y": 615.0, "w": 280.0},
		{"x": 1510.0, "y": 552.0, "w": 220.0},
		{"x": 2120.0, "y": 630.0, "w": 330.0},
		{"x": 2850.0, "y": 570.0, "w": 260.0},
		{"x": 3610.0, "y": 620.0, "w": 360.0},
		{"x": 4680.0, "y": 555.0, "w": 300.0}
	]
	var random := RandomNumberGenerator.new()
	random.seed = 748312
	for i in range(118):
		var x := random.randf_range(18.0, MAP_W - 18.0)
		var kind := "grass" if i % 3 != 0 else "rock"
		environment_props.append({"x": x, "y": FLOOR_Y, "kind": kind, "scale": random.randf_range(0.45, 1.55), "seed": random.randf_range(0.0, 100.0)})
	for i in range(48):
		var x := random.randf_range(0.0, MAP_W)
		environment_props.append({"x": x, "y": FLOOR_Y - random.randf_range(10.0, 36.0), "kind": "glow", "scale": random.randf_range(0.55, 1.2), "seed": random.randf_range(0.0, 100.0)})


func _reset_run() -> void:
	game_state = STATE_MENU
	elapsed = 0.0
	camera_x = 0.0
	camera_shake = 0.0
	player_pos = Vector2(280.0, FLOOR_Y)
	player_velocity = Vector2.ZERO
	player_grounded = true
	player_facing = 1.0
	player_health = 100.0
	player_shield = 100.0
	shield_wait = 0.0
	player_flash = 0.0
	aim_dir = Vector2.RIGHT
	aim_target = Vector2(850.0, 600.0)
	fire_timer = 0.0
	reload_timer = 0.0
	grenade_count = 3
	current_weapon = "AR-8"
	unlocked_weapons = ["AR-8"]
	magazines = {"AR-8": 36, "PULSE": 12, "CARBINE": 8, "REPEATER": 52}
	reserves = {"AR-8": 180, "PULSE": 72, "CARBINE": 64, "REPEATER": 208}
	projectiles.clear()
	grenades.clear()
	particles.clear()
	damage_text.clear()
	enemies.clear()
	pickups = [
		{"pos": Vector2(1018.0, 581.0), "weapon": "PULSE", "ammo": 12, "phase": 0.0},
		{"pos": Vector2(2310.0, FLOOR_Y - 26.0), "weapon": "CARBINE", "ammo": 8, "phase": 1.8},
		{"pos": Vector2(3250.0, FLOOR_Y - 26.0), "weapon": "REPEATER", "ammo": 52, "phase": 3.1}
	]
	enemies.append(_make_enemy("scout", 1160.0, FLOOR_Y))
	enemies.append(_make_enemy("sentry", 1780.0, FLOOR_Y))
	enemies.append(_make_enemy("brute", 2520.0, FLOOR_Y))
	enemies.append(_make_enemy("drone", 3160.0, 432.0))
	enemies.append(_make_enemy("scout", 3710.0, FLOOR_Y))
	var boss := _make_enemy("warden", 4610.0, FLOOR_Y)
	boss["active"] = false
	enemies.append(boss)
	boss_seen = false
	boss_defeated = false
	kills = 0
	nearby_pickup = -1
	hit_marker_timer = 0.0
	reload_flash = 0.0


func _make_enemy(kind: String, x: float, y: float) -> Dictionary:
	var health := 90.0
	var shield := 65.0
	var size := 1.0
	var display_name := "RAIDER"
	match kind:
		"sentry":
			health = 125.0
			shield = 95.0
			display_name = "SENTINEL"
		"brute":
			health = 260.0
			shield = 120.0
			size = 1.25
			display_name = "BREACHER"
		"drone":
			health = 80.0
			shield = 50.0
			display_name = "SKY-HUNTER"
		"warden":
			health = 1480.0
			shield = 920.0
			size = 1.8
			display_name = "THE GATEWARDEN"
	return {"kind": kind, "name": display_name, "pos": Vector2(x, y), "hp": health, "max_hp": health, "shield": shield, "max_shield": shield, "size": size, "phase": randf_range(0.0, 10.0), "fire_timer": randf_range(0.2, 1.1), "stun": 0.0, "flash": 0.0, "active": true}


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if game_state == STATE_PLAY:
			game_state = STATE_PAUSE
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif game_state == STATE_PAUSE:
			game_state = STATE_PLAY
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
		if game_state == STATE_MENU or game_state == STATE_WIN or game_state == STATE_LOSE:
			_start_run()
		elif game_state == STATE_PAUSE:
			game_state = STATE_PLAY
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if game_state == STATE_MENU and menu_button.has_point(event.position):
			_start_run()
		elif game_state == STATE_WIN or game_state == STATE_LOSE:
			_start_run()
		elif game_state == STATE_PAUSE and Rect2(622.0, 562.0, 356.0, 72.0).has_point(event.position):
			game_state = STATE_PLAY
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
			return
	if game_state != STATE_PLAY:
		return
	if event.is_action_pressed("jump") and player_grounded:
		player_velocity.y = JUMP_SPEED
		player_grounded = false
		_spawn_burst(player_pos + Vector2(0.0, -5.0), Color(0.46, 0.88, 0.93, 0.7), 8, 150.0, 3.0)
	if event.is_action_pressed("grenade"):
		_throw_grenade()
	if event.is_action_pressed("reload"):
		_begin_reload()
	if event.is_action_pressed("weapon_next"):
		_cycle_weapon(1)
	if event.is_action_pressed("weapon_prev"):
		_cycle_weapon(-1)
	if event.is_action_pressed("interact"):
		_pick_up_nearby()


func _start_run() -> void:
	_reset_run()
	game_state = STATE_PLAY
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _process(delta: float) -> void:
	if game_state == STATE_PLAY:
		_update_game(delta)
	else:
		elapsed += delta * 0.35
		if camera_shake > 0.0:
			camera_shake = maxf(0.0, camera_shake - delta * 22.0)
			shake_offset = Vector2(randf_range(-camera_shake, camera_shake), randf_range(-camera_shake, camera_shake))
	queue_redraw()


func _update_game(delta: float) -> void:
	elapsed += delta
	fire_timer = maxf(0.0, fire_timer - delta)
	player_flash = maxf(0.0, player_flash - delta * 3.4)
	hit_marker_timer = maxf(0.0, hit_marker_timer - delta * 3.6)
	reload_flash = maxf(0.0, reload_flash - delta * 2.8)
	shield_wait = maxf(0.0, shield_wait - delta)
	if reload_timer > 0.0:
		reload_timer -= delta
		if reload_timer <= 0.0:
			var info: Dictionary = WEAPON_DATA[current_weapon]
			var missing: int = int(info["mag"]) - int(magazines[current_weapon])
			var loaded: int = mini(missing, int(reserves[current_weapon]))
			magazines[current_weapon] = int(magazines[current_weapon]) + loaded
			reserves[current_weapon] = int(reserves[current_weapon]) - loaded
			reload_flash = 1.0
			_spawn_burst(player_pos + Vector2(0.0, -66.0), Color(0.43, 0.85, 1.0, 0.55), 5, 105.0, 2.2)
	if player_shield < 100.0 and shield_wait <= 0.0:
		player_shield = minf(100.0, player_shield + delta * 17.0)
	var movement := Input.get_axis("move_left", "move_right")
	var aiming := Input.is_action_pressed("aim")
	var movement_speed := PLAYER_SPEED * (0.54 if aiming else 1.0)
	player_velocity.x = move_toward(player_velocity.x, movement * movement_speed, delta * 2250.0)
	if player_grounded and absf(movement) < 0.05:
		player_velocity.x = move_toward(player_velocity.x, 0.0, delta * 900.0)
	if Input.is_action_pressed("jump") and player_velocity.y < 0.0:
		player_velocity.y += GRAVITY * delta * 0.47
	else:
		player_velocity.y += GRAVITY * delta
	var previous_y := player_pos.y
	player_pos += player_velocity * delta
	player_pos.x = clampf(player_pos.x, 42.0, MAP_W - 42.0)
	player_grounded = false
	var landing_y := FLOOR_Y
	for platform in platforms:
		if player_pos.x > float(platform["x"]) - 24.0 and player_pos.x < float(platform["x"]) + float(platform["w"]) + 24.0 and previous_y <= float(platform["y"]) and player_pos.y >= float(platform["y"]):
			landing_y = minf(landing_y, float(platform["y"]))
	if player_pos.y >= landing_y:
		player_pos.y = landing_y
		player_velocity.y = 0.0
		player_grounded = true
	if player_grounded and absf(player_velocity.x) > 110.0 and randf() < delta * 11.0:
		_spawn_burst(player_pos + Vector2(randf_range(-13.0, 13.0), -3.0), Color(0.42, 0.60, 0.59, 0.42), 1, 65.0, 2.0)
	var mouse_screen := get_viewport().get_mouse_position()
	var new_camera := clampf(player_pos.x - 520.0, 0.0, MAP_W - VIEW_W)
	camera_x = lerpf(camera_x, new_camera, minf(1.0, delta * 4.2))
	aim_target = Vector2(mouse_screen.x + camera_x, mouse_screen.y)
	var gun_origin := player_pos + Vector2(0.0, -55.0)
	var target_vector := aim_target - gun_origin
	if target_vector.length_squared() > 4.0:
		aim_dir = target_vector.normalized()
	player_facing = -1.0 if aim_dir.x < 0.0 else 1.0
	if Input.is_action_pressed("fire") and fire_timer <= 0.0 and reload_timer <= 0.0:
		_fire_weapon()
	_update_enemies(delta)
	_update_projectiles(delta)
	_update_grenades(delta)
	_update_particles(delta)
	_update_damage_text(delta)
	nearby_pickup = _find_nearby_pickup()
	if camera_shake > 0.0:
		camera_shake = maxf(0.0, camera_shake - delta * 23.0)
		shake_offset = Vector2(randf_range(-camera_shake, camera_shake), randf_range(-camera_shake, camera_shake))
	else:
		shake_offset = shake_offset.lerp(Vector2.ZERO, delta * 9.0)
	if player_health <= 0.0:
		game_state = STATE_LOSE
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _fire_weapon() -> void:
	var info: Dictionary = WEAPON_DATA[current_weapon]
	if int(magazines[current_weapon]) <= 0:
		_begin_reload()
		return
	magazines[current_weapon] = int(magazines[current_weapon]) - 1
	fire_timer = float(info["interval"])
	var spread := randf_range(-float(info["spread"]), float(info["spread"]))
	var direction := aim_dir.rotated(spread).normalized()
	var origin := player_pos + Vector2(0.0, -55.0) + aim_dir * 32.0
	projectiles.append({"pos": origin, "vel": direction * float(info["speed"]), "life": float(info["life"]), "owner": "player", "damage": float(info["damage"]), "color": info["color"], "radius": 4.0 if current_weapon == "AR-8" else 6.0, "weapon": current_weapon})
	var muzzle := origin + direction * 22.0
	_spawn_burst(muzzle, info["color"], 8 if current_weapon != "CARBINE" else 14, 205.0, 4.0)
	_spawn_burst(muzzle - direction * 9.0, Color(1.0, 0.82, 0.48, 0.9), 3, 72.0, 7.0)
	if current_weapon == "CARBINE":
		camera_shake = maxf(camera_shake, 4.0)
	else:
		camera_shake = maxf(camera_shake, 1.4)
	if current_weapon == "AR-8" and randf() < 0.35:
		_spawn_burst(player_pos + Vector2(-player_facing * 10.0, -43.0), Color(0.95, 0.64, 0.32, 0.75), 1, 120.0, 2.3)


func _begin_reload() -> void:
	if reload_timer > 0.0:
		return
	var info: Dictionary = WEAPON_DATA[current_weapon]
	if int(magazines[current_weapon]) >= int(info["mag"]) or int(reserves[current_weapon]) <= 0:
		return
	reload_timer = float(info["reload"])


func _cycle_weapon(step: int) -> void:
	if unlocked_weapons.size() <= 1:
		return
	var index := unlocked_weapons.find(current_weapon)
	index = posmod(index + step, unlocked_weapons.size())
	current_weapon = unlocked_weapons[index]
	reload_timer = 0.0
	fire_timer = maxf(fire_timer, 0.12)
	_spawn_burst(player_pos + Vector2(0.0, -62.0), Color(0.51, 0.93, 1.0, 0.55), 5, 70.0, 2.0)


func _throw_grenade() -> void:
	if grenade_count <= 0:
		return
	grenade_count -= 1
	var toss := Vector2(player_facing * 510.0 + aim_dir.x * 210.0, -610.0 + aim_dir.y * 150.0)
	grenades.append({"pos": player_pos + Vector2(0.0, -66.0), "vel": toss, "fuse": 1.15, "spin": 0.0})
	_spawn_burst(player_pos + Vector2(0.0, -66.0), Color(0.66, 0.96, 1.0, 0.78), 8, 150.0, 3.0)


func _find_nearby_pickup() -> int:
	for i in range(pickups.size()):
		if pickups[i]["pos"].distance_to(player_pos + Vector2(0.0, -26.0)) < 82.0:
			return i
	return -1


func _pick_up_nearby() -> void:
	if nearby_pickup < 0 or nearby_pickup >= pickups.size():
		return
	var pickup: Dictionary = pickups[nearby_pickup]
	var weapon: String = pickup["weapon"]
	if not unlocked_weapons.has(weapon):
		unlocked_weapons.append(weapon)
	current_weapon = weapon
	var info: Dictionary = WEAPON_DATA[weapon]
	magazines[weapon] = int(info["mag"])
	reserves[weapon] = min(int(reserves[weapon]) + int(pickup["ammo"]), int(info["reserve"]))
	_spawn_burst(pickup["pos"], Color(0.40, 0.94, 1.0, 0.9), 22, 230.0, 4.0)
	pickups.remove_at(nearby_pickup)
	nearby_pickup = -1


func _update_enemies(delta: float) -> void:
	for enemy in enemies:
		if not bool(enemy["active"]):
			if player_pos.x > 3950.0 and enemy["kind"] == "warden":
				enemy["active"] = true
				boss_seen = true
				camera_shake = 10.0
				_add_damage_text(enemy["pos"] + Vector2(0.0, -170.0), "GATEWARDEN ONLINE", CYAN, 2.4)
				_spawn_burst(enemy["pos"] + Vector2(0.0, -90.0), Color(0.41, 0.85, 1.0, 0.8), 40, 280.0, 5.0)
			else:
				continue
		enemy["phase"] = float(enemy["phase"]) + delta
		enemy["fire_timer"] = maxf(0.0, float(enemy["fire_timer"]) - delta)
		enemy["stun"] = maxf(0.0, float(enemy["stun"]) - delta)
		enemy["flash"] = maxf(0.0, float(enemy["flash"]) - delta * 4.0)
		var position: Vector2 = enemy["pos"]
		var distance_x := player_pos.x - position.x
		var enemy_speed := 0.0
		match enemy["kind"]:
			"scout": enemy_speed = 118.0
			"sentry": enemy_speed = 42.0
			"brute": enemy_speed = 76.0
			"drone": enemy_speed = 92.0
			"warden": enemy_speed = 56.0
		if float(enemy["stun"]) <= 0.0 and enemy["kind"] != "drone" and enemy["kind"] != "warden" and absf(distance_x) > 235.0 and absf(distance_x) < 1180.0:
			position.x += signf(distance_x) * enemy_speed * delta
		if enemy["kind"] == "drone":
			position.y = 422.0 + sin(float(enemy["phase"]) * 1.4) * 34.0
		elif enemy["kind"] == "warden":
			position.y = FLOOR_Y + sin(float(enemy["phase"]) * 1.6) * 4.0
			enemy["shield"] = minf(float(enemy["max_shield"]), float(enemy["shield"]) + delta * 9.0)
		enemy["pos"] = position
		if absf(distance_x) < 1020.0 and float(enemy["fire_timer"]) <= 0.0:
			_enemy_fire(enemy)
			var interval := 1.35
			match enemy["kind"]:
				"sentry": interval = 1.7
				"brute": interval = 1.95
				"drone": interval = 1.28
				"warden": interval = 0.84 if float(enemy["hp"]) < float(enemy["max_hp"]) * 0.55 else 1.18
			enemy["fire_timer"] = interval + randf_range(-0.12, 0.24)


func _enemy_fire(enemy: Dictionary) -> void:
	var origin: Vector2 = enemy["pos"] + Vector2(0.0, -58.0 * float(enemy["size"]))
	var target := player_pos + Vector2(0.0, -48.0)
	var base_dir := (target - origin).normalized()
	if enemy["kind"] == "warden":
		var spread := [-0.19, 0.0, 0.19] if float(enemy["hp"]) < float(enemy["max_hp"]) * 0.55 else [-0.13, 0.13]
		for angle in spread:
			projectiles.append({"pos": origin, "vel": base_dir.rotated(angle) * 710.0, "life": 2.5, "owner": "enemy", "damage": 13.0, "color": Color(1.0, 0.34, 0.27), "radius": 8.0, "weapon": "boss"})
		_spawn_burst(origin, Color(1.0, 0.37, 0.25, 0.9), 11, 200.0, 4.0)
		camera_shake = maxf(camera_shake, 1.0)
		return
	var speed := 650.0
	var damage := 12.0
	var color := Color(1.0, 0.35, 0.32)
	if enemy["kind"] == "brute":
		speed = 495.0
		damage = 20.0
		color = Color(1.0, 0.53, 0.25)
	elif enemy["kind"] == "drone":
		speed = 790.0
		damage = 10.0
		color = Color(1.0, 0.26, 0.57)
	elif enemy["kind"] == "sentry":
		speed = 910.0
		damage = 15.0
		color = Color(1.0, 0.35, 0.31)
	projectiles.append({"pos": origin, "vel": base_dir * speed, "life": 2.5, "owner": "enemy", "damage": damage, "color": color, "radius": 7.0, "weapon": "enemy"})
	_spawn_burst(origin, color, 6, 145.0, 3.5)


func _update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var projectile: Dictionary = projectiles[i]
		var previous: Vector2 = projectile["pos"]
		projectile["pos"] = previous + projectile["vel"] * delta
		projectile["life"] = float(projectile["life"]) - delta
		var consumed := false
		if projectile["owner"] == "player":
			for enemy_index in range(enemies.size() - 1, -1, -1):
				var enemy: Dictionary = enemies[enemy_index]
				if not bool(enemy["active"]):
					continue
				var hit_center: Vector2 = enemy["pos"] + Vector2(0.0, -45.0 * float(enemy["size"]))
				if _distance_to_segment(hit_center, previous, projectile["pos"]) < 34.0 * float(enemy["size"]):
					_damage_enemy(enemy_index, float(projectile["damage"]), projectile["pos"], projectile["color"])
					consumed = true
					break
		else:
			var player_center := player_pos + Vector2(0.0, -46.0)
			if _distance_to_segment(player_center, previous, projectile["pos"]) < 30.0:
				_damage_player(float(projectile["damage"]), projectile["color"])
				consumed = true
		if consumed or float(projectile["life"]) <= 0.0 or projectile["pos"].x < 0.0 or projectile["pos"].x > MAP_W:
			projectiles.remove_at(i)


func _distance_to_segment(point: Vector2, start: Vector2, finish: Vector2) -> float:
	var segment := finish - start
	if segment.length_squared() < 0.001:
		return point.distance_to(start)
	var t := clampf((point - start).dot(segment) / segment.length_squared(), 0.0, 1.0)
	return point.distance_to(start + segment * t)


func _damage_enemy(index: int, damage: float, at: Vector2, color: Color) -> void:
	if index < 0 or index >= enemies.size():
		return
	var enemy: Dictionary = enemies[index]
	enemy["flash"] = 1.0
	enemy["stun"] = 0.12
	var remaining := damage
	if float(enemy["shield"]) > 0.0:
		var absorbed := minf(float(enemy["shield"]), remaining)
		enemy["shield"] = float(enemy["shield"]) - absorbed
		remaining -= absorbed
		_spawn_burst(at, Color(0.47, 0.88, 1.0, 0.95), 11, 220.0, 4.3)
	else:
		_spawn_burst(at, color.lightened(0.22), 7, 145.0, 3.1)
	if remaining > 0.0:
		enemy["hp"] = float(enemy["hp"]) - remaining
		damage_text.append({"pos": at + Vector2(randf_range(-10.0, 10.0), -16.0), "text": str(int(round(damage))), "life": 0.72, "max_life": 0.72, "color": Color(0.90, 1.0, 0.94)})
	if enemy["hp"] <= 0.0:
		var death_pos: Vector2 = enemy["pos"]
		if enemy["kind"] == "warden":
			boss_defeated = true
			game_state = STATE_WIN
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_spawn_explosion(death_pos + Vector2(0.0, -70.0), 250.0, 0.0)
			_add_damage_text(death_pos + Vector2(0.0, -210.0), "RELAY GATE SECURED", LIME, 3.0)
		else:
			kills += 1
			_spawn_explosion(death_pos + Vector2(0.0, -54.0), 90.0, 0.0)
			if enemy["kind"] == "brute" or randf() < 0.35:
				var drop_weapon := "CARBINE" if not unlocked_weapons.has("CARBINE") else "PULSE"
				pickups.append({"pos": death_pos + Vector2(0.0, -22.0), "weapon": drop_weapon, "ammo": 12, "phase": randf_range(0.0, 6.0)})
			enemies.remove_at(index)


func _damage_player(damage: float, color: Color) -> void:
	shield_wait = 3.0
	player_flash = 1.0
	camera_shake = maxf(camera_shake, 6.0)
	var remaining := damage
	if player_shield > 0.0:
		var absorbed := minf(player_shield, remaining)
		player_shield -= absorbed
		remaining -= absorbed
		_spawn_burst(player_pos + Vector2(0.0, -48.0), Color(0.46, 0.86, 1.0, 0.94), 18, 250.0, 4.1)
	if remaining > 0.0:
		player_health = maxf(0.0, player_health - remaining)
		_spawn_burst(player_pos + Vector2(0.0, -38.0), color, 11, 180.0, 3.2)


func _update_grenades(delta: float) -> void:
	for i in range(grenades.size() - 1, -1, -1):
		var grenade: Dictionary = grenades[i]
		grenade["vel"] = grenade["vel"] + Vector2(0.0, GRAVITY * 0.65 * delta)
		grenade["pos"] = grenade["pos"] + grenade["vel"] * delta
		grenade["spin"] = float(grenade["spin"]) + delta * 9.0
		grenade["fuse"] = float(grenade["fuse"]) - delta
		if grenade["pos"].y >= FLOOR_Y - 13.0:
			grenade["pos"].y = FLOOR_Y - 13.0
			grenade["vel"] = Vector2(grenade["vel"].x * 0.56, -absf(grenade["vel"].y) * 0.42)
		if float(grenade["fuse"]) <= 0.0:
			_spawn_explosion(grenade["pos"], 172.0, 145.0)
			grenades.remove_at(i)


func _spawn_explosion(at: Vector2, radius: float, damage: float) -> void:
	camera_shake = maxf(camera_shake, 14.0)
	_spawn_burst(at, Color(1.0, 0.67, 0.27, 0.95), 42, 520.0, 8.0)
	_spawn_burst(at, Color(0.42, 0.89, 1.0, 0.84), 28, 340.0, 5.0)
	if damage > 0.0:
		for i in range(enemies.size() - 1, -1, -1):
			var enemy: Dictionary = enemies[i]
			var center: Vector2 = enemy["pos"] + Vector2(0.0, -38.0)
			var distance := center.distance_to(at)
			if distance < radius:
				_damage_enemy(i, damage * (1.0 - distance / radius), center, Color(1.0, 0.7, 0.28))
		if player_pos.distance_to(at) < radius * 0.5:
			_damage_player(damage * 0.18, Color(1.0, 0.5, 0.24))


func _spawn_burst(at: Vector2, color: Color, count: int, speed: float, size: float) -> void:
	for i in range(count):
		var angle := randf_range(0.0, TAU)
		var velocity := Vector2.RIGHT.rotated(angle) * randf_range(speed * 0.25, speed)
		particles.append({"pos": at, "vel": velocity, "life": randf_range(0.17, 0.58), "max_life": 0.58, "color": color, "size": randf_range(size * 0.45, size), "gravity": randf_range(90.0, 680.0)})


func _update_particles(delta: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		var particle: Dictionary = particles[i]
		particle["pos"] = particle["pos"] + particle["vel"] * delta
		particle["vel"] = particle["vel"] + Vector2(0.0, float(particle["gravity"]) * delta)
		particle["life"] = float(particle["life"]) - delta
		if float(particle["life"]) <= 0.0:
			particles.remove_at(i)


func _add_damage_text(at: Vector2, label: String, color: Color, life: float) -> void:
	damage_text.append({"pos": at, "text": label, "life": life, "max_life": life, "color": color})


func _update_damage_text(delta: float) -> void:
	for i in range(damage_text.size() - 1, -1, -1):
		var label: Dictionary = damage_text[i]
		label["pos"] = label["pos"] + Vector2(0.0, -34.0 * delta)
		label["life"] = float(label["life"]) - delta
		if float(label["life"]) <= 0.0:
			damage_text.remove_at(i)


func _draw() -> void:
	_draw_backdrop()
	draw_set_transform(Vector2(-camera_x + shake_offset.x, shake_offset.y), 0.0, Vector2.ONE)
	_draw_world()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_screen_effects()
	if game_state == STATE_MENU:
		_draw_title_screen()
	elif game_state == STATE_PLAY:
		_draw_hud()
	elif game_state == STATE_PAUSE:
		_draw_hud()
		_draw_overlay("PAUSED", "The frontier will wait.", "CLICK TO RESUME", false)
	elif game_state == STATE_WIN:
		_draw_hud()
		_draw_overlay("FRONTIER SECURED", "The relay gate is silent. The convoy can cross.", "DEPLOY AGAIN", true)
	elif game_state == STATE_LOSE:
		_draw_hud()
		_draw_overlay("SIGNAL LOST", "Your shield beacon has gone dark.", "REDEPLOY", true)


func _draw_backdrop() -> void:
	var sky_top := Color(0.018, 0.035, 0.085)
	var sky_bottom := Color(0.23, 0.22, 0.36)
	for band in range(28):
		var t := float(band) / 27.0
		var color := sky_top.lerp(sky_bottom, t)
		draw_rect(Rect2(0.0, float(band) * 19.4, VIEW_W, 20.0), color)
	var glow_center := Vector2(1155.0 - camera_x * 0.065, 296.0)
	for i in range(12, 0, -1):
		var radius := float(i) * 40.0
		var glow_color := Color(0.97, 0.46, 0.31, 0.008 + (12.0 - float(i)) * 0.0014)
		_draw_ellipse(glow_center, Vector2(radius * 1.34, radius), glow_color, 28)
	_draw_ellipse(glow_center, Vector2(69.0, 69.0), Color(1.0, 0.72, 0.45, 0.84), 42)
	_draw_ellipse(glow_center + Vector2(-20.0, -17.0), Vector2(56.0, 56.0), Color(1.0, 0.63, 0.39, 0.92), 42)
	for i in range(108):
		var depth := 0.11 + float(i % 7) * 0.045
		var x := fposmod(float(i * 173 + 41) - camera_x * depth, VIEW_W + 32.0)
		var y := float((i * 97 + 63) % 485)
		var star_color := Color(0.75, 0.86, 1.0, 0.28 + float(i % 4) * 0.1)
		draw_circle(Vector2(x, y), 0.8 + float(i % 3) * 0.45, star_color)
	var ring_center := Vector2(950.0 - camera_x * 0.12, 212.0)
	_draw_polyline(_ellipse_arc(ring_center, Vector2(610.0, 245.0), -0.08, 2.97, 64), Color(0.48, 0.78, 0.94, 0.26), 15.0)
	_draw_polyline(_ellipse_arc(ring_center + Vector2(0.0, -5.0), Vector2(610.0, 245.0), -0.06, 2.96, 64), Color(0.69, 0.88, 1.0, 0.36), 3.0)
	_draw_polyline(_ellipse_arc(ring_center, Vector2(610.0, 245.0), 3.16, 6.18, 64), Color(0.58, 0.76, 0.94, 0.13), 11.0)
	var planet_center := Vector2(1330.0 - camera_x * 0.09, 256.0)
	_draw_ellipse(planet_center, Vector2(192.0, 192.0), Color(0.23, 0.76, 0.98, 0.10), 38)
	if background_planet != null:
		draw_texture_rect(background_planet, Rect2(planet_center - Vector2(172.0, 172.0), Vector2(344.0, 344.0)), false, Color(0.87, 0.94, 1.0, 0.91))
	var far_shift := fposmod(camera_x * 0.16, 310.0)
	var far_mountains := PackedVector2Array([Vector2(-340.0 - far_shift, 500.0), Vector2(-120.0 - far_shift, 409.0), Vector2(64.0 - far_shift, 459.0), Vector2(244.0 - far_shift, 358.0), Vector2(425.0 - far_shift, 455.0), Vector2(652.0 - far_shift, 383.0), Vector2(810.0 - far_shift, 470.0), Vector2(1040.0 - far_shift, 390.0), Vector2(1225.0 - far_shift, 440.0), Vector2(1440.0 - far_shift, 347.0), Vector2(1670.0 - far_shift, 466.0), Vector2(1930.0 - far_shift, 368.0), Vector2(2070.0 - far_shift, 505.0), Vector2(2070.0, 800.0), Vector2(-340.0 - far_shift, 800.0)])
	draw_colored_polygon(far_mountains, Color(0.12, 0.20, 0.32, 0.72))
	var near_shift := fposmod(camera_x * 0.24, 255.0)
	var near_mountains := PackedVector2Array([Vector2(-240.0 - near_shift, 578.0), Vector2(-44.0 - near_shift, 488.0), Vector2(107.0 - near_shift, 539.0), Vector2(267.0 - near_shift, 453.0), Vector2(427.0 - near_shift, 552.0), Vector2(610.0 - near_shift, 470.0), Vector2(786.0 - near_shift, 555.0), Vector2(966.0 - near_shift, 468.0), Vector2(1145.0 - near_shift, 555.0), Vector2(1340.0 - near_shift, 476.0), Vector2(1530.0 - near_shift, 566.0), Vector2(1760.0 - near_shift, 460.0), Vector2(1960.0 - near_shift, 580.0), Vector2(2000.0, 800.0), Vector2(-240.0 - near_shift, 800.0)])
	draw_colored_polygon(near_mountains, Color(0.055, 0.13, 0.20, 0.92))
	_draw_distant_spires()
	draw_rect(Rect2(0.0, 704.0, VIEW_W, 196.0), Color(0.015, 0.031, 0.05, 0.60))


func _draw_distant_spires() -> void:
	var shift := fposmod(camera_x * 0.31, 190.0)
	for i in range(13):
		var x := float(i) * 190.0 - shift - 70.0
		var height := 105.0 + float((i * 71) % 165)
		var base_y := 674.0
		var width := 64.0 + float(i % 3) * 19.0
		var shade := Color(0.055, 0.12, 0.17, 0.91) if i % 2 == 0 else Color(0.075, 0.14, 0.20, 0.87)
		draw_colored_polygon(PackedVector2Array([Vector2(x, base_y), Vector2(x + width * 0.18, base_y - height * 0.72), Vector2(x + width * 0.46, base_y - height), Vector2(x + width * 0.68, base_y - height * 0.72), Vector2(x + width, base_y), Vector2(x + width, base_y + 100.0), Vector2(x, base_y + 100.0)]), shade)
		draw_line(Vector2(x + width * 0.47, base_y - height + 18.0), Vector2(x + width * 0.47, base_y - 10.0), Color(0.36, 0.77, 0.85, 0.24), 2.0)
		if i % 3 == 0:
			draw_circle(Vector2(x + width * 0.5, base_y - height * 0.72), 3.0, Color(0.54, 0.9, 0.95, 0.66))


func _draw_world() -> void:
	_draw_ground()
	_draw_structures()
	_draw_environment_props()
	_draw_platforms()
	_draw_pickups()
	_draw_grenades()
	_draw_projectiles()
	_draw_enemies()
	_draw_player()
	_draw_particles()
	_draw_world_labels()
	_draw_world_reticle()


func _draw_ground() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(0.0, FLOOR_Y), Vector2(MAP_W, FLOOR_Y), Vector2(MAP_W, 1160.0), Vector2(0.0, 1160.0)]), Color(0.038, 0.085, 0.099))
	draw_colored_polygon(PackedVector2Array([Vector2(0.0, FLOOR_Y), Vector2(MAP_W, FLOOR_Y), Vector2(MAP_W, FLOOR_Y + 20.0), Vector2(0.0, FLOOR_Y + 20.0)]), Color(0.13, 0.25, 0.23))
	draw_line(Vector2(0.0, FLOOR_Y), Vector2(MAP_W, FLOOR_Y), Color(0.38, 0.74, 0.65, 0.82), 2.0)
	for i in range(57):
		var x := float(i) * 100.0
		var width := 100.0
		draw_rect(Rect2(x, FLOOR_Y + 22.0, width - 2.0, 42.0), Color(0.05, 0.105, 0.12, 0.76))
		draw_line(Vector2(x + 4.0, FLOOR_Y + 23.0), Vector2(x + width - 8.0, FLOOR_Y + 23.0), Color(0.20, 0.37, 0.34, 0.48), 1.0)
		if i % 4 == 0:
			draw_line(Vector2(x + 24.0, FLOOR_Y + 42.0), Vector2(x + 51.0, FLOOR_Y + 43.0), Color(0.24, 0.39, 0.33, 0.5), 2.0)
			draw_circle(Vector2(x + 13.0, FLOOR_Y + 12.0), 2.2, Color(0.47, 0.91, 0.78, 0.66))
	for i in range(12):
		var x := float(i) * 480.0 + 90.0
		draw_line(Vector2(x, FLOOR_Y + 64.0), Vector2(x + 54.0, FLOOR_Y + 64.0), Color(0.13, 0.27, 0.26, 0.42), 1.0)


func _draw_structures() -> void:
	_draw_ruin(530.0, FLOOR_Y, 1.0, false)
	_draw_ruin(1930.0, FLOOR_Y, 1.28, true)
	_draw_ruin(3390.0, FLOOR_Y, 1.12, false)
	_draw_ruin(5010.0, FLOOR_Y, 1.45, true)
	_draw_signal_tower(1540.0, FLOOR_Y, 0.92)
	_draw_signal_tower(3620.0, FLOOR_Y, 1.16)
	_draw_relay_gate(4350.0, FLOOR_Y)


func _draw_ruin(x: float, base_y: float, scale: float, lit: bool) -> void:
	var s := scale
	var main := Color(0.055, 0.105, 0.13, 1.0)
	var edge := Color(0.20, 0.36, 0.39, 0.91)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 94.0 * s, base_y), Vector2(x - 83.0 * s, base_y - 128.0 * s), Vector2(x - 64.0 * s, base_y - 149.0 * s), Vector2(x + 68.0 * s, base_y - 149.0 * s), Vector2(x + 95.0 * s, base_y - 106.0 * s), Vector2(x + 100.0 * s, base_y)]), main)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 83.0 * s, base_y - 128.0 * s), Vector2(x - 63.0 * s, base_y - 149.0 * s), Vector2(x + 65.0 * s, base_y - 149.0 * s), Vector2(x + 80.0 * s, base_y - 122.0 * s)]), edge)
	draw_rect(Rect2(x - 58.0 * s, base_y - 99.0 * s, 116.0 * s, 15.0 * s), Color(0.025, 0.045, 0.058))
	draw_line(Vector2(x - 78.0 * s, base_y - 15.0 * s), Vector2(x + 78.0 * s, base_y - 15.0 * s), Color(0.26, 0.41, 0.4, 0.8), 2.0 * s)
	for i in range(4):
		var px := x - 52.0 * s + float(i) * 34.0 * s
		draw_rect(Rect2(px, base_y - 60.0 * s, 16.0 * s, 19.0 * s), Color(0.07, 0.19, 0.21, 0.96))
		draw_rect(Rect2(px + 3.0 * s, base_y - 57.0 * s, 3.0 * s, 12.0 * s), Color(0.43, 0.80, 0.69, 0.56))
	if lit:
		for i in range(7):
			var light_x := x - 62.0 * s + float(i) * 20.0 * s
			draw_circle(Vector2(light_x, base_y - 134.0 * s), 2.0 * s, Color(0.55, 0.94, 0.78, 0.84))
		_draw_ellipse(Vector2(x, base_y - 4.0), Vector2(170.0 * s, 14.0 * s), Color(0.21, 0.92, 0.79, 0.045), 28)


func _draw_signal_tower(x: float, base_y: float, scale: float) -> void:
	var s := scale
	var metal := Color(0.10, 0.19, 0.22)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 29.0 * s, base_y), Vector2(x - 14.0 * s, base_y - 284.0 * s), Vector2(x + 15.0 * s, base_y - 284.0 * s), Vector2(x + 34.0 * s, base_y)]), metal)
	draw_line(Vector2(x - 14.0 * s, base_y - 20.0 * s), Vector2(x + 15.0 * s, base_y - 279.0 * s), Color(0.31, 0.48, 0.48, 0.88), 3.0 * s)
	draw_line(Vector2(x + 27.0 * s, base_y - 20.0 * s), Vector2(x - 12.0 * s, base_y - 279.0 * s), Color(0.31, 0.48, 0.48, 0.8), 3.0 * s)
	for i in range(7):
		var yy := base_y - float(i) * 39.0 * s - 26.0 * s
		draw_line(Vector2(x - 22.0 * s, yy), Vector2(x + 23.0 * s, yy), Color(0.39, 0.63, 0.58, 0.72), 2.0 * s)
	draw_rect(Rect2(x - 54.0 * s, base_y - 306.0 * s, 106.0 * s, 20.0 * s), Color(0.08, 0.17, 0.20))
	draw_line(Vector2(x - 39.0 * s, base_y - 308.0 * s), Vector2(x + 39.0 * s, base_y - 308.0 * s), Color(0.47, 0.88, 0.92, 0.7), 2.0 * s)
	for j in range(3):
		draw_circle(Vector2(x - 32.0 * s + float(j) * 31.0 * s, base_y - 295.0 * s), 3.0 * s, Color(0.36, 0.88, 1.0, 0.85))


func _draw_relay_gate(x: float, base_y: float) -> void:
	var gate_color := Color(0.07, 0.14, 0.18)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 186.0, base_y), Vector2(x - 164.0, base_y - 392.0), Vector2(x - 111.0, base_y - 450.0), Vector2(x + 114.0, base_y - 450.0), Vector2(x + 172.0, base_y - 386.0), Vector2(x + 195.0, base_y)]), gate_color)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 130.0, base_y), Vector2(x - 113.0, base_y - 325.0), Vector2(x - 64.0, base_y - 374.0), Vector2(x + 65.0, base_y - 374.0), Vector2(x + 119.0, base_y - 325.0), Vector2(x + 137.0, base_y)]), Color(0.022, 0.051, 0.074))
	for i in range(5):
		var yy := base_y - 78.0 - float(i) * 57.0
		draw_line(Vector2(x - 156.0 + float(i) * 5.0, yy), Vector2(x + 158.0 - float(i) * 5.0, yy), Color(0.21, 0.37, 0.40, 0.66), 2.0)
	var energy := Color(0.37, 0.9, 1.0, 0.68) if not boss_defeated else Color(0.74, 1.0, 0.42, 0.8)
	_draw_ellipse(Vector2(x, base_y - 189.0), Vector2(100.0, 174.0), Color(0.14, 0.71, 0.94, 0.07), 28)
	draw_arc(Vector2(x, base_y - 189.0), 113.0, -1.35, 1.35, 36, energy, 8.0, true)
	draw_line(Vector2(x - 88.0, base_y - 189.0), Vector2(x + 88.0, base_y - 189.0), Color(0.44, 0.85, 1.0, 0.24), 1.0)
	draw_circle(Vector2(x, base_y - 414.0), 9.0, Color(1.0, 0.42, 0.25, 0.88) if not boss_defeated else LIME)


func _draw_environment_props() -> void:
	for prop in environment_props:
		var x: float = prop["x"]
		var base_y: float = prop["y"]
		var s: float = prop["scale"]
		var phase: float = prop["seed"]
		if prop["kind"] == "grass":
			var sway := sin(elapsed * 1.7 + phase) * 4.0 * s
			for blade in range(4):
				var bx := x + float(blade - 2) * 4.3 * s
				var height := (8.0 + float((blade * 7 + int(phase)) % 13)) * s
				draw_line(Vector2(bx, base_y), Vector2(bx + sway, base_y - height), Color(0.24, 0.48 + 0.04 * float(blade), 0.37, 0.76), 1.5 * s)
		elif prop["kind"] == "rock":
			draw_colored_polygon(PackedVector2Array([Vector2(x - 8.0 * s, base_y), Vector2(x - 6.0 * s, base_y - 6.0 * s), Vector2(x - 1.0 * s, base_y - 10.0 * s), Vector2(x + 7.0 * s, base_y - 7.0 * s), Vector2(x + 10.0 * s, base_y)]), Color(0.13, 0.22, 0.22, 0.9))
			if int(phase) % 2 == 0:
				draw_line(Vector2(x - 1.0 * s, base_y - 7.0 * s), Vector2(x + 4.0 * s, base_y - 4.0 * s), Color(0.35, 0.63, 0.54, 0.58), 1.0)
		else:
			var pulse := 0.50 + sin(elapsed * 2.2 + phase) * 0.2
			_draw_ellipse(Vector2(x, base_y + 1.0), Vector2(11.0 * s, 4.0 * s), Color(0.17, 0.82, 0.81, pulse * 0.20), 14)
			draw_circle(Vector2(x, base_y - 1.0), 1.8 * s, Color(0.44, 0.94, 0.80, pulse))


func _draw_platforms() -> void:
	for platform in platforms:
		var x: float = platform["x"]
		var y: float = platform["y"]
		var width: float = platform["w"]
		draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + width, y), Vector2(x + width - 9.0, y + 18.0), Vector2(x + 8.0, y + 18.0)]), Color(0.10, 0.21, 0.25))
		draw_line(Vector2(x + 4.0, y + 1.0), Vector2(x + width - 5.0, y + 1.0), Color(0.45, 0.88, 0.85, 0.84), 2.0)
		for i in range(int(width / 38.0)):
			var stripe_x := x + 18.0 + float(i) * 38.0
			draw_rect(Rect2(stripe_x, y + 8.0, 20.0, 3.0), Color(0.20, 0.43, 0.42, 0.78))
		for i in range(3):
			var sx := x + 30.0 + float(i) * (width - 60.0) / 2.0
			draw_line(Vector2(sx, y + 17.0), Vector2(sx, FLOOR_Y), Color(0.11, 0.21, 0.23, 0.84), 5.0)
			draw_line(Vector2(sx - 7.0, FLOOR_Y - 1.0), Vector2(sx + 7.0, FLOOR_Y - 1.0), Color(0.34, 0.57, 0.51, 0.66), 2.0)


func _draw_pickups() -> void:
	for i in range(pickups.size()):
		var pickup: Dictionary = pickups[i]
		var pos: Vector2 = pickup["pos"] + Vector2(0.0, sin(elapsed * 2.0 + float(pickup["phase"])) * 5.0)
		_draw_ellipse(pos + Vector2(0.0, 19.0), Vector2(27.0, 7.0), Color(0.24, 0.86, 1.0, 0.17), 18)
		_draw_weapon_model(pos, Vector2.RIGHT, Color(0.33, 0.81, 0.92), str(pickup["weapon"]), 0.78)
		draw_circle(pos + Vector2(0.0, -17.0), 3.2, Color(0.54, 0.99, 1.0, 0.90))
		if i == nearby_pickup:
			_draw_label(pos + Vector2(0.0, -39.0), "E  /  PICK UP", Color(0.76, 0.98, 1.0), 13, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_player() -> void:
	var bob := sin(elapsed * (9.0 if absf(player_velocity.x) > 40.0 else 2.1)) * (2.4 if player_grounded else 1.2)
	var anchor := player_pos + Vector2(0.0, bob)
	_draw_ellipse(anchor + Vector2(0.0, 1.0), Vector2(32.0, 7.5), Color(0.0, 0.01, 0.02, 0.43), 22)
	var facing := player_facing
	var run := clampf(absf(player_velocity.x) / PLAYER_SPEED, 0.0, 1.0)
	var leg_swing := sin(elapsed * 11.0) * 11.0 * run
	var armor := Color(0.18, 0.42, 0.51) if player_flash <= 0.0 else Color(0.76, 0.98, 1.0)
	var shadow := Color(0.055, 0.12, 0.16)
	var highlight := Color(0.46, 0.74, 0.79)
	_draw_local_poly(anchor, [Vector2(-17.0 + leg_swing, -37.0), Vector2(-7.0 + leg_swing, -37.0), Vector2(-4.0 - leg_swing, -15.0), Vector2(7.0 - leg_swing, -8.0), Vector2(8.0 - leg_swing, -3.0), Vector2(-8.0 - leg_swing, -3.0), Vector2(-18.0 + leg_swing, -15.0)], shadow, facing)
	_draw_local_poly(anchor, [Vector2(4.0 - leg_swing, -39.0), Vector2(16.0 - leg_swing, -37.0), Vector2(18.0 + leg_swing, -15.0), Vector2(29.0 + leg_swing, -9.0), Vector2(28.0 + leg_swing, -3.0), Vector2(10.0 + leg_swing, -3.0), Vector2(1.0 + leg_swing, -15.0)], armor.darkened(0.13), facing)
	_draw_local_poly(anchor, [Vector2(-14.0 + leg_swing, -22.0), Vector2(-1.0 + leg_swing, -23.0), Vector2(1.0 + leg_swing, -14.0), Vector2(-12.0 + leg_swing, -12.0)], armor.lightened(0.08), facing)
	_draw_local_poly(anchor, [Vector2(3.0 - leg_swing, -22.0), Vector2(16.0 - leg_swing, -22.0), Vector2(19.0 - leg_swing, -13.0), Vector2(5.0 - leg_swing, -12.0)], armor.lightened(0.08), facing)
	_draw_local_poly(anchor, [Vector2(-13.0, -68.0), Vector2(12.0, -72.0), Vector2(24.0, -62.0), Vector2(20.0, -36.0), Vector2(13.0, -30.0), Vector2(-12.0, -33.0), Vector2(-23.0, -45.0), Vector2(-21.0, -61.0)], shadow, facing)
	_draw_local_poly(anchor, [Vector2(-18.0, -62.0), Vector2(-11.0, -72.0), Vector2(12.0, -69.0), Vector2(17.0, -61.0), Vector2(12.0, -40.0), Vector2(-12.0, -40.0)], armor, facing)
	_draw_local_poly(anchor, [Vector2(-15.0, -59.0), Vector2(-9.0, -67.0), Vector2(7.0, -65.0), Vector2(12.0, -58.0), Vector2(7.0, -52.0), Vector2(-10.0, -52.0)], Color(0.28, 0.52, 0.58), facing)
	_draw_local_poly(anchor, [Vector2(-8.0, -64.0), Vector2(4.0, -63.0), Vector2(7.0, -58.0), Vector2(-8.0, -57.0)], Color(0.66, 0.91, 0.90, 0.85), facing)
	_draw_local_poly(anchor, [Vector2(-20.0, -62.0), Vector2(-33.0, -56.0), Vector2(-39.0, -45.0), Vector2(-33.0, -39.0), Vector2(-21.0, -46.0)], armor.darkened(0.05), facing)
	_draw_local_poly(anchor, [Vector2(16.0, -62.0), Vector2(28.0, -57.0), Vector2(31.0, -46.0), Vector2(25.0, -42.0), Vector2(16.0, -49.0)], armor, facing)
	_draw_local_poly(anchor, [Vector2(-35.0, -49.0), Vector2(-27.0, -52.0), Vector2(-22.0, -45.0), Vector2(-29.0, -39.0), Vector2(-38.0, -42.0)], Color(0.51, 0.66, 0.65), facing)
	_draw_local_poly(anchor, [Vector2(23.0, -51.0), Vector2(31.0, -52.0), Vector2(37.0, -45.0), Vector2(34.0, -39.0), Vector2(25.0, -41.0)], Color(0.51, 0.66, 0.65), facing)
	_draw_local_poly(anchor, [Vector2(-9.0, -71.0), Vector2(-18.0, -83.0), Vector2(-12.0, -101.0), Vector2(0.0, -108.0), Vector2(15.0, -102.0), Vector2(22.0, -88.0), Vector2(14.0, -73.0)], shadow, facing)
	_draw_local_poly(anchor, [Vector2(-12.0, -83.0), Vector2(-8.0, -97.0), Vector2(1.0, -102.0), Vector2(13.0, -98.0), Vector2(18.0, -86.0), Vector2(12.0, -76.0), Vector2(-7.0, -76.0)], armor.lightened(0.09), facing)
	_draw_local_poly(anchor, [Vector2(-10.0, -89.0), Vector2(-5.0, -96.0), Vector2(11.0, -94.0), Vector2(16.0, -88.0), Vector2(8.0, -83.0), Vector2(-8.0, -84.0)], Color(0.11, 0.23, 0.31), facing)
	_draw_local_poly(anchor, [Vector2(-8.0, -91.0), Vector2(-2.0, -94.0), Vector2(10.0, -92.0), Vector2(13.0, -88.0), Vector2(4.0, -87.0)], Color(0.50, 0.91, 1.0, 0.94), facing)
	_draw_local_line(anchor, Vector2(-6.0, -100.0), Vector2(4.0, -104.0), highlight, 2.0, facing)
	_draw_local_line(anchor, Vector2(-10.0, -75.0), Vector2(13.0, -74.0), Color(0.71, 0.87, 0.79), 2.0, facing)
	_draw_local_line(anchor, Vector2(-8.0, -48.0), Vector2(8.0, -48.0), Color(0.16, 0.26, 0.28), 2.0, facing)
	_draw_local_poly(anchor, [Vector2(-10.0, -35.0), Vector2(1.0, -35.0), Vector2(3.0, -25.0), Vector2(-10.0, -24.0)], Color(0.80, 0.57, 0.31), facing)
	var shield_alpha := clampf((100.0 - player_shield) / 100.0, 0.0, 0.6)
	if player_flash > 0.0:
		draw_arc(anchor + Vector2(0.0, -50.0), 61.0 + player_flash * 7.0, -2.7, 2.2, 28, Color(0.46, 0.88, 1.0, 0.75), 3.2, true)
	elif shield_alpha > 0.02:
		draw_arc(anchor + Vector2(0.0, -50.0), 59.0, -2.5, 2.1, 26, Color(0.36, 0.77, 0.95, shield_alpha * 0.75), 2.0, true)
	var gun_origin := player_pos + Vector2(8.0 * facing, -58.0)
	_draw_weapon_model(gun_origin, aim_dir, WEAPON_DATA[current_weapon]["color"], current_weapon, 1.0)
	var hand_center := player_pos + Vector2(22.0 * facing, -48.0)
	draw_circle(hand_center, 6.0, Color(0.30, 0.51, 0.56))
	if fire_timer > float(WEAPON_DATA[current_weapon]["interval"]) * 0.72:
		var muzzle := gun_origin + aim_dir * 73.0
		_draw_ellipse(muzzle, Vector2(21.0, 14.0), Color(0.37, 0.89, 1.0, 0.38), 16)


func _draw_weapon_model(origin: Vector2, direction: Vector2, color: Color, weapon: String, scale: float) -> void:
	var axis := direction.normalized()
	var side := Vector2(-axis.y, axis.x)
	var extent := 68.0 * scale
	if weapon == "PULSE":
		extent = 48.0 * scale
	elif weapon == "CARBINE":
		extent = 82.0 * scale
	elif weapon == "REPEATER":
		extent = 74.0 * scale
	var dark := Color(0.04, 0.075, 0.10)
	var body := Color(0.16, 0.25, 0.29)
	var outline := Color(0.40, 0.57, 0.58)
	var barrel_width := 10.0 * scale
	var points := PackedVector2Array([origin + axis * (-9.0 * scale) + side * (-barrel_width), origin + axis * (extent * 0.67) + side * (-barrel_width * 0.69), origin + axis * (extent * 0.78) + side * (-barrel_width * 0.30), origin + axis * extent + side * (-barrel_width * 0.28), origin + axis * extent + side * (barrel_width * 0.24), origin + axis * (extent * 0.60) + side * (barrel_width * 0.84), origin + axis * (extent * 0.12) + side * (barrel_width * 0.92), origin + axis * (-10.0 * scale) + side * (barrel_width)])
	draw_colored_polygon(points, body)
	draw_polyline(PackedVector2Array([points[0], points[1], points[2], points[3], points[4], points[5], points[6]]), outline, 1.4 * scale, true)
	draw_line(origin + axis * (extent * 0.72) + side * (-barrel_width * 0.48), origin + axis * (extent * 0.98) + side * (-barrel_width * 0.48), dark, 4.0 * scale)
	draw_line(origin + axis * (extent * 0.28) + side * (-barrel_width * 0.90), origin + axis * (extent * 0.28) + side * (barrel_width * 0.73), Color(0.48, 0.66, 0.65, 0.9), 1.2 * scale)
	var optic := origin + axis * (extent * 0.37) + side * (-barrel_width * 1.35)
	draw_rect(Rect2(optic.x - 5.0 * scale, optic.y - 5.0 * scale, 10.0 * scale, 5.0 * scale), dark)
	draw_line(optic + Vector2(-3.0 * scale, -3.0 * scale), optic + Vector2(3.0 * scale, -3.0 * scale), color, 1.5 * scale)
	var grip := origin + axis * (extent * 0.38) + side * (barrel_width * 1.13)
	draw_colored_polygon(PackedVector2Array([grip, grip + side * 19.0 * scale, grip + side * 25.0 * scale - axis * 7.0 * scale, grip + side * 17.0 * scale - axis * 14.0 * scale]), dark)
	draw_line(grip + side * 18.0 * scale, grip + side * 23.0 * scale - axis * 5.0 * scale, outline, 1.2 * scale)
	if weapon == "CARBINE":
		draw_line(origin + axis * (extent * 0.45) + side * (-13.0 * scale), origin + axis * (extent * 0.82) + side * (-13.0 * scale), outline, 2.2 * scale)
		draw_circle(origin + axis * (extent * 0.58) + side * (-17.0 * scale), 3.5 * scale, color)
	elif weapon == "REPEATER":
		draw_line(origin + axis * (extent * 0.18) + side * (-15.0 * scale), origin + axis * (extent * 0.58) + side * (-15.0 * scale), color, 2.5 * scale)
	draw_circle(origin + axis * extent, 3.3 * scale, color.lightened(0.36))
	draw_line(origin + axis * (extent * 0.02), origin + axis * (extent * 0.55), color.darkened(0.30), 1.2 * scale)


func _draw_enemies() -> void:
	for enemy in enemies:
		if not bool(enemy["active"]):
			continue
		var pos: Vector2 = enemy["pos"]
		var kind: String = enemy["kind"]
		var size: float = enemy["size"]
		var facing := -1.0 if player_pos.x < pos.x else 1.0
		var hover := sin(float(enemy["phase"]) * 4.2) * 2.5
		if kind == "drone":
			_draw_drone(pos + Vector2(0.0, hover), float(enemy["phase"]), float(enemy["flash"]))
		else:
			_draw_raider(pos + Vector2(0.0, hover), facing, size, kind, float(enemy["phase"]), float(enemy["flash"]))
		var top_y := pos.y - 120.0 * size - (18.0 if kind == "warden" else 0.0)
		var bar_width := 92.0 * size if kind != "warden" else 160.0
		_draw_bar(Rect2(pos.x - bar_width * 0.5, top_y, bar_width, 7.0), float(enemy["hp"]) / float(enemy["max_hp"]), Color(0.96, 0.32, 0.28), Color(0.17, 0.055, 0.06, 0.92))
		if float(enemy["max_shield"]) > 0.0:
			_draw_bar(Rect2(pos.x - bar_width * 0.5, top_y - 10.0, bar_width, 4.0), float(enemy["shield"]) / float(enemy["max_shield"]), Color(0.35, 0.83, 1.0), Color(0.04, 0.12, 0.16, 0.93))
		if kind != "warden" or boss_seen:
			_draw_label(Vector2(pos.x, top_y - 15.0), str(enemy["name"]), Color(0.76, 0.89, 0.89, 0.92), 12, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_raider(anchor: Vector2, facing: float, scale: float, kind: String, phase: float, flash: float) -> void:
	var arm := Color(0.49, 0.31, 0.24) if kind == "brute" else Color(0.34, 0.22, 0.24)
	var plate := Color(0.43, 0.25, 0.31) if kind == "brute" else Color(0.34, 0.19, 0.31)
	var shade := Color(0.13, 0.09, 0.14)
	if flash > 0.0:
		plate = plate.lerp(Color(0.90, 0.96, 1.0), flash * 0.8)
	var step := sin(phase * 7.0) * 7.0
	_draw_ellipse(anchor + Vector2(0.0, 1.0), Vector2(29.0 * scale, 7.0 * scale), Color(0.0, 0.005, 0.01, 0.48), 18)
	_draw_local_poly(anchor, [Vector2(-13.0 + step, -35.0), Vector2(-3.0 + step, -36.0), Vector2(0.0 - step, -10.0), Vector2(8.0 - step, -4.0), Vector2(-9.0 - step, -3.0), Vector2(-17.0 + step, -13.0)], shade, facing, scale)
	_draw_local_poly(anchor, [Vector2(4.0 - step, -36.0), Vector2(15.0 - step, -34.0), Vector2(18.0 + step, -13.0), Vector2(26.0 + step, -7.0), Vector2(24.0 + step, -3.0), Vector2(6.0 + step, -3.0), Vector2(0.0 + step, -15.0)], arm.darkened(0.18), facing, scale)
	_draw_local_poly(anchor, [Vector2(-15.0, -72.0), Vector2(12.0, -76.0), Vector2(22.0, -64.0), Vector2(17.0, -39.0), Vector2(10.0, -32.0), Vector2(-15.0, -35.0), Vector2(-24.0, -51.0)], shade, facing, scale)
	_draw_local_poly(anchor, [Vector2(-18.0, -67.0), Vector2(-10.0, -77.0), Vector2(11.0, -73.0), Vector2(17.0, -63.0), Vector2(12.0, -42.0), Vector2(-12.0, -41.0), Vector2(-21.0, -53.0)], plate, facing, scale)
	_draw_local_poly(anchor, [Vector2(-17.0, -63.0), Vector2(-12.0, -69.0), Vector2(9.0, -67.0), Vector2(13.0, -60.0), Vector2(7.0, -54.0), Vector2(-12.0, -55.0)], Color(0.53, 0.37, 0.42), facing, scale)
	_draw_local_poly(anchor, [Vector2(-20.0, -64.0), Vector2(-34.0, -58.0), Vector2(-38.0, -45.0), Vector2(-31.0, -39.0), Vector2(-20.0, -47.0)], arm, facing, scale)
	_draw_local_poly(anchor, [Vector2(14.0, -63.0), Vector2(27.0, -59.0), Vector2(32.0, -46.0), Vector2(26.0, -41.0), Vector2(16.0, -49.0)], arm, facing, scale)
	_draw_local_poly(anchor, [Vector2(-13.0, -79.0), Vector2(-19.0, -93.0), Vector2(-13.0, -105.0), Vector2(1.0, -110.0), Vector2(17.0, -102.0), Vector2(18.0, -87.0), Vector2(9.0, -77.0)], shade, facing, scale)
	_draw_local_poly(anchor, [Vector2(-13.0, -87.0), Vector2(-8.0, -98.0), Vector2(3.0, -103.0), Vector2(14.0, -97.0), Vector2(14.0, -86.0), Vector2(6.0, -80.0), Vector2(-9.0, -81.0)], arm.lightened(0.07), facing, scale)
	_draw_local_poly(anchor, [Vector2(-10.0, -91.0), Vector2(-4.0, -96.0), Vector2(11.0, -93.0), Vector2(12.0, -89.0), Vector2(3.0, -86.0)], Color(1.0, 0.30, 0.32, 0.92), facing, scale)
	_draw_local_line(anchor, Vector2(-13.0, -76.0), Vector2(11.0, -74.0), Color(0.76, 0.49, 0.42, 0.8), 1.6, facing, scale)
	_draw_weapon_model(anchor + Vector2(7.0 * facing * scale, -55.0 * scale), Vector2(-facing, 0.06), Color(1.0, 0.39, 0.31), "PULSE", 0.72 * scale)
	if kind == "warden":
		_draw_ellipse(anchor + Vector2(0.0, -54.0 * scale), Vector2(63.0 * scale, 91.0 * scale), Color(0.22, 0.70, 1.0, 0.06), 22)


func _draw_drone(pos: Vector2, phase: float, flash: float) -> void:
	var body := Color(0.18, 0.29, 0.40).lerp(Color(0.82, 0.94, 1.0), flash * 0.7)
	_draw_ellipse(pos + Vector2(0.0, 28.0), Vector2(42.0, 9.0), Color(0.21, 0.88, 1.0, 0.12), 20)
	draw_colored_polygon(PackedVector2Array([pos + Vector2(-36.0, 0.0), pos + Vector2(-24.0, -19.0), pos + Vector2(0.0, -24.0), pos + Vector2(25.0, -16.0), pos + Vector2(39.0, 1.0), pos + Vector2(20.0, 17.0), pos + Vector2(-20.0, 17.0)]), body)
	draw_polyline(PackedVector2Array([pos + Vector2(-36.0, 0.0), pos + Vector2(-24.0, -19.0), pos + Vector2(0.0, -24.0), pos + Vector2(25.0, -16.0), pos + Vector2(39.0, 1.0)]), Color(0.56, 0.77, 0.87), 2.0, true)
	draw_circle(pos + Vector2(4.0, -3.0), 7.0 + sin(phase * 5.0) * 1.3, Color(1.0, 0.30, 0.46, 0.94))
	for side in [-1.0, 1.0]:
		draw_line(pos + Vector2(side * 23.0, 0.0), pos + Vector2(side * 43.0, 13.0 + sin(phase * 7.0) * 2.0), Color(0.38, 0.63, 0.72), 3.0)
		draw_circle(pos + Vector2(side * 44.0, 14.0), 4.0, Color(0.46, 0.87, 1.0, 0.82))


func _draw_projectiles() -> void:
	for projectile in projectiles:
		var pos: Vector2 = projectile["pos"]
		var color: Color = projectile["color"]
		var dir: Vector2 = projectile["vel"].normalized()
		var radius: float = projectile["radius"]
		_draw_ellipse(pos, Vector2(radius * 3.8, radius * 2.1), Color(color.r, color.g, color.b, 0.18), 14)
		draw_line(pos - dir * (radius * 3.6), pos + dir * (radius * 1.2), color.lightened(0.25), maxf(2.0, radius * 0.64))
		draw_circle(pos, radius * 0.7, Color(0.95, 0.98, 1.0, 0.96))


func _draw_grenades() -> void:
	for grenade in grenades:
		var pos: Vector2 = grenade["pos"]
		var pulse := 0.56 + sin(elapsed * 18.0) * 0.36
		_draw_ellipse(pos, Vector2(24.0, 21.0), Color(0.33, 0.90, 1.0, 0.15), 16)
		draw_circle(pos, 11.0, Color(0.10, 0.31, 0.38))
		draw_arc(pos, 10.0, 0.0, TAU, 22, Color(0.53, 0.86, 0.83), 2.0, true)
		draw_line(pos + Vector2(-5.0, 0.0), pos + Vector2(5.0, 0.0), Color(0.40, 0.61, 0.65), 2.0)
		draw_circle(pos + Vector2(0.0, -1.0), 3.2, Color(0.39, 0.94, 1.0, pulse))


func _draw_particles() -> void:
	for particle in particles:
		var alpha := clampf(float(particle["life"]) / float(particle["max_life"]), 0.0, 1.0)
		var color: Color = particle["color"]
		color.a *= alpha
		var pos: Vector2 = particle["pos"]
		var size: float = particle["size"] * (0.42 + alpha * 0.58)
		if size > 4.5:
			_draw_ellipse(pos, Vector2(size * 2.0, size * 1.3), Color(color.r, color.g, color.b, color.a * 0.15), 12)
		draw_circle(pos, maxf(1.0, size * 0.45), color)


func _draw_world_labels() -> void:
	for label in damage_text:
		var color: Color = label["color"]
		color.a *= clampf(float(label["life"]) / float(label["max_life"]), 0.0, 1.0)
		_draw_label(label["pos"], str(label["text"]), color, 17 if str(label["text"]).length() < 5 else 18, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_world_reticle() -> void:
	if game_state != STATE_PLAY:
		return
	var target := aim_target
	if crosshair_texture != null:
		var cross_color := Color(0.64, 0.98, 1.0, 0.94 if hit_marker_timer <= 0.0 else 0.5)
		draw_texture_rect(crosshair_texture, Rect2(target - Vector2(15.0, 15.0), Vector2(30.0, 30.0)), false, cross_color)
	else:
		draw_arc(target, 10.0, 0.0, TAU, 20, CYAN, 1.4, true)
	if hit_marker_timer > 0.0:
		for angle in [0.0, PI * 0.5, PI, PI * 1.5]:
			var direction := Vector2.RIGHT.rotated(angle)
			draw_line(target + direction * 8.0, target + direction * 16.0, Color(1.0, 0.83, 0.44, hit_marker_timer), 2.0)


func _draw_hud() -> void:
	_draw_panel(Rect2(38.0, 34.0, 454.0, 136.0), "MISSION / VESPER REACH")
	_draw_label(Vector2(64.0, 104.0), "BREAK THE RELAY SEAL", Color(0.89, 0.95, 0.92), 23)
	var objective := "REACH THE GATEWARDEN" if not boss_seen else ("GATEWARDEN / SHIELDS DOWN" if enemies.size() > 0 else "RETURN TO THE SIGNAL")
	_draw_label(Vector2(64.0, 137.0), objective, Color(0.46, 0.82, 0.84), 17)
	_draw_label(Vector2(64.0, 159.0), "SECTOR 09    //    %02d : %02d" % [int(elapsed) / 60, int(elapsed) % 60], Color(0.68, 0.78, 0.78, 0.75), 13)
	_draw_panel(Rect2(38.0, 739.0, 365.0, 120.0), "VITALS / COMBAT SHELL")
	_draw_label(Vector2(62.0, 790.0), "SHIELD", Color(0.49, 0.86, 0.98), 15)
	_draw_bar(Rect2(142.0, 774.0, 228.0, 16.0), player_shield / 100.0, Color(0.35, 0.83, 1.0), Color(0.03, 0.11, 0.16, 0.98))
	_draw_label(Vector2(62.0, 831.0), "HEALTH", Color(0.82, 0.87, 0.82), 15)
	_draw_bar(Rect2(142.0, 815.0, 228.0, 16.0), player_health / 100.0, Color(0.71, 0.96, 0.51), Color(0.08, 0.13, 0.10, 0.98))
	_draw_label(Vector2(62.0, 850.0), "GRENADES  %02d" % grenade_count, Color(0.63, 0.78, 0.76), 13)
	_draw_panel(Rect2(1210.0, 710.0, 352.0, 150.0), "FIELD WEAPON")
	var info: Dictionary = WEAPON_DATA[current_weapon]
	_draw_label(Vector2(1238.0, 769.0), str(info["name"]), Color(0.89, 0.96, 0.95), 22)
	_draw_label(Vector2(1238.0, 818.0), "%02d" % int(magazines[current_weapon]), Color(0.77, 0.99, 0.96), 37)
	_draw_label(Vector2(1312.0, 818.0), "/  %03d" % int(reserves[current_weapon]), Color(0.45, 0.67, 0.69), 20)
	var reload_label := "RELOADING" if reload_timer > 0.0 else "R  /  RELOAD"
	_draw_label(Vector2(1238.0, 843.0), reload_label, Color(0.46, 0.79, 0.83), 13)
	_draw_label(Vector2(1423.0, 843.0), "%d / %d" % [unlocked_weapons.find(current_weapon) + 1, unlocked_weapons.size()], Color(0.46, 0.79, 0.83), 13, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_radar()
	_draw_compass()
	if boss_seen:
		for enemy in enemies:
			if enemy["kind"] == "warden":
				_draw_label(Vector2(VIEW_W * 0.5, 61.0), "GATEWARDEN  /  OVERSEER CLASS", Color(0.81, 0.92, 0.95), 14, HORIZONTAL_ALIGNMENT_CENTER)
				_draw_bar(Rect2(500.0, 74.0, 600.0, 13.0), float(enemy["hp"]) / float(enemy["max_hp"]), Color(0.99, 0.38, 0.27), Color(0.18, 0.045, 0.06, 0.96))
				_draw_bar(Rect2(500.0, 91.0, 600.0, 5.0), float(enemy["shield"]) / float(enemy["max_shield"]), Color(0.38, 0.84, 1.0), Color(0.04, 0.10, 0.14, 0.96))
	_draw_label(Vector2(800.0, 877.0), "A / D MOVE     SPACE JUMP     LMB FIRE     RMB FOCUS     Q GRENADE     E PICKUP     ESC PAUSE", Color(0.60, 0.75, 0.74, 0.72), 13, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_radar() -> void:
	_draw_panel(Rect2(432.0, 739.0, 294.0, 120.0), "TACTICAL / 1.4 KM")
	var radar := Rect2(462.0, 775.0, 238.0, 60.0)
	draw_rect(radar, Color(0.012, 0.045, 0.062, 0.86))
	draw_rect(radar, Color(0.24, 0.66, 0.69, 0.38), false, 1.0)
	for segment in range(1, 4):
		var xx := radar.position.x + radar.size.x * float(segment) / 4.0
		draw_line(Vector2(xx, radar.position.y + 3.0), Vector2(xx, radar.position.y + radar.size.y - 3.0), Color(0.19, 0.46, 0.46, 0.22), 1.0)
	var player_x := radar.position.x + clampf((player_pos.x - camera_x) / VIEW_W, 0.0, 1.0) * radar.size.x
	draw_circle(Vector2(player_x, radar.position.y + radar.size.y * 0.5), 4.0, LIME)
	for enemy in enemies:
		if not bool(enemy["active"]):
			continue
		var relative := float(enemy["pos"].x - player_pos.x) / 1350.0
		if absf(relative) < 0.5:
			var x := player_x + relative * radar.size.x * 1.75
			draw_circle(Vector2(x, radar.position.y + radar.size.y * 0.5), 3.2 if enemy["kind"] != "warden" else 5.0, Color(1.0, 0.30, 0.28, 0.90))
	if nearby_pickup >= 0:
		draw_circle(Vector2(player_x + 17.0, radar.position.y + radar.size.y * 0.5), 2.8, CYAN)


func _draw_compass() -> void:
	draw_rect(Rect2(684.0, 29.0, 232.0, 29.0), Color(0.02, 0.055, 0.073, 0.68))
	draw_line(Vector2(695.0, 56.0), Vector2(906.0, 56.0), Color(0.43, 0.76, 0.78, 0.42), 1.0)
	var marker_x := 800.0 + sin(player_pos.x * 0.0007) * 72.0
	draw_line(Vector2(marker_x, 31.0), Vector2(marker_x, 57.0), CYAN, 2.0)
	_draw_label(Vector2(800.0, 51.0), "N     //     VESPER     //     E", Color(0.71, 0.85, 0.84), 13, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_title_screen() -> void:
	draw_rect(Rect2(0.0, 0.0, VIEW_W, VIEW_H), Color(0.008, 0.02, 0.04, 0.36))
	for i in range(12):
		var alpha := 0.018 + float(i) * 0.004
		draw_rect(Rect2(float(i) * 128.0, 0.0, 64.0, VIEW_H), Color(0.10, 0.42, 0.56, alpha))
	draw_line(Vector2(72.0, 114.0), Vector2(526.0, 114.0), Color(0.42, 0.87, 0.89, 0.72), 2.0)
	_draw_label(Vector2(76.0, 84.0), "MERIDIAN SYSTEMS     /     FIELD ARCHIVE 09", Color(0.64, 0.88, 0.89), 15)
	_draw_label(Vector2(66.0, 231.0), "MERIDIAN", Color(0.87, 0.97, 0.94), 67, HORIZONTAL_ALIGNMENT_LEFT, true)
	_draw_label(Vector2(71.0, 281.0), "FRONTIER", CYAN, 45, HORIZONTAL_ALIGNMENT_LEFT, true)
	draw_rect(Rect2(75.0, 310.0, 8.0, 88.0), Color(0.42, 0.88, 0.88, 0.82))
	_draw_label(Vector2(100.0, 348.0), "VESPER REACH HAS GONE DARK.", Color(0.87, 0.91, 0.88), 23)
	_draw_label(Vector2(100.0, 384.0), "FIND THE SIGNAL. BREAK THE GATE.", Color(0.59, 0.78, 0.77), 19)
	_draw_label(Vector2(102.0, 431.0), "A lone pathfinder. A buried relay. One last way through.", Color(0.49, 0.66, 0.67), 17)
	draw_style_box(panel_style, menu_button)
	_draw_label(Vector2(257.0, 676.0), "DEPLOY TO VESPER", Color(0.94, 0.98, 0.94), 23, HORIZONTAL_ALIGNMENT_CENTER, true)
	_draw_label(Vector2(257.0, 702.0), "CLICK OR PRESS ENTER", Color(0.48, 0.83, 0.86), 13, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_label(Vector2(76.0, 767.0), "A / D   MOVE", Color(0.74, 0.86, 0.84), 15)
	_draw_label(Vector2(76.0, 797.0), "SPACE   JUMP", Color(0.74, 0.86, 0.84), 15)
	_draw_label(Vector2(268.0, 767.0), "MOUSE   AIM", Color(0.74, 0.86, 0.84), 15)
	_draw_label(Vector2(268.0, 797.0), "LMB   FIRE", Color(0.74, 0.86, 0.84), 15)
	_draw_label(Vector2(76.0, 851.0), "ORIGINAL 2D SCI-FI ACTION / GODOT 4.7", Color(0.39, 0.59, 0.61, 0.76), 13)
	draw_line(Vector2(74.0, 886.0), Vector2(512.0, 886.0), Color(0.30, 0.60, 0.63, 0.42), 1.0)
	_draw_menu_hero()


func _draw_menu_hero() -> void:
	var hero := Vector2(1134.0, 752.0)
	_draw_ellipse(hero + Vector2(0.0, 2.0), Vector2(118.0, 23.0), Color(0.0, 0.01, 0.02, 0.58), 30)
	for i in range(3):
		_draw_ellipse(hero + Vector2(0.0, -65.0), Vector2(142.0 + float(i) * 13.0, 212.0 + float(i) * 10.0), Color(0.23, 0.77, 0.91, 0.018), 30)
	_draw_menu_character(hero)
	_draw_raider(Vector2(1400.0, 738.0), -1.0, 1.38, "brute", elapsed, 0.0)
	_draw_raider(Vector2(1510.0, 741.0), -1.0, 0.92, "scout", elapsed + 2.0, 0.0)
	_draw_label(Vector2(1172.0, 842.0), "VESPER / RIDGE 09", Color(0.62, 0.87, 0.87, 0.88), 15, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_menu_character(anchor: Vector2) -> void:
	var shade := Color(0.10, 0.22, 0.27)
	var plate := Color(0.24, 0.48, 0.55)
	_draw_ellipse(anchor + Vector2(0.0, 0.0), Vector2(47.0, 9.0), Color(0.0, 0.0, 0.0, 0.44), 22)
	_draw_local_poly(anchor, [Vector2(-24.0, -54.0), Vector2(-12.0, -57.0), Vector2(-5.0, -14.0), Vector2(13.0, -7.0), Vector2(14.0, -1.0), Vector2(-17.0, -1.0), Vector2(-29.0, -15.0)], shade, 1.0, 1.58)
	_draw_local_poly(anchor, [Vector2(7.0, -56.0), Vector2(24.0, -54.0), Vector2(31.0, -18.0), Vector2(47.0, -8.0), Vector2(47.0, -2.0), Vector2(16.0, -2.0), Vector2(5.0, -18.0)], shade, 1.0, 1.58)
	_draw_local_poly(anchor, [Vector2(-28.0, -114.0), Vector2(-17.0, -143.0), Vector2(13.0, -150.0), Vector2(35.0, -130.0), Vector2(30.0, -91.0), Vector2(16.0, -79.0), Vector2(-18.0, -84.0)], shade, 1.0, 1.58)
	_draw_local_poly(anchor, [Vector2(-28.0, -114.0), Vector2(-18.0, -143.0), Vector2(13.0, -148.0), Vector2(30.0, -130.0), Vector2(26.0, -117.0), Vector2(-21.0, -117.0)], plate, 1.0, 1.58)
	_draw_local_poly(anchor, [Vector2(-22.0, -113.0), Vector2(-12.0, -120.0), Vector2(22.0, -117.0), Vector2(27.0, -109.0), Vector2(17.0, -98.0), Vector2(-14.0, -101.0)], Color(0.08, 0.22, 0.33), 1.0, 1.58)
	_draw_local_poly(anchor, [Vector2(-17.0, -112.0), Vector2(-7.0, -116.0), Vector2(17.0, -113.0), Vector2(22.0, -108.0), Vector2(8.0, -105.0)], Color(0.48, 0.91, 1.0), 1.0, 1.58)
	_draw_local_poly(anchor, [Vector2(-32.0, -60.0), Vector2(-44.0, -89.0), Vector2(-35.0, -112.0), Vector2(-18.0, -102.0), Vector2(-20.0, -78.0)], plate, 1.0, 1.58)
	_draw_local_poly(anchor, [Vector2(20.0, -61.0), Vector2(43.0, -82.0), Vector2(54.0, -73.0), Vector2(49.0, -54.0), Vector2(26.0, -47.0)], plate, 1.0, 1.58)
	_draw_weapon_model(anchor + Vector2(36.0, -93.0), Vector2(0.89, -0.20), Color(0.48, 0.92, 1.0), "AR-8", 1.32)


func _draw_overlay(title: String, subtitle: String, button_text: String, show_redeploy: bool) -> void:
	draw_rect(Rect2(0.0, 0.0, VIEW_W, VIEW_H), Color(0.008, 0.02, 0.035, 0.70))
	draw_style_box(panel_style, Rect2(484.0, 350.0, 632.0, 290.0))
	_draw_label(Vector2(800.0, 423.0), title, Color(0.90, 0.98, 0.95), 38, HORIZONTAL_ALIGNMENT_CENTER, true)
	_draw_label(Vector2(800.0, 477.0), subtitle, Color(0.61, 0.82, 0.82), 18, HORIZONTAL_ALIGNMENT_CENTER)
	var box := Rect2(622.0, 562.0, 356.0, 72.0)
	draw_style_box(panel_style, box)
	_draw_label(Vector2(800.0, 600.0), button_text, Color(0.93, 0.99, 0.93), 22, HORIZONTAL_ALIGNMENT_CENTER, true)
	if show_redeploy:
		_draw_label(Vector2(800.0, 687.0), "PRESS ENTER OR CLICK TO RESTART", Color(0.58, 0.76, 0.74), 14, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_draw_label(Vector2(800.0, 687.0), "PRESS ESC TO CONTINUE", Color(0.58, 0.76, 0.74), 14, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_screen_effects() -> void:
	for i in range(7):
		var alpha := 0.012 + float(i) * 0.004
		draw_rect(Rect2(0.0, float(i) * 132.0, VIEW_W, 28.0), Color(0.16, 0.44, 0.52, alpha))
	if player_flash > 0.0 and game_state == STATE_PLAY:
		var tint := Color(0.94, 0.22, 0.19, player_flash * 0.10)
		draw_rect(Rect2(0.0, 0.0, VIEW_W, VIEW_H), tint)
	for i in range(12):
		var inset := float(i) * 19.0
		draw_rect(Rect2(inset, inset, VIEW_W - inset * 2.0, VIEW_H - inset * 2.0), Color(0.005, 0.015, 0.024, 0.014), false, 21.0)


func _draw_panel(rect: Rect2, title: String) -> void:
	if panel_style != null:
		draw_style_box(panel_style, rect)
	else:
		draw_rect(rect, INK)
		draw_rect(rect, Color(0.29, 0.63, 0.69, 0.72), false, 1.0)
	draw_rect(Rect2(rect.position.x + 12.0, rect.position.y + 11.0, 4.0, 19.0), CYAN)
	_draw_label(Vector2(rect.position.x + 25.0, rect.position.y + 25.0), title, Color(0.52, 0.86, 0.88), 13)


func _draw_bar(rect: Rect2, ratio: float, fill: Color, back: Color) -> void:
	draw_rect(rect, back)
	draw_rect(rect, Color(0.37, 0.61, 0.63, 0.54), false, 1.0)
	var amount := clampf(ratio, 0.0, 1.0)
	if amount > 0.0:
		draw_rect(Rect2(rect.position.x + 2.0, rect.position.y + 2.0, maxf(0.0, (rect.size.x - 4.0) * amount), maxf(1.0, rect.size.y - 4.0)), fill)
		if rect.size.y > 8.0:
			draw_rect(Rect2(rect.position.x + 2.0, rect.position.y + 2.0, maxf(0.0, (rect.size.x - 4.0) * amount), 2.0), fill.lightened(0.26))


func _draw_label(position: Vector2, text: String, color: Color, size: int, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, title: bool = false) -> void:
	var chosen_font: Font = font_title if title else font_ui
	if chosen_font == null:
		chosen_font = ThemeDB.fallback_font
	draw_string(chosen_font, position, text, alignment, -1.0, size, color)


func _draw_local_poly(origin: Vector2, points: Array, color: Color, facing: float, scale: float = 1.0) -> void:
	var transformed := PackedVector2Array()
	for point in points:
		transformed.append(origin + Vector2(point.x * facing * scale, point.y * scale))
	draw_colored_polygon(transformed, color)


func _draw_local_line(origin: Vector2, start: Vector2, finish: Vector2, color: Color, width: float, facing: float, scale: float = 1.0) -> void:
	draw_line(origin + Vector2(start.x * facing * scale, start.y * scale), origin + Vector2(finish.x * facing * scale, finish.y * scale), color, width * scale, true)


func _draw_ellipse(center: Vector2, radius: Vector2, color: Color, segments: int = 28) -> void:
	var points := PackedVector2Array()
	for i in range(segments + 1):
		var angle := TAU * float(i) / float(segments)
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)


func _ellipse_arc(center: Vector2, radius: Vector2, start: float, finish: float, segments: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(segments + 1):
		var angle := lerpf(start, finish, float(i) / float(segments))
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	return points


func _draw_polyline(points: PackedVector2Array, color: Color, width: float) -> void:
	draw_polyline(points, color, width, true)
