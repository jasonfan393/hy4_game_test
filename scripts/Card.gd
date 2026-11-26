extends Control
class_name Card

# Card artwork: "Public Domain Playing Cards" by Austin Gabriel (CC0 1.0).
# Downscaled PNGs live in res://assets/cards/. See LICENSE-CC0.txt there.

const SUIT_NAMES := ["spades", "hearts", "diamonds", "clubs"]
const RANK_NAMES := {11: "J", 12: "Q", 13: "K", 14: "A"}
const BACK_PATH := "res://assets/cards/back_blue.png"

static var back_texture: Texture2D = null
static var face_cache: Dictionary = {}

var suit: int = 0
var rank: int = 2
var face_down: bool = false

var face_rect: TextureRect = null
var back_rect: TextureRect = null


func setup(s: int, r: int, down: bool = false) -> void:
	suit = s
	rank = r
	face_down = down
	if face_rect == null:
		_build_rects()
	_apply_textures()


func set_face_up() -> void:
	face_down = false
	_apply_visibility()


func set_face_down(value: bool) -> void:
	face_down = value
	_apply_visibility()


func _ready() -> void:
	if face_rect == null:
		_build_rects()
		_apply_textures()


func _build_rects() -> void:
	face_rect = _make_rect()
	back_rect = _make_rect()
	add_child(face_rect)
	add_child(back_rect)


func _make_rect() -> TextureRect:
	var rect := TextureRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	return rect


func _texture_path(s: int, r: int) -> String:
	var rank_name: String = RANK_NAMES.get(r, str(r))
	return "res://assets/cards/%s_%s.png" % [SUIT_NAMES[s], rank_name]


func _apply_textures() -> void:
	var key := "%d_%d" % [suit, rank]
	if not face_cache.has(key):
		face_cache[key] = load(_texture_path(suit, rank)) as Texture2D
	if back_texture == null:
		back_texture = load(BACK_PATH) as Texture2D
	face_rect.texture = face_cache[key]
	back_rect.texture = back_texture
	_apply_visibility()


func _apply_visibility() -> void:
	if face_rect == null:
		return
	face_rect.visible = not face_down
	back_rect.visible = face_down
	queue_redraw()


func _draw() -> void:
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color(0, 0, 0, 0)
	shadow.set_corner_radius_all(5)
	shadow.shadow_color = Color(0, 0, 0, 0.45)
	shadow.shadow_size = 6
	shadow.shadow_offset = Vector2(1, 3)
	draw_style_box(shadow, Rect2(Vector2.ZERO, size))
