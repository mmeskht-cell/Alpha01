extends Node
## One shop-local clock for both window plates. It never reads the session.
const FRONT = preload("res://assets/art/rx35/counter.png")
const WORK = preload("res://assets/art/rx35/workroom.png")
const PANES = preload("res://assets/art/rx35/window_masks.png")
const GLASS = preload("res://src/presentation/b3_rx35_glass.gdshader")
const COUNTER = preload("res://src/presentation/b3_rx35_counter_plane.gdshader")
const LOOK_TRAVEL := 356.0
const LOOK_SECONDS := 0.23
const PUBLIC_PHASES := ["DAY_PREP", "OPEN_IDLE", "CUSTOMER_ENTER", "CUSTOMER_ACTIVE",
	"CUSTOMER_EXIT", "CLOSE_SETTLE", "EVENING_WORK"]

var gaze := 0.0
var _target := 0.0
var _tween: Tween
var _rear: TextureRect
var _portrait: TextureRect
var _counter: TextureRect
var _workspace: TextureRect
var _portrait_home := Vector2.ZERO
var _portrait_requested := false
var _rear_home := Vector2.ZERO
var _move_article: Callable
var _plane: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _remaining := 0.0
var _elapsed := 0.0
var _duration := 0.0
var _since_pause := 180.0
var _effect := 0
var _direction := 1
var _count := 0
var _profiles: Array[Vector3] = []
var _phase := ""
var _light := 0.0
var _covered := true
var _reduced := false
var _workshop := false
var _recent: Array[String] = []
var _last_kind := 0
var _last_outline := -1

func _ready() -> void:
	_rng.randomize()
	_schedule()

func mount_room(rear: TextureRect, portrait: TextureRect, counter: TextureRect, evening: bool) -> void:
	if not is_instance_valid(rear) or not is_instance_valid(counter):
		return
	if rear != _rear:
		_rear = rear
		_rear_home = rear.position
		_counter = counter
		rear.texture = WORK if evening else FRONT
		var rear_material := _pane_material(evening)
		rear_material.set_shader_parameter("separate_counter", not evening)
		rear.material = rear_material
		_plane = null
		counter.visible = not evening
		if not evening:
			counter.texture = FRONT
			_plane = ShaderMaterial.new()
			_plane.shader = COUNTER
			counter.material = _plane
	if portrait != _portrait:
		_portrait = portrait
		_portrait_requested = is_instance_valid(portrait) and portrait.visible
		if _portrait_requested: _portrait_home = portrait.position
	_apply_gaze(gaze)

func sync_portrait_visibility(wanted: bool) -> void:
	_portrait_requested = wanted
	_apply_portrait(-2.0*roundf(LOOK_TRAVEL*0.5*gaze))

func mount_workspace(workspace: TextureRect) -> void:
	_workspace = workspace
	if is_instance_valid(workspace):
		workspace.texture = WORK
		workspace.material = _pane_material(true)

