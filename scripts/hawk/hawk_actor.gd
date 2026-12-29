extends Control
## 150J Official Hawk actor: one hawk with a color, an expression and a small
## set of lightweight animations (transform-only, no extra textures per frame).
##
## Usage:
##   var hawk := HawkActor.new()
##   hawk.color_idx = 0
##   hawk.auto_idle = true           # gentle breathing + blinking (menus)
##   hawk.reduced_motion = false     # true = instant expression swaps only
##   add_child(hawk)
##   hawk.react_wrong()              # angry, stays until corrected
##   hawk.correct_mistake()          # happy, short positive hop, then neutral
##   hawk.react_correct()            # happy, short pop, then neutral
##   hawk.celebrate(true)            # looping victory hop
##
## The actor prefers the optimized game textures in res://assets/hawk/game/
## (256 px) or res://assets/hawk/hd/ (512 px, set use_hd = true). If a texture
## is missing it falls back to the vector HawkArt renderer, so the library
## still works before the build script has run.

const HawkPalette := preload("res://scripts/hawk/hawk_palette.gd")
const HawkArt := preload("res://scripts/hawk/hawk_art.gd")

const GAME_DIR := "res://assets/hawk/game/"
const HD_DIR := "res://assets/hawk/hd/"

const EXPR_NEUTRAL := "neutral"
const EXPR_HAPPY := "happy"
const EXPR_ANGRY := "angry"
const EXPR_CELEBRATING := "celebrating"

## Animation ids (see docs/HAWK_ASSET_LIBRARY.md).
const ANIM_IDLE := "idle_breathing"
const ANIM_BLINK := "blink"
const ANIM_SELECT := "selection"
const ANIM_CORRECT := "correct_placement"
const ANIM_ANGRY := "angry_reaction"
const ANIM_CORRECTION := "mistake_correction"
const ANIM_VICTORY := "victory_celebration"

const DURATIONS := {
	ANIM_SELECT: 0.24,
	ANIM_CORRECT: 0.55,
	ANIM_ANGRY: 0.55,
	ANIM_CORRECTION: 0.85,
}
const HAPPY_HOLD := 0.35   # extra time the happy face stays after react_correct

signal animation_finished(anim: String)

var color_idx: int = 0:
	set(v):
		color_idx = posmod(v, HawkPalette.ORDER.size())
		_tex = null
		_tex_key = ""
		queue_redraw()

var expression: String = EXPR_NEUTRAL:
	set(v):
		var e: String = v if HawkPalette.EXPRESSIONS.has(v) else EXPR_NEUTRAL
		if e == expression:
			return
		expression = e
		queue_redraw()

var auto_idle: bool = false:          # breathing + blinking (menus, guides)
	set(v):
		auto_idle = v
		_update_processing()
var reduced_motion: bool = false:     # accessibility: instant swaps, no shake/hop
	set(v):
		reduced_motion = v
		if v:
			_anim = ""
			_anim_t = 0.0
			_celebrating = false
		_apply_transform_identity()
		_update_processing()
var force_vector: bool = false        # draw with HawkArt (crisp at any size)
var use_hd: bool = false:             # 512 px textures instead of 256 px
	set(v):
		use_hd = v
		_tex = null
		_tex_key = ""
		queue_redraw()

var _tex: Texture2D = null
var _tex_key: String = ""
var _anim: String = ""
var _anim_t: float = 0.0
var _anim_dur: float = 0.0
var _anim_then_neutral: bool = false
var _anim_then_hold: float = 0.0
var _celebrating: bool = false
var _idle_t: float = 0.0
var _blink_t: float = -1.0
var _blink_next: float = 2.2
var _selected: bool = false
var _body_offset := Vector2.ZERO
var _body_scale := Vector2.ONE
var _body_rot: float = 0.0
var _blink_amount: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	resized.connect(queue_redraw)
	_update_processing()


# ------------------------------------------------------------------ public API

## True while the angry face is shown (persistent until corrected or removed).
func is_angry() -> bool:
	return expression == EXPR_ANGRY


## Immediate expression change with no animation (for bulk updates / restores).
func set_expression_instant(expr: String) -> void:
	_anim = ""
	_anim_t = 0.0
	_anim_then_neutral = false
	_celebrating = false
	expression = expr
	_reset_pose()
	_update_processing()


## Wrong hawk: immediately angry, one short frustration animation, then the
## angry face stays until the mistake is corrected or removed. Never changes
## the hawk's color.
func react_wrong() -> void:
	_cancel_timers()
	expression = EXPR_ANGRY
	if reduced_motion:
		_reset_pose()
		return
	_start_anim(ANIM_ANGRY, 0.0)
	_update_processing()


