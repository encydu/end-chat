extends RefCounted

const CustomWallpapers = preload("res://src/services/custom_wallpapers.gd")

static func texture_exists(path: String) -> bool:
	return CustomWallpapers.exists(path) if CustomWallpapers.is_import(path) else ResourceLoader.exists(path)




static func apply_texture(target: Object, path: String) -> bool:
	if target == null:
		return false
	var texture: = load_texture(path)
	if texture == null:
		return false
	target.texture = texture
	return true








const CACHE_LIMIT: = 64
static var _cache: Dictionary = {}

static func load_texture(path: String) -> Texture2D:
	var clean: = path.strip_edges()
	if clean.is_empty():
		return null

	if CustomWallpapers.is_import(clean):
		return CustomWallpapers.texture(clean)
	if _cache.has(clean):

		var kept: Texture2D = _cache[clean]
		_cache.erase(clean)
		_cache[clean] = kept
		return kept
	if not ResourceLoader.exists(clean):
		return null
	var texture: = load(clean) as Texture2D
	if texture == null:
		return null
	_cache[clean] = texture
	while _cache.size() > CACHE_LIMIT:
		_cache.erase(_cache.keys()[0])
	return texture





static func is_video(record: Dictionary) -> bool:
	return record.get("frames") is Array and not (record.get("frames") as Array).is_empty()

static func media_texture(record: Dictionary) -> Texture2D:
	if not is_video(record):
		return load_texture(str(record.get("path", "")))
	var key: = "video:" + str(record.get("id", record.get("path", "")))
	if _cache.has(key):
		return _cache[key]
	var frames: Array = record.frames
	var fps: = maxf(1.0, float(record.get("fps", 4)))
	var clip: = AnimatedTexture.new()
	clip.frames = mini(frames.size(), AnimatedTexture.MAX_FRAMES)
	var count: = 0
	for raw in frames:
		if count >= clip.frames: break
		var frame: = load_texture(str(raw))
		if frame == null: continue
		clip.set_frame_texture(count, frame)
		clip.set_frame_duration(count, 1.0 / fps)
		count += 1
	if count == 0:
		return null
	clip.frames = count
	_cache[key] = clip
	return clip


static func clear_cache() -> void :
	_cache.clear()
	CustomWallpapers.clear_cache()
