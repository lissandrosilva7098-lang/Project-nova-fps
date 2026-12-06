class_name CaptureStorage
extends RefCounted
## Uma captura criada pelo jogo; não lê fotos do usuário nem pede acesso a elas.
const LOCAL_DIR := "user://Capturas"
const GALLERY_DIR := "Pictures/Project NOVA"


static func save(image: Image, filename: String) -> Dictionary:
	if image == null or image.is_empty() or not _valid_filename(filename):
		return {}
	if OS.has_feature("android"):
		var uri := _publish_android_image(image, filename)
		if not uri.is_empty():
			return {"location": "Galeria › Project NOVA", "uri": uri, "gallery": true}
	var path := save_local(image, filename)
	if path.is_empty():
		return {}
	return {"location": path, "uri": "", "gallery": false}


static func save_local(image: Image, filename: String, directory: String = LOCAL_DIR) -> String:
	if image == null or image.is_empty() or not _valid_filename(filename):
		return ""
	var folder := ProjectSettings.globalize_path(directory)
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return ""
	var path := directory.path_join(filename)
	if image.save_png(path) != OK:
		return ""
	return path


static func _valid_filename(filename: String) -> bool:
	return not filename.is_empty() and filename == filename.get_file() \
		and filename.ends_with(".png") and filename.is_valid_filename()


static func _publish_android_image(image: Image, filename: String) -> String:
	# Godot já fornece esta ponte no Android. A chamada dinâmica mantém o
	# mesmo script válido no editor, headless e nas exportações para desktop.
	if not Engine.has_singleton("AndroidRuntime") or not Engine.has_singleton("JavaClassWrapper"):
		return ""
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	var wrapper: Object = Engine.get_singleton("JavaClassWrapper")
	var version: Variant = wrapper.wrap("android.os.Build$VERSION")
	if version == null or int(version.SDK_INT) < 29:
		return ""
	var context: Variant = runtime.getApplicationContext()
	var content_values: Variant = wrapper.wrap("android.content.ContentValues")
	var media_images: Variant = wrapper.wrap("android.provider.MediaStore$Images$Media")
	if context == null or content_values == null or media_images == null:
		return ""
	var resolver: Variant = context.getContentResolver()
	var collection: Variant = media_images.getContentUri("external_primary")
	if resolver == null or collection == null:
		return ""
	var png := image.save_png_to_buffer()
	if png.is_empty():
		return ""
	# IS_PENDING deixa o arquivo fora da galeria até terminar a escrita.
	# O valor textual evita a ambiguidade entre put(String, Integer) e Long
	# na ponte JNI; ContentValues/MediaProvider convertem a coluna numérica.
	var pending: Variant = content_values.ContentValues()
	pending.put("_display_name", filename)
	pending.put("mime_type", "image/png")
	pending.put("relative_path", GALLERY_DIR)
	pending.put("is_pending", "1")
	var uri: Variant = resolver.insert(collection, pending)
	if uri == null:
		return ""
	var stream: Variant = resolver.openOutputStream(uri, "w")
	if stream == null:
		resolver.delete(uri, "", PackedStringArray())
		return ""
	stream.write(png)
	var java_failed := _java_failed(wrapper)
	stream.close()
	if java_failed or _java_failed(wrapper):
		resolver.delete(uri, "", PackedStringArray())
		return ""
	var descriptor: Variant = resolver.openFileDescriptor(uri, "r")
	var written := -1
	if descriptor != null:
		written = int(descriptor.getStatSize())
		descriptor.close()
	if written != png.size():
		resolver.delete(uri, "", PackedStringArray())
		return ""
	var published: Variant = content_values.ContentValues()
	published.put("is_pending", "0")
	if int(resolver.update(uri, published, "", PackedStringArray())) != 1:
		resolver.delete(uri, "", PackedStringArray())
		return ""
	return String(uri.toString())


static func _java_failed(wrapper: Object) -> bool:
	# A versão da ponte embutida depende do template Godot de exportação.
	# O tamanho do PNG ainda é conferido mesmo quando get_exception não existe.
	return wrapper.has_method(&"get_exception") and wrapper.call(&"get_exception") != null