## Correct placement: happy face with a quick positive pop, then neutral.
func react_correct(hold_extra: float = 0.0) -> void:
	_cancel_timers()
	if reduced_motion:
		expression = EXPR_NEUTRAL
		return
	expression = EXPR_HAPPY
	_anim_then_neutral = true
	_anim_then_hold = hold_extra
	_start_anim(ANIM_CORRECT, 0.0)
	_update_processing()


## Mistake corrected: happy face with a short positive hop, then neutral.
func correct_mistake() -> void:
	_cancel_timers()
	if reduced_motion:
		expression = EXPR_NEUTRAL
		return
	expression = EXPR_HAPPY
	_anim_then_neutral = true
	_anim_then_hold = 0.0
	_start_anim(ANIM_CORRECTION, 0.0)
	_update_processing()


## Victory: celebrating loop (raised wings, hopping). Stops with celebrate(false).
## `phase` (seconds) offsets the bounce so a whole board of hawks can cheer in a wave.
func celebrate(on: bool = true, phase: float = 0.0) -> void:
	_cancel_timers()
	if on:
		# Reduced motion keeps the celebrating face but drops the bounce loop.
		expression = EXPR_CELEBRATING
		if not reduced_motion:
			_celebrating = true
			_anim_t = phase
		_update_processing()
	else:
		_celebrating = false
		if expression == EXPR_CELEBRATING:
			expression = EXPR_NEUTRAL
		_reset_pose()
		_update_processing()


## Selection pop when the player picks this hawk.
func play_selection() -> void:
	if reduced_motion:
		return
	_selected = true
	_start_anim(ANIM_SELECT, 0.0)
	_update_processing()


## Current animation id, or "" when idle. Used by tests and the demo HUD.
func current_animation() -> String:
	if _celebrating:
		return ANIM_VICTORY
	if _anim != "":
		return _anim
	if auto_idle and not reduced_motion:
		if _blink_t >= 0.0:
			return ANIM_BLINK
		return ANIM_IDLE
	return ""


# ------------------------------------------------------------------ animation core

func _cancel_timers() -> void:
	_anim = ""
	_anim_t = 0.0
	_anim_then_neutral = false
	_anim_then_hold = 0.0
	_celebrating = false
	_blink_t = -1.0
	_blink_amount = 0.0
	_reset_pose()


func _start_anim(anim: String, hold: float) -> void:
	_anim = anim
	_anim_t = 0.0
	_anim_dur = float(DURATIONS.get(anim, 0.3)) + hold


func _reset_pose() -> void:
	_body_offset = Vector2.ZERO
	_body_scale = Vector2.ONE
	_body_rot = 0.0
	queue_redraw()


func _apply_transform_identity() -> void:
	_reset_pose()


func _update_processing() -> void:
	var need: bool = _anim != "" or _celebrating or (auto_idle and not reduced_motion)
	set_process(need)


func _process(delta: float) -> void:
	var dirty := false
	# One-shot animations.
	if _anim != "":
		_anim_t += delta
		var t: float = clampf(_anim_t / maxf(0.01, _anim_dur), 0.0, 1.0)
		_pose_for(_anim, t)
		dirty = true
		if _anim_t >= _anim_dur:
			var finished: String = _anim
			_anim = ""
			_anim_t = 0.0
			_reset_pose()
			if _anim_then_neutral:
				_anim_then_neutral = false
				_anim_then_hold = 0.0
				expression = EXPR_NEUTRAL
			animation_finished.emit(finished)
	# Victory loop.
	elif _celebrating:
		_anim_t += delta
		_pose_celebrate(_anim_t)
		dirty = true
	# Idle breathing and blinking.
	elif auto_idle and not reduced_motion:
		_idle_t += delta
		var breath: float = sin(_idle_t * TAU / 2.6)
		_body_scale = Vector2(1.0 - 0.008 * breath, 1.0 + 0.018 * breath)
		_body_offset = Vector2(0.0, -0.004 * breath * size.y)
		_body_rot = 0.0
		if _blink_t >= 0.0:
			_blink_t += delta
			var bt: float = 0.18
			if _blink_t >= bt:
				_blink_t = -1.0
				_blink_amount = 0.0
				_blink_next = _idle_t + 3.4 + fmod(float(color_idx) * 0.37, 1.6)
			else:
				var p: float = _blink_t / bt
				_blink_amount = 1.0 if p > 0.28 and p < 0.72 else 0.5
		elif _idle_t >= _blink_next:
			_blink_t = 0.0
			_blink_amount = 0.5
		dirty = true
	else:
		set_process(false)
	if dirty:
		queue_redraw()


