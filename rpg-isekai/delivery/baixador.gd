extends Node
## Baixa, confere (SHA-256) e monta os pacotes de conteúdo, um por vez, na ordem do
## manifesto. Fica pendurado na raiz da árvore (nome "BaixadorConteudo"), então continua
## baixando depois que a tela de entrada abre o jogo: o pacote inicial entra antes, o resto
## do mundo chega em segundo plano enquanto se joga. Cada pacote conferido é montado na
## hora com ProjectSettings.load_resource_pack; não precisa reiniciar o jogo.
##
## O jogo (main.gd) lê `completo` e `texto_status()` para mostrar o progresso e para só
## montar as regiões afastadas quando todo o conteúdo já está no aparelho.

signal pacote_pronto(pacote: Dictionary)
signal falhou(motivo: String)
signal terminou

const PASTA := "user://conteudo"
const TENTATIVAS := 3
const BLOCO_HASH := 8 * 1024 * 1024
const ESPERA_FUNDO := 30.0 # em segundo plano, depois de 3 falhas, espera e tenta de novo

var base_url := ""
var fila: Array = []
var atual: Dictionary = {}
var tentativa := 0
var total_bytes := 0
var feitos_bytes := 0
var completo := false
var em_segundo_plano := false
var parado := false
var http: HTTPRequest
var thread_hash: Thread
var conferindo := false


static func caminho(p: Dictionary) -> String:
	return PASTA.path_join(String(p["arquivo"]))


static func pronto(p: Dictionary) -> bool:
	var arq := caminho(p)
	if not FileAccess.file_exists(arq) or not FileAccess.file_exists(arq + ".ok"):
		return false
	var f := FileAccess.open(arq, FileAccess.READ)
	if f == null or f.get_length() != int(p["tamanho"]):
		return false
	return FileAccess.get_file_as_string(arq + ".ok").strip_edges() == String(p["sha256"])


func iniciar(pendentes: Array, url_base: String) -> void:
	base_url = url_base
	fila = pendentes.duplicate()
	total_bytes = 0
	for p in fila:
		total_bytes += int(p["tamanho"])
	feitos_bytes = 0
	completo = fila.is_empty()
	parado = false
	if completo:
		terminou.emit()
		return
	_proximo()


## Bytes já baixados (inclui o pacote em andamento).
func baixado() -> int:
	var parcial := 0
	if http != null and not atual.is_empty() and not conferindo:
		parcial = max(http.get_downloaded_bytes(), 0)
	elif conferindo and not atual.is_empty():
		parcial = int(atual["tamanho"])
	return feitos_bytes + parcial


func progresso() -> float:
	return clampf(float(baixado()) / float(max(total_bytes, 1)), 0.0, 1.0)


func texto_status() -> String:
	if completo:
		return ""
	if parado:
		return "Download do resto do mundo pausado (sem internet). Tentando de novo..."
	return "Baixando o resto do mundo: %d%% (%s de %s)" % [int(progresso() * 100.0), tamanho_txt(baixado()), tamanho_txt(total_bytes)]


static func tamanho_txt(bytes: int) -> String:
	if bytes >= 1024 * 1024 * 1024:
		return "%.2f GB" % (bytes / 1073741824.0)
	return "%d MB" % int(bytes / 1048576.0)


func _proximo() -> void:
	if fila.is_empty():
		atual = {}
		completo = true
		DisplayServer.screen_set_keep_on(false)
		terminou.emit()
		return
	atual = fila[0]
	tentativa += 1
	parado = false
	if http == null:
		http = HTTPRequest.new()
		http.use_threads = true
		http.download_chunk_size = 1024 * 1024
		http.max_redirects = 10
		http.timeout = 0.0
		http.request_completed.connect(_ao_terminar_download)
		add_child(http)
	var parte := caminho(atual) + ".part"
	if FileAccess.file_exists(parte):
		DirAccess.remove_absolute(parte)
	http.download_file = parte
	var url := String(atual.get("url", base_url + String(atual["arquivo"])))
	var err := http.request(url)
	if err != OK:
		_falhou("não consegui iniciar o download (erro %d)" % err)


func _ao_terminar_download(resultado: int, codigo: int, _cab: PackedStringArray, _corpo: PackedByteArray) -> void:
	if resultado != HTTPRequest.RESULT_SUCCESS or codigo != 200:
		_falhou("download falhou (resultado %d, HTTP %d)" % [resultado, codigo])
		return
	var parte := caminho(atual) + ".part"
	var f := FileAccess.open(parte, FileAccess.READ)
	var tam := f.get_length() if f != null else -1
	f = null
	if tam != int(atual["tamanho"]):
		_falhou("tamanho diferente do esperado (%d em vez de %d)" % [tam, int(atual["tamanho"])])
		return
	conferindo = true
	thread_hash = Thread.new()
	thread_hash.start(_sha256.bind(parte))


func _sha256(arquivo: String) -> void:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var f := FileAccess.open(arquivo, FileAccess.READ)
	while f != null and f.get_position() < f.get_length():
		ctx.update(f.get_buffer(BLOCO_HASH))
	var hex := ctx.finish().hex_encode() if f != null else ""
	call_deferred("_ao_conferir", hex)


func _ao_conferir(hex: String) -> void:
	thread_hash.wait_to_finish()
	thread_hash = null
	conferindo = false
	var parte := caminho(atual) + ".part"
	if hex != String(atual["sha256"]):
		DirAccess.remove_absolute(parte)
		_falhou("o pacote chegou corrompido (SHA-256 não confere)")
		return
	var final := caminho(atual)
	if FileAccess.file_exists(final):
		DirAccess.remove_absolute(final)
	DirAccess.rename_absolute(parte, final)
	var ok := FileAccess.open(final + ".ok", FileAccess.WRITE)
	ok.store_string(hex)
	ok = null
	if not ProjectSettings.load_resource_pack(final, true):
		_falhou("não consegui abrir o pacote %s" % atual["arquivo"])
		return
	feitos_bytes += int(atual["tamanho"])
	var p := atual
	fila.pop_front()
	atual = {}
	tentativa = 0
	pacote_pronto.emit(p)
	_proximo()


func _falhou(motivo: String) -> void:
	push_warning("Conteúdo: " + motivo)
	if tentativa < TENTATIVAS:
		await get_tree().create_timer(3.0).timeout
		_proximo()
		return
	tentativa = 0
	if em_segundo_plano:
		# Jogando: não interrompe nada; espera a internet voltar e tenta de novo.
		parado = true
		await get_tree().create_timer(ESPERA_FUNDO).timeout
		_proximo()
		return
	atual = {}
	falhou.emit(motivo)


func _exit_tree() -> void:
	if thread_hash != null:
		thread_hash.wait_to_finish()


## Recomeça depois de uma falha em primeiro plano (botão "Tentar de novo").
func retomar() -> void:
	tentativa = 0
	_proximo()
