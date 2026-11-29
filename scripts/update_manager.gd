extends Node

signal status_changed(message: String)

const GAME_VERSION := "0.12.2"
const MANIFEST_URL := "https://github.com/REALMLIFE-design/dark-fantasia-tobi-e-breu-/releases/latest/download/update-manifest.json"
const PENDING_PACK_PATH := "user://updates/pending.pck"
const TEMP_PACK_PATH := "user://updates/pending.download"
const PENDING_VERSION_PATH := "user://updates/pending_version.txt"
const INSTALLED_VERSION_PATH := "user://updates/installed_version.txt"
const STAGED_PACK_PATH := "user://updates/staged.pck"
const STAGED_VERSION_PATH := "user://updates/staged_version.txt"
const PREVIOUS_PACK_PATH := "user://updates/previous.pck"
const PREVIOUS_VERSION_PATH := "user://updates/previous_version.txt"
const BOOT_PENDING_PATH := "user://updates/boot_pending.txt"
const UPDATE_DIR := "user://updates/"
const TRUSTED_DOWNLOAD_PREFIX := "https://github.com/REALMLIFE-design/dark-fantasia-tobi-e-breu-/releases/download/"

var status_message := "Atualizações: verificando..."

func _init() -> void:
	_ensure_update_dir()
	_recover_unconfirmed_patch()
	_promote_staged_patch()
	_apply_pending_patch()

func check_for_updates() -> void:
	await _check_for_updates()

func get_status() -> String:
	return status_message

func _set_status(message: String) -> void:
	status_message = message
	status_changed.emit(message)
	print("[UpdateManager] ", message)

func confirm_boot() -> void:
	if not FileAccess.file_exists(BOOT_PENDING_PATH):
		return
	var version := _read_text(PENDING_VERSION_PATH, GAME_VERSION)
	var archived_marker := _archive_file(BOOT_PENDING_PATH, "confirmed")
	if archived_marker.is_empty():
		_set_status("A atualização iniciou, mas a confirmação não pôde ser gravada; a versão anterior foi preservada.")
		return
	if not _write_installed_version(version):
		_set_status("A atualização iniciou, mas não consegui registrar a versão confirmada; a versão anterior foi preservada.")
		return
	_set_status("Atualização confirmada (" + version.left(8) + "). Boa aventura!")

func _ensure_update_dir() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(UPDATE_DIR))

func _recover_unconfirmed_patch() -> void:
	if not FileAccess.file_exists(BOOT_PENDING_PATH):
		return
	_archive_file(BOOT_PENDING_PATH, "boot_unconfirmed")
	_archive_file(PENDING_PACK_PATH, "boot_unconfirmed")
	_archive_file(PENDING_VERSION_PATH, "boot_unconfirmed")
	_restore_previous_patch("boot_unconfirmed")

func _promote_staged_patch() -> void:
	if not FileAccess.file_exists(STAGED_PACK_PATH):
		return
	var current_pending_version := _read_text(PENDING_VERSION_PATH, "")
	var installed_version := _get_installed_version()
	if FileAccess.file_exists(PENDING_PACK_PATH):
		if current_pending_version == installed_version:
			_archive_file(PREVIOUS_PACK_PATH, "superseded")
			_archive_file(PREVIOUS_VERSION_PATH, "superseded")
			if not _move_file(PENDING_PACK_PATH, PREVIOUS_PACK_PATH):
				_set_status("Não consegui preservar a versão anterior; atualização nova mantida em espera.")
				return
			if FileAccess.file_exists(PENDING_VERSION_PATH) and not _move_file(PENDING_VERSION_PATH, PREVIOUS_VERSION_PATH):
				_move_file(PREVIOUS_PACK_PATH, PENDING_PACK_PATH)
				_set_status("Não consegui preservar a versão anterior; atualização nova mantida em espera.")
				return
		else:
			_archive_file(PENDING_PACK_PATH, "superseded_unconfirmed")
			_archive_file(PENDING_VERSION_PATH, "superseded_unconfirmed")
	if not _move_file(STAGED_PACK_PATH, PENDING_PACK_PATH):
		_restore_previous_files()
		_set_status("Não consegui preparar o pacote novo; a versão anterior foi preservada.")
		return
	if not _move_file(STAGED_VERSION_PATH, PENDING_VERSION_PATH):
		_archive_file(PENDING_PACK_PATH, "staging_metadata_failed")
		_restore_previous_files()
		_set_status("Não consegui registrar a versão do pacote novo; a versão anterior foi preservada.")
		return
	_set_status("Atualização preparada; verificando o pacote no próximo início.")

