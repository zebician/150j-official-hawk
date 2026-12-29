extends Node
## Renders the original 150J Hawk sprites to transparent PNG masters.
## Run (needs a rendering context, not --headless):
##   godot --path . res://tools/hawk/render_hawks.tscn -- --out=<temp>/hawk_master --colors=all --expr=all --size=1024 --full=0 --bg=0
## Files are written as <out>/<color_id>_<expression>.png (plus _full for full body).
## Post-processing (downscale, optimize, sheets) is done by tools/hawk/build_hawk_library.py.

const HawkPalette := preload("res://scripts/hawk/hawk_palette.gd")
const HawkArt := preload("res://scripts/hawk/hawk_art.gd")


class HawkCanvas extends Control:
	var color_idx := 0
	var expression := "neutral"
	var full_body := false
	var art_scale := 1.0
	var bg := 0  # 0 transparent, otherwise opaque debug background color

	func _draw() -> void:
		if bg != 0:
			draw_rect(Rect2(Vector2.ZERO, size), Color("16337F"), true)
		var r := Rect2(0, 0, size.x, size.y)
		if full_body:
			HawkArt.draw_fullbody(self, r, color_idx, expression)
		elif expression == "blink_closed":
			HawkArt.draw(self, r, color_idx, "neutral")
			HawkArt.draw_blink(self, r, 1.0)
		elif expression == "blink_half":
			HawkArt.draw(self, r, color_idx, "neutral")
			HawkArt.draw_blink(self, r, 0.5)
		else:
			HawkArt.draw(self, r, color_idx, expression)


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1]
	var out_dir: String = String(args.get("out", "<temp>/hawk_master"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	var px: int = int(String(args.get("size", "1024")))
	var full: bool = String(args.get("full", "0")) == "1"
	var bg: int = int(String(args.get("bg", "0")))
	var colors: Array = []
	if String(args.get("colors", "all")) == "all":
		colors = range(HawkPalette.ORDER.size())
	else:
		for s in String(args.get("colors", "0")).split(","):
			colors.append(int(s))
	var exprs: Array = []
	if String(args.get("expr", "all")) == "all":
		exprs = HawkPalette.EXPRESSIONS.duplicate()
	else:
		for s in String(args.get("expr", "neutral")).split(","):
			exprs.append(s)

	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.transparent_bg = bg == 0
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	add_child(vp)
	var canvas := HawkCanvas.new()
	canvas.size = Vector2(px, px)
	canvas.full_body = full
	canvas.bg = bg
	canvas.position = Vector2.ZERO
	vp.add_child(canvas)

	for ci in colors:
		for ex in exprs:
			canvas.color_idx = int(ci)
			canvas.expression = String(ex)
			canvas.queue_redraw()
			for i in 4:
				await RenderingServer.frame_post_draw
			var img: Image = vp.get_texture().get_image()
			var id: String = String(HawkPalette.ORDER[int(ci)])
			var suffix: String = "_full" if full else ""
			var path: String = "%s/%s_%s%s.png" % [out_dir, id, String(ex), suffix]
			var err := img.save_png(path)
			if err != OK:
				print("HAWK_RENDER_ERR %s %d" % [path, err])
	print("HAWK_RENDER_DONE %d files -> %s" % [colors.size() * exprs.size(), out_dir])
	get_tree().quit(0)
