extends Node

signal session_changed(user: Dictionary)
signal auth_message(message: String)
signal auth_failed(message: String)
signal rpc_completed(tag: String, data: Variant)
signal rpc_failed(tag: String, message: String)

const SUPABASE_URL := "https://wxzvtbfsemwmwjjhqstp.supabase.co"
const SUPABASE_PUBLISHABLE_KEY := "sb_publishable_vhP03uo8hlslL44Nv0o0kA_4Wkp59yL"
const SESSION_PATH := "user://dark_world_auth.cfg"

var access_token := ""
var refresh_token := ""
var user_data: Dictionary = {}
var session_expires_at := 0
var _refresh_in_flight := false
var _refresh_retry_cooldown := 0.0

func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SESSION_PATH) == OK:
		refresh_token = str(config.get_value("auth", "refresh_token", "")).strip_edges()
	if not refresh_token.is_empty():
		call_deferred("refresh_session")

func _process(delta: float) -> void:
	if refresh_token.is_empty() or _refresh_in_flight:
		return
	_refresh_retry_cooldown = maxf(_refresh_retry_cooldown - delta, 0.0)
	if access_token.is_empty():
		if _refresh_retry_cooldown <= 0.0:
			refresh_session()
	elif session_expires_at > 0 and Time.get_unix_time_from_system() >= session_expires_at - 180 and _refresh_retry_cooldown <= 0.0:
		refresh_session()

func is_authenticated() -> bool:
	return not access_token.is_empty()

func get_access_token() -> String:
	return access_token

func get_user() -> Dictionary:
	return user_data.duplicate(true)

func sign_up(email: String, password: String) -> void:
	var clean_email := email.strip_edges().to_lower()
	if not _valid_email(clean_email):
		auth_failed.emit("Digite um e-mail válido.")
		return
	if password.length() < 8:
		auth_failed.emit("A senha precisa ter pelo menos 8 caracteres.")
		return
	_request_auth("sign_up", "/auth/v1/signup", {"email": clean_email, "password": password})

func sign_in(email: String, password: String) -> void:
	var clean_email := email.strip_edges().to_lower()
	if not _valid_email(clean_email) or password.is_empty():
		auth_failed.emit("Informe seu e-mail e sua senha.")
		return
	_request_auth("sign_in", "/auth/v1/token?grant_type=password", {"email": clean_email, "password": password})

func refresh_session() -> void:
	if refresh_token.is_empty() or _refresh_in_flight:
		return
	_refresh_in_flight = true
	_refresh_retry_cooldown = 30.0
	_request_auth("refresh", "/auth/v1/token?grant_type=refresh_token", {"refresh_token": refresh_token})

func rpc_call(function_name: String, payload: Dictionary, tag: String) -> void:
	if not is_authenticated():
		rpc_failed.emit(tag, "Entre na sua conta para usar este recurso.")
		return
	var allowed_functions := [
		"dark_world_create_room",
		"dark_world_join_room",
		"dark_world_send_friend_request",
		"dark_world_respond_friend_request",
		"dark_world_list_friends",
		"dark_world_list_friend_requests"
	]
	if not allowed_functions.has(function_name):
		rpc_failed.emit(tag, "Operação não permitida.")
		return
	var request := HTTPRequest.new()
	request.timeout = 25.0
	add_child(request)
	request.request_completed.connect(_on_rpc_completed.bind(tag, request))
	var headers := PackedStringArray([
		"apikey: " + SUPABASE_PUBLISHABLE_KEY,
		"Authorization: Bearer " + access_token,
		"Content-Type: application/json"
	])
	var error := request.request(SUPABASE_URL + "/rest/v1/rpc/" + function_name, headers, HTTPClient.METHOD_POST, JSON.stringify(payload))
	if error != OK:
		request.queue_free()
		rpc_failed.emit(tag, "Não foi possível iniciar a operação online.")

