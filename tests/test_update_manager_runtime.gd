extends SceneTree

const UPDATE_PATHS := [
	"user://updates/pending.pck",
	"user://updates/pending.download",
	"user://updates/pending_version.txt",
	"user://updates/installed_version.txt",
	"user://updates/staged.pck",
	"user://updates/staged_version.txt",
	"user://updates/previous.pck",
	"user://updates/previous_version.txt",
	"user://updates/boot_pending.txt"
]
const TEST_VERSION := "0.12.2"
const TEST_NEXT_VERSION := "0.12.3"

var manager: Node

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	manager = root.get_node_or_null("UpdateManager")
	if manager == null:
		_fail("UpdateManager autoload não encontrado.")
		return
	var test_dir := "user://ota_transaction_tests/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(test_dir))
	var source_path := test_dir + "archive_source.txt"
	if not _write_file(source_path, "conteudo-preservado"):
		_fail("Não foi possível criar o arquivo de teste para arquivamento.")
		return
	var archived_path := str(manager.call("_archive_file", source_path, "runtime_test"))
	if archived_path.is_empty() or FileAccess.file_exists(source_path) or not FileAccess.file_exists(archived_path):
		_fail("O arquivamento não preservou o arquivo de teste.")
		return
	if _read_file(archived_path) != "conteudo-preservado":
		_fail("O conteúdo do arquivo arquivado foi alterado.")
		return
	var move_source_path := test_dir + "move_source.txt"
	var move_destination_path := test_dir + "move_destination.txt"
	if not _write_file(move_source_path, "move-preservado"):
		_fail("Não foi possível criar o arquivo de teste para movimentação.")
		return
	if not bool(manager.call("_move_file", move_source_path, move_destination_path)):
		_fail("A movimentação segura falhou.")
		return
	if FileAccess.file_exists(move_source_path) or _read_file(move_destination_path) != "move-preservado":
		_fail("A movimentação não preservou o conteúdo do arquivo.")
		return

	# Isola o teste das informações de atualização que o processo possa ter recebido.
	for path in UPDATE_PATHS:
		if FileAccess.file_exists(path):
			var archived_existing := str(manager.call("_archive_file", path, "runtime_test_preexisting"))
			if archived_existing.is_empty():
				_fail("Não foi possível preservar um arquivo OTA preexistente: " + path)
				return

	if not _write_file("user://updates/installed_version.txt", TEST_VERSION):
		_fail("Não foi possível preparar a versão instalada de teste.")
		return
	if not _write_file("user://updates/pending.pck", "active-pack-preservado"):
		_fail("Não foi possível preparar o pacote ativo de teste.")
		return
	if not _write_file("user://updates/pending_version.txt", TEST_VERSION):
		_fail("Não foi possível preparar a versão ativa de teste.")
		return
	if not _write_file("user://updates/staged.pck", "staged-pack-novo"):
		_fail("Não foi possível preparar o pacote staged de teste.")
		return
	if not _write_file("user://updates/staged_version.txt", TEST_NEXT_VERSION):
		_fail("Não foi possível preparar a versão staged de teste.")
		return

	manager.call("_promote_staged_patch")
	if _read_file("user://updates/previous.pck") != "active-pack-preservado":
		_fail("A promoção não preservou o pacote ativo como versão anterior.")
		return
	if _read_file("user://updates/previous_version.txt") != TEST_VERSION:
		_fail("A promoção não preservou a versão anterior.")
		return
	if _read_file("user://updates/pending.pck") != "staged-pack-novo":
		_fail("A promoção não colocou o novo pacote no caminho pendente.")
		return
	if _read_file("user://updates/pending_version.txt") != TEST_NEXT_VERSION:
		_fail("A promoção não colocou a versão nova no caminho pendente.")
		return

	if not _write_file("user://updates/boot_pending.txt", TEST_NEXT_VERSION):
		_fail("Não foi possível simular o marcador de boot pendente.")
		return
	manager.call("_recover_unconfirmed_patch")
	if _read_file("user://updates/pending.pck") != "active-pack-preservado":
		_fail("O rollback não restaurou o pacote anterior.")
		return
	if _read_file("user://updates/pending_version.txt") != TEST_VERSION:
		_fail("O rollback não restaurou a versão anterior.")
		return
	if FileAccess.file_exists("user://updates/previous.pck"):
		_fail("O rollback deixou o pacote anterior preso no caminho de backup.")
		return

	_cleanup_update_paths()
	print("TOBI_OTA_FILE_TRANSACTION_TESTS_PASSED")
	print("TOBI_OTA_ROLLBACK_FILE_TESTS_PASSED")
	quit(0)

func _write_file(path: String, value: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(value)
	file.close()
	return true

func _read_file(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var value := file.get_as_text()
	file.close()
	return value

func _cleanup_update_paths() -> void:
	if manager == null:
		return
	for path in UPDATE_PATHS:
		if FileAccess.file_exists(path):
			manager.call("_archive_file", path, "runtime_test_cleanup")

func _fail(message: String) -> void:
	push_error(message)
	_cleanup_update_paths()
	quit(1)
