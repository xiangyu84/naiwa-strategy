## 战场实体：玩家单位、建筑与入侵者共用的数据驱动节点。
## 仅通过信号向上层通信，不访问父节点或全局状态。
class_name Entity
extends Node2D

enum Kind { FARMER, SOLDIER, ARCHER, FARM, WALL, TOWER, GOBLIN, GHOST, GIANT, VAMPIRE, HUMAN }

const TEAM_P1: int = 0
const TEAM_P2: int = 1
const TEAM_ENEMY: int = 2

## 实体产出资源。team 为队伍编号，amount 为产出量。
signal produced(team: int, amount: int)
## 实体死亡，携带自身引用供上层清理。
signal died(entity: Entity)

var kind: Kind = Kind.FARMER
var team: int = TEAM_P1
var max_hp: float = 40.0
var hp: float = 40.0
var damage: float = 2.0
var attack_interval: float = 1.0
var attack_range: float = 30.0
var speed: float = 30.0
var is_building: bool = false
var produce_gold: float = 0.0

var appearance: Dictionary = {}
var _body_color: Color = Color.WHITE
var _size: Vector2 = Vector2(16, 18)
var _attack_cd: float = 0.0
var _gold_acc: float = 0.0
var _dead: bool = false

static func create(p_kind: Kind, p_team: int, p_pos: Vector2) -> Entity:
	var e: Entity = Entity.new()
	e.kind = p_kind
	e.team = p_team
	e.position = p_pos
	e._configure()
	e.hp = e.max_hp
	e.add_to_group("entities")
	return e

func _configure() -> void:
	match kind:
		Kind.FARMER:
			max_hp = 40.0
			damage = 2.0
			speed = 30.0
			produce_gold = 3.0
			_body_color = Color(0.93, 0.82, 0.48)
			_size = Vector2(14, 18)
		Kind.SOLDIER:
			max_hp = 90.0
			damage = 14.0
			speed = 45.0
			attack_range = 30.0
			_body_color = Color(0.45, 0.63, 0.85)
			_size = Vector2(18, 22)
		Kind.ARCHER:
			max_hp = 55.0
			damage = 10.0
			speed = 35.0
			attack_range = 160.0
			attack_interval = 1.2
			_body_color = Color(0.42, 0.78, 0.45)
			_size = Vector2(16, 20)
		Kind.FARM:
			max_hp = 120.0
			produce_gold = 5.0
			is_building = true
			_body_color = Color(0.78, 0.65, 0.28)
			_size = Vector2(38, 20)
		Kind.WALL:
			max_hp = 300.0
			damage = 0.0
			is_building = true
			_body_color = Color(0.52, 0.54, 0.58)
			_size = Vector2(20, 48)
		Kind.TOWER:
			max_hp = 200.0
			damage = 18.0
			attack_range = 190.0
			attack_interval = 1.4
			is_building = true
			_body_color = Color(0.66, 0.68, 0.72)
			_size = Vector2(28, 52)
		Kind.GOBLIN:
			max_hp = 45.0
			damage = 8.0
			speed = 58.0
			attack_interval = 0.8
			_body_color = Color(0.38, 0.72, 0.35)
			_size = Vector2(16, 18)
		Kind.GHOST:
			max_hp = 60.0
			damage = 10.0
			speed = 72.0
			_body_color = Color(0.70, 0.90, 0.95, 0.75)
			_size = Vector2(16, 22)
		Kind.GIANT:
			max_hp = 320.0
			damage = 30.0
			speed = 22.0
			attack_interval = 1.8
			_body_color = Color(0.55, 0.42, 0.32)
			_size = Vector2(34, 44)
		Kind.VAMPIRE:
			max_hp = 110.0
			damage = 16.0
			speed = 52.0
			_body_color = Color(0.62, 0.16, 0.22)
			_size = Vector2(18, 24)
		Kind.HUMAN:
			max_hp = 100.0
			damage = 14.0
			speed = 46.0
			_body_color = Color(0.75, 0.28, 0.28)
			_size = Vector2(18, 22)

