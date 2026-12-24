class_name SmokeFan
extends Node3D
## Somebody in the crowd with a coloured smoke canister held up. It burns for a while, blows away from the road and fades,
## and is lit again later. Two or three on a level, no more: it is only there in the background.

const BURN := 9.0        # seconds
const LIFE := 6.5        # of one puff
const RATE := 9.0        # puffs a second
const HAND := Vector3(0.32, 2.12, 0.28)

var _smoke: SmokeTrail
var _tint: Color
var _wait: float
var _burn := 0.0
var _owed := 0.0
var _rng := RandomNumberGenerator.new()


## `number` sets each one off at a time of its own. `away`: the way the smoke blows, over the ground.
func _init(number: int, tint: Color, away: Vector2) -> void:
	_rng.seed = 90 + number
	_tint = tint
	_wait = 3.0 + number * 6.0
	var who: Array = []
	Crowd.add(who, Transform3D(), _rng, tint, false, 1.0, 0.0)
	who[0][2] = Color(who[0][2].r, 0.0, Crowd.SMOKE, 0.0)
	add_child(Crowd.node(Crowd.gather(who, true)))
	_smoke = SmokeTrail.new(int(RATE * LIFE) + 8, LIFE)
	_smoke.drift(Vector3(away.x * 0.75, 0.85, away.y * 0.75), 0.45, 2.7, 0.5)
	_smoke.top_level = true
	add_child(_smoke)


func update(delta: float) -> void:
	if _burn <= 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_burn = BURN
			_wait = _rng.randf_range(13.0, 22.0)
		return
	_burn -= delta
	_owed += delta * RATE
	while _owed >= 1.0:
		_owed -= 1.0
		if is_visible_in_tree():      # not while folded away
			_smoke.puff(global_transform * HAND, _tint)
