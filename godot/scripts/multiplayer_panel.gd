extends Control

var game: Node
var online: Node
var username_input: LineEdit
var password_input: LineEdit
var room_input: LineEdit
var account_box: VBoxContainer
var room_box: VBoxContainer
var status_label: Label
var identity_label: Label
var room_code_label: Label
var register_button: Button
var login_button: Button
var create_button: Button
var join_button: Button
var start_button: Button
var leave_button: Button
var logout_button: Button

const PAPER := Color("e7dbc1")
const FADED := Color("a79a80")
const GOLD := Color("d6aa62")
const INK := Color("19150f")


func configure(game_node: Node, online_node: Node) -> void:
	game = game_node
	online = online_node
	online.auth_changed.connect(_refresh)
	online.notice_changed.connect(_show_notice)
	online.room_changed.connect(_on_room_changed)
	online.room_started.connect(_on_room_started)
	_build_panel()
	_refresh()


func _process(_delta: float) -> void:
	if is_instance_valid(game):
		visible = game.state == game.MENU


func _build_panel() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	panel.name = "OnlineAccountPanel"
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -728.0
	panel.offset_right = -54.0
	panel.offset_top = -334.0
	panel.offset_bottom = 334.0
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 27)
	margin.add_theme_constant_override("margin_right", 27)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	margin.add_child(body)
	_add_label(body, "ESCUADRA  /  ACCESO ONLINE", GOLD, 13)
	_add_label(body, "JUEGA CON AMIGOS", PAPER, 28, true)
	_add_label(body, "Usa un apodo de juego. No pongas tu nombre real ni una contraseña que uses en otros sitios.", FADED, 14)
	account_box = VBoxContainer.new()
	account_box.add_theme_constant_override("separation", 8)
	body.add_child(account_box)
	username_input = _add_input(account_box, "Nombre de jugador", false)
	password_input = _add_input(account_box, "Contraseña (12 caracteres al crear cuenta)", true)
	var auth_row := HBoxContainer.new()
	account_box.add_child(auth_row)
	register_button = _add_button(auth_row, "CREAR CUENTA", true)
	login_button = _add_button(auth_row, "INICIAR SESIÓN", false)
	register_button.pressed.connect(_register)
	login_button.pressed.connect(_login)
	_add_separator(body)
	room_box = VBoxContainer.new()
	room_box.add_theme_constant_override("separation", 9)
	body.add_child(room_box)
	identity_label = _add_label(room_box, "Sin iniciar sesión", PAPER, 15, true)
	room_code_label = _add_label(room_box, "", GOLD, 21, true)
	create_button = _add_button(room_box, "CREAR SALA COOPERATIVA", true)
	create_button.pressed.connect(online.create_room)
	var join_row := HBoxContainer.new()
	room_box.add_child(join_row)
	room_input = _add_input(join_row, "Código de sala", false)
	room_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_button = _add_button(join_row, "UNIRSE", false)
	join_button.pressed.connect(func() -> void: online.join_room(room_input.text))
	start_button = _add_button(room_box, "INICIAR COOPERATIVO", true)
	start_button.pressed.connect(online.start_room)
	leave_button = _add_button(room_box, "SALIR DE LA SALA", false)
	leave_button.pressed.connect(online.leave_room)
	logout_button = _add_button(room_box, "CERRAR SESIÓN", false)
	logout_button.pressed.connect(online.logout)
	_add_separator(body)
	status_label = _add_label(body, "La aventura individual también está disponible.", FADED, 13)
	_add_label(body, "Sala por código · conexión HTTPS", FADED, 12)


func _add_label(parent: Control, value: String, color: Color, font_size: int, bold := false) -> Label:
	var label := Label.new()
	label.text = value
	label.modulate = color
	label.add_theme_font_size_override("font_size", font_size)
	if bold:
		label.add_theme_color_override("font_color", color)
		label.add_theme_font_override("font", load("res://assets/kenney_ui/Font/Kenney Future.ttf"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _add_input(parent: Control, placeholder: String, secret: bool) -> LineEdit:
	var input := LineEdit.new()
	input.placeholder_text = placeholder
	input.secret = secret
	input.clear_button_enabled = true
	input.custom_minimum_size.y = 42
	input.add_theme_color_override("font_color", PAPER)
	input.add_theme_color_override("font_placeholder_color", FADED)
	input.add_theme_stylebox_override("normal", _input_style())
	input.add_theme_stylebox_override("focus", _input_style(true))
	parent.add_child(input)
	return input


func _add_button(parent: Control, title: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 43
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_color_override("font_color", INK if primary else PAPER)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_stylebox_override("normal", _button_style(primary, false))
	button.add_theme_stylebox_override("hover", _button_style(true, true))
	button.add_theme_stylebox_override("pressed", _button_style(true, false))
	parent.add_child(button)
	return button


func _add_separator(parent: Control) -> void:
	var line := HSeparator.new()
	line.add_theme_color_override("separator", Color(0.55, 0.43, 0.28, 0.65))
	parent.add_child(line)


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.030, 0.024, 0.96)
	style.border_color = Color(0.75, 0.57, 0.34, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	return style


func _input_style(focused := false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.075, 0.058, 0.98)
	style.border_color = GOLD if focused else Color(0.36, 0.30, 0.23, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	return style


func _button_style(primary: bool, hover: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.84, 0.66, 0.38) if primary or hover else Color(0.12, 0.10, 0.08)
	style.border_color = Color(0.85, 0.67, 0.40)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	return style


func _register() -> void:
	online.register(username_input.text, password_input.text)
	password_input.clear()


func _login() -> void:
	online.login(username_input.text, password_input.text)
	password_input.clear()


func _refresh() -> void:
	if not is_instance_valid(account_box):
		return
	var logged_in: bool = online.is_authenticated()
	account_box.visible = not logged_in
	room_box.visible = logged_in
	if logged_in:
		identity_label.text = "CUENTA  /  " + online.player_name
		room_code_label.text = "SALA  " + online.room_code if not online.room_code.is_empty() else ""
		create_button.disabled = not online.room_code.is_empty()
		join_button.disabled = not online.room_code.is_empty()
		room_input.editable = online.room_code.is_empty()
		start_button.visible = online.is_host and not online.room_code.is_empty()
		leave_button.visible = not online.room_code.is_empty()
		logout_button.visible = online.room_code.is_empty()
	else:
		identity_label.text = "Sin iniciar sesión"
		room_code_label.text = ""
		create_button.disabled = true
		join_button.disabled = true
		start_button.visible = false
		leave_button.visible = false
		logout_button.visible = false
	if not online.last_notice.is_empty():
		status_label.text = online.last_notice


func _show_notice(message: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = message
	_refresh()


func _on_room_changed(_room: Dictionary) -> void:
	_refresh()


func _on_room_started() -> void:
	_refresh()
