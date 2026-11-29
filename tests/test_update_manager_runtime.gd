extends SceneTree

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var manager := root.get_node_or_null("UpdateManager")
	if manager == null:
		push_error("UpdateManager autoload não encontrado.")
		quit(1)
		return
	var test_dir := "user://ota_transaction_tests/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(test_dir))
	var source_path := test_dir + "archive_source.txt"
	var source := FileAccess.open(source_path, FileAccess.WRITE)
	if source == null:
		push_error("Não foi possível criar o arquivo de teste para arquivamento.")
		quit(1)
		return
	source.store_string("conteudo-preservado")
	source.close()
	var archived_path := str(manager.call("_archive_file", source_path, "runtime_test"))
	if archived_path.is_empty() or FileAccess.file_exists(source_path) or not FileAccess.file_exists(archived_path):
		push_error("O arquivamento não preservou o arquivo de teste.")
		quit(1)
		return
	var archived := FileAccess.open(archived_path, FileAccess.READ)
	if archived == null or archived.get_as_text() != "conteudo-preservado":
		push_error("O conteúdo do arquivo arquivado foi alterado.")
		quit(1)
		return
	if archived:
		archived.close()
	var move_source_path := test_dir + "move_source.txt"
	var move_destination_path := test_dir + "move_destination.txt"
	var move_source := FileAccess.open(move_source_path, FileAccess.WRITE)
	if move_source == null:
		push_error("Não foi possível criar o arquivo de teste para movimentação.")
		quit(1)
		return
	move_source.store_string("move-preservado")
	move_source.close()
	if not bool(manager.call("_move_file", move_source_path, move_destination_path)):
		push_error("A movimentação segura falhou.")
		quit(1)
		return
	if FileAccess.file_exists(move_source_path) or not FileAccess.file_exists(move_destination_path):
		push_error("A movimentação não preservou o arquivo de destino.")
		quit(1)
		return
	var moved := FileAccess.open(move_destination_path, FileAccess.READ)
	if moved == null or moved.get_as_text() != "move-preservado":
		push_error("O conteúdo do arquivo movido foi alterado.")
		quit(1)
		return
	if moved:
		moved.close()
	print("TOBI_OTA_FILE_TRANSACTION_TESTS_PASSED")
	quit(0)