func _pose_for(anim: String, t: float) -> void:
	var h: float = size.y
	match anim:
		ANIM_SELECT:
			# Quick squash and pop.
			var s: float = sin(t * PI)
			_body_scale = Vector2(1.0 + 0.10 * s, 1.0 + 0.10 * s - 0.06 * sin(t * TAU))
			_body_offset = Vector2.ZERO
			_body_rot = 0.0
		ANIM_CORRECT:
			# Happy hop with a small squash at take-off and landing.
			var hop: float = sin(t * PI)
			_body_offset = Vector2(0.0, -h * 0.075 * hop)
			_body_scale = Vector2(1.0 + 0.06 * hop, 1.0 - 0.035 * hop + 0.08 * hop)
			_body_rot = sin(t * TAU) * 0.04
		ANIM_ANGRY:
			# Short frustration shake: puff up, tremble, tilt forward.
			var k: float = (1.0 - t) * (1.0 - t)
			_body_offset = Vector2(sin(t * 42.0) * 7.0 * k * (h / 256.0), 0.0)
			_body_scale = Vector2(1.0 + 0.06 * k, 1.0 + 0.06 * k)
			_body_rot = -0.035 * k + sin(t * 30.0) * 0.03 * k
		ANIM_CORRECTION:
			# Two small happy hops.
			var hop2: float = absf(sin(t * PI * 2.0))
			_body_offset = Vector2(0.0, -h * 0.06 * hop2)
			_body_scale = Vector2(1.0 + 0.05 * hop2, 1.0 + 0.04 * hop2)
			_body_rot = sin(t * TAU * 2.0) * 0.05
		_:
			_reset_pose()


func _pose_celebrate(t: float) -> void:
	# Energetic bounce with a wobble: 0.8 s per bounce.
	var ph: float = t * TAU / 0.8
	var hop: float = absf(sin(ph * 0.5))
	_body_offset = Vector2(sin(ph) * size.x * 0.025, -size.y * 0.07 * hop)
	_body_scale = Vector2(1.0 + 0.04 * hop, 1.0 + 0.05 * hop)
	_body_rot = sin(ph) * 0.09


# ------------------------------------------------------------------ drawing

func _texture_for_current() -> Texture2D:
	if force_vector:
		return null
	var id: String = String(HawkPalette.ORDER[color_idx])
	var key: String = "%s_%s" % [id, expression]
	if _tex != null and _tex_key == key:
		return _tex
	_tex_key = key
	_tex = null
	var base: String = HD_DIR if use_hd else GAME_DIR
	var path: String = base + key + ".png"
	if ResourceLoader.exists(path):
		_tex = load(path)
	return _tex


func _draw() -> void:
	var pad: float = minf(size.x, size.y) * 0.03
	var rect := Rect2(pad, pad, size.x - pad * 2.0, size.y - pad * 2.0)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	# Apply the lightweight animation transform around the bottom center.
	# Draw in pivot-local coordinates so the art scales and hops in place.
	var pivot := Vector2(size.x * 0.5, size.y)
	var local := Rect2(rect.position - pivot, rect.size)
	draw_set_transform(pivot + _body_offset, _body_rot, _body_scale)
	var tex: Texture2D = _texture_for_current()
	if tex != null:
		draw_texture_rect(tex, local, false)
	else:
		HawkArt.draw(self, local, color_idx, expression)
	if _blink_amount > 0.0 and expression != EXPR_ANGRY:
		var blink_path: String = (HD_DIR if use_hd else GAME_DIR) + "blink_%s.png" % ("closed" if _blink_amount >= 0.99 else "half")
		if ResourceLoader.exists(blink_path):
			draw_texture_rect(load(blink_path), local, false)
		else:
			HawkArt.draw_blink(self, local, _blink_amount)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Offline frame posing (animation frame export, sheets, previews).
## `t` is normalised 0..1 across the animation (0..1 is one bounce for victory).
func pose_frame(anim: String, t: float) -> void:
	_cancel_timers()
	_blink_amount = 0.0
	t = clampf(t, 0.0, 1.0)
	match anim:
		ANIM_IDLE:
			expression = EXPR_NEUTRAL
			var breath: float = sin(t * TAU)
			_body_scale = Vector2(1.0 - 0.008 * breath, 1.0 + 0.018 * breath)
			_body_offset = Vector2(0.0, -0.004 * breath * size.y)
			_body_rot = 0.0
		ANIM_BLINK:
			expression = EXPR_NEUTRAL
			_blink_amount = 0.0 if (t < 0.2 or t > 0.8) else (0.5 if (t < 0.4 or t > 0.6) else 1.0)
		ANIM_VICTORY:
			expression = EXPR_CELEBRATING
			_pose_celebrate(t * 0.8)
		ANIM_CORRECT, ANIM_CORRECTION:
			expression = EXPR_HAPPY
			_pose_for(anim, t)
		ANIM_ANGRY:
			expression = EXPR_ANGRY
			_pose_for(anim, t)
		_:
			expression = EXPR_NEUTRAL
			_pose_for(ANIM_SELECT, t)
	queue_redraw()
