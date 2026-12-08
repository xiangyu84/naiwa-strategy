## 主控制器：昼夜状态机、双人资源账本、波次生成与 HUD。
## 实体生命周期由本节点统一管理，跨实体通信全部经由信号。
class_name GameManager
extends Node2D

enum Phase { DAY, NIGHT }

const GROUND_Y: float = 560.0
const P1_BASE_X: float = 190.0
const P2_BASE_X: float = 1090.0
const DAY_DURATION: float = 300.0
const NIGHT_DURATION: float = 26.0
const TOTAL_WAVES: int = 10
const COSTS: Dictionary = {
	Entity.Kind.FARMER: 20,
	Entity.Kind.SOLDIER: 45,
	Entity.Kind.ARCHER: 55,
	Entity.Kind.FARM: 60,
	Entity.Kind.WALL: 35,
	Entity.Kind.TOWER: 90,
}

var _phase: Phase = Phase.DAY
var _wave: int = 0
var _phase_timer: float = DAY_DURATION
var _gold: Array[int] = [120, 120]
var _bloodstone: Array[int] = [0, 0]
var _entities: Array[Entity] = []
var _bases: Array[Entity] = [null, null]
var _merchant_active: bool = false
var _game_over: bool = false
var _difficulty: int = 1

var _hud: Label = null
var _hint: Label = null
var _hud_layer: CanvasLayer = null
var _touch_buttons: Array[Button] = []
var _world: Node2D = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_difficulty = CharacterConfig.difficulty
	_gold = [CharacterConfig.START_GOLD[_difficulty], CharacterConfig.START_GOLD[_difficulty]]
	_world = Node2D.new()
	_world.name = "World"
	add_child(_world)
	_build_hud()
	_build_touch_controls()
	_create_bases()
	_start_day()

func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "HUD"
	add_child(_hud_layer)
	_hud = Label.new()
	_hud.position = Vector2(16, 12)
	_hud.add_theme_font_size_override("font_size", 20)
	_hud_layer.add_child(_hud)
	_hint = Label.new()
	_hint.position = Vector2(16, 690)
	_hint.add_theme_font_size_override("font_size", 16)
	_hud_layer.add_child(_hint)

func _build_touch_controls() -> void:
	var kinds: Array[Entity.Kind] = [
		Entity.Kind.FARMER, Entity.Kind.SOLDIER, Entity.Kind.ARCHER,
		Entity.Kind.FARM, Entity.Kind.WALL, Entity.Kind.TOWER,
	]
	var labels: Array[String] = ["农民 20", "士兵 45", "弓手 55/3石", "农田 60", "城墙 35", "箭塔 90/10石"]
	for p in range(2):
		for i in range(kinds.size()):
			var b: Button = Button.new()
			b.text = labels[i]
			b.size = Vector2(84, 48)
			var x: float = 16.0 + float(i % 3) * 90.0 if p == 0 else 992.0 + float(i % 3) * 90.0
			b.position = Vector2(x, 566.0 + float(i / 3) * 54.0)
			b.add_theme_font_size_override("font_size", 15)
			b.modulate = Color(1.0, 1.0, 1.0, 0.88)
			b.pressed.connect(_recruit.bind(p, kinds[i]))
			_hud_layer.add_child(b)
			_touch_buttons.append(b)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, GROUND_Y), Color(0.14, 0.20, 0.30))
	draw_rect(Rect2(0, GROUND_Y, 1280, 720 - GROUND_Y), Color(0.31, 0.27, 0.21))
	for i in range(0, 1280, 48):
		draw_rect(Rect2(float(i), GROUND_Y - 3.0, 24.0, 3.0), Color(0.33, 0.49, 0.29))

func _process(delta: float) -> void:
	if _game_over:
		return
	_phase_timer -= delta
	if _phase_timer <= 0.0:
		if _phase == Phase.DAY:
			_start_night()
		else:
			_start_day()
	_refresh_hud()

