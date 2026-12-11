extends Control
## Tela de entrada do APK pequeno: baixa o conteúdo pesado (modelos, texturas, áudio) na
## primeira abertura, confere o SHA-256 de cada pacote, monta os pacotes com
## ProjectSettings.load_resource_pack e só então abre o jogo (res://main.tscn).
##
## Os pacotes são zips sem compressão publicados no Releases do GitHub, cada um abaixo
## de 2 GB. A lista (com tamanho e SHA-256) vem em res://delivery/conteudo.json, gerado
## pelo workflow na hora de montar o APK. Pacotes já baixados e conferidos ficam em
## user://conteudo e não são baixados de novo; pacotes de versões antigas são apagados.
##
## Só vira a cena inicial no APK com a feature "conteudo_baixavel" (preset "Android Base");
## no editor e nos testes o jogo continua abrindo direto em res://main.tscn.
##
## Teste sem celular: godot --headless --main-pack base.zip -- --teste-conteudo=<pasta>
## monta os pacotes daquela pasta, carrega as amostras do manifesto e a cena do jogo.
## Com -- --baixar-sem-tocar o download começa sozinho (teste automático do download).

const MANIFESTO := "res://delivery/conteudo.json"
const PASTA := "user://conteudo"
const CENA_JOGO := "res://main.tscn"
const TENTATIVAS := 3
const BLOCO_HASH := 8 * 1024 * 1024

var manifesto: Dictionary = {}
var fila: Array = []
var atual: Dictionary = {}
var tentativa := 0
var baixados_bytes := 0
var total_fila := 0
var http: HTTPRequest
var thread_hash: Thread
var conferindo := false

var titulo: Label
var status: Label
var detalhe: Label
var barra: ProgressBar
var botao: Button


func _ready() -> void:
	_montar_tela()
	if not _ler_manifesto():
		_erro("Não achei a lista de conteúdo do jogo (conteudo.json). Reinstale o APK.")
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--teste-conteudo="):
			_testar(arg.split("=", true, 1)[1])
			return
	if (manifesto.get("pacotes", []) as Array).is_empty():
		_abrir_jogo()
		return
	DirAccess.make_dir_recursive_absolute(PASTA)
	_apagar_antigos()
	fila.clear()
	for p in manifesto["pacotes"]:
		if not _pacote_pronto(p):
			fila.append(p)
	if fila.is_empty():
		_montar_e_abrir()
		return
	total_fila = 0
	for p in fila:
		total_fila += int(p["tamanho"])
	var livre := DirAccess.open("user://").get_space_left()
	status.text = "Falta baixar o conteúdo do jogo: %s em %d pacote(s)." % [_tamanho(total_fila), fila.size()]
	detalhe.text = "Use Wi-Fi. Espaço livre no aparelho: %s. Depois disso o jogo abre sem internet." % _tamanho(livre)
	if livre > 0 and livre < total_fila + 256 * 1024 * 1024:
		detalhe.text = "Espaço livre insuficiente: precisa de %s e há %s. Libere espaço e abra de novo." % [_tamanho(total_fila), _tamanho(livre)]
	botao.text = "Baixar conteúdo (%s)" % _tamanho(total_fila)
	botao.visible = true
	botao.grab_focus()
	if "--baixar-sem-tocar" in OS.get_cmdline_user_args():
		_ao_apertar()  # usado só em teste automático do download


func _montar_tela() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0.06, 0.07, 0.1)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var caixa := VBoxContainer.new()
	caixa.custom_minimum_size = Vector2(1200, 0)
	caixa.add_theme_constant_override("separation", 28)
	centro.add_child(caixa)
	titulo = _rotulo(caixa, "RPG Isekai", 72)
	status = _rotulo(caixa, "Preparando...", 40)
	barra = ProgressBar.new()
	barra.custom_minimum_size = Vector2(1200, 48)
	barra.max_value = 1.0
	barra.step = 0.0001
	barra.visible = false
	caixa.add_child(barra)
	detalhe = _rotulo(caixa, "", 30)
	detalhe.modulate = Color(1, 1, 1, 0.75)
	botao = Button.new()
	botao.custom_minimum_size = Vector2(700, 110)
	botao.add_theme_font_size_override("font_size", 40)
	botao.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	botao.visible = false
	botao.pressed.connect(_ao_apertar)
	caixa.add_child(botao)