func _physics_process(delta: float) -> void:
	if _dead:
		return
	if produce_gold > 0.0:
		_gold_acc += produce_gold * delta
		if _gold_acc >= 1.0:
			var amount: int = int(_gold_acc)
			_gold_acc -= float(amount)
			produced.emit(team, amount)
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	if is_building:
		_try_attack(null)
		return
	var target: Entity = _find_target()
	if target == null:
		return
	var dist: float = global_position.distance_to(target.global_position)
	if dist > attack_range:
		global_position += (target.global_position - global_position).normalized() * speed * delta
	else:
		_try_attack(target)

func _try_attack(p_target: Entity) -> void:
	if _attack_cd > 0.0 or damage <= 0.0:
		return
	var target: Entity = p_target
	if target == null:
		target = _find_target()
	if target == null:
		return
	if global_position.distance_to(target.global_position) > attack_range:
		return
	_attack_cd = attack_interval
	target.take_damage(damage)
	if kind == Kind.VAMPIRE:
		hp = minf(hp + damage * 0.3, max_hp)
		queue_redraw()

func _find_target() -> Entity:
	var best: Entity = null
	var best_dist: float = 1.0e9
	for node in get_tree().get_nodes_in_group("entities"):
		var other: Entity = node as Entity
		if other == null or other == self or other._dead:
			continue
		if team == TEAM_ENEMY:
			if other.team == TEAM_ENEMY:
				continue
		elif other.team != TEAM_ENEMY:
			continue
		var d: float = global_position.distance_to(other.global_position)
		if d < best_dist:
			best_dist = d
			best = other
	return best

func take_damage(amount: float) -> void:
	if _dead:
		return
	hp -= amount
	queue_redraw()
	if hp <= 0.0:
		_dead = true
		died.emit(self)

func set_appearance(cfg: Dictionary) -> void:
	appearance = cfg.duplicate()
	queue_redraw()

func _draw() -> void:
	if not appearance.is_empty() and team != TEAM_ENEMY and not is_building:
		_draw_character()
		return
	var origin: Vector2 = -_size * 0.5
	draw_rect(Rect2(origin, _size), _body_color)
	draw_rect(Rect2(origin, _size), Color(0.05, 0.05, 0.08), false, 1.0)
	if hp < max_hp:
		var ratio: float = clampf(hp / max_hp, 0.0, 1.0)
		draw_rect(Rect2(origin.x, origin.y - 7.0, _size.x, 3.0), Color(0.12, 0.10, 0.12))
		draw_rect(Rect2(origin.x, origin.y - 7.0, _size.x * ratio, 3.0), Color(0.25, 0.85, 0.35))

func _draw_character() -> void:
	var skin: Color = CharacterConfig.SKINS[int(appearance["skin"])]
	var hair: Color = CharacterConfig.HAIRS[int(appearance["hair"])]
	var eyes: Color = CharacterConfig.EYES[int(appearance["eyes"])]
	var outfit: Color = CharacterConfig.OUTFITS[int(appearance["outfit"])]
	var bw: float = 14.0 + float(appearance["body"]) * 3.0
	draw_rect(Rect2(-bw * 0.5, -3.0, bw, 12.0), outfit)
	draw_rect(Rect2(-bw * 0.5, 9.0, 5.0, 9.0), skin)
	draw_rect(Rect2(bw * 0.5 - 5.0, 9.0, 5.0, 9.0), skin)
	draw_rect(Rect2(-9.0, -17.0, 18.0, 15.0), skin)
	draw_rect(Rect2(-10.0, -19.0, 20.0, 5.0), hair)
	draw_rect(Rect2(-5.0, -12.0, 3.0, 3.0), eyes)
	draw_rect(Rect2(2.0, -12.0, 3.0, 3.0), eyes)
	match int(appearance["hat"]):
		1: draw_rect(Rect2(-11.0, -22.0, 22.0, 3.0), Color(0.78, 0.62, 0.30))
		2: draw_rect(Rect2(-10.0, -23.0, 20.0, 5.0), Color(0.62, 0.66, 0.70))
		3: draw_rect(Rect2(-8.0, -25.0, 16.0, 5.0), Color(0.92, 0.76, 0.20))
	if hp < max_hp:
		var ratio: float = clampf(hp / max_hp, 0.0, 1.0)
		draw_rect(Rect2(-10.0, -29.0, 20.0, 3.0), Color(0.12, 0.10, 0.12))
		draw_rect(Rect2(-10.0, -29.0, 20.0 * ratio, 3.0), Color(0.25, 0.85, 0.35))
