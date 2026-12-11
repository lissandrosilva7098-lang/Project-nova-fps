extends Control
## Tela de entrada do APK pequeno. Como nos jogos de mundo aberto no celular, a primeira
## abertura baixa só o pacote inicial (o que o começo do mundo usa) e já abre o jogo
## (res://main.tscn); o resto do conteúdo continua baixando em segundo plano, um pacote por
## vez, pelo nó BaixadorConteudo (delivery/baixador.gd), que confere o SHA-256 e monta
## cada pacote assim que chega. As regiões afastadas aparecem quando o download termina.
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
const CENA_JOGO := "res://main.tscn"

const Baixador := preload("res://delivery/baixador.gd")

var manifesto: Dictionary = {}
var iniciais: Array = []   # pacotes do começo do mundo que ainda faltam
var resto: Array = []      # pacotes que baixam em segundo plano
var baixador: Node
var bytes_iniciais := 0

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
	DirAccess.make_dir_recursive_absolute(Baixador.PASTA)
	_apagar_antigos()
	var pacotes: Array = manifesto["pacotes"]
	# manifesto antigo (sem pacote marcado "essencial"): tudo é baixado antes de entrar
	var tem_marca := false
	for p in pacotes:
		if bool((p as Dictionary).get("essencial", false)):
			tem_marca = true
	for p in pacotes:
		if Baixador.pronto(p):
			continue
		if not tem_marca or bool(p.get("essencial", false)):
			iniciais.append(p)
		else:
			resto.append(p)
	bytes_iniciais = 0
	for p in iniciais:
		bytes_iniciais += int(p["tamanho"])
	if iniciais.is_empty():
		_montar_e_abrir()
		return
	var livre := DirAccess.open("user://").get_space_left()
	var total_tudo := bytes_iniciais
	for p in resto:
		total_tudo += int(p["tamanho"])
	status.text = "Falta baixar o começo do jogo: %s." % _tamanho(bytes_iniciais)
	detalhe.text = "Use Wi-Fi. O resto do mundo (%s) baixa enquanto você joga. Espaço livre: %s." % [_tamanho(total_tudo - bytes_iniciais), _tamanho(livre)]
	if livre > 0 and livre < total_tudo + 256 * 1024 * 1024:
		detalhe.text = "Espaço livre insuficiente: o jogo completo precisa de %s e há %s. Libere espaço e abra de novo." % [_tamanho(total_tudo), _tamanho(livre)]
	botao.text = "Baixar e jogar (%s)" % _tamanho(bytes_iniciais)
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


func _apagar_antigos() -> void:
	var validos := {}
	for p in manifesto["pacotes"]:
		validos[String(p["arquivo"])] = true
		validos[String(p["arquivo"]) + ".ok"] = true
	var d := DirAccess.open(Baixador.PASTA)
	if d == null:
		return
	for nome in d.get_files():
		if not validos.has(nome):
			d.remove(nome)


## O baixador fica na raiz da árvore: sobrevive à troca de cena e segue com o resto.
func _criar_baixador() -> Node:
	var b: Node = get_tree().root.get_node_or_null("BaixadorConteudo")
	if b == null:
		b = Baixador.new()
		b.name = "BaixadorConteudo"
		get_tree().root.add_child(b)
	return b


func _ao_apertar() -> void:
	botao.visible = false
	DisplayServer.screen_set_keep_on(true)
	barra.visible = true
	if baixador != null:
		baixador.retomar()
		return
	baixador = _criar_baixador()
	baixador.pacote_pronto.connect(_ao_pacote_pronto)
	baixador.falhou.connect(_falhou)
	baixador.iniciar(iniciais + resto, String(manifesto["base_url"]))


func _process(_delta: float) -> void:
	if baixador == null or barra == null or not barra.visible:
		return
	var feito: int = min(baixador.baixado(), bytes_iniciais)
	barra.value = clampf(float(feito) / float(max(bytes_iniciais, 1)), 0.0, 1.0)
	status.text = "Baixando o começo do jogo..."
	detalhe.text = "%s de %s. O jogo abre quando esta parte terminar." % [_tamanho(feito), _tamanho(bytes_iniciais)]


func _ao_pacote_pronto(p: Dictionary) -> void:
	for q in iniciais:
		if String(q["arquivo"]) == String(p["arquivo"]):
			iniciais.erase(q)
			break
	if iniciais.is_empty() and barra.visible:
		barra.visible = false
		baixador.em_segundo_plano = true
		_montar_e_abrir()


func _falhou(motivo: String) -> void:
	_erro("Não consegui baixar o conteúdo: %s. Confira a internet e tente de novo; o que já foi baixado fica guardado." % motivo)
	botao.text = "Tentar de novo"
	botao.visible = true
	botao.grab_focus()


func _erro(texto: String) -> void:
	status.text = texto
	barra.visible = false
	DisplayServer.screen_set_keep_on(false)


## Monta o que já está no aparelho e abre o jogo; o que falta segue em segundo plano.
func _montar_e_abrir() -> void:
	status.text = "Abrindo o jogo..."
	detalhe.text = ""
	var falta: Array = []
	for p in manifesto["pacotes"]:
		if Baixador.pronto(p):
			if not ProjectSettings.load_resource_pack(Baixador.caminho(p), true):
				_erro("Não consegui abrir o pacote %s. Apague os dados do app e baixe de novo." % p["arquivo"])
				return
		else:
			falta.append(p)
	if not falta.is_empty() and baixador == null:
		baixador = _criar_baixador()
		baixador.em_segundo_plano = true
		baixador.iniciar(falta, String(manifesto["base_url"]))
	elif baixador != null:
		baixador.em_segundo_plano = true
	DisplayServer.screen_set_keep_on(false)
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
