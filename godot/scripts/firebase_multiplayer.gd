extends Node

signal auth_changed
signal notice_changed(message: String)
signal room_changed(room: Dictionary)
signal room_started

const IDENTITY_URL := "https://identitytoolkit.googleapis.com/v1/accounts:%s?key=%s"
const REFRESH_URL := "https://securetoken.googleapis.com/v1/token?key=%s"
const ROOM_ROOT := "/rooms/"
const ROOM_CODE_ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var firebase_api_key := ""
var database_url := ""
var user_id := ""
var player_name := ""
var id_token := ""
var refresh_token := ""
var token_expires_at := 0
var room_code := ""
var is_host := false
var room_status := ""
var room_snapshot: Dictionary = {}
var last_notice := ""
var local_state: Dictionary = {}
var hit_sequence := 0

var _auth_http: HTTPRequest
var _room_http: HTTPRequest
var _member_http: HTTPRequest
var _state_http: HTTPRequest
var _auth_context := ""
var _room_context := ""
var _room_body: Variant
var _room_code_candidate := ""
var _control_busy := false
var _member_busy := false
var _state_busy := false
var _poll_timer := 0.0
var _member_timer := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	firebase_api_key = str(ProjectSettings.get_setting("application/config/firebase_api_key", ""))
	database_url = str(ProjectSettings.get_setting("application/config/firebase_database_url", ""))
	var config_path := "res://firebase_config.json"
	if FileAccess.file_exists(config_path):
		var config: Variant = JSON.parse_string(FileAccess.get_file_as_string(config_path))
		if config is Dictionary:
			firebase_api_key = str(config.get("apiKey", firebase_api_key))
			database_url = str(config.get("databaseURL", database_url)).trim_suffix("/")
	for request in [_make_request(), _make_request(), _make_request(), _make_request()]:
		add_child(request)
		if _auth_http == null:
			_auth_http = request
		elif _room_http == null:
			_room_http = request
		elif _member_http == null:
			_member_http = request
		else:
			_state_http = request
	_auth_http.request_completed.connect(_on_auth_completed)
	_room_http.request_completed.connect(_on_room_completed)
	_member_http.request_completed.connect(_on_member_completed)
	_state_http.request_completed.connect(_on_state_completed)
	if firebase_api_key.is_empty() or database_url.is_empty():
		_set_notice("El acceso online aún no está configurado.")


func _make_request() -> HTTPRequest:
	var request := HTTPRequest.new()
	request.timeout = 12.0
	return request


func is_authenticated() -> bool:
	return not user_id.is_empty() and not id_token.is_empty()


func is_connected_to_room() -> bool:
	return is_authenticated() and not room_code.is_empty()


func register(username: String, password: String) -> void:
	var normalized := _normalize_username(username)
	if not _username_is_valid(normalized):
		_set_notice("Usa un nombre de 3 a 20 letras, números, punto, guion o guion bajo.")
		return
	if password.length() < 12:
		_set_notice("Para cuentas nuevas, usa una contraseña de al menos 12 caracteres.")
		return
	if not _cloud_ready() or _auth_context != "":
		return
	player_name = username.strip_edges()
	_auth_context = "register"
	var body := {"email": normalized + "@players.meridian.invalid", "password": password, "returnSecureToken": true}
	_request_auth("signUp", body)


func login(username: String, password: String) -> void:
	var normalized := _normalize_username(username)
	if not _username_is_valid(normalized) or password.is_empty():
		_set_notice("Escribe tu nombre de jugador y contraseña.")
		return
	if not _cloud_ready() or _auth_context != "":
		return
	player_name = username.strip_edges()
	_auth_context = "login"
	var body := {"email": normalized + "@players.meridian.invalid", "password": password, "returnSecureToken": true}
	_request_auth("signInWithPassword", body)


func logout() -> void:
	if is_connected_to_room():
		_request_member_patch({"online": false})
	user_id = ""
	player_name = ""
	id_token = ""
	refresh_token = ""
	room_code = ""
	room_status = ""
	room_snapshot.clear()
	is_host = false
	auth_changed.emit()
	_set_notice("Sesión cerrada.")


func create_room() -> void:
	if not is_authenticated() or _control_busy:
		_set_notice("Inicia sesión antes de crear una sala.")
		return
	_room_code_candidate = _new_room_code()
	is_host = true
	_control_busy = true
	_request_room_control(ROOM_ROOT + _room_code_candidate + "/hostUid.json", HTTPClient.METHOD_PUT, user_id, "create_host")


func join_room(code_value: String) -> void:
	if not is_authenticated() or _control_busy:
		_set_notice("Inicia sesión antes de unirte a una sala.")
		return
	var code := code_value.strip_edges().to_upper()
	if code.length() != 8:
		_set_notice("El código de sala debe tener ocho caracteres.")
		return
	_room_code_candidate = code
	is_host = false
	_control_busy = true
	_request_room_control(ROOM_ROOT + code + ".json", HTTPClient.METHOD_GET, null, "join_read")