func _unhandled_input(event: InputEvent) -> void:
	if _game_over or _phase != Phase.DAY:
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1: _recruit(Entity.TEAM_P1, Entity.Kind.FARMER)
		KEY_2: _recruit(Entity.TEAM_P1, Entity.Kind.SOLDIER)
		KEY_3: _recruit(Entity.TEAM_P1, Entity.Kind.ARCHER)
		KEY_4: _recruit(Entity.TEAM_P1, Entity.Kind.FARM)
		KEY_5: _recruit(Entity.TEAM_P1, Entity.Kind.WALL)
		KEY_6: _recruit(Entity.TEAM_P1, Entity.Kind.TOWER)
		KEY_KP_1: _recruit(Entity.TEAM_P2, Entity.Kind.FARMER)
		KEY_KP_2: _recruit(Entity.TEAM_P2, Entity.Kind.SOLDIER)
		KEY_KP_3: _recruit(Entity.TEAM_P2, Entity.Kind.ARCHER)
		KEY_KP_4: _recruit(Entity.TEAM_P2, Entity.Kind.FARM)
		KEY_KP_5: _recruit(Entity.TEAM_P2, Entity.Kind.WALL)
		KEY_KP_6: _recruit(Entity.TEAM_P2, Entity.Kind.TOWER)

func _recruit(team: int, kind: Entity.Kind) -> void:
	var cost: int = COSTS[kind]
	var stone: int = 10 if kind == Entity.Kind.TOWER else (3 if kind == Entity.Kind.ARCHER else 0)
	if _gold[team] < cost or _bloodstone[team] < stone:
		return
	_gold[team] -= cost
	_bloodstone[team] -= stone
	var is_build: bool = kind == Entity.Kind.FARM or kind == Entity.Kind.WALL or kind == Entity.Kind.TOWER
	var x: float = P1_BASE_X - 60.0 if team == Entity.TEAM_P1 else P2_BASE_X + 60.0
	if not is_build:
		x = P1_BASE_X + 70.0 if team == Entity.TEAM_P1 else P2_BASE_X - 70.0
	_spawn(kind, team, Vector2(x, GROUND_Y - 14.0))

func _spawn(kind: Entity.Kind, team: int, pos: Vector2) -> Entity:
	var e: Entity = Entity.create(kind, team, pos)
	e.produced.connect(_on_produced)
	e.died.connect(_on_entity_died)
	if team != Entity.TEAM_ENEMY and not e.is_building:
		e.set_appearance(CharacterConfig.p1 if team == Entity.TEAM_P1 else CharacterConfig.p2)
	_world.add_child(e)
	_entities.append(e)
	return e

func _on_produced(team: int, amount: int) -> void:
	_gold[team] += amount

func _on_entity_died(entity: Entity) -> void:
	if entity.team == Entity.TEAM_ENEMY:
		_gold[Entity.TEAM_P1] += 8
		_gold[Entity.TEAM_P2] += 8
		_bloodstone[Entity.TEAM_P1] += 1
		_bloodstone[Entity.TEAM_P2] += 1
	_entities.erase(entity)
	if entity == _bases[Entity.TEAM_P1]:
		_end_game("P2 获胜！P1 基地被攻破")
	elif entity == _bases[Entity.TEAM_P2]:
		_end_game("P1 获胜！P2 基地被攻破")
	entity.queue_free()

func _create_bases() -> void:
	for team in range(2):
		var x: float = P1_BASE_X if team == Entity.TEAM_P1 else P2_BASE_X
		var base: Entity = _spawn(Entity.Kind.TOWER, team, Vector2(x, GROUND_Y - 30.0))
		base.max_hp = 600.0
		base.hp = 600.0
		_bases[team] = base

func _start_day() -> void:
	if _wave >= TOTAL_WAVES:
		_end_game("合作胜利！成功守住 %d 波" % TOTAL_WAVES)
		return
	_phase = Phase.DAY
	_phase_timer = DAY_DURATION
	_merchant_active = false
	_wave += 1
	_refresh_hud()

