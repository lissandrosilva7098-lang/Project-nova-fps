class_name SaveFileIO
extends RefCounted
## Leitura e gravação segura de arquivos de save.
##
## Formato do arquivo (texto UTF-8, duas partes separadas por quebra de linha):
##   linha 1 -> cabeçalho JSON (formato, versões, data, resumo, checksum)
##   restante -> corpo JSON com os dados das seções
##
## O cabeçalho em linha própria permite listar slots lendo só a primeira
## linha. O checksum (SHA-256 do corpo) detecta arquivos truncados ou
## corrompidos.
##
## Gravação atômica: escreve em `.tmp`, confere, guarda o arquivo anterior
## como `.bak` e só então promove o novo. Uma queda de energia no meio da
## gravação nunca destrói o save anterior.

const FORMAT_ID := "nova_save"
const TEMP_SUFFIX := ".tmp"
const BACKUP_SUFFIX := ".bak"


## Grava `header` e `body` em `path`. Devolve OK ou o erro ocorrido.
static func write_atomic(path: String, header: Dictionary, body: Dictionary) -> Error:
	var body_text := JSON.stringify(body)
	var full_header := header.duplicate()
	full_header["format"] = FORMAT_ID
	full_header["checksum"] = body_text.sha256_text()
	var header_text := JSON.stringify(full_header)

	var directory_error := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if directory_error != OK:
		return directory_error

	var temp_path := path + TEMP_SUFFIX
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_line(header_text)
	file.store_string(body_text)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(temp_path)
		return write_error

	# Confere o que foi realmente gravado antes de substituir o save atual.
	var verification := read(temp_path)
	if not bool(verification.get("ok", false)):
		DirAccess.remove_absolute(temp_path)
		return ERR_FILE_CORRUPT

	var backup_path := path + BACKUP_SUFFIX
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(backup_path)
		var backup_error := DirAccess.rename_absolute(path, backup_path)
		if backup_error != OK:
			DirAccess.remove_absolute(temp_path)
			return backup_error
	return DirAccess.rename_absolute(temp_path, path)


## Lê e valida um arquivo de save.
## Devolve { "ok": bool, "error": String, "header": Dictionary, "body": Dictionary }.
static func read(path: String) -> Dictionary:
	var result := {"ok": false, "error": "", "header": {}, "body": {}}
	if not FileAccess.file_exists(path):
		result["error"] = "arquivo inexistente"
		return result
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		result["error"] = "falha ao abrir (%s)" % error_string(FileAccess.get_open_error())
		return result
	var text := file.get_as_text()
	file.close()

	var separator := text.find("\n")
	if separator <= 0:
		result["error"] = "cabeçalho ausente"
		return result
	var header := _parse_dictionary(text.substr(0, separator))
	if header.is_empty() or str(header.get("format", "")) != FORMAT_ID:
		result["error"] = "cabeçalho inválido"
		return result
	var body_text := text.substr(separator + 1)
	if body_text.sha256_text() != str(header.get("checksum", "")):
		result["error"] = "checksum não confere (arquivo corrompido ou editado)"
		return result
	var body := _parse_dictionary(body_text)
	if body.is_empty():
		result["error"] = "corpo inválido"
		return result

	result["ok"] = true
	result["header"] = header
	result["body"] = body
	return result


## Lê apenas o cabeçalho (primeira linha). Devolve {} se for inválido.
static func read_header(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var header_line := file.get_line()
	file.close()
	var header := _parse_dictionary(header_line)
	if str(header.get("format", "")) != FORMAT_ID:
		return {}
	return header


static func _parse_dictionary(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK:
		return {}
	var data: Variant = json.data
	if data is Dictionary:
		return data
	return {}