func _rotulo(pai: Node, texto: String, tamanho: int) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", tamanho)
	pai.add_child(l)
	return l


func _ler_manifesto() -> bool:
	if not FileAccess.file_exists(MANIFESTO):
		return false
	var dados = JSON.parse_string(FileAccess.get_file_as_string(MANIFESTO))
	if typeof(dados) != TYPE_DICTIONARY:
		return false
	manifesto = dados
	return true


func _caminho(p: Dictionary) -> String:
	return PASTA.path_join(String(p["arquivo"]))


func _pacote_pronto(p: Dictionary) -> bool:
	var arq := _caminho(p)
	if not FileAccess.file_exists(arq) or not FileAccess.file_exists(arq + ".ok"):
		return false
	var f := FileAccess.open(arq, FileAccess.READ)
	if f == null or f.get_length() != int(p["tamanho"]):
		return false
	return FileAccess.get_file_as_string(arq + ".ok").strip_edges() == String(p["sha256"])


func _apagar_antigos() -> void:
	var validos := {}
	for p in manifesto["pacotes"]:
		validos[String(p["arquivo"])] = true
		validos[String(p["arquivo"]) + ".ok"] = true
	var d := DirAccess.open(PASTA)
	if d == null:
		return
	for nome in d.get_files():
		if not validos.has(nome):
			d.remove(nome)


func _ao_apertar() -> void:
	botao.visible = false
	DisplayServer.screen_set_keep_on(true)
	barra.visible = true
	_proximo()


func _proximo() -> void:
	if fila.is_empty():
		_montar_e_abrir()
		return
	atual = fila[0]
	tentativa += 1
	if http == null:
		http = HTTPRequest.new()
		http.use_threads = true
		http.download_chunk_size = 1024 * 1024
		http.max_redirects = 10
		http.timeout = 0.0
		http.request_completed.connect(_ao_terminar_download)
		add_child(http)
	var parte := _caminho(atual) + ".part"
	if FileAccess.file_exists(parte):
		DirAccess.remove_absolute(parte)
	http.download_file = parte
	var url := String(atual.get("url", String(manifesto["base_url"]) + String(atual["arquivo"])))
	var err := http.request(url)
	if err != OK:
		_falhou("não consegui iniciar o download (erro %d)" % err)


func _process(_delta: float) -> void:
	if http == null or atual.is_empty() or conferindo:
		return
	var feito: int = baixados_bytes + max(http.get_downloaded_bytes(), 0)
	barra.value = clampf(float(feito) / float(max(total_fila, 1)), 0.0, 1.0)
	var n: int = (manifesto["pacotes"] as Array).find(atual) + 1
	status.text = "Baixando pacote %d de %d..." % [n, manifesto["pacotes"].size()]
	detalhe.text = "%s de %s. Deixe o jogo aberto até terminar." % [_tamanho(feito), _tamanho(total_fila)]


func _ao_terminar_download(resultado: int, codigo: int, _cab: PackedStringArray, _corpo: PackedByteArray) -> void:
	if resultado != HTTPRequest.RESULT_SUCCESS or codigo != 200:
		_falhou("download falhou (resultado %d, HTTP %d)" % [resultado, codigo])
		return
	var parte := _caminho(atual) + ".part"
	var f := FileAccess.open(parte, FileAccess.READ)
	var tam := f.get_length() if f != null else -1
	f = null
	if tam != int(atual["tamanho"]):
		_falhou("tamanho diferente do esperado (%d em vez de %d)" % [tam, int(atual["tamanho"])])
		return
	conferindo = true
	status.text = "Conferindo o pacote baixado..."
	thread_hash = Thread.new()
	thread_hash.start(_sha256.bind(parte))


