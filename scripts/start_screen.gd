## 开始页：双人角色捏脸与实时像素预览。
## 确认后写入 CharacterConfig 并切换到游戏场景。
class_name StartScreen
extends Control

static var ATTRS: Array[String] = ["skin", "hair", "eyes", "outfit", "body", "hat"]
static var ATTR_CN: Dictionary = {
	"skin": "肤色", "hair": "发色", "eyes": "瞳孔",
	"outfit": "服装", "body": "体型", "hat": "头饰",
}
static var LABELS: Dictionary = {
	"skin": ["暖白", "小麦", "古铜", "蜜色", "浅褐", "深褐"],
	"hair": ["墨黑", "栗棕", "亚麻金", "赤红", "雪银", "靛蓝"],
	"eyes": ["琥珀", "湖蓝", "翠绿", "灰紫"],
	"outfit": ["青衫", "朱红", "靛蓝", "墨绿", "鎏金", "素白"],
	"body": ["纤细", "标准", "壮硕"],
	"hat": ["无", "草帽", "头盔", "王冠"],
}

var _buttons: Dictionary = {}
var _configs: Array[Dictionary] = []
var _difficulty: int = 1
var _diff_button: Button = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_configs = [CharacterConfig.p1.duplicate(), CharacterConfig.p2.duplicate()]
	var title: Label = Label.new()
	title.text = "双人生存家园 · 角色捏脸"
	title.position = Vector2(430, 20)
	title.add_theme_font_size_override("font_size", 32)
	add_child(title)
	for p in range(2):
		var name_label: Label = Label.new()
		name_label.text = "玩家 %d" % (p + 1)
		name_label.position = Vector2(60 + p * 620, 70)
		name_label.add_theme_font_size_override("font_size", 24)
		add_child(name_label)
		for i in range(ATTRS.size()):
			var attr: String = ATTRS[i]
			var b: Button = Button.new()
			b.position = Vector2(60 + p * 620, 300 + i * 44)
			b.size = Vector2(520, 38)
			b.add_theme_font_size_override("font_size", 18)
			b.pressed.connect(_cycle.bind(p, attr))
			add_child(b)
			_buttons["%d_%s" % [p, attr]] = b
	_difficulty = CharacterConfig.difficulty
	_diff_button = Button.new()
	_diff_button.position = Vector2(540, 566)
	_diff_button.size = Vector2(200, 42)
	_diff_button.add_theme_font_size_override("font_size", 20)
	_diff_button.pressed.connect(_cycle_difficulty)
	add_child(_diff_button)
	_refresh_difficulty()
	var start: Button = Button.new()
	start.text = "开始游戏"
	start.position = Vector2(540, 618)
	start.size = Vector2(200, 56)
	start.add_theme_font_size_override("font_size", 24)
	start.pressed.connect(_on_start)
	add_child(start)
	_refresh_buttons()

func _cycle(p: int, attr: String) -> void:
	var cfg: Dictionary = _configs[p]
	var options: Array = LABELS[attr]
	var idx: int = (int(cfg[attr]) + 1) % options.size()
	cfg[attr] = idx
	_refresh_buttons()
	queue_redraw()

func _refresh_buttons() -> void:
	for p in range(2):
		for attr in ATTRS:
			var b: Button = _buttons["%d_%s" % [p, attr]] as Button
			b.text = "%s: %s" % [ATTR_CN[attr], LABELS[attr][int(_configs[p][attr])]]

func _cycle_difficulty() -> void:
	_difficulty = (_difficulty + 1) % CharacterConfig.DIFFICULTIES.size()
	_refresh_difficulty()

func _refresh_difficulty() -> void:
	_diff_button.text = "难度: %s" % CharacterConfig.DIFFICULTIES[_difficulty]

func _on_start() -> void:
	CharacterConfig.p1 = _configs[0].duplicate()
	CharacterConfig.p2 = _configs[1].duplicate()
	CharacterConfig.difficulty = _difficulty
	get_tree().change_scene_to_file("res://Main.tscn")

func _draw() -> void:
	_draw_character(Vector2(320, 190), _configs[0] if _configs.size() > 0 else CharacterConfig.p1)
	_draw_character(Vector2(960, 190), _configs[1] if _configs.size() > 1 else CharacterConfig.p2)

func _draw_character(center: Vector2, cfg: Dictionary) -> void:
	var skin: Color = CharacterConfig.SKINS[int(cfg["skin"])]
	var hair: Color = CharacterConfig.HAIRS[int(cfg["hair"])]
	var eyes: Color = CharacterConfig.EYES[int(cfg["eyes"])]
	var outfit: Color = CharacterConfig.OUTFITS[int(cfg["outfit"])]
	var body_w: float = 60.0 + float(cfg["body"]) * 10.0
	var top: float = center.y - 10.0
	draw_rect(Rect2(center.x - body_w * 0.5, top, body_w, 84.0), outfit)
	draw_rect(Rect2(center.x - body_w * 0.5, top + 84.0, 18.0, 46.0), skin)
	draw_rect(Rect2(center.x + body_w * 0.5 - 18.0, top + 84.0, 18.0, 46.0), skin)
	draw_rect(Rect2(center.x - 50.0, top - 62.0, 100.0, 66.0), skin)
	draw_rect(Rect2(center.x - 54.0, top - 70.0, 108.0, 18.0), hair)
	draw_rect(Rect2(center.x - 30.0, top - 36.0, 16.0, 16.0), eyes)
	draw_rect(Rect2(center.x + 14.0, top - 36.0, 16.0, 16.0), eyes)
	match int(cfg["hat"]):
		1: draw_rect(Rect2(center.x - 60.0, top - 84.0, 120.0, 14.0), Color(0.78, 0.62, 0.30))
		2: draw_rect(Rect2(center.x - 56.0, top - 86.0, 112.0, 18.0), Color(0.62, 0.66, 0.70))
		3: draw_rect(Rect2(center.x - 46.0, top - 96.0, 92.0, 22.0), Color(0.92, 0.76, 0.20))
