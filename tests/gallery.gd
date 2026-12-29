extends Node
## Run as tests/gallery.tscn on a desktop. The pictures come from the game viewport.
var game
const DIRECTORY="res://docs/screens/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIRECTORY))
	game=preload("res://main.tscn").instantiate()
	add_child(game)
	Prefs.ru=false
	game.menu.rebuild()
	await frame("Menu")
	Prefs.ru=true
	game.menu.rebuild()
	await frame("Menu-RU")
	game.menu.activate("solo")
	game.manual_camera=true
	game.link.paused=true
	var p:Dictionary=game.net.players[1]
	game.hud.note_time=0.
	game.net.time=10.
	game.net.timer=95.
	game.net.rng.seed=707
	settle()
	await frame("Precinct")
	p.pos=Vector3(-2.87,0,10.5)
	game.link.yaw=-.14
	game.link.pitch=.117
	settle()
	await frame("Patrol")
	game.hud.faded=true
	p.pos=Vector3(-6,0,12)
	game.link.command("use")
	for i in 55: game.net.tick(1./60.)
	game.link.yaw=-.419
	game.link.pitch=-.11
	settle()
	await frame("Rail")
	game.link.buttons=Patrol.JUMP
	game.net.steer(1,Vector2.ZERO,Patrol.JUMP,0.,0.,1)
	game.net.tick(.02)
	game.link.buttons=0
	game.hud.faded=false
	p.vy=0.
	game.link.command("weapon",3)
	p.pos=Vector3(4.1,0,-13.)
	game.link.yaw=.19
	game.link.pitch=.04
	settle()
	await frame("Shotgun")
	game.link.command("power")
	for k in 4: game.update_view(.059)
	await frame("Arc")
	p.cast=0.
	p.pos=Vector3(3.63,0,17.29)
	game.link.yaw=0.
	game.link.pitch=-.11
	game.link.command("weapon",1)
	game.use(p)
	settle()
	await frame("Supply")
	game.resume()
	game.link.paused=true
	p.pos=Vector3(2.84,0,13.43)
	game.link.pitch=-.5
	game.use(p)
	settle()
	await frame("Search")
	assert(p.search==4,"incorrect loot target")
	game.link.command("cancel")
	p.pos=Vector3(17.42,0,-4.)
	game.link.yaw=-PI/2.
	game.link.pitch=-.101
	Prefs.subs_ru=true
	game.use(p)
	settle()
	await frame("Dispatch")
	game.voice.stop()
	game.hud.note_time=0.
	game.link.yaw=0.
	game.link.pitch=0.
	p.pos=Vector3(4.,0,4.)
	game.net.steer(1,Vector2.ZERO,0,0.,0.,2)
	game.link.command("ready")
	game.net.tick(.017)
	for i in 435: game.net.tick(1./60.)
	game.hud.found=false
	game.hud.recording=0.
	game.hud.note_time=0.
	var nearest:=INF
	for foe in game.net.foes.values():
		var delta:Vector3=foe.pos-p.pos
		if delta.length()<nearest and game.net.town.clear(game.net.eye(p),foe.pos+Vector3.UP):
			nearest=delta.length()
			game.link.yaw=atan2(-delta.x,-delta.z)
			game.link.pitch=-atan2(.41,nearest)
	settle()
	await frame("Wave")
	print("VIEWPORT ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draw calls and ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," primitives")

	game.home()
	await get_tree().process_frame
	get_tree().quit()

func settle() -> void:
	for step in 12: game.update_view(.067)

func frame(title:String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	var result:=img.save_png(DIRECTORY+title+".png")
	print("FRAME ",title," ",result," ",img.get_size())