func _sha256(caminho: String) -> void:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var f := FileAccess.open(caminho, FileAccess.READ)
	while f != null and f.get_position() < f.get_length():
		ctx.update(f.get_buffer(BLOCO_HASH))
	var hex := ctx.finish().hex_encode() if f != null else ""
	call_deferred("_ao_conferir", hex)


func _ao_conferir(hex: String) -> void:
	thread_hash.wait_to_finish()
	thread_hash = null
	conferindo = false
	var parte := _caminho(atual) + ".part"
	if hex != String(atual["sha256"]):
		DirAccess.remove_absolute(parte)
		_falhou("o pacote chegou corrompido (SHA-256 não confere)")
		return
	var final := _caminho(atual)
	if FileAccess.file_exists(final):
		DirAccess.remove_absolute(final)
	DirAccess.rename_absolute(parte, final)
	var ok := FileAccess.open(final + ".ok", FileAccess.WRITE)
	ok.store_string(hex)
	ok = null
	baixados_bytes += int(atual["tamanho"])
	fila.pop_front()
	atual = {}
	tentativa = 0
	_proximo()


func _falhou(motivo: String) -> void:
	push_warning("Conteúdo: " + motivo)
	if tentativa < TENTATIVAS:
		detalhe.text = "Tentando de novo (%s)..." % motivo
		await get_tree().create_timer(3.0).timeout
		_proximo()
		return
	tentativa = 0
	atual = {}
	_erro("Não consegui baixar o conteúdo: %s. Confira a internet e tente de novo; o que já foi baixado fica guardado." % motivo)
	botao.text = "Tentar de novo"
	botao.visible = true
	botao.grab_focus()


func _erro(texto: String) -> void:
	status.text = texto
	barra.visible = false
	DisplayServer.screen_set_keep_on(false)


func _montar_e_abrir() -> void:
	status.text = "Abrindo o jogo..."
	barra.visible = false
	detalhe.text = ""
	DisplayServer.screen_set_keep_on(false)
	for p in manifesto["pacotes"]:
		if not ProjectSettings.load_resource_pack(_caminho(p), true):
			_erro("Não consegui abrir o pacote %s. Apague os dados do app e baixe de novo." % p["arquivo"])
			return
	_abrir_jogo()


func _abrir_jogo() -> void:
	get_tree().call_deferred("change_scene_to_file", CENA_JOGO)


func _tamanho(bytes: int) -> String:
	if bytes >= 1024 * 1024 * 1024:
		return "%.2f GB" % (bytes / 1073741824.0)
	return "%d MB" % int(bytes / 1048576.0)


## Teste de fumaça (CI): monta os pacotes de uma pasta e confere que o conteúdo carrega.
func _testar(pasta: String) -> void:
	var falhas := 0
	for p in manifesto["pacotes"]:
		var arq := pasta.path_join(String(p["arquivo"]))
		var f := FileAccess.open(arq, FileAccess.READ)
		if f == null or f.get_length() != int(p["tamanho"]):
			print("TESTE_CONTEUDO FALHA: pacote ausente ou com tamanho errado: ", arq)
			falhas += 1
			continue
		f = null
		var hex := FileAccess.get_sha256(arq)
		if hex != String(p["sha256"]):
			print("TESTE_CONTEUDO FALHA: SHA-256 não confere: ", arq)
			falhas += 1
		if not ProjectSettings.load_resource_pack(arq, true):
			print("TESTE_CONTEUDO FALHA: load_resource_pack recusou ", arq)
			falhas += 1
	var antes := 0
	for amostra in manifesto.get("amostras", []):
		var r = load(String(amostra))
		if r == null:
			print("TESTE_CONTEUDO FALHA: não carregou ", amostra)
			falhas += 1
		else:
			antes += 1
	print("TESTE_CONTEUDO: %d amostras carregaram" % antes)
	var cena = load(CENA_JOGO)
	if cena == null:
		print("TESTE_CONTEUDO FALHA: cena do jogo não carregou")
		get_tree().quit(1)
		return
	get_tree().root.add_child.call_deferred(cena.instantiate())
	for i in 600:
		await get_tree().process_frame
	print("TESTE_CONTEUDO: cena do jogo rodou 600 quadros; falhas: %d" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)
