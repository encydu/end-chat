extends RefCounted




const EXTENSIONS: = ["png", "jpg", "jpeg", "webp"]
const MAX_BYTES: = 32 * 1024 * 1024
const MAX_PIXELS: = 64000000
const MAX_SIDE: = 4096
const PREVIEW_SIDE: = 320
const HASH_LENGTH: = 32
static var _textures: Dictionary = {}
static var _previews: Dictionary = {}

static func directory() -> String:
	return UserPaths.directory("wallpaper-imports")

static func is_import(path: String) -> bool:
	if path.get_base_dir() != directory() or path.get_extension() != "png": return false
	var stem: = path.get_file().get_basename()
	if stem.length() <= HASH_LENGTH + 1 or stem[ - HASH_LENGTH - 1] != "_": return false
	return stem.right(HASH_LENGTH).is_valid_hex_number(false)

static func exists(path: String) -> bool:
	return is_import(path) and FileAccess.file_exists(path)

static func title_of(path: String) -> String:
	return path.get_file().get_basename().left( - HASH_LENGTH - 1) if is_import(path) else ""

static func entries() -> Array:
	var result: Array = []
	if not DirAccess.dir_exists_absolute(directory()): return result
	for filename in DirAccess.get_files_at(directory()):
		var path: = directory().path_join(filename)
		if exists(path): result.append({"path": path, "title": title_of(path)})
	return result



static func import_file(source: String) -> Dictionary:
	var extension: = source.get_extension().to_lower()
	if not EXTENSIONS.has(extension): return {"error": "format"}
	var file: = FileAccess.open(source, FileAccess.READ)
	if file == null: return {"error": "read"}
	var length: = file.get_length()
	if length > MAX_BYTES: return {"error": "size"}
	if length < 12: return {"error": "image"}
	var bytes: = file.get_buffer(length)
	file.close()
	if bytes.size() != length: return {"error": "read"}
	var digest: = HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(bytes)
	var hash_name: = digest.finish().hex_encode().left(HASH_LENGTH)
	for entry: Dictionary in entries():
		if str(entry.path).get_basename().ends_with("_" + hash_name):
			return {"path": entry.path, "duplicate": true}
	var image: = Image.new()
	var error: = ERR_FILE_UNRECOGNIZED
	match extension:
		"png":
			if bytes.slice(0, 8) != PackedByteArray([137, 80, 78, 71, 13, 10, 26, 10]): return {"error": "image"}
			error = image.load_png_from_buffer(bytes)
		"jpg", "jpeg":
			if bytes[0] != 255 or bytes[1] != 216: return {"error": "image"}
			error = image.load_jpg_from_buffer(bytes)
		"webp":
			if bytes.slice(0, 4).get_string_from_ascii() != "RIFF" or bytes.slice(8, 12).get_string_from_ascii() != "WEBP": return {"error": "image"}
			error = image.load_webp_from_buffer(bytes)
	if error != OK or image.is_empty(): return {"error": "image"}
	if image.get_width() * image.get_height() > MAX_PIXELS: return {"error": "dimensions"}
	_fit(image, MAX_SIDE)
	var title: = source.get_file().get_basename().validate_filename().strip_edges().left(48)
	if title.is_empty(): title = "Wallpaper"
	var destination: = directory().path_join(title + "_" + hash_name + ".png")
	if DirAccess.make_dir_recursive_absolute(directory()) != OK: return {"error": "write"}
	var temporary: = destination + ".tmp"
	if image.save_png(temporary) != OK:
		if FileAccess.file_exists(temporary): DirAccess.remove_absolute(temporary)
		return {"error": "write"}
	if DirAccess.rename_absolute(temporary, destination) != OK:
		DirAccess.remove_absolute(temporary)
		return {"error": "write"}
	return {"path": destination, "duplicate": false}



static func texture(path: String, preview: bool = false) -> Texture2D:
	if not exists(path):
		_textures.erase(path)
		_previews.erase(path)
		return null
	var cache: = _previews if preview else _textures
	if cache.has(path):
		var kept: Texture2D = cache[path]
		cache.erase(path)
		cache[path] = kept
		return kept
	var image: = Image.new()
	if image.load(path) != OK or image.is_empty(): return null
	_fit(image, PREVIEW_SIDE if preview else MAX_SIDE)
	image.generate_mipmaps()
	var loaded: = ImageTexture.create_from_image(image)
	cache[path] = loaded
	while cache.size() > (32 if preview else 2): cache.erase(cache.keys()[0])
	return loaded

static func remove(path: String) -> bool:
	if not is_import(path): return false
	if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK: return false
	_textures.erase(path)
	_previews.erase(path)
	return true

static func clear_cache() -> void :
	_textures.clear()
	_previews.clear()

static func _fit(image: Image, longest_side: int) -> void :
	var longest: = maxi(image.get_width(), image.get_height())
	if longest <= longest_side: return
	var ratio: = float(longest_side) / longest
	image.resize(maxi(1, roundi(image.get_width() * ratio)), maxi(1, roundi(image.get_height() * ratio)), Image.INTERPOLATE_LANCZOS)