func _on_rpc_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, tag: String, request: HTTPRequest) -> void:
	if is_instance_valid(request):
		request.queue_free()
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if result != HTTPRequest.RESULT_SUCCESS:
		rpc_failed.emit(tag, "A conexão com o lobby falhou. Tente novamente.")
		return
	if response_code < 200 or response_code >= 300:
		var details: Dictionary = parsed if parsed is Dictionary else {}
		var message := str(details.get("message", details.get("hint", details.get("details", "A operação não foi concluída."))))
		rpc_failed.emit(tag, message)
		return
	rpc_completed.emit(tag, parsed)

func sign_out() -> void:
	var old_token := access_token
	_clear_session()
	if not old_token.is_empty():
		var request := HTTPRequest.new()
		add_child(request)
		request.request_completed.connect(func(_result: int, _code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
			request.queue_free()
		)
		var headers := PackedStringArray([
			"apikey: " + SUPABASE_PUBLISHABLE_KEY,
			"Authorization: Bearer " + old_token
		])
		request.request(SUPABASE_URL + "/auth/v1/logout", headers, HTTPClient.METHOD_POST)
	session_changed.emit({})

func _valid_email(value: String) -> bool:
	return value.contains("@") and value.find("@") > 0 and value.find(".", value.find("@")) > value.find("@") + 1

func _request_auth(action: String, endpoint: String, payload: Dictionary) -> void:
	var request := HTTPRequest.new()
	request.timeout = 25.0
	add_child(request)
	request.request_completed.connect(_on_request_completed.bind(action, request))
	var headers := PackedStringArray([
		"apikey: " + SUPABASE_PUBLISHABLE_KEY,
		"Content-Type: application/json"
	])
	var error := request.request(SUPABASE_URL + endpoint, headers, HTTPClient.METHOD_POST, JSON.stringify(payload))
	if error != OK:
		request.queue_free()
		if action == "refresh":
			_refresh_in_flight = false
		auth_failed.emit("Não foi possível iniciar a conexão. Verifique sua internet e tente novamente.")

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, action: String, request: HTTPRequest) -> void:
	if is_instance_valid(request):
		request.queue_free()
	if action == "refresh":
		_refresh_in_flight = false
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	var data: Dictionary = parsed if parsed is Dictionary else {}
	if result != HTTPRequest.RESULT_SUCCESS:
		# Falha de rede é transitória: preserve o refresh token e tente novamente depois.
		auth_failed.emit("A conexão com o serviço de conta falhou. Tente novamente.")
		return
	if response_code < 200 or response_code >= 300:
		var message := str(data.get("msg", data.get("message", data.get("error_description", data.get("error", "Não foi possível entrar.")))))
		if action == "refresh" and response_code in [400, 401]:
			# Só descarta a sessão quando o servidor rejeita o refresh token.
			_clear_session()
			session_changed.emit({})
		auth_failed.emit(message)
		return
	if data.has("access_token"):
		_accept_session(data)
		return
	if action == "sign_up":
		auth_message.emit("Conta criada! Confira seu e-mail e confirme o cadastro antes de entrar.")
	else:
		auth_failed.emit("O serviço respondeu sem criar uma sessão. Confira seu e-mail e senha.")

func _accept_session(data: Dictionary) -> void:
	access_token = str(data.get("access_token", ""))
	var new_refresh_token := str(data.get("refresh_token", refresh_token))
	if not new_refresh_token.is_empty():
		refresh_token = new_refresh_token
		_persist_refresh_token()
	var expires_in := int(data.get("expires_in", 3600))
	session_expires_at = int(Time.get_unix_time_from_system()) + expires_in
	var raw_user: Variant = data.get("user", {})
	user_data = raw_user if raw_user is Dictionary else {}
	_refresh_in_flight = false
	_refresh_retry_cooldown = 0.0
	session_changed.emit(user_data.duplicate(true))

func _persist_refresh_token() -> void:
	var config := ConfigFile.new()
	config.set_value("auth", "refresh_token", refresh_token)
	var error := config.save(SESSION_PATH)
	if error != OK:
		push_warning("Não foi possível salvar a sessão local do Dark World (erro %s)." % error)

func _clear_session() -> void:
	access_token = ""
	refresh_token = ""
	session_expires_at = 0
	user_data.clear()
	_refresh_in_flight = false
	_refresh_retry_cooldown = 0.0
	_persist_refresh_token()
