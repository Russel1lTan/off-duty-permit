extends RefCounted
const ENCOUNTER = "office_deadline"
const PLAYER = {"id":"worker", "name":"你 · 准时下班的愿望", "hp":24}
const ENEMY = {"id":"deadline_cabinet", "name":"催办柜 · 自动催办装置", "hp":30, "attack_power":7}
const ACTIONS = {
	"attack":{"name":"普通攻击 · 敲柜门", "damage":6},
	"skill":{"name":"特殊技能 · 据理力争", "damage":8},
	"item":{"name":"道具"}
}
const ENEMY_DAMAGE = 7
