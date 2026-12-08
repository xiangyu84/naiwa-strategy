## 角色捏脸配置的静态载体。
## 开始页写入，游戏场景读取；仅存放外观参数，不含玩法逻辑。
class_name CharacterConfig
extends Object

static var p1: Dictionary = {"skin": 0, "hair": 0, "eyes": 0, "outfit": 0, "body": 0, "hat": 0}
static var p2: Dictionary = {"skin": 2, "hair": 1, "eyes": 1, "outfit": 2, "body": 1, "hat": 1}

static var SKINS: Array[Color] = [
	Color(0.98, 0.85, 0.72), Color(0.89, 0.71, 0.55), Color(0.72, 0.50, 0.34),
	Color(0.95, 0.78, 0.60), Color(0.60, 0.40, 0.27), Color(0.42, 0.27, 0.18),
]
static var HAIRS: Array[Color] = [
	Color(0.12, 0.11, 0.13), Color(0.38, 0.24, 0.15), Color(0.88, 0.74, 0.38),
	Color(0.72, 0.24, 0.14), Color(0.90, 0.91, 0.93), Color(0.20, 0.28, 0.55),
]
static var EYES: Array[Color] = [
	Color(0.85, 0.55, 0.16), Color(0.20, 0.55, 0.82), Color(0.20, 0.68, 0.38), Color(0.52, 0.36, 0.68),
]
static var OUTFITS: Array[Color] = [
	Color(0.22, 0.62, 0.58), Color(0.78, 0.25, 0.24), Color(0.26, 0.40, 0.72),
	Color(0.24, 0.55, 0.28), Color(0.85, 0.67, 0.22), Color(0.90, 0.90, 0.88),
]

static var difficulty: int = 1
static var DIFFICULTIES: Array[String] = ["简单", "普通", "困难", "地狱", "专家", "大师"]
static var ENEMY_COUNT: Array[float] = [0.6, 1.0, 1.4, 1.8, 2.3, 3.0]
static var ENEMY_HP: Array[float] = [0.7, 1.0, 1.35, 1.7, 2.1, 2.7]
static var START_GOLD: Array[int] = [180, 120, 100, 80, 60, 40]