func _pane_material(workshop: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = GLASS
	material.set_shader_parameter("panes", PANES)
	material.set_shader_parameter("workshop", workshop)
	return material

func present(phase: String, covered: bool, reduced: bool, workshop: bool, on_counter: bool) -> void:
	if _workshop != workshop:
		if _effect != 0:
			_stop_effect()
		_workshop = workshop
	_phase = phase
	match phase:
		"DAY_PREP", "OPEN_IDLE", "CUSTOMER_ENTER", "CUSTOMER_ACTIVE", "CUSTOMER_EXIT": _light = 0.0
		"CLOSE_SETTLE": _light = 1.0
		"EVENING_WORK": _light = 2.0
	_covered = covered
	if _reduced != reduced:
		_reduced = reduced
		_stop_effect()
		if reduced and is_instance_valid(_tween):
			_tween.kill()
			_apply_gaze(_target)
	if is_instance_valid(_plane):
		_plane.set_shader_parameter("mat_visible", on_counter)
	_paint_window()

func look(down: bool, reduced: bool, move_article: Callable) -> void:
	_move_article = move_article
	var destination := 1.0 if down else 0.0
	if is_equal_approx(destination, _target) and not reduced:
		return
	_target = destination
	if is_instance_valid(_tween):
		_tween.kill()
	if reduced or is_equal_approx(gaze, _target):
		_apply_gaze(_target)
		return
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(_apply_gaze, gaze, _target, LOOK_SECONDS)

func _apply_gaze(value: float) -> void:
	gaze = value
	# The original back edge is at source row 235. The counter shader and
	# cropped rear meet at that same row after this exact pixel displacement.
	var rise := roundf(LOOK_TRAVEL*0.5*value) if is_instance_valid(_plane) else 0.0
	if is_instance_valid(_rear):
		_rear.position = _rear_home-Vector2(0.0,2.0*rise)
	_apply_portrait(-2.0*rise)
	if is_instance_valid(_plane):
		_plane.set_shader_parameter("rise",rise)
		_plane.set_shader_parameter("gaze",value)
	if _move_article.is_valid():
		_move_article.call(value)
	_paint_window()

func _apply_portrait(offset: float) -> void:
	if not is_instance_valid(_portrait): return
	_portrait.position = _portrait_home+Vector2(0,offset)
	_portrait.visible = _portrait_requested and gaze<0.97
	var tint := _portrait.self_modulate
	tint.a = 1.0-smoothstep(0.62,0.97,gaze)
	_portrait.self_modulate = tint

func _process(delta: float) -> void:
	if _covered or _reduced or not get_window().has_focus():
		return
	if _phase not in PUBLIC_PHASES:
		return
	# The front pane is completely off frame near the end of the downward look.
	if not _workshop and gaze >= 0.88:
		return
	_since_pause += delta
	if _effect == 0:
		_remaining -= delta
		if _remaining > 0.0:
			return
		_choose_effect()
	else:
		_elapsed += delta
		if _elapsed >= _duration:
			_stop_effect()
	_paint_window()

func _schedule() -> void:
	_remaining = _rng.randf_range(30.0, 95.0)
	if _rng.randf() < 0.25:
		_remaining += _rng.randf_range(40.0, 110.0)

func _stop_effect() -> void:
	_effect = 0
	_schedule()

func _choose_effect() -> void:
	for _attempt in range(9):
		var roll := _rng.randf()
		var kind := 1 if roll < 0.49 else (2 if roll < 0.73 else (3 if roll < 0.83 else 4))
		if kind == _last_kind or (kind == 3 and _since_pause < 180.0):
			continue
		var outline := _rng.randi_range(0, 3)
		if kind != 4 and outline == _last_outline:
			continue
		var direction := -1 if _rng.randf() < 0.5 else 1
		var depth := _rng.randi_range(0, 2)
		var speed := _rng.randi_range(0, 2)
		var count := _rng.randi_range(2, 3) if kind == 2 else 1
		var key := str([kind, outline, direction, depth, speed, count])
		if key in _recent:
			continue
		_recent.append(key)
		if _recent.size() > 6:
			_recent.pop_front()
		_last_kind = kind
		if kind != 4:
			_last_outline = outline
		_direction = direction
		_count = count
		_elapsed = 0.0
		_effect = kind
		_duration = (2.6 + float(speed) * 0.92) if kind == 4 else (3.1 + float(speed) * 1.15)
		if kind == 2:
			_duration += 1.55
		elif kind == 3:
			_since_pause = 0.0
			_duration += _rng.randf_range(0.6, 1.4)
		_profiles.clear()
		var delay := 0.0
		for i in range(_count):
			var height := (26.0 + float(depth) * 4.0 + _rng.randf_range(-3.0, 3.0))
			if _workshop:
				height *= 0.78
			var width := 5.0 + float((outline + i) % 4) + _rng.randf_range(-0.5, 0.5)
			_profiles.append(Vector3(delay, width, height))
			delay += _rng.randf_range(0.45, 0.75)
		return
	_schedule()

func _paint_window() -> void:
	var material: ShaderMaterial
	if is_instance_valid(_workspace) and _workspace.is_visible_in_tree():
		material = _workspace.material as ShaderMaterial
	elif is_instance_valid(_rear):
		material = _rear.material as ShaderMaterial
	if not is_instance_valid(material) or material.shader != GLASS:
		return
	material.set_shader_parameter("light_step", _light)
	var effect := _effect if _phase in PUBLIC_PHASES and not _covered and not _reduced else 0
	material.set_shader_parameter("effect", effect)
	if effect == 0:
		return
	var left := 36.0 if _workshop else 49.0
	var right := 256.0 if _workshop else 132.0
	var baseline := 73.0 if _workshop else 167.0
	var profiles: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	for i in range(_count):
		var profile := _profiles[i]
		var travel := (_elapsed - profile.x) / maxf(_duration - (1.5 if effect == 2 else 0.0), 1.0)
		if effect == 3:
			var hold := 0.18
			travel = clampf(travel, 0.0, 0.42) + maxf(0.0, travel - 0.42 - hold)
			travel /= 1.0 - hold
		if travel < 0.0 or travel > 1.0:
			continue
		var x := lerpf(left - 21.0, right + 21.0, travel if _direction > 0 else 1.0 - travel)
		if effect == 4:
			profiles[i] = Vector4(roundf(x), baseline - 11.0, 16.0, 9.0)
		else:
			profiles[i] = Vector4(roundf(x), baseline + (i % 2) * 3.0, profile.z, profile.y * _direction)
	material.set_shader_parameter("figure_a", profiles[0])
	material.set_shader_parameter("figure_b", profiles[1])
	material.set_shader_parameter("figure_c", profiles[2])