func _start_night() -> void:
	_phase = Phase.NIGHT
	_phase_timer = NIGHT_DURATION
	if _rng.randf() < 0.1 and _wave <= 10:
		_trigger_merchant()
	else:
		_spawn_invasion()
	_refresh_hud()

func _spawn_invasion() -> void:
	var count: int = int(float(3 + _wave * 2) * CharacterConfig.ENEMY_COUNT[_difficulty])
	for i in range(count):
		var kind: Entity.Kind = _pick_enemy_kind()
		var x: float = -40.0 if i % 2 == 0 else 1320.0
		var e: Entity = _spawn(kind, Entity.TEAM_ENEMY, Vector2(x, GROUND_Y - 14.0))
		e.max_hp *= CharacterConfig.ENEMY_HP[_difficulty]
		e.hp = e.max_hp

func _pick_enemy_kind() -> Entity.Kind:
	var pool: Array[Entity.Kind] = [Entity.Kind.GOBLIN]
	if _wave >= 2:
		pool.append(Entity.Kind.GHOST)
	if _wave >= 4:
		pool.append(Entity.Kind.HUMAN)
	if _wave >= 6:
		pool.append(Entity.Kind.VAMPIRE)
	if _wave >= 8:
		pool.append(Entity.Kind.GIANT)
	return pool[_rng.randi_range(0, pool.size() - 1)]

func _trigger_merchant() -> void:
	_merchant_active = true
	# 前 10 波仅提供绿/蓝品质补给：资源与一名普通士兵
	_gold[Entity.TEAM_P1] += 60
	_gold[Entity.TEAM_P2] += 60
	_bloodstone[Entity.TEAM_P1] += 3
	_bloodstone[Entity.TEAM_P2] += 3
	_spawn(Entity.Kind.SOLDIER, Entity.TEAM_P1, Vector2(P1_BASE_X + 70.0, GROUND_Y - 14.0))
	_spawn(Entity.Kind.SOLDIER, Entity.TEAM_P2, Vector2(P2_BASE_X - 70.0, GROUND_Y - 14.0))

func _refresh_hud() -> void:
	var phase_name: String = "白天" if _phase == Phase.DAY else "夜晚"
	var p1_hp: int = 0 if _bases[0] == null else int(maxf(_bases[0].hp, 0.0))
	var p2_hp: int = 0 if _bases[1] == null else int(maxf(_bases[1].hp, 0.0))
	var diff_name: String = CharacterConfig.DIFFICULTIES[_difficulty]
	var time_left: int = int(maxf(_phase_timer, 0.0))
	var time_text: String = "%02d:%02d" % [time_left / 60, time_left % 60]
	_hud.text = "第 %d/%d 波 | %s | %s %s\nP1 金币 %d  血石 %d  基地 %d\nP2 金币 %d  血石 %d  基地 %d" % [
		_wave, TOTAL_WAVES, diff_name, phase_name, time_text,
		_gold[0], _bloodstone[0], p1_hp,
		_gold[1], _bloodstone[1], p2_hp,
	]
	var event_text: String = "旅商到访：获得补给（前10波仅绿蓝品质）" if _merchant_active else ""
	if _phase == Phase.NIGHT and not _merchant_active:
		event_text = "入侵！剩余敌人 %d" % _count_enemies()
	_hint.text = "点击两侧按钮招募/建造（键盘 1-6 / 小键盘 1-6 同样可用）\n" + event_text
	for b in _touch_buttons:
		b.disabled = _phase != Phase.DAY or _game_over

func _count_enemies() -> int:
	var n: int = 0
	for e in _entities:
		if e.team == Entity.TEAM_ENEMY:
			n += 1
	return n

func _end_game(text: String) -> void:
	_game_over = true
	_hint.text = text