func start_room() -> void:
	if not is_connected_to_room() or not is_host or _control_busy:
		_set_notice("Solo quien creó la sala puede iniciar la partida.")
		return
	_control_busy = true
	_request_room_control(ROOM_ROOT + room_code + "/status.json", HTTPClient.METHOD_PUT, "playing", "start_room")


func end_room() -> void:
	if not is_connected_to_room() or not is_host or _control_busy:
		return
	_control_busy = true
	_request_room_control(ROOM_ROOT + room_code + "/status.json", HTTPClient.METHOD_PUT, "finished", "end_room")


func leave_room() -> void:
	if is_connected_to_room():
		_request_member_patch({"online": false})
	room_code = ""
	room_status = ""
	room_snapshot.clear()
	is_host = false
	room_changed.emit({})
	_set_notice("Saliste de la sala.")


func update_local_state(position: Vector3, yaw: float, health: float) -> void:
	local_state = {
		"x": position.x,
		"y": position.y,
		"z": position.z,
		"rotationY": yaw,
		"hp": health,
		"alive": health > 0.0,
		"online": true,
		"lastSeen": Time.get_unix_time_from_system()
	}


func report_enemy_hit(enemy_id: String, damage: float) -> void:
	if not is_connected_to_room() or is_host:
		return
	hit_sequence += 1
	local_state["hitSeq"] = hit_sequence
	local_state["hitTarget"] = enemy_id
	local_state["hitDamage"] = clampf(damage, 1.0, 80.0)
	_member_timer = 0.0


func publish_game_state(state: Dictionary) -> void:
	if not is_connected_to_room() or not is_host or _state_busy:
		return
	_state_busy = true
	var url := _database_url(ROOM_ROOT + room_code + "/state.json")
	var error := _state_http.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_PUT, JSON.stringify(state))
	if error != OK:
		_state_busy = false


func _process(delta: float) -> void:
	if not is_authenticated():
		return
	if Time.get_unix_time_from_system() >= token_expires_at - 90 and _auth_context.is_empty():
		_refresh_session()
	if not is_connected_to_room():
		return
	_poll_timer -= delta
	_member_timer -= delta
	if _poll_timer <= 0.0 and not _control_busy and _room_http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		_poll_timer = 0.27
		_request_room_control(ROOM_ROOT + room_code + ".json", HTTPClient.METHOD_GET, null, "poll_room")
	if _member_timer <= 0.0 and not _member_busy:
		_member_timer = 0.15
		_request_member_patch(local_state)


func _request_auth(endpoint: String, body: Dictionary) -> void:
	var url := IDENTITY_URL % [endpoint, firebase_api_key]
	var error := _auth_http.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body))
	if error != OK:
		_auth_context = ""
		_set_notice("No se pudo iniciar la conexión. Inténtalo de nuevo.")


func _refresh_session() -> void:
	if refresh_token.is_empty() or _auth_context != "":
		return
	_auth_context = "refresh"
	var body := "grant_type=refresh_token&refresh_token=" + refresh_token.uri_encode()
	var error := _auth_http.request(REFRESH_URL % firebase_api_key, ["Content-Type: application/x-www-form-urlencoded"], HTTPClient.METHOD_POST, body)
	if error != OK:
		_auth_context = ""


func _on_auth_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var context := _auth_context
	_auth_context = ""
	var response: Variant = JSON.parse_string(body.get_string_from_utf8())
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300 or not response is Dictionary:
		_set_notice(_auth_error(response))
		return
	if context == "refresh":
		id_token = str(response.get("id_token", id_token))
		refresh_token = str(response.get("refresh_token", refresh_token))
		token_expires_at = Time.get_unix_time_from_system() + int(response.get("expires_in", 3600))
		return
	if context == "register":
		user_id = str(response.get("localId", ""))
		id_token = str(response.get("idToken", ""))
		refresh_token = str(response.get("refreshToken", ""))
		token_expires_at = Time.get_unix_time_from_system() + int(response.get("expiresIn", 3600))
		_auth_context = "profile"
		var profile := {"idToken": id_token, "displayName": player_name, "returnSecureToken": true}
		_request_auth("update", profile)
		return
	user_id = str(response.get("localId", ""))
	id_token = str(response.get("idToken", ""))
	refresh_token = str(response.get("refreshToken", ""))
	token_expires_at = Time.get_unix_time_from_system() + int(response.get("expiresIn", 3600))
	if user_id.is_empty() or id_token.is_empty():
		_set_notice("La respuesta de acceso no fue válida.")
		return
	auth_changed.emit()
	_set_notice("Sesión iniciada como %s." % player_name)


