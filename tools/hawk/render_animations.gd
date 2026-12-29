extends Node
## Renders the official Royal Blue hawk animation frames with the real
## HawkActor poses, so frame sheets and previews match in-game animation.
## Run: godot --path . res://tools/hawk/render_animations.tscn -- --out=<temp>/hawk_frames --size=512

const HawkActor := preload("res://scripts/hawk/hawk_actor.gd")

const SETS: Array = [
	["idle_breathing", 6],
	["blink", 5],
	["selection", 5],
	["correct_placement", 6],
	["angry_reaction", 6],
	["mistake_correction", 8],
	["victory_celebration", 8],
]


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1]
	var out_dir: String = String(args.get("out", "<temp>/hawk_frames"))
	var px: int = int(String(args.get("size", "512")))
	var color: int = int(String(args.get("color", "0")))
	DirAccess.make_dir_recursive_absolute(out_dir)
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	add_child(vp)
	var actor := HawkActor.new()
	actor.color_idx = color
	actor.force_vector = true
	actor.size = Vector2(px, px)
	actor.position = Vector2.ZERO
	vp.add_child(actor)
	await get_tree().process_frame
	for set in SETS:
		var anim: String = String(set[0])
		var n: int = int(set[1])
		for i in n:
			actor.pose_frame(anim, float(i) / float(n - 1))
			for f in 3:
				await RenderingServer.frame_post_draw
			var img: Image = vp.get_texture().get_image()
			img.save_png("%s/%s_%02d.png" % [out_dir, anim, i])
		print("HAWK_ANIM %s %d" % [anim, n])
	print("HAWK_ANIM_DONE -> %s" % out_dir)
	get_tree().quit(0)