func _apply_pending_patch() -> void:
	if not FileAccess.file_exists(PENDING_PACK_PATH):
		return
	var version := _read_text(PENDING_VERSION_PATH, GAME_VERSION)
	var needs_confirmation := version != _get_installed_version()
	if needs_confirmation and not _write_text(BOOT_PENDING_PATH, version):
		_set_status("Não foi possível registrar a validação de boot; mantive a versão atual.")
		return
	if not ProjectSettings.load_resource_pack(PENDING_PACK_PATH, true):
		if FileAccess.file_exists(BOOT_PENDING_PATH):
			_archive_file(BOOT_PENDING_PATH, "invalid_pack")
		_archive_file(PENDING_PACK_PATH, "invalid_pack")
		_archive_file(PENDING_VERSION_PATH, "invalid_pack")
		if _restore_previous_patch("invalid_pack"):
			_apply_pending_patch()
		else:
			_write_installed_version(GAME_VERSION)
			_set_status("Pacote OTA inválido; iniciando com os arquivos originais do jogo.")
		return
	if needs_confirmation:
		_set_status("Atualização " + version.left(8) + " carregada; confirmarei após o mundo iniciar.")
	else:
		_set_status("Jogo atualizado (" + version.left(8) + "). Boa aventura!")

func _restore_previous_patch(reason: String) -> bool:
	if not FileAccess.file_exists(PREVIOUS_PACK_PATH):
		_write_installed_version(GAME_VERSION)
		_set_status("Rollback sem pacote anterior; usando os arquivos originais do jogo.")
		return false
	if FileAccess.file_exists(PENDING_PACK_PATH):
		_archive_file(PENDING_PACK_PATH, "rejected_" + reason)
	if FileAccess.file_exists(PENDING_VERSION_PATH):
		_archive_file(PENDING_VERSION_PATH, "rejected_" + reason)
	if not _move_file(PREVIOUS_PACK_PATH, PENDING_PACK_PATH):
		_set_status("Falha ao restaurar a versão anterior; os arquivos foram preservados.")
		return false
	if FileAccess.file_exists(PREVIOUS_VERSION_PATH):
		if not _move_file(PREVIOUS_VERSION_PATH, PENDING_VERSION_PATH):
			_archive_file(PENDING_PACK_PATH, "restore_metadata_failed")
			_set_status("Falha ao restaurar a versão anterior; os arquivos foram preservados.")
			return false
	else:
		_write_text(PENDING_VERSION_PATH, _get_installed_version())
	_set_status("Versão anterior restaurada; validando a inicialização.")
	return true

func _restore_previous_files() -> void:
	if FileAccess.file_exists(PREVIOUS_PACK_PATH):
		_move_file(PREVIOUS_PACK_PATH, PENDING_PACK_PATH)
	if FileAccess.file_exists(PREVIOUS_VERSION_PATH):
		_move_file(PREVIOUS_VERSION_PATH, PENDING_VERSION_PATH)

