class_name OsWallpaper
extends RefCounted

const TextureProvider = preload("res://src/services/texture_provider.gd")
const DEFAULT_PATH: = "res://assets/ui/backgrounds/desktop.png"
const DESKTOP_PATH: = "res://assets/ui/desktop/aurora.svg"



static func texture(path: String) -> Texture2D:
	return load(DESKTOP_PATH) if path == DEFAULT_PATH else TextureProvider.load_texture(path)

static func apply(target: TextureRect, path: String) -> void :
	if path == DEFAULT_PATH:
		target.texture = load(DESKTOP_PATH)
	else:
		TextureProvider.apply_texture(target, path)