func _on_room_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var context := _room_context
	var response: Variant = JSON.parse_string(body.get_string_from_utf8()) if not body.is_empty() else null
	_room_context = ""
	_control_busy = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		_set_notice("No se pudo conectar con la sala. Revisa el código y vuelve a intentar.")
		return
	match context:
		"create_host":
			_request_room_control(ROOM_ROOT + _room_code_candidate + "/status.json", HTTPClient.METHOD_PUT, "lobby", "create_status")
		"create_status":
			_request_room_control(ROOM_ROOT + _room_code_candidate + "/members/" + user_id + ".json", HTTPClient.METHOD_PUT, _member_record(), "create_member")
		"create_member":
			var initial_state := {"wave": 1, "kills": 0, "enemies": {}, "gameMode": "coop", "engine": "godot", "map": "workshop", "levelIndex": 0}
			_request_room_control(ROOM_ROOT + _room_code_candidate + "/state.json", HTTPClient.METHOD_PUT, initial_state, "create_state")
		"create_state":
			room_code = _room_code_candidate
			room_status = "lobby"
			is_host = true
			_set_notice("Sala %s creada. Comparte el código con tus amigos." % room_code)
			_poll_timer = 0.0
		"join_read":
			if not response is Dictionary or str(response.get("status", "")) != "lobby":
				_set_notice("No encontré una sala abierta con ese código.")
				return
			var target_state: Variant = response.get("state", {})
			if not target_state is Dictionary or str(target_state.get("engine", "")) != "godot":
				_set_notice("Ese código pertenece a otra versión del juego.")
				return
			_request_room_control(ROOM_ROOT + _room_code_candidate + "/members/" + user_id + ".json", HTTPClient.METHOD_PATCH, _member_record(), "join_member")
		"join_member":
			room_code = _room_code_candidate
			room_status = "lobby"
			is_host = false
			_set_notice("Te uniste a la sala %s." % room_code)
			_poll_timer = 0.0
		"start_room":
			room_status = "playing"
			room_started.emit()
			_set_notice("Partida cooperativa iniciada.")
		"end_room":
			room_status = "finished"
			_set_notice("La sala terminó la partida.")
		"poll_room":
			if not response is Dictionary:
				return
			room_snapshot = response
			room_status = str(response.get("status", room_status))
			room_changed.emit(room_snapshot)


func _on_member_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_member_busy = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		return


func _on_state_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_state_busy = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		_set_notice("No se pudo sincronizar el estado de la partida.")


func _request_room_control(path: String, method: int, body: Variant, context: String) -> void:
	_control_busy = true
	_room_context = context
	var url := _database_url(path)
	var payload := "" if body == null or method == HTTPClient.METHOD_GET else JSON.stringify(body)
	var error := _room_http.request(url, ["Content-Type: application/json"], method, payload)
	if error != OK:
		_room_context = ""
		_control_busy = false
		_set_notice("No se pudo conectar con la sala.")


func _request_member_patch(values: Dictionary) -> void:
	if not is_connected_to_room() or _member_busy or values.is_empty():
		return
	_member_busy = true
	var url := _database_url(ROOM_ROOT + room_code + "/members/" + user_id + ".json")
	var error := _member_http.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_PATCH, JSON.stringify(values))
	if error != OK:
		_member_busy = false


func _member_record() -> Dictionary:
	var record := local_state.duplicate()
	record["name"] = player_name
	record["online"] = true
	record["shotSeq"] = int(record.get("shotSeq", 0))
	record["score"] = 0
	return record


func _database_url(path: String) -> String:
	return database_url + path + "?auth=" + id_token.uri_encode()


func _cloud_ready() -> bool:
	if firebase_api_key.is_empty() or database_url.is_empty():
		_set_notice("El servicio online aún no está configurado.")
		return false
	return true


func _username_is_valid(value: String) -> bool:
	var expression := RegEx.new()
	expression.compile("^[a-z0-9][a-z0-9._-]{1,18}[a-z0-9]$")
	return expression.search(value) != null


func _normalize_username(value: String) -> String:
	return value.strip_edges().to_lower()


func _new_room_code() -> String:
	var result := ""
	for _i in range(8):
		result += ROOM_CODE_ALPHABET[_rng.randi_range(0, ROOM_CODE_ALPHABET.length() - 1)]
	return result


func _auth_error(response: Variant) -> String:
	var error_code := ""
	if response is Dictionary:
		var error_data: Variant = response.get("error", {})
		if error_data is Dictionary:
			error_code = str(error_data.get("message", ""))
	match error_code:
		"EMAIL_EXISTS": return "Ese nombre de jugador ya está registrado."
		"WEAK_PASSWORD": return "La contraseña necesita más caracteres."
		"INVALID_LOGIN_CREDENTIALS", "EMAIL_NOT_FOUND", "INVALID_PASSWORD": return "Nombre o contraseña incorrectos."
		"TOO_MANY_ATTEMPTS_TRY_LATER": return "Hubo muchos intentos. Espera un momento."
		"OPERATION_NOT_ALLOWED": return "El servicio de acceso aún no está habilitado."
	return "No se pudo completar el acceso. Revisa los datos e inténtalo otra vez."


func _set_notice(message: String) -> void:
	last_notice = message
	notice_changed.emit(message)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_connected_to_room():
		_request_member_patch({"online": false})