func _check_for_updates() -> void:
	_set_status("Atualizações: verificando...")
	var manifest_response: Dictionary = await _http_get(MANIFEST_URL)
	if not manifest_response.get("ok", false):
		_set_status("Atualizações indisponíveis no momento; você pode jogar normalmente.")
		return
	var manifest_body: PackedByteArray = manifest_response["body"]
	var parsed: Variant = JSON.parse_string(manifest_body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		_set_status("Manifesto de atualização inválido; nenhuma alteração foi aplicada.")
		return
	var manifest: Dictionary = parsed
	var remote_version := str(manifest.get("version", ""))
	var download_url := str(manifest.get("download_url", ""))
	var expected_hash := str(manifest.get("sha256", "")).to_lower()
	if remote_version.is_empty() or not download_url.begins_with(TRUSTED_DOWNLOAD_PREFIX) or expected_hash.length() != 64:
		_set_status("Manifesto de atualização incompleto ou não confiável.")
		return
	if remote_version == _read_text(STAGED_VERSION_PATH, "") and FileAccess.file_exists(STAGED_PACK_PATH):
		_set_status("Atualização baixada e pronta. Reinicie o jogo para aplicar com segurança.")
		return
	if remote_version == _read_text(PENDING_VERSION_PATH, "") and FileAccess.file_exists(PENDING_PACK_PATH):
		if remote_version == _get_installed_version():
			_set_status("Jogo atualizado. Nenhuma atualização nova.")
		else:
			_set_status("Atualização já carregada; aguardando validação do início do jogo.")
		return
	if remote_version == _get_installed_version():
		_set_status("Jogo atualizado. Nenhuma atualização nova.")
		return
	_set_status("Nova atualização encontrada. Baixando arquivos...")
	_ensure_update_dir()
	if FileAccess.file_exists(TEMP_PACK_PATH) and _archive_file(TEMP_PACK_PATH, "stale_download").is_empty():
		_set_status("Não consegui preservar um download anterior; nenhum arquivo foi substituído.")
		return
	var download_response: Dictionary = await _http_download(download_url, TEMP_PACK_PATH)
	if not download_response.get("ok", false):
		if FileAccess.file_exists(TEMP_PACK_PATH):
			_archive_file(TEMP_PACK_PATH, "download_failed")
		_set_status("Não consegui baixar a atualização. Tente novamente mais tarde.")
		return
	if _sha256_file(TEMP_PACK_PATH) != expected_hash:
		_archive_file(TEMP_PACK_PATH, "hash_failed")
		_set_status("A verificação da atualização falhou. O arquivo foi preservado sem aplicação.")
		return
	if FileAccess.file_exists(STAGED_PACK_PATH):
		if _archive_file(STAGED_PACK_PATH, "superseded").is_empty():
			_set_status("Não consegui preservar a atualização pendente anterior.")
			return
	if FileAccess.file_exists(STAGED_VERSION_PATH):
		if _archive_file(STAGED_VERSION_PATH, "superseded").is_empty():
			_set_status("Não consegui preservar os metadados da atualização pendente anterior.")
			return
	if not _move_file(TEMP_PACK_PATH, STAGED_PACK_PATH):
		_archive_file(TEMP_PACK_PATH, "stage_failed")
		_set_status("Não consegui preparar a atualização; a versão atual foi mantida.")
		return
	if not _write_text(STAGED_VERSION_PATH, remote_version):
		_archive_file(STAGED_PACK_PATH, "metadata_failed")
		_set_status("O pacote foi preservado, mas os metadados falharam; nenhuma atualização foi aplicada.")
		return
	_set_status("Atualização baixada e preparada. Reinicie o jogo para aplicar com segurança.")

func _get_installed_version() -> String:
	return _read_text(INSTALLED_VERSION_PATH, GAME_VERSION)

func _read_text(path: String, fallback: String) -> String:
	if not FileAccess.file_exists(path):
		return fallback
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return fallback
	var value := file.get_as_text().strip_edges()
	file.close()
	return value if not value.is_empty() else fallback

func _write_installed_version(version: String) -> bool:
	if FileAccess.file_exists(INSTALLED_VERSION_PATH):
		if _archive_file(INSTALLED_VERSION_PATH, "previous_version").is_empty():
			return false
	return _write_text(INSTALLED_VERSION_PATH, version)

func _write_text(path: String, value: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(value)
	file.close()
	return true

func _archive_file(path: String, label: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var stamp := str(int(Time.get_unix_time_from_system()))
	var archive_path := path + "." + label + "." + stamp
	var suffix := 1
	while FileAccess.file_exists(archive_path):
		archive_path = path + "." + label + "." + stamp + "." + str(suffix)
		suffix += 1
	var error := DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(archive_path))
	return archive_path if error == OK else ""

func _move_file(source_path: String, destination_path: String) -> bool:
	if not FileAccess.file_exists(source_path):
		return false
	if FileAccess.file_exists(destination_path):
		if _archive_file(destination_path, "replaced").is_empty():
			return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(source_path), ProjectSettings.globalize_path(destination_path)) == OK

func _sha256_file(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA256) != OK:
		file.close()
		return ""
	var total_length := file.get_length()
	while file.get_position() < total_length:
		var remaining := total_length - file.get_position()
		var chunk_size: int = mini(1024 * 1024, remaining)
		var chunk := file.get_buffer(chunk_size)
		if chunk.size() != chunk_size:
			file.close()
			return ""
		context.update(chunk)
	file.close()
	return context.finish().hex_encode().to_lower()

func _sha256(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA256) != OK:
		return ""
	context.update(bytes)
	return context.finish().hex_encode().to_lower()

func _http_download(url: String, destination_path: String) -> Dictionary:
	var request_node := HTTPRequest.new()
	request_node.timeout = 120.0
	request_node.download_file = ProjectSettings.globalize_path(destination_path)
	add_child(request_node)
	var request_error := request_node.request(url)
	if request_error != OK:
		request_node.queue_free()
		return {"ok": false}
	var response: Array = await request_node.request_completed
	request_node.queue_free()
	if response.size() < 3:
		return {"ok": false}
	var result_code: int = response[0]
	var response_code: int = response[1]
	return {"ok": result_code == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 300, "response_code": response_code}

func _http_get(url: String) -> Dictionary:
	var request_node := HTTPRequest.new()
	request_node.timeout = 30.0
	add_child(request_node)
	var request_error := request_node.request(url)
	if request_error != OK:
		request_node.queue_free()
		return {"ok": false}
	var response: Array = await request_node.request_completed
	request_node.queue_free()
	if response.size() < 4:
		return {"ok": false}
	var result_code: int = response[0]
	var response_code: int = response[1]
	var body: PackedByteArray = response[3]
	return {"ok": result_code == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 300, "body": body}
