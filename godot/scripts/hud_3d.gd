extends Control

var game: Variant
const PAPER := Color(0.84, 0.77, 0.63)
const FADED := Color(0.56, 0.49, 0.39)
const INK := Color(0.035, 0.029, 0.023, 0.91)
const GOLD := Color(0.84, 0.66, 0.37)
const GREEN := Color(0.65, 0.77, 0.48)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	var size := get_viewport_rect().size
	if game.state == game.MENU:
		_draw_menu(size)
		return
	if game.state == game.PLAYING or game.state == game.PAUSED or game.state == game.WON or game.state == game.LOST:
		_draw_combat_hud(size)
	if game.state == game.PAUSED:
		_draw_pause_menu(size)
	elif game.state == game.WON:
		_draw_screen_panel(size, "DESAFIO COMPLETADO", str(game.game_result), "HAZ CLIC O PULSA ENTER PARA VOLVER A JUGAR")
	elif game.state == game.LOST:
		_draw_screen_panel(size, "PERDIDO EN LA TINTA", "El pasillo apago la ultima luz.", "HAZ CLIC O PULSA ENTER PARA INTENTARLO")
	if game.final_boss_sequence_active and int(game.final_boss_sequence_phase) == 4:
		_draw_finale_reveal(size)


func _draw_finale_reveal(size: Vector2) -> void:
	var timer := float(game.final_boss_sequence_timer)
	var blackout := 0.0
	if timer < 0.20:
		blackout = timer / 0.20
	elif timer < 0.62:
		blackout = 0.96
	elif timer < 1.20:
		blackout = 0.96 * (1.0 - (timer - 0.62) / 0.58)
	if blackout > 0.01:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.008, 0.006, 0.008, clampf(blackout, 0.0, 0.96)))
		var count_text := "3" if timer < 0.36 else ("2" if timer < 0.70 else "1")
		_text(Vector2(size.x * 0.5, size.y * 0.52), count_text, PAPER, 32, true, HORIZONTAL_ALIGNMENT_CENTER)
	elif timer > 1.2 and timer < 3.0:
		_text(Vector2(size.x * 0.5, size.y * 0.74), "EL CAPATAZ SIGUE COLGADO", GOLD, 16, true, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_menu(size: Vector2) -> void:
	var left := 74.0
	draw_rect(Rect2(42.0, 50.0, 700.0, 4.0), GOLD)
	_text(Vector2(left, 92.0), "MERIDIAN PICTURE WORKS     /     ARCHIVO 09", FADED, 16)
	_text(Vector2(left - 5.0, 243.0), "INKBOUND", PAPER, 83, true)
	_text(Vector2(left, 307.0), "FRONTIER", GOLD, 50, true)
	draw_rect(Rect2(left, 344.0, 9.0, 94.0), Color(0.74, 0.34, 0.18, 0.92))
	_text(Vector2(left + 31.0, 377.0), "EL ESTUDIO ABRIO TRES MUNDOS.", PAPER, 25)
	_text(Vector2(left + 31.0, 414.0), "EXPLORA, RESUELVE Y SOBREVIVE A LA TINTA.", Color(0.67, 0.59, 0.47), 20)
	_text(Vector2(left + 31.0, 462.0), "Elige una aventura. La historia conecta tres niveles originales.", FADED, 17)
	_text(Vector2(left, 503.0), "MODO DE JUEGO   /   1 - 3", GOLD, 14, true)
	var mode_buttons := [
		{"rect": Rect2(74.0, 520.0, 198.0, 58.0), "id": "story", "title": "HISTORIA", "detail": "3 MUNDOS"},
		{"rect": Rect2(290.0, 520.0, 198.0, 58.0), "id": "survival", "title": "SUPERVIVENCIA", "detail": "OLEADAS"},
		{"rect": Rect2(506.0, 520.0, 198.0, 58.0), "id": "parkour", "title": "PARKOUR", "detail": "5 CARRETES"}
	]
	for mode_button in mode_buttons:
		var rect: Rect2 = mode_button["rect"]
		var selected: bool = game.selected_mode == mode_button["id"]
		draw_rect(rect, Color(0.26, 0.18, 0.11, 0.96) if selected else Color(0.055, 0.047, 0.036, 0.9))
		draw_rect(rect, GOLD if selected else Color(0.54, 0.43, 0.29, 0.72), false, 2.0 if selected else 1.0)
		_text(Vector2(rect.position.x + rect.size.x * 0.5, 544.0), str(mode_button["title"]), PAPER if selected else FADED, 16, true, HORIZONTAL_ALIGNMENT_CENTER)
		_text(Vector2(rect.position.x + rect.size.x * 0.5, 566.0), str(mode_button["detail"]), GREEN if selected else FADED, 12, false, HORIZONTAL_ALIGNMENT_CENTER)
	var button := Rect2(left, 610.0, 430.0, 82.0)
	draw_rect(button, Color(0.08, 0.066, 0.052, 0.92))
	draw_rect(button, Color(0.71, 0.55, 0.31, 0.88), false, 2.0)
	draw_rect(Rect2(button.position.x + 8.0, button.position.y + 8.0, button.size.x - 16.0, button.size.y - 16.0), Color(0.61, 0.44, 0.22, 0.15), false, 1.0)
	_text(Vector2(button.position.x + button.size.x * 0.5, button.position.y + 36.0), "INICIAR AVENTURA", PAPER, 24, true, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(button.position.x + button.size.x * 0.5, button.position.y + 63.0), "HAZ CLIC   /   PULSA ENTER", GREEN, 14, false, HORIZONTAL_ALIGNMENT_CENTER)
	var continue_button := Rect2(520.0, 610.0, 184.0, 82.0)
	var can_continue: bool = game.has_saved_story and not game.saved_story_completed
	draw_rect(continue_button, Color(0.12, 0.10, 0.075, 0.92) if can_continue else Color(0.055, 0.047, 0.036, 0.72))
	draw_rect(continue_button, Color(0.71, 0.55, 0.31, 0.88) if can_continue else Color(0.42, 0.36, 0.28, 0.55), false, 1.5)
	var continue_title := "CONTINUAR" if can_continue else ("COMPLETADA" if game.saved_story_completed else "SIN PARTIDA")
	var continue_detail := "MUNDO %d / 3" % (game.saved_story_level + 1) if can_continue else "HISTORIA"
	_text(Vector2(continue_button.position.x + continue_button.size.x * 0.5, continue_button.position.y + 35.0), continue_title, PAPER if can_continue else FADED, 16, true, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(continue_button.position.x + continue_button.size.x * 0.5, continue_button.position.y + 61.0), continue_detail, GREEN if can_continue else FADED, 12, false, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(left, 752.0), "W A S D   MOVERSE", PAPER, 17)
	_text(Vector2(left, 783.0), "DOBLE W   CORRER   •   SHIFT AGACHARSE", PAPER, 15)
	_text(Vector2(left + 350.0, 752.0), "RATON   MIRAR", PAPER, 17)
	_text(Vector2(left + 350.0, 783.0), "CLIC IZQ. DISPARAR   •   ESPACIO SALTAR", PAPER, 15)
	_text(Vector2(left, size.y - 33.0), "ACCION EN PRIMERA PERSONA   /   MUNDO DE TINTA", FADED, 14)
	var frame := Rect2(28.0, 28.0, size.x - 56.0, size.y - 56.0)
	draw_rect(frame, Color(0.68, 0.52, 0.32, 0.44), false, 1.0)
	for corner in [Vector2(50.0, 50.0), Vector2(size.x - 50.0, 50.0), Vector2(50.0, size.y - 50.0), Vector2(size.x - 50.0, size.y - 50.0)]:
		draw_circle(corner, 3.0, GOLD)


func _draw_combat_hud(size: Vector2) -> void:
	var panel := Color(0.035, 0.029, 0.023, 0.70)
	var border := Color(0.73, 0.61, 0.42, 0.76)
	var top := Rect2(34.0, 28.0, 455.0, 112.0)
	draw_rect(top, panel)
	draw_rect(top, border, false, 1.3)
	draw_rect(Rect2(34.0, 28.0, 8.0, 112.0), GOLD)
	_text(Vector2(58.0, 58.0), "MUNDO %d / 3   •   %s" % [game.level_index + 1, game.level_name], FADED, 15)
	_text(Vector2(58.0, 93.0), str(game.level_objective), PAPER, 20, true)
	var mode_status := "VIDA   %02d%%" % int(game.player_health)
	if game.game_mode == "survival":
		mode_status = "OLEADA %02d   •   VIDA %02d%%" % [game.survival_wave, int(game.player_health)]
	elif game.game_mode == "parkour":
		mode_status = "CARRETES %d / 5   •   VIDA %02d%%" % [game.parkour_reels, int(game.player_health)]
	_text(Vector2(58.0, 122.0), mode_status, GREEN, 13)
	if game.has_service_wrench or game.repaired_machines > 0:
		_text(Vector2(42.0, 164.0), "LLAVE DE SERVICIO   •   MECANISMOS %d / 2" % game.repaired_machines, GOLD, 13, true)
	if game.loot_feedback_timer > 0.0:
		_text(Vector2(size.x * 0.5, size.y * 0.65), game.loot_feedback, GREEN, 18, true, HORIZONTAL_ALIGNMENT_CENTER)
	var vitals := Rect2(34.0, size.y - 157.0, 404.0, 123.0)
	draw_rect(vitals, panel)
	draw_rect(vitals, border, false, 1.3)
	_text(Vector2(58.0, size.y - 126.0), "ESCUDO", Color(0.75, 0.80, 0.65), 15)
	_bar(Rect2(171.0, size.y - 145.0, 234.0, 17.0), game.shield / 100.0, Color(0.78, 0.79, 0.58))
	_text(Vector2(58.0, size.y - 87.0), "VIDA", PAPER, 15)
	_bar(Rect2(171.0, size.y - 106.0, 234.0, 17.0), game.player_health / 100.0, Color(0.76, 0.46, 0.29))
	_text(Vector2(58.0, size.y - 51.0), "BOMBAS DE TINTA   %02d" % game.grenade_count, FADED, 14)
	var weapon := Rect2(size.x - 386.0, size.y - 165.0, 352.0, 131.0)
	draw_rect(weapon, panel)
	draw_rect(weapon, border, false, 1.3)
	_text(Vector2(weapon.position.x + 23.0, weapon.position.y + 30.0), "ARMA ACTUAL", FADED, 14)
	_text(Vector2(weapon.position.x + 23.0, weapon.position.y + 62.0), str(game.WEAPONS[game.current_weapon]["label"]), PAPER, 20, true)
	_text(Vector2(weapon.position.x + 23.0, weapon.position.y + 105.0), "%02d" % game.magazine, PAPER, 38, true)
	_text(Vector2(weapon.position.x + 101.0, weapon.position.y + 101.0), "/  %03d" % game.reserve_ammo, FADED, 20)
	_text(Vector2(weapon.position.x + 226.0, weapon.position.y + 105.0), "R  RECARGAR", GREEN, 13)
	_text(Vector2(size.x * 0.5, 38.0), "VESPER  /  1937", FADED, 14, false, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_reticle(size * 0.5)
	if not game.enemy_focus.is_empty():
		var target: Dictionary = game.enemy_focus
		var focus_rect := Rect2(size.x - 360.0, 35.0, 326.0, 86.0)
		draw_rect(focus_rect, panel)
		draw_rect(focus_rect, border, false, 1.0)
		_text(Vector2(focus_rect.position.x + 17.0, 63.0), str(target["kind"]).to_upper().replace("_", " "), PAPER, 18, true)
		_bar(Rect2(focus_rect.position.x + 17.0, 77.0, 292.0, 10.0), float(target["health"]) / float(target["max_health"]), Color(0.72, 0.30, 0.21))
		_bar(Rect2(focus_rect.position.x + 17.0, 93.0, 292.0, 5.0), float(target["shield"]) / float(target["max_shield"]), Color(0.77, 0.78, 0.56))
	if game.boss_active:
		var boss: Dictionary = {}
		for enemy in game.enemies:
			if enemy["kind"] == "press_warden":
				boss = enemy
				break
		if not boss.is_empty():
			_text(Vector2(size.x * 0.5, 94.0), "EL CAPATAZ DE PRENSA", PAPER, 17, true, HORIZONTAL_ALIGNMENT_CENTER)
			_bar(Rect2(size.x * 0.5 - 210.0, 105.0, 420.0, 12.0), float(boss["health"]) / float(boss["max_health"]), Color(0.76, 0.30, 0.22))
			_bar(Rect2(size.x * 0.5 - 210.0, 120.0, 420.0, 5.0), float(boss["shield"]) / float(boss["max_shield"]), Color(0.80, 0.76, 0.56))
	if game.state == game.PLAYING and game.ambience_captions_enabled and game.ambient_caption_timer > 0.0:
		var caption_rect := Rect2(size.x * 0.5 - 360.0, size.y - 211.0, 720.0, 36.0)
		draw_rect(caption_rect, Color(0.015, 0.012, 0.009, 0.88))
		draw_rect(caption_rect, Color(0.66, 0.53, 0.34, 0.72), false, 1.0)
		_text(Vector2(size.x * 0.5, caption_rect.position.y + 24.0), str(game.ambient_caption_text), PAPER, 14, false, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(size.x * 0.5, size.y - 14.0), "WASD MOVERSE   •   DOBLE W CORRER   •   SHIFT AGACHARSE   •   ESPACIO SALTAR   •   E INTERACTUAR   •   ESC PAUSA", FADED, 12, false, HORIZONTAL_ALIGNMENT_CENTER)
	var prompt: String = game.get_context_prompt()
	if not prompt.is_empty() and game.state == game.PLAYING:
		_text(Vector2(size.x * 0.5, size.y * 0.72), prompt, PAPER, 17, true, HORIZONTAL_ALIGNMENT_CENTER)
	if game.is_hiding:
		var veil := Color(0.018, 0.014, 0.010, 0.52)
		draw_rect(Rect2(Vector2.ZERO, size), veil)
		_text(Vector2(size.x * 0.5, size.y * 0.47), "ESCONDIDO EN LA TINTA", PAPER, 25, true, HORIZONTAL_ALIGNMENT_CENTER)
		_text(Vector2(size.x * 0.5, size.y * 0.51), "PULSA E PARA SALIR DEL ARMARIO", GREEN, 15, false, HORIZONTAL_ALIGNMENT_CENTER)
	if not game.active_story_record.is_empty():
		_draw_story_record(size)


func _draw_story_record(size: Vector2) -> void:
	var panel := Rect2(size.x * 0.5 - 400.0, size.y * 0.5 - 210.0, 800.0, 420.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.010, 0.008, 0.76))
	draw_rect(panel, Color(0.055, 0.045, 0.034, 0.98))
	draw_rect(panel, Color(0.82, 0.64, 0.38, 0.92), false, 2.0)
	draw_rect(Rect2(panel.position + Vector2(12.0, 12.0), panel.size - Vector2(24.0, 24.0)), Color(0.63, 0.48, 0.29, 0.37), false, 1.0)
	_text(Vector2(size.x * 0.5, panel.position.y + 58.0), "ARCHIVO MERIDIAN  /  09", FADED, 13, false, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(size.x * 0.5, panel.position.y + 80.0), "REPRODUCCIÓN ESPACIAL  /  TOMA RESTAURADA", GREEN, 12, false, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(size.x * 0.5, panel.position.y + 108.0), str(game.active_story_record["title"]), PAPER, 23, true, HORIZONTAL_ALIGNMENT_CENTER)
	draw_line(Vector2(panel.position.x + 54.0, panel.position.y + 132.0), Vector2(panel.end.x - 54.0, panel.position.y + 132.0), Color(0.67, 0.51, 0.31, 0.62), 1.0)
	var lines: PackedStringArray = str(game.active_story_record["body"]).split("\n")
	for i in range(lines.size()):
		_text(Vector2(panel.position.x + 78.0, panel.position.y + 171.0 + float(i) * 29.0), lines[i], PAPER, 17)
	var is_archived: bool = game.get("collected_record_ids").has(str(game.active_story_record["id"]))
	_text(Vector2(size.x * 0.5, panel.end.y - 33.0), "ARCHIVADO  •  PULSA E PARA CERRAR" if is_archived else "PULSA E PARA CERRAR", GREEN, 13, true, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_reticle(center: Vector2) -> void:
	var gap := 5.0 if not game.aiming else 2.0
	var length := 13.0 if not game.aiming else 10.0
	var color := Color(0.90, 0.82, 0.65, 0.93)
	if game.hit_feedback_timer > 0.0:
		color = Color(1.0, 0.52, 0.32, 0.98) if game.hit_feedback_kill else Color(0.96, 0.77, 0.48, 0.98)
	for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(center + direction * gap, center + direction * (gap + length), color, 2.0)
	draw_circle(center, 1.7, color)
	if game.hit_feedback_timer > 0.0:
		var marker_radius := 11.0 if game.hit_feedback_kill else 8.0
		var marker_color := Color(1.0, 0.38, 0.24, 0.95) if game.hit_feedback_kill else color
		draw_line(center + Vector2(-marker_radius, -marker_radius), center + Vector2(-marker_radius * 0.55, -marker_radius * 0.55), marker_color, 2.0)
		draw_line(center + Vector2(marker_radius, -marker_radius), center + Vector2(marker_radius * 0.55, -marker_radius * 0.55), marker_color, 2.0)
		draw_line(center + Vector2(-marker_radius, marker_radius), center + Vector2(-marker_radius * 0.55, marker_radius * 0.55), marker_color, 2.0)
		draw_line(center + Vector2(marker_radius, marker_radius), center + Vector2(marker_radius * 0.55, marker_radius * 0.55), marker_color, 2.0)
	if game.aiming:
		draw_arc(center, 25.0, 0.0, TAU, 48, Color(0.83, 0.72, 0.54, 0.62), 1.0, true)
		draw_arc(center, 30.0, -0.38, 0.38, 18, color, 1.5, true)
		draw_arc(center, 25.0, PI - 0.38, PI + 0.38, 18, color, 1.5, true)


func _draw_pause_menu(size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.010, 0.008, 0.77))
	var center_x := size.x * 0.5
	var panel := Rect2(center_x - 390.0, 145.0, 780.0, 600.0)
	draw_rect(panel, Color(0.055, 0.045, 0.034, 0.97))
	draw_rect(panel, Color(0.81, 0.64, 0.38, 0.92), false, 2.0)
	draw_rect(Rect2(panel.position.x + 12.0, panel.position.y + 12.0, panel.size.x - 24.0, panel.size.y - 24.0), Color(0.63, 0.48, 0.29, 0.37), false, 1.0)
	_text(Vector2(center_x, 224.0), "PAUSA", PAPER, 38, true, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(center_x, 250.0), "LA PRENSA SIGUE GIRANDO", FADED, 14, false, HORIZONTAL_ALIGNMENT_CENTER)
	var controls_tab := Rect2(center_x - 350.0, 275.0, 210.0, 58.0)
	var settings_tab := Rect2(center_x - 105.0, 275.0, 210.0, 58.0)
	var audio_tab := Rect2(center_x + 140.0, 275.0, 210.0, 58.0)
	_draw_tab(controls_tab, "CÓMO JUGAR", game.pause_tab == "controls")
	_draw_tab(settings_tab, "AJUSTES", game.pause_tab == "settings")
	_draw_tab(audio_tab, "AUDIO", game.pause_tab == "audio")
	if game.pause_tab == "controls":
		_draw_controls_page(center_x)
	elif game.pause_tab == "audio":
		_draw_audio_page(center_x)
	else:
		_draw_settings_page(center_x)
	_draw_pause_action(Rect2(center_x - 350.0, 658.0, 210.0, 56.0), "CONTINUAR")
	_draw_pause_action(Rect2(center_x - 105.0, 658.0, 210.0, 56.0), "REINICIAR NIVEL")
	_draw_pause_action(Rect2(center_x + 140.0, 658.0, 210.0, 56.0), "SALIR AL MENÚ")
	_text(Vector2(center_x, 733.0), "PULSA ESC PARA CONTINUAR", FADED, 13, false, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_pause_action(rect: Rect2, label: String) -> void:
	draw_rect(rect, Color(0.27, 0.18, 0.10, 0.94))
	draw_rect(rect, Color(0.88, 0.69, 0.39, 0.94), false, 1.5)
	_text(Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 35.0), label, PAPER, 15, true, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_controls_page(center_x: float) -> void:
	_text(Vector2(center_x, 357.0), "HAZ CLIC EN UNA ACCIÓN PARA CAMBIAR SU TECLA", FADED, 13, false, HORIZONTAL_ALIGNMENT_CENTER)
	var columns := [center_x - 315.0, center_x - 95.0, center_x + 125.0]
	var actions := ["move_forward", "move_back", "move_left", "move_right", "jump", "crouch", "reload", "grenade", "interact"]
	var labels := ["AVANZAR", "RETROCEDER", "IZQUIERDA", "DERECHA", "SALTAR", "AGACHARSE", "RECARGAR", "GRANADA", "INTERACTUAR"]
	for i in range(actions.size()):
		var action: String = actions[i]
		var rect := Rect2(columns[i % 3], 371.0 + float(i / 3) * 60.0, 190.0, 48.0)
		var selected: bool = game.awaiting_rebind_action == action
		draw_rect(rect, Color(0.29, 0.19, 0.11, 0.96) if selected else Color(0.075, 0.061, 0.048, 0.93))
		draw_rect(rect, GOLD if selected else Color(0.57, 0.44, 0.28, 0.72), false, 1.2)
		_text(Vector2(rect.position.x + 10.0, rect.position.y + 19.0), labels[i], PAPER, 12, true)
		var keycode := int(game.call("_key_for_action", action))
		var key_text := "PULSA TECLA…" if selected else OS.get_keycode_string(keycode)
		_text(Vector2(rect.position.x + rect.size.x - 10.0, rect.position.y + 35.0), key_text, GOLD if selected else GREEN, 15, true, HORIZONTAL_ALIGNMENT_RIGHT)
	var reset_rect := Rect2(center_x - 125.0, 546.0, 250.0, 38.0)
	draw_rect(reset_rect, Color(0.18, 0.13, 0.08, 0.95))
	draw_rect(reset_rect, Color(0.68, 0.52, 0.32, 0.76), false, 1.0)
	_text(Vector2(center_x, 571.0), "RESTAURAR TECLAS", PAPER, 13, true, HORIZONTAL_ALIGNMENT_CENTER)
	if not game.awaiting_rebind_action.is_empty():
		_text(Vector2(center_x, 606.0), "PULSA UNA TECLA NUEVA   •   ESC PARA CANCELAR", GOLD, 13, true, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_text(Vector2(center_x, 606.0), "Si una tecla ya se usa, las acciones intercambian su tecla.", FADED, 12, false, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(center_x, 630.0), "Doble toque a avanzar para correr  •  Ratón mirar  •  Clic disparar/apuntar", PAPER, 12, false, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_settings_page(center_x: float) -> void:
	var left := center_x - 285.0
	_text(Vector2(left, 379.0), "SENSIBILIDAD DEL RATÓN", PAPER, 15, true)
	_text(Vector2(center_x - 25.0, 379.0), "%.1f" % (game.mouse_sensitivity * 1000.0), GOLD, 15, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_slider(Rect2(left, 405.0, 260.0, 12.0), inverse_lerp(0.0010, 0.0070, game.mouse_sensitivity))
	_text(Vector2(left, 461.0), "CAMPO VISUAL", PAPER, 15, true)
	_text(Vector2(center_x - 25.0, 461.0), "%d°" % int(game.camera_fov_setting), GOLD, 15, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_slider(Rect2(left, 487.0, 260.0, 12.0), inverse_lerp(60.0, 100.0, game.camera_fov_setting))
	_text(Vector2(left, 543.0), "BRILLO", PAPER, 15, true)
	_text(Vector2(center_x - 25.0, 543.0), "%d%%" % roundi(game.brightness_setting * 100.0), GOLD, 15, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_slider(Rect2(left, 569.0, 260.0, 12.0), inverse_lerp(0.65, 1.35, game.brightness_setting))
	var right := center_x + 35.0
	_draw_toggle(Rect2(right, 380.0, 260.0, 38.0), "INVERTIR EJE Y", game.invert_mouse_y)
	_draw_toggle(Rect2(right, 430.0, 260.0, 38.0), "BALANCEO CÁMARA", game.head_bob_enabled)
	_draw_toggle(Rect2(right, 480.0, 260.0, 38.0), "PANTALLA COMPLETA", game.fullscreen_enabled)
	_draw_toggle(Rect2(right, 530.0, 260.0, 38.0), "FILTRO DE TINTA", game.post_processing_enabled)
	var resolution: Vector2i = game.WINDOW_RESOLUTIONS[game.window_resolution_index]
	var resolution_rect := Rect2(right, 580.0, 260.0, 38.0)
	draw_rect(resolution_rect, Color(0.09, 0.073, 0.054, 0.94))
	draw_rect(resolution_rect, Color(0.73, 0.57, 0.34, 0.82), false, 1.0)
	_text(Vector2(right + 14.0, 605.0), "VENTANA", PAPER, 14, true)
	_text(Vector2(resolution_rect.end.x - 12.0, 605.0), "%d × %d   ›" % [resolution.x, resolution.y], GREEN, 14, true, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_audio_page(center_x: float) -> void:
	_text(Vector2(center_x - 180.0, 379.0), "VOLUMEN PRINCIPAL", PAPER, 17, true)
	_text(Vector2(center_x + 180.0, 379.0), "%d%%" % int(game.master_volume * 100.0), GOLD, 16, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_slider(Rect2(center_x - 180.0, 399.0, 360.0, 12.0), game.master_volume)
	_text(Vector2(center_x - 180.0, 444.0), "MÚSICA DINÁMICA", PAPER, 17, true)
	_text(Vector2(center_x + 180.0, 444.0), "%d%%" % int(game.music_volume * 100.0), GOLD, 16, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_slider(Rect2(center_x - 180.0, 464.0, 360.0, 12.0), game.music_volume)
	_text(Vector2(center_x - 180.0, 509.0), "EFECTOS", PAPER, 17, true)
	_text(Vector2(center_x + 180.0, 509.0), "%d%%" % int(game.effects_volume * 100.0), GOLD, 16, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_slider(Rect2(center_x - 180.0, 529.0, 360.0, 12.0), game.effects_volume)
	_text(Vector2(center_x - 180.0, 574.0), "AMBIENTE Y EVENTOS", PAPER, 17, true)
	_text(Vector2(center_x + 180.0, 574.0), "%d%%" % int(game.ambience_volume * 100.0), GOLD, 16, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_slider(Rect2(center_x - 180.0, 594.0, 360.0, 12.0), game.ambience_volume)
	_draw_toggle(Rect2(center_x - 95.0, 615.0, 190.0, 34.0), "SUBTÍTULOS", game.ambience_captions_enabled)


func _draw_tab(rect: Rect2, label: String, selected: bool) -> void:
	var fill := Color(0.30, 0.22, 0.13, 0.93) if selected else Color(0.08, 0.065, 0.05, 0.86)
	draw_rect(rect, fill)
	draw_rect(rect, Color(0.82, 0.64, 0.38, 0.82), false, 1.0)
	_text(Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 36.0), label, PAPER if selected else FADED, 18, selected, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_button(rect: Rect2, label: String) -> void:
	draw_rect(rect, Color(0.27, 0.18, 0.10, 0.94))
	draw_rect(rect, Color(0.88, 0.69, 0.39, 0.94), false, 1.5)
	_text(Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 36.0), label, PAPER, 18, true, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_toggle(rect: Rect2, label: String, enabled: bool) -> void:
	draw_rect(rect, Color(0.09, 0.073, 0.054, 0.94))
	draw_rect(rect, Color(0.73, 0.57, 0.34, 0.82), false, 1.0)
	_text(Vector2(rect.position.x + 14.0, rect.position.y + 31.0), label, PAPER, 14, true)
	var switch_rect := Rect2(rect.end.x - 58.0, rect.position.y + 13.0, 43.0, 22.0)
	draw_rect(switch_rect, Color(0.08, 0.06, 0.045, 1.0))
	draw_rect(Rect2(switch_rect.position.x + (20.0 if enabled else 2.0), switch_rect.position.y + 2.0, 20.0, 18.0), GREEN if enabled else FADED)


func _slider(rect: Rect2, value: float) -> void:
	draw_rect(Rect2(rect.position.x, rect.position.y + 4.0, rect.size.x, 4.0), Color(0.14, 0.11, 0.08, 0.95))
	draw_rect(Rect2(rect.position.x, rect.position.y + 4.0, rect.size.x * clampf(value, 0.0, 1.0), 4.0), GOLD)
	var knob_x := rect.position.x + rect.size.x * clampf(value, 0.0, 1.0)
	draw_circle(Vector2(knob_x, rect.position.y + 6.0), 9.0, PAPER)


func _draw_screen_panel(size: Vector2, title: String, subtitle: String, hint: String) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.012, 0.01, 0.72))
	var panel := Rect2(size.x * 0.5 - 300.0, size.y * 0.5 - 145.0, 600.0, 290.0)
	draw_rect(panel, Color(0.06, 0.048, 0.036, 0.96))
	draw_rect(panel, Color(0.78, 0.62, 0.37, 0.92), false, 2.0)
	draw_rect(Rect2(panel.position.x + 12.0, panel.position.y + 12.0, panel.size.x - 24.0, panel.size.y - 24.0), Color(0.65, 0.52, 0.31, 0.38), false, 1.0)
	_text(Vector2(size.x * 0.5, panel.position.y + 93.0), title, PAPER, 37, true, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(size.x * 0.5, panel.position.y + 147.0), subtitle, Color(0.68, 0.59, 0.46), 18, false, HORIZONTAL_ALIGNMENT_CENTER)
	draw_line(Vector2(panel.position.x + 58.0, panel.position.y + 181.0), Vector2(panel.end.x - 58.0, panel.position.y + 181.0), Color(0.65, 0.50, 0.31, 0.7), 1.0)
	_text(Vector2(size.x * 0.5, panel.position.y + 230.0), hint, GREEN, 16, true, HORIZONTAL_ALIGNMENT_CENTER)


func _bar(rect: Rect2, ratio: float, fill: Color) -> void:
	draw_rect(rect, Color(0.015, 0.013, 0.011, 0.92))
	draw_rect(rect, Color(0.67, 0.54, 0.34, 0.70), false, 1.0)
	var width := maxf(0.0, (rect.size.x - 4.0) * clampf(ratio, 0.0, 1.0))
	if width > 0.0:
		draw_rect(Rect2(rect.position.x + 2.0, rect.position.y + 2.0, width, maxf(1.0, rect.size.y - 4.0)), fill)


func _text(position: Vector2, text: String, color: Color, font_size: int, title: bool = false, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, position, text, alignment, -1.0, font_size, color)
