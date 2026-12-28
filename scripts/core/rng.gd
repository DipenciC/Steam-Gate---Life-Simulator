class_name GameRNG
extends RefCounted

# Small deterministic random number generator (xorshift32).
# Its state is a single 32-bit number, so it saves and loads cleanly in JSON.
# Method names avoid randf()/randi_range(), which are Godot built-ins.

var state: int = 0x9E3779B9


func _init(seed_value: int = 12345) -> void:
	set_seed(seed_value)


# Set a new game seed. The seed is mixed first so that nearby seeds give very
# different first numbers (plain xorshift32 does not do this).
func set_seed(seed_value: int) -> void:
	var s: int = (seed_value ^ 0x9E3779B9) & 0xFFFFFFFF
	s = ((s ^ (s >> 16)) * 0x45d9f3b) & 0xFFFFFFFF
	s = ((s ^ (s >> 16)) * 0x45d9f3b) & 0xFFFFFFFF
	s = (s ^ (s >> 16)) & 0xFFFFFFFF
	set_state(s)
	for i in 4:
		next_u32()


# Set a raw state, for loading a saved game exactly.
func set_state(raw: int) -> void:
	state = raw & 0xFFFFFFFF
	if state == 0:
		state = 0x9E3779B9


func next_u32() -> int:
	var x: int = state
	x ^= (x << 13) & 0xFFFFFFFF
	x ^= x >> 17
	x ^= (x << 5) & 0xFFFFFFFF
	state = x & 0xFFFFFFFF
	return state


func next_float() -> float:
	return float(next_u32()) / 4294967296.0


func next_int(a: int, b: int) -> int:
	if b <= a:
		return a
	var r: int = a + int(next_float() * float(b - a + 1))
	return clampi(r, a, b)


func pick(arr: Array):
	return arr[next_int(0, arr.size() - 1)]


func weighted_pick(entries: Array, weight_key: String = "weight") -> Dictionary:
	var total := 0.0
	for e in entries:
		total += maxf(float(e.get(weight_key, 1)), 0.01)
	var r := next_float() * total
	for e in entries:
		r -= maxf(float(e.get(weight_key, 1)), 0.01)
		if r <= 0.0:
			return e
	return entries[entries.size() - 1]
