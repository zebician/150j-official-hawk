extends RefCounted
## Original 150J Hawk artwork, drawn as vector shapes (no external images).
## Design space: 1024 x 1024, mapped uniformly into the target rect.
## Approved reference: assets/hawk/reference/hawkdoku_approved_reference.png
##
## Character traits (kept on every color and expression):
##   crimson (or variant color) feather crest and tail, royal blue (or variant)
##   wings, white chest and cheek feathers, short hooked golden beak with a dark
##   grey tip, expressive golden eyes, golden talons on the full-body mascot,
##   royal blue and gold 150J chest shield, bold cartoon outlines with a white
##   sticker edge, and a colorblind feather mark on every color.

const P := preload("res://scripts/hawk/hawk_palette.gd")

static var _word_font: FontVariation = null


static func _xf(rect: Rect2) -> Array:
	var s: float = minf(rect.size.x, rect.size.y) / 1024.0
	return [s, rect.position.x + (rect.size.x - 1024.0 * s) * 0.5, rect.position.y + (rect.size.y - 1024.0 * s) * 0.5]


static func _q(xf: Array, x: float, y: float) -> Vector2:
	return Vector2(xf[1] + x * xf[0], xf[2] + y * xf[0])


static func _vp(xf: Array, pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(Vector2(xf[1] + float(p[0]) * xf[0], xf[2] + float(p[1]) * xf[0]))
	return out


static func _poly(c: CanvasItem, xf: Array, pts: Array, fill: Color, outline: float = 0.0, halo: float = 0.0) -> void:
	if pts.size() < 3:
		return
	var v := _vp(xf, pts)
	if halo > 0.0 or outline > 0.0:
		var ring: PackedVector2Array = v.duplicate()
		ring.append(v[0])
		if halo > 0.0:
			c.draw_polyline(ring, P.HALO, (outline + halo * 2.0) * xf[0], true)
		if outline > 0.0:
			c.draw_polyline(ring, P.OUTLINE, outline * xf[0], true)
	if fill.a > 0.0:
		c.draw_colored_polygon(v, fill)


static func _line(c: CanvasItem, xf: Array, pts: Array, col: Color, width: float, closed: bool = false) -> void:
	var v := _vp(xf, pts)
	if closed:
		v.append(v[0])
	if v.size() >= 2:
		c.draw_polyline(v, col, width * xf[0], true)


static func _ell(cx: float, cy: float, rx: float, ry: float, rot: float = 0.0, n: int = 40) -> Array:
	var out: Array = []
	var cr := cos(rot)
	var sr := sin(rot)
	for i in n:
		var a := TAU * float(i) / float(n)
		var x := cos(a) * rx
		var y := sin(a) * ry
		out.append([cx + x * cr - y * sr, cy + x * sr + y * cr])
	return out


static func _disc(c: CanvasItem, xf: Array, cx: float, cy: float, r: float, fill: Color) -> void:
	c.draw_circle(_q(xf, cx, cy), r * xf[0], fill)


static func _ring(c: CanvasItem, xf: Array, cx: float, cy: float, r: float, col: Color, width: float, a0: float = 0.0, a1: float = TAU) -> void:
	c.draw_arc(_q(xf, cx, cy), r * xf[0], a0, a1, 44, col, width * xf[0], true)


static func _bez(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
	return p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)


## Rotates design-space points around a pivot by `ang` radians.
static func _rot(pts: Array, pivot: Vector2, ang: float) -> Array:
	if absf(ang) < 0.0001:
		return pts
	var cr := cos(ang)
	var sr := sin(ang)
	var out: Array = []
	for p in pts:
		var dx: float = float(p[0]) - pivot.x
		var dy: float = float(p[1]) - pivot.y
		out.append([pivot.x + dx * cr - dy * sr, pivot.y + dx * sr + dy * cr])
	return out


## Curved feather: base p0 -> tip p1 with a bend. Width tapers to a point.
static func _leaf_pts(p0: Vector2, p1: Vector2, bend: float, w0: float, w1: float, n: int = 16) -> Array:
	var d := p1 - p0
	if d.length() < 0.001:
		return []
	var nrm := Vector2(-d.y, d.x).normalized()
	var ctrl := (p0 + p1) * 0.5 + nrm * bend
	var left: Array = []
	var right: Array = []
	for i in n + 1:
		var t := float(i) / float(n)
		var p := _bez(p0, ctrl, p1, t)
		var tan := (p0.lerp(ctrl, t) - ctrl.lerp(p1, t)).normalized()
		if tan.length() < 0.001:
			tan = d.normalized()
		var nn := Vector2(-tan.y, tan.x)
		var prof: float = (1.0 - pow(t, 7.0)) * clampf(0.5 + t * 5.0, 0.5, 1.0)
		var w := (lerpf(w0, w1, t) * prof) * 0.5
		left.append([p.x + nn.x * w, p.y + nn.y * w])
		right.append([p.x - nn.x * w, p.y - nn.y * w])
	right.reverse()
	return left + right


static func _leaf(c: CanvasItem, xf: Array, p0: Vector2, p1: Vector2, bend: float, w0: float, w1: float, fill: Color, outline: float = 0.0, halo: float = 0.0) -> void:
	_poly(c, xf, _leaf_pts(p0, p1, bend, w0, w1), fill, outline, halo)


## Small curved highlight streak inside a feather/polygon.
static func _streak(c: CanvasItem, xf: Array, p0: Vector2, p1: Vector2, bend: float, w: float, col: Color, t0: float = 0.15, t1: float = 0.85) -> void:
	var d := p1 - p0
	if d.length() < 0.001:
		return
	var nrm := Vector2(-d.y, d.x).normalized()
	var ctrl := (p0 + p1) * 0.5 + nrm * bend
	var a := _bez(p0, ctrl, p1, t0)
	var b := _bez(p0, ctrl, p1, t1)
	_leaf(c, xf, a, b, bend * (t1 - t0), w, w * 0.25, col)


static func _star_pts(cx: float, cy: float, r: float, inner: float = 0.34) -> Array:
	var out: Array = []
	for i in 8:
		var a: float = TAU * float(i) / 8.0 - PI * 0.5
		var rr: float = r if i % 2 == 0 else r * inner
		out.append([cx + cos(a) * rr, cy + sin(a) * rr])
	return out


static func _sparkle(c: CanvasItem, xf: Array, cx: float, cy: float, r: float, col: Color) -> void:
	_poly(c, xf, _star_pts(cx, cy, r), col, 6.0, 8.0)


# ------------------------------------------------------------------ colorblind marks

static func draw_mark(c: CanvasItem, xf: Array, cx: float, cy: float, r: float, mark: String, col: Color, cutout: Color = Color.WHITE) -> void:
	var lw: float = maxf(5.0, r * 0.27)
	match mark:
		"circle":
			_ring(c, xf, cx, cy, r * 0.62, col, lw)
		"ring":
			_ring(c, xf, cx, cy, r * 0.66, col, lw)
			_disc(c, xf, cx, cy, r * 0.20, col)
		"triangle":
			_poly(c, xf, [[cx, cy - r * 0.70], [cx + r * 0.72, cy + r * 0.52], [cx - r * 0.72, cy + r * 0.52]], col)
		"diamond":
			_poly(c, xf, [[cx, cy - r * 0.78], [cx + r * 0.66, cy], [cx, cy + r * 0.78], [cx - r * 0.66, cy]], col)
		"square":
			_poly(c, xf, [[cx - r * 0.60, cy - r * 0.60], [cx + r * 0.60, cy - r * 0.60], [cx + r * 0.60, cy + r * 0.60], [cx - r * 0.60, cy + r * 0.60]], col)
		"chevron":
			_line(c, xf, [[cx - r * 0.70, cy + r * 0.10], [cx, cy - r * 0.55], [cx + r * 0.70, cy + r * 0.10]], col, lw * 1.25)
			_line(c, xf, [[cx - r * 0.55, cy + r * 0.62], [cx, cy + r * 0.18], [cx + r * 0.55, cy + r * 0.62]], col, lw)
		"cross":
			_poly(c, xf, [[cx - r * 0.22, cy - r * 0.74], [cx + r * 0.22, cy - r * 0.74], [cx + r * 0.22, cy + r * 0.74], [cx - r * 0.22, cy + r * 0.74]], col)
			_poly(c, xf, [[cx - r * 0.74, cy - r * 0.22], [cx + r * 0.74, cy - r * 0.22], [cx + r * 0.74, cy + r * 0.22], [cx - r * 0.74, cy + r * 0.22]], col)
		"star":
			_poly(c, xf, _star_pts(cx, cy, r * 0.86, 0.42), col)
		"crescent":
			_disc(c, xf, cx, cy, r * 0.62, col)
			_disc(c, xf, cx + r * 0.28, cy - r * 0.10, r * 0.52, cutout)
		"bars1":
			for i in 3:
				_line(c, xf, [[cx - r * 0.62, cy - r * 0.42 + i * r * 0.42], [cx + r * 0.62, cy - r * 0.42 + i * r * 0.42]], col, lw * 0.9)
		"bars2":
			for i in 3:
				_poly(c, xf, [[cx - r * 0.60 + i * r * 0.44, cy - r * 0.66], [cx - r * 0.40 + i * r * 0.44, cy - r * 0.66], [cx - r * 0.40 + i * r * 0.44, cy + r * 0.66], [cx - r * 0.60 + i * r * 0.44, cy + r * 0.66]], col)
		"dots":
			for o in [[-0.42, -0.38], [0.42, -0.38], [-0.42, 0.38], [0.42, 0.38], [0.0, 0.0]]:
				_disc(c, xf, cx + float(o[0]) * r, cy + float(o[1]) * r, r * 0.19, col)


static func _badge(c: CanvasItem, xf: Array, cx: float, cy: float, r: float, cols: Dictionary) -> void:
	var ink: Color = cols["ink"]
	var main: Color = cols["main"]
	var mark_col: Color
	if ink.get_luminance() > 0.6:
		# Light disc: dark mark tinted with the plumage color.
		mark_col = main.darkened(0.35) if main.get_luminance() > 0.55 else main.darkened(0.2)
		if mark_col.get_luminance() > 0.45:
			mark_col = P.OUTLINE
	else:
		# Dark disc: bright mark.
		mark_col = Color("FFFFFF")
	_disc(c, xf, cx, cy, r + 8.0, P.OUTLINE)
	_disc(c, xf, cx, cy, r + 4.0, P.GOLD)
	_disc(c, xf, cx, cy, r - 2.0, ink)
	draw_mark(c, xf, cx, cy, r * 0.78, String(cols["mark"]), mark_col, ink)


# ------------------------------------------------------------------ wings

static func _draw_wing_raised(c: CanvasItem, xf: Array, cols: Dictionary, side: String) -> void:
	var wing: Color = cols["wing"]
	var wd: Color = cols["wing_dark"]
	var wl: Color = cols["wing_light"]
	if side == "left":
		# Arm reaching up-left, then a spread fan of feathers.
		_leaf(c, xf, Vector2(380, 738), Vector2(184, 628), 14.0, 138.0, 86.0, wing, 14.0, 9.0)
		var tips: Array = [[44, 326], [22, 434], [40, 540], [88, 632], [160, 700]]
		for i in [0, 4, 3, 2, 1]:
			var tp := Vector2(float(tips[i][0]), float(tips[i][1]))
			_leaf(c, xf, Vector2(166, 606), tp, -24.0, 84.0, 26.0, wd if (i == 0 or i == 4) else wing, 14.0, 9.0)
		for i in [1, 2, 3]:
			var tp3 := Vector2(float(tips[i][0]), float(tips[i][1]))
			_streak(c, xf, Vector2(152, 600), tp3, -20.0, 16.0, wl, 0.15, 0.8)
		_poly(c, xf, _ell(172, 604, 54, 68, -0.32), wing, 0.0, 0.0)
	else:
		# Arm reaching up-right with a raised fist.
		_leaf(c, xf, Vector2(852, 730), Vector2(950, 574), -16.0, 134.0, 88.0, wing, 14.0, 9.0)
		var tips2: Array = [[1004, 294], [1010, 406], [986, 518], [934, 594], [876, 644]]
		for i in [0, 4, 3, 2, 1]:
			var tp2 := Vector2(float(tips2[i][0]), float(tips2[i][1]))
			_leaf(c, xf, Vector2(926, 506), tp2, 24.0, 80.0, 26.0, wd if (i == 0 or i == 4) else wing, 14.0, 9.0)
		for i in [1, 2, 3]:
			var tp4 := Vector2(float(tips2[i][0]), float(tips2[i][1]))
			_streak(c, xf, Vector2(932, 502), tp4, 20.0, 15.0, wl, 0.15, 0.8)
		_poly(c, xf, _ell(922, 498, 56, 70, 0.32), wing, 0.0, 0.0)
		# Fist.
		for k in 3:
			_leaf(c, xf, Vector2(888.0 + k * 24.0, 356.0), Vector2(878.0 + k * 28.0, 280.0), -4.0, 38.0, 26.0, wing, 13.0, 8.0)
		_leaf(c, xf, Vector2(884, 392), Vector2(830, 346), -8.0, 38.0, 26.0, wing, 13.0, 8.0)
		_poly(c, xf, _ell(922, 372, 64, 58, 0.35), wing, 14.0, 9.0)
		_streak(c, xf, Vector2(894, 360), Vector2(946, 400), 10.0, 16.0, wl, 0.1, 0.85)


static func _draw_wing_folded(c: CanvasItem, xf: Array, cols: Dictionary, side: String) -> void:
	var wing: Color = cols["wing"]
	var wd: Color = cols["wing_dark"]
	var wl: Color = cols["wing_light"]
	if side == "left":
		# Deep shadow feathers first, then the main feathers.
		_leaf(c, xf, Vector2(330, 744), Vector2(64, 836), -24.0, 124.0, 26.0, wd, 14.0, 9.0)
		_leaf(c, xf, Vector2(332, 774), Vector2(108, 956), -10.0, 116.0, 24.0, wd.lightened(0.06), 14.0, 9.0)
		_leaf(c, xf, Vector2(348, 790), Vector2(234, 1000), 4.0, 104.0, 22.0, wd, 14.0, 9.0)
		_leaf(c, xf, Vector2(326, 738), Vector2(116, 840), -22.0, 104.0, 20.0, wing, 14.0, 9.0)
		_leaf(c, xf, Vector2(324, 760), Vector2(164, 928), -10.0, 98.0, 20.0, wing, 14.0, 9.0)
		_leaf(c, xf, Vector2(338, 780), Vector2(262, 966), 2.0, 90.0, 18.0, wing, 14.0, 9.0)
		_streak(c, xf, Vector2(300, 744), Vector2(140, 832), -20.0, 20.0, wl, 0.08, 0.85)
		_streak(c, xf, Vector2(302, 772), Vector2(190, 900), -8.0, 18.0, wl, 0.08, 0.85)
		_streak(c, xf, Vector2(330, 800), Vector2(262, 920), 4.0, 13.0, wl, 0.1, 0.85)
		# Rounded shoulder cap blending into the neck.
		_poly(c, xf, _ell(370, 690, 96, 108, 0.30), wing, 14.0, 9.0)
		_streak(c, xf, Vector2(398, 652), Vector2(300, 678), -18.0, 30.0, wl, 0.1, 0.85)
	else:
		_leaf(c, xf, Vector2(884, 778), Vector2(988, 856), 10.0, 78.0, 22.0, wd, 14.0, 9.0)
		_leaf(c, xf, Vector2(888, 792), Vector2(962, 962), 6.0, 78.0, 22.0, wd.lightened(0.06), 14.0, 9.0)
		_leaf(c, xf, Vector2(876, 800), Vector2(838, 984), 0.0, 74.0, 20.0, wd, 14.0, 9.0)
		_leaf(c, xf, Vector2(880, 776), Vector2(958, 844), 8.0, 66.0, 18.0, wing, 14.0, 9.0)
		_leaf(c, xf, Vector2(880, 788), Vector2(914, 936), 4.0, 64.0, 18.0, wing, 14.0, 9.0)
		_leaf(c, xf, Vector2(870, 794), Vector2(848, 942), -2.0, 62.0, 18.0, wing, 14.0, 9.0)
		_poly(c, xf, _ell(884, 736, 74, 94, -0.28), wing, 14.0, 9.0)
		_streak(c, xf, Vector2(884, 698), Vector2(912, 782), 10.0, 16.0, wl, 0.1, 0.85)


static func _draw_wings(c: CanvasItem, xf: Array, cols: Dictionary, pose: String) -> void:
	if pose == "raised":
		_draw_wing_raised(c, xf, cols, "left")
		_draw_wing_raised(c, xf, cols, "right")
	else:
		_draw_wing_folded(c, xf, cols, "left")
		_draw_wing_folded(c, xf, cols, "right")
		if pose == "flared":
			# Extra raised hackle feathers when the hawk is cross.
			var wing: Color = cols["wing"]
			var wd: Color = cols["wing_dark"]
			var wl: Color = cols["wing_light"]
			_leaf(c, xf, Vector2(300, 660), Vector2(126, 586), 12.0, 78.0, 18.0, wing, 13.0, 9.0)
			_leaf(c, xf, Vector2(268, 744), Vector2(46, 706), -10.0, 76.0, 18.0, wd.lightened(0.06), 13.0, 9.0)
			_streak(c, xf, Vector2(280, 652), Vector2(156, 604), 10.0, 14.0, wl, 0.15, 0.85)
			_leaf(c, xf, Vector2(914, 676), Vector2(1008, 620), -10.0, 54.0, 16.0, wing, 13.0, 9.0)


# ------------------------------------------------------------------ crest, head, face

static func _crest(c: CanvasItem, xf: Array, cols: Dictionary, puff: float, back: bool) -> void:
	var main: Color = cols["main"]
	var dark: Color = cols["dark"]
	var light: Color = cols["light"]
	var accent: Color = cols["accent"]
	var k: float = 1.0 + puff * 0.15
	var up: float = -puff * 30.0
	if back:
		var bl: Array = [
			[Vector2(548, 232), Vector2(292, 40 + up), -44.0, 92.0 * k],
			[Vector2(536, 252), Vector2(118, 132 + up), -62.0, 102.0 * k],
			[Vector2(534, 292), Vector2(88, 286 + up * 0.7), -46.0, 104.0 * k],
			[Vector2(530, 344), Vector2(138, 426 + up * 0.4), -26.0, 96.0 * k],
			[Vector2(520, 396), Vector2(232, 506 + up * 0.15), -12.0, 80.0 * k],
		]
		for i in bl.size():
			var L: Array = bl[i]
			_leaf(c, xf, L[0], L[1], float(L[2]), float(L[3]), 22.0, dark.lightened(0.04), 14.0, 9.0)
		# Short inner feathers for volume.
		for i in bl.size():
			var L2: Array = bl[i]
			var tip: Vector2 = (L2[0] as Vector2).lerp(L2[1], 0.72)
			_leaf(c, xf, (L2[0] as Vector2) + Vector2(34, 10), tip + Vector2(34, 14), float(L2[2]) * 0.8, float(L2[3]) * 0.62, 16.0, dark.darkened(0.10), 0.0, 0.0)
		return
	# Front crest: big flame-like feathers swept up and back.
	var fl: Array = [
		[Vector2(554, 192), Vector2(326, 38 + up), -42.0, 88.0 * k],
		[Vector2(538, 222), Vector2(190, 116 + up * 0.9), -58.0, 94.0 * k],
		[Vector2(520, 262), Vector2(138, 264 + up * 0.6), -46.0, 94.0 * k],
		[Vector2(514, 310), Vector2(176, 396 + up * 0.35), -28.0, 82.0 * k],
		[Vector2(526, 346), Vector2(292, 470 + up * 0.15), -12.0, 58.0 * k],
	]
	for i in fl.size():
		var L: Array = fl[i]
		_leaf(c, xf, L[0], L[1], float(L[2]), float(L[3]), 24.0, main, 14.0, 9.0)
	# Shine streaks.
	_streak(c, xf, Vector2(456, 172), Vector2(292, 90 + up), -44.0, 22.0, light, 0.12, 0.82)
	_streak(c, xf, Vector2(440, 252), Vector2(226, 214 + up * 0.6), -48.0, 20.0, light, 0.12, 0.82)
	_streak(c, xf, Vector2(438, 338), Vector2(258, 394 + up * 0.3), -24.0, 18.0, light.darkened(0.05), 0.12, 0.82)
	# Royal blue accent streak inside the crest (brand trait of every hawk).
	_leaf(c, xf, Vector2(452, 228), Vector2(218, 176 + up * 0.6), -38.0, 46.0, 12.0, accent, 11.0, 6.0)
	_leaf(c, xf, Vector2(430, 218), Vector2(282, 188 + up * 0.6), -34.0, 17.0, 5.0, accent.lightened(0.4), 0.0, 0.0)
	# Forehead feathers sweeping back from the widow's peak (kept above the brow).
	_leaf(c, xf, Vector2(676, 212), Vector2(506, 146), -34.0, 58.0, 16.0, main, 14.0, 9.0)
	_leaf(c, xf, Vector2(648, 238), Vector2(512, 198), -30.0, 46.0, 12.0, main.darkened(0.04), 13.0, 8.0)
	_streak(c, xf, Vector2(632, 196), Vector2(532, 162), -30.0, 14.0, light, 0.15, 0.82)


static func _draw_head(c: CanvasItem, xf: Array, cols: Dictionary, expr: String) -> void:
	var main: Color = cols["main"]
	var dark: Color = cols["dark"]
	var is_angry: bool = expr == "angry"
	var is_happy: bool = expr == "happy"
	var is_cheer: bool = expr == "celebrating"
	var puff: float = 1.0 if is_angry else 0.0

	# 1. Back crest layer (behind the face).
	_crest(c, xf, cols, puff, true)

	# 2. White face and cheek feathers.
	_poly(c, xf, _ell(592, 438, 196, 162, -0.10), P.WHITE_FEATHER, 14.0, 9.0)
	# Soft feather shadows.
	_leaf(c, xf, Vector2(492, 508), Vector2(668, 580), 22.0, 44.0, 10.0, P.WHITE_SHADOW, 0.0, 0.0)
	_leaf(c, xf, Vector2(470, 420), Vector2(560, 302), 26.0, 46.0, 10.0, P.WHITE_SHADOW, 0.0, 0.0)
	# Cheek tufts sweeping back-left.
	_leaf(c, xf, Vector2(452, 466), Vector2(314, 478 + (8.0 if is_angry else 0.0)), 14.0, 62.0, 14.0, P.WHITE_FEATHER, 13.0, 8.0)
	_leaf(c, xf, Vector2(462, 512), Vector2(310, 548), 14.0, 60.0, 14.0, P.WHITE_FEATHER, 13.0, 8.0)
	_leaf(c, xf, Vector2(496, 554), Vector2(362, 598), 12.0, 52.0, 12.0, P.WHITE_FEATHER, 13.0, 8.0)
	_streak(c, xf, Vector2(428, 482), Vector2(334, 490), 12.0, 12.0, P.WHITE_SHADOW, 0.1, 0.85)
	_streak(c, xf, Vector2(440, 534), Vector2(338, 554), 12.0, 11.0, P.WHITE_SHADOW, 0.1, 0.85)

	# 3. Beak (short, hooked, golden with a dark grey tip).
	_draw_beak(c, xf, expr)

	# 4. Eye and brow ridge.
	_draw_eye(c, xf, cols, expr)

	# 5. Front crest over the forehead.
	_crest(c, xf, cols, puff, false)

	# 6. Expression extras.
	if is_angry:
		# Puffed crest anger marks (!) at the top-right.
		_leaf(c, xf, Vector2(806, 56), Vector2(864, 148), -6.0, 36.0, 26.0, P.ANGER, 11.0, 7.0)
		_leaf(c, xf, Vector2(874, 38), Vector2(922, 122), -6.0, 30.0, 22.0, P.ANGER, 11.0, 7.0)
		# Snarl tension lines by the eye.
		_line(c, xf, [[566, 424], [540, 442], [530, 470]], P.OUTLINE, 9.0)
	elif is_happy:
		_sparkle(c, xf, 906, 236, 34.0, P.GOLD_LIGHT)
		_sparkle(c, xf, 954, 310, 20.0, P.GOLD_LIGHT)
	elif is_cheer:
		_sparkle(c, xf, 852, 96, 48.0, P.GOLD_LIGHT)
		_sparkle(c, xf, 940, 200, 30.0, P.GOLD_LIGHT)
		_sparkle(c, xf, 432, 76, 38.0, P.GOLD_LIGHT)
		_sparkle(c, xf, 68, 760, 28.0, P.GOLD_LIGHT)


static func _draw_eye(c: CanvasItem, xf: Array, cols: Dictionary, expr: String) -> void:
	var is_angry: bool = expr == "angry"
	var is_happy: bool = expr == "happy"
	var is_cheer: bool = expr == "celebrating"
	var ex: float = 644.0
	var ey: float = 378.0
	var rx: float = 66.0
	var ry: float = 62.0
	if is_happy or is_cheer:
		rx = 70.0
		ry = 67.0
	if is_angry:
		# Narrowed, glaring eye opening.
		ry = 47.0
		ey = 392.0
	# Bold eye rim and white sclera.
	_poly(c, xf, _ell(ex, ey, rx + 4.0, ry + 4.0, -0.06), P.OUTLINE, 0.0, 0.0)
	_poly(c, xf, _ell(ex, ey, rx, ry, -0.06), Color("FFFFFF"), 0.0, 0.0)
	# Golden iris fills almost the whole eye.
	var ix: float = ex + (2.0 if not is_angry else 0.0)
	var iy: float = ey + (3.0 if not is_angry else 1.0)
	var irx: float = rx - 5.0
	var iry: float = ry - 3.0
	if is_angry:
		irx = rx - 10.0
		iry = ry - 2.0
	_poly(c, xf, _ell(ix, iy, irx, iry, 0.0), P.EYE_IRIS, 0.0, 0.0)
	_poly(c, xf, _ell(ix, iy + iry * 0.42, irx * 0.66, iry * 0.40, 0.0), P.EYE_IRIS_LIGHT, 0.0, 0.0)
	_ring(c, xf, ix, iy, (irx + iry) * 0.5 - 4.0, P.EYE_IRIS_DARK, 8.0)
	# Pupil.
	var px: float = ix + (7.0 if not is_angry else 3.0)
	var py: float = iy - (3.0 if not is_angry else 0.0)
	_poly(c, xf, _ell(px, py, 27.0 if not is_angry else 20.0, 34.0 if not is_angry else 28.0, 0.0), P.EYE_PUPIL, 0.0, 0.0)
	# Highlights: larger and brighter when happy or celebrating.
	var hl: float = 15.0 if not (is_happy or is_cheer) else 19.0
	_disc(c, xf, px - 15.0, py - 20.0, hl, Color("FFFFFF"))
	_disc(c, xf, px + 17.0, py + 18.0, hl * 0.42, Color(1, 1, 1, 0.9))
	if is_happy or is_cheer:
		_disc(c, xf, px + 19.0, py - 17.0, 7.5, Color("FFFFFF"))
	# Eyelids.
	if is_angry:
		# Heavy upper lid pressing the eye down toward the beak.
		_ring(c, xf, ex, ey, rx + 3.0, P.OUTLINE, 18.0, PI * 1.02, PI * 1.98)
		_line(c, xf, [[ex - rx + 8.0, ey + ry - 12.0], [ex, ey + ry + 2.0], [ex + rx - 8.0, ey + ry - 10.0]], P.OUTLINE, 11.0)
		_line(c, xf, [[ex - rx + 6.0, ey + ry - 26.0], [ex - 14.0, ey + ry - 16.0], [ex + 22.0, ey + ry - 18.0]], P.OUTLINE, 7.0)
	else:
		_ring(c, xf, ex, ey, rx + 3.0, P.OUTLINE, 14.0, PI * 1.12, PI * 1.88)
		_ring(c, xf, ex, ey, rx + 3.0, P.OUTLINE, 11.0, PI * 0.14, PI * 0.86)
		if is_happy or is_cheer:
			# Raised cheek / lower lid: bright smiling eye.
			_ring(c, xf, ex, ey + 5.0, rx - 12.0, P.OUTLINE, 13.0, PI * 0.22, PI * 0.78)
	# Brow ridge and feather eyebrow.
	if is_angry:
		_leaf(c, xf, Vector2(474, 282), Vector2(748, 338), 24.0, 62.0, 26.0, cols["main"].darkened(0.06), 14.0, 8.0)
		_leaf(c, xf, Vector2(490, 304), Vector2(760, 358), 22.0, 44.0, 18.0, P.OUTLINE, 0.0, 0.0)
		_streak(c, xf, Vector2(516, 284), Vector2(704, 324), 20.0, 10.0, cols["main"].darkened(0.1), 0.22, 0.64)
	elif is_happy or is_cheer:
		_leaf(c, xf, Vector2(500, 262), Vector2(742, 288), -20.0, 42.0, 18.0, P.OUTLINE, 0.0, 0.0)
		_leaf(c, xf, Vector2(530, 256), Vector2(700, 270), -20.0, 10.0, 5.0, cols["main"].darkened(0.1), 0.0, 0.0)
	else:
		_leaf(c, xf, Vector2(494, 296), Vector2(746, 332), -12.0, 46.0, 20.0, P.OUTLINE, 0.0, 0.0)
		_leaf(c, xf, Vector2(524, 292), Vector2(706, 312), -12.0, 10.0, 5.0, cols["main"].darkened(0.1), 0.0, 0.0)


static func _draw_beak(c: CanvasItem, xf: Array, expr: String) -> void:
	var is_angry: bool = expr == "angry"
	var is_happy: bool = expr == "happy"
	var is_cheer: bool = expr == "celebrating"
	var open_k: float = 0.0
	var rot_u: float = 0.0
	var rot_l: float = 0.0
	if is_happy:
		open_k = 0.60
		rot_u = -0.12
		rot_l = 0.50
	elif is_cheer:
		open_k = 0.86
		rot_u = -0.17
		rot_l = 0.68
	elif is_angry:
		open_k = 0.34
		rot_u = 0.06
		rot_l = 0.30
	var pu := Vector2(712, 402)
	var pl := Vector2(712, 434)
	# Open mouth interior (behind the mandibles).
	if open_k > 0.0:
		var mouth: Array = [[712, 410], [812, 434], [878, 462],
			[868, 486 + 112.0 * open_k], [820, 508 + 128.0 * open_k], [760, 512 + 112.0 * open_k], [712, 480 + 84.0 * open_k]]
		_poly(c, xf, mouth, P.MOUTH_DARK, 14.0, 8.0)
		if is_angry:
			# Sharp white corner feathers inside the snarl.
			_poly(c, xf, [[742, 424], [796, 444], [782, 470], [750, 452]], Color("F7F8FA"), 0.0, 0.0)
			_poly(c, xf, [[770, 500 + 20.0], [812, 492], [794, 476], [772, 482]], Color("F7F8FA"), 0.0, 0.0)
		else:
			var tongue: Array = [[722, 438], [792, 466 + 30.0 * open_k], [846, 484 + 62.0 * open_k],
				[820, 516 + 78.0 * open_k], [760, 512 + 68.0 * open_k], [722, 486 + 42.0 * open_k]]
			_poly(c, xf, tongue, P.TONGUE, 0.0, 0.0)
			_streak(c, xf, Vector2(736, 456), Vector2(820, 494 + 44.0 * open_k), 14.0, 12.0, P.TONGUE.lightened(0.28), 0.1, 0.9)
	# Lower mandible.
	var lower: Array = [[712, 418], [826, 442], [866, 456], [818, 492], [712, 472]]
	lower = _rot(lower, pl, rot_l)
	_poly(c, xf, lower, P.BEAK_ORANGE, 14.0, 8.0)
	var lower_hi: Array = _rot([[716, 424], [816, 446], [838, 454], [812, 470], [716, 454]], pl, rot_l)
	_poly(c, xf, lower_hi, P.BEAK_YELLOW, 0.0, 0.0)
	# Upper mandible: short, strong hook.
	var upper: Array = [[712, 346], [770, 318], [844, 328], [898, 388], [932, 484], [900, 478], [860, 446], [806, 428], [712, 420]]
	upper = _rot(upper, pu, rot_u)
	_poly(c, xf, upper, P.BEAK_YELLOW, 14.0, 8.0)
	var band: Array = _rot([[716, 396], [800, 408], [860, 438], [900, 480], [858, 452], [804, 432], [716, 424]], pu, rot_u)
	_poly(c, xf, band, P.BEAK_ORANGE, 0.0, 0.0)
	# Dark grey hooked tip.
	var tip: Array = _rot([[842, 352], [888, 378], [932, 484], [900, 480], [860, 440], [834, 398]], pu, rot_u)
	_poly(c, xf, tip, P.BEAK_TIP, 6.0, 0.0)
	var tip2: Array = _rot([[850, 366], [880, 384], [902, 436], [868, 406]], pu, rot_u)
	_poly(c, xf, tip2, P.BEAK_TIP_DARK, 0.0, 0.0)
	# Cere shine and nostril.
	_streak(c, xf, Vector2(734, 352), Vector2(822, 346 + 12.0), -8.0, 16.0, Color(1, 1, 1, 0.5), 0.0, 0.9)
	var nostril: Array = _rot(_ell(778, 358, 10.0, 6.5, 0.35), pu, rot_u)
	_poly(c, xf, nostril, P.BEAK_TIP_DARK, 0.0, 0.0)
	if is_angry:
		# Snarl crease at the beak corner.
		_line(c, xf, [[710, 392], [686, 404], [672, 430]], P.OUTLINE, 10.0)


# ------------------------------------------------------------------ chest, shield, tail

static func _draw_shield(c: CanvasItem, xf: Array, cols: Dictionary) -> void:
	# Gold outer shield with the V collar.
	var outer: Array = [[392, 574], [520, 644], [650, 690], [790, 644], [890, 572],
		[878, 806], [846, 886], [650, 1012], [456, 886], [420, 806]]
	_poly(c, xf, outer, P.GOLD, 15.0, 9.0)
	var inner: Array = [[422, 610], [528, 668], [650, 708], [776, 668], [860, 610],
		[850, 794], [822, 868], [650, 982], [482, 868], [450, 794]]
	_poly(c, xf, inner, P.SHIELD_BLUE, 9.0, 0.0)
	# Sheen and shade.
	_poly(c, xf, [[440, 624], [524, 672], [520, 786], [470, 792]], P.SHIELD_BLUE_LIGHT, 0.0, 0.0)
	_poly(c, xf, [[540, 922], [650, 970], [760, 922], [740, 902], [650, 946], [560, 902]], P.SHIELD_BLUE_DARK, 0.0, 0.0)
	_poly(c, xf, [[770, 672], [852, 618], [842, 790], [806, 860], [784, 762]], P.SHIELD_BLUE_DARK, 0.0, 0.0)
	# Gold inner trim line along the V.
	_line(c, xf, [[430, 626], [528, 676], [650, 716], [774, 676], [852, 622]], P.GOLD_LIGHT, 9.0)
	# "150J" wordmark (bold, slightly italic, white with a dark outline).
	if _word_font == null:
		var fv := FontVariation.new()
		fv.base_font = ThemeDB.fallback_font
		fv.variation_embolden = 0.55
		fv.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(-0.16, 1.0), Vector2.ZERO)
		_word_font = fv
	if _word_font != null and _word_font.base_font != null:
		var fs_px: int = maxi(8, int(round(122.0 * xf[0])))
		var txt: String = "150J"
		var tw_px: float = _word_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_px).x
		var p := _q(xf, 668.0, 830.0)
		var ow: int = maxi(2, int(round(26.0 * xf[0])))
		c.draw_string_outline(_word_font, Vector2(p.x - tw_px * 0.5, p.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_px, ow, P.OUTLINE)
		c.draw_string(_word_font, Vector2(p.x - tw_px * 0.5, p.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_px, Color("FFFFFF"))
	# Colorblind feather mark badge.
	_badge(c, xf, 540, 918, 44.0, cols)


static func _draw_tail(c: CanvasItem, xf: Array, cols: Dictionary) -> void:
	var main: Color = cols["main"]
	var dark: Color = cols["dark"]
	var light: Color = cols["light"]
	_leaf(c, xf, Vector2(368, 748), Vector2(58, 548), 48.0, 100.0, 20.0, dark, 14.0, 9.0)
	_leaf(c, xf, Vector2(354, 796), Vector2(28, 688), 28.0, 110.0, 22.0, main, 14.0, 9.0)
	_leaf(c, xf, Vector2(348, 846), Vector2(44, 890), -12.0, 108.0, 22.0, main, 14.0, 9.0)
	_leaf(c, xf, Vector2(364, 890), Vector2(140, 1000), -8.0, 92.0, 20.0, dark.lightened(0.08), 14.0, 9.0)
	_streak(c, xf, Vector2(304, 788), Vector2(82, 708), 22.0, 20.0, light, 0.1, 0.85)
	_streak(c, xf, Vector2(300, 848), Vector2(98, 878), -10.0, 18.0, light, 0.1, 0.85)
	_leaf(c, xf, Vector2(330, 756), Vector2(154, 632), 30.0, 46.0, 10.0, dark.darkened(0.12), 0.0, 0.0)


static func _draw_body(c: CanvasItem, xf: Array, cols: Dictionary) -> void:
	var main: Color = cols["main"]
	# Neck and shoulder mass behind the chest.
	var body: Array = [[402, 512], [560, 506], [772, 544], [900, 618], [908, 760], [846, 862],
		[650, 930], [470, 896], [350, 820], [330, 716], [354, 606]]
	_poly(c, xf, body, main, 15.0, 9.0)
	# Neck feather separations and shine.
	_leaf(c, xf, Vector2(556, 566), Vector2(408, 676), 20.0, 48.0, 10.0, main.darkened(0.2), 0.0, 0.0)
	_leaf(c, xf, Vector2(702, 580), Vector2(600, 690), 14.0, 40.0, 8.0, main.darkened(0.2), 0.0, 0.0)
	_leaf(c, xf, Vector2(806, 596), Vector2(790, 700), -8.0, 36.0, 8.0, main.darkened(0.16), 0.0, 0.0)
	_streak(c, xf, Vector2(760, 560), Vector2(860, 616), -14.0, 16.0, main.lightened(0.18), 0.1, 0.85)
	# White chest fluff below the shield: rounded scallops.
	for i in [0, 4, 1, 3, 2]:
		var x0: float = 512.0 + float(i) * 72.0
		var yy: float = 950.0 + (14.0 if i % 2 == 0 else 0.0)
		_poly(c, xf, _ell(x0, yy, 52.0, 44.0, 0.0), P.WHITE_FEATHER if i % 2 == 0 else P.WHITE_FEATHER.darkened(0.04), 13.0, 8.0)
	_streak(c, xf, Vector2(566, 954), Vector2(540, 986), 10.0, 9.0, P.WHITE_SHADOW, 0.1, 0.9)


# ------------------------------------------------------------------ public draw

## Draws one hawk bust in `rect` (any size; square recommended).
## expression: "neutral" | "happy" | "angry" | "celebrating".
static func draw(c: CanvasItem, rect: Rect2, color_idx: int, expression: String = "neutral", _opts: Dictionary = {}) -> void:
	var xf := _xf(rect)
	var pal: Dictionary = P.color_of(color_idx)
	var cols := {
		"main": Color(pal["main"]), "dark": Color(pal["dark"]), "light": Color(pal["light"]),
		"wing": Color(pal["wing"]), "wing_dark": Color(pal["wing_dark"]), "wing_light": Color(pal["wing_light"]),
		"ink": Color(pal["ink"]), "mark": String(pal["mark"]), "accent": Color(pal["accent"]),
	}
	var expr: String = expression if P.EXPRESSIONS.has(expression) else "neutral"
	var pose: String = "folded"
	if expr == "angry":
		pose = "flared"
	elif expr == "celebrating":
		pose = "raised"
	# Body language: angry hawks lean forward, celebrating hawks hop up.
	# (Shifted in design space so the caller keeps its own canvas transform.)
	if expr == "angry":
		xf[1] -= 12.0 * xf[0]
		xf[2] += 12.0 * xf[0]
	elif expr == "celebrating":
		xf[2] -= 12.0 * xf[0]
	# 1. Tail feathers behind everything.
	_draw_tail(c, xf, cols)
	# 2. Neck and shoulder mass.
	_draw_body(c, xf, cols)
	# 3. Wings (folded, flared or raised).
	_draw_wings(c, xf, cols, pose)
	# 4. Shield over the chest.
	_draw_shield(c, xf, cols)
	# 5. Head (crest, face, beak, eye, brow).
	_draw_head(c, xf, cols, expr)


## Draws the full-body standing mascot: golden legs and talons below the bust.
static func draw_fullbody(c: CanvasItem, rect: Rect2, color_idx: int, expression: String = "neutral") -> void:
	var xf := _xf(rect)
	# Golden legs and talons (feet point toward the beak side, as in the reference).
	_draw_talons(c, xf, 468.0, 452.0)
	_draw_talons(c, xf, 706.0, 440.0)
	# Bust sits above the feet.
	var inner := Rect2(rect.position.x + rect.size.x * 0.12, rect.position.y - rect.size.y * 0.015, rect.size.x * 0.76, rect.size.y * 0.76)
	draw(c, inner, color_idx, expression)


static func _draw_talons(c: CanvasItem, xf: Array, x: float, y: float) -> void:
	# Leg: golden shank with scale lines.
	_leaf(c, xf, Vector2(x, y - 30.0), Vector2(x + 4.0, y + 330.0), 0.0, 86.0, 66.0, P.GOLD, 14.0, 9.0)
	_streak(c, xf, Vector2(x - 12.0, y + 60.0), Vector2(x - 6.0, y + 290.0), 0.0, 16.0, P.GOLD_LIGHT, 0.1, 0.9)
	for k in 3:
		_line(c, xf, [[x - 24.0 + k * 2.0, y + 130.0 + k * 56.0], [x + 24.0, y + 122.0 + k * 56.0]], P.GOLD_DARK, 6.0)
	# Foot pad.
	_poly(c, xf, _ell(x + 12.0, y + 372.0, 66.0, 46.0, 0.15), P.GOLD, 14.0, 9.0)
	# Toes fanning forward.
	var toes: Array = [
		[Vector2(x + 40.0, y + 366.0), Vector2(x + 168.0, y + 366.0), -18.0, 52.0, 36.0, 1.0],
		[Vector2(x + 30.0, y + 380.0), Vector2(x + 124.0, y + 444.0), -4.0, 54.0, 38.0, 1.0],
		[Vector2(x + 4.0, y + 386.0), Vector2(x + 42.0, y + 458.0), 6.0, 50.0, 34.0, 1.0],
		[Vector2(x - 20.0, y + 372.0), Vector2(x - 82.0, y + 408.0), 8.0, 44.0, 28.0, -1.0],
	]
	for t in toes:
		_leaf(c, xf, t[0], t[1], float(t[2]), float(t[3]), float(t[4]), P.GOLD, 14.0, 9.0)
		_streak(c, xf, t[0], t[1], float(t[2]), 11.0, P.GOLD_LIGHT, 0.2, 0.82)
		var tip: Vector2 = t[1]
		var d: Vector2 = (tip - (t[0] as Vector2)).normalized()
		var claw_tip: Vector2 = tip + d * 46.0 + Vector2(4.0, 16.0)
		_leaf(c, xf, tip - d * 10.0, claw_tip, 20.0 * float(t[5]), 34.0, 20.0, P.BEAK_TIP, 13.0, 8.0)
	# Toe knuckle lines.
	_line(c, xf, [[x + 70.0, y + 356.0], [x + 74.0, y + 380.0]], P.GOLD_DARK, 6.0)
	_line(c, xf, [[x + 44.0, y + 392.0], [x + 52.0, y + 416.0]], P.GOLD_DARK, 6.0)


## Closed/half eyelid overlay for the blink animation. Draw after a neutral or
## happy sprite. amount: 0.5 = half closed, 1.0 = closed.
static func draw_blink(c: CanvasItem, rect: Rect2, amount: float = 1.0) -> void:
	var xf := _xf(rect)
	if amount >= 0.99:
		_poly(c, xf, _ell(644, 380, 71, 57, -0.06), P.WHITE_FEATHER, 0.0, 0.0)
		_streak(c, xf, Vector2(588, 382), Vector2(700, 380), -18.0, 20.0, P.OUTLINE, 0.0, 1.0)
		_leaf(c, xf, Vector2(580, 384), Vector2(706, 378), -20.0, 18.0, 8.0, P.OUTLINE, 0.0, 0.0)
		_leaf(c, xf, Vector2(700, 378), Vector2(726, 392), 6.0, 12.0, 5.0, P.OUTLINE, 0.0, 0.0)
	else:
		_poly(c, xf, _ell(644, 322, 70, 26, -0.06), P.WHITE_FEATHER, 0.0, 0.0)
		_leaf(c, xf, Vector2(582, 338), Vector2(706, 336), -14.0, 15.0, 6.0, P.OUTLINE, 0.0, 0.0)
