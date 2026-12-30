extends Node
## Run as tests/gallery.tscn on a desktop. The pictures come from the game viewport.
var game
const DIRECTORY="res://docs/screens/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIRECTORY))
	Prefs.fullscreen=false
	Prefs.resolution=3
	Prefs.apply(true)
	await get_tree().process_frame
	assert(get_window().size==Prefs.SIZES[Prefs.resolution])
	game=preload("res://main.tscn").instantiate()
	add_child(game)
	Prefs.ru=false
	game.menu.rebuild()
	if "--hud" not in OS.get_cmdline_user_args(): await frame("Menu")
	Prefs.ru=true
	game.menu.rebuild()
	if "--hud" not in OS.get_cmdline_user_args(): await frame("Menu-RU")
	game.menu.activate(game.menu.rows[game.menu.selected][0])
	assert(game.menu.page=="game")
	if "--hud" not in OS.get_cmdline_user_args(): await frame("Game-RU")
	if "--menu" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	game.menu.activate(game.menu.rows[game.menu.selected][0])
	game.manual_camera=true
	game.link.paused=true
	var p:Dictionary=game.net.players[1]
	game.hud.note_time=0.
	game.net.time=10.
	game.net.timer=95.
	game.net.rng.seed=707
	if "--hud" not in OS.get_cmdline_user_args():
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
	p.pos=Vector3(-3.63,0,17.29)
	game.link.yaw=0.
	game.link.pitch=-.11
	game.link.command("weapon",1)
	game.use(p)
	settle()
	await frame("Supply")
	assert(game.hud.shop==0,"opening the medical station must keep the first item selected")
	for i in 4: press(KEY_DOWN)
	assert(game.hud.shop==4)
	var balance:int=p.coins
	var stock:int=p.reserve[1]
	press(KEY_ENTER)
	assert(p.coins==balance-Patrol.PRICE[4] and p.reserve[1]==stock+Patrol.STOCK[4])
	press(KEY_B)
	assert(game.hud.shop==-1)
	game.link.paused=true
	game.link.command("weapon",2)
	p.pos=Vector3(-5.74,0,23.011)
	game.link.yaw=PI+.017
	game.link.pitch=-.477
	game.use(p)
	settle()
	await frame("Search")
	assert(p.search==6,"incorrect loot target")
	press(KEY_B)
	assert(p.search==-1)
	game.use(p)
	press(KEY_X)
	assert(p.search==-1 and game.net.looted & (1<<6))
	print("INTERFACE PASS shop navigation, purchase, back, search, cancel, take all")
	if "--hud" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	game.link.command("weapon",1)
	p.pos=Vector3(17.42,0,-4.)
	game.link.yaw=-PI/2.
	game.link.pitch=-.101
	Prefs.subs_ru=true
	game.use(p)
	settle()
	await frame("Dispatch")
	game.voice.stop()
	p.pos=District.RELAY+Vector3.RIGHT*2.39
	game.link.yaw=PI/2.
	game.link.pitch=-.066
	game.use(p)
	for i in 344: game.net.tick(1./60.)
	settle()
	await frame("Switch")
	for i in 259: game.net.tick(1./60.)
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

	game.hud.location_time=0.
	if "--hud" not in OS.get_cmdline_user_args():
		p.pos=Vector3(-3.87,0,12.)
		game.net.phase=Patrol.Phase.EXIT
		game.net.wave=3
		game.net.foes.clear()
		game.net.timer=95.
		game.link.yaw=-.103
		game.link.pitch=.079
		settle()
		await frame("Dusk")
	game.home()
	await get_tree().process_frame
	get_tree().quit()

func press(code:Key) -> void:
	var event:=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	event.physical_keycode=code
	game._input(event)

func settle() -> void:
	for step in 12: game.update_view(.067)

func frame(title:String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	assert(img.get_size()==Prefs.SIZES[Prefs.resolution],"unexpected viewport size")
	var result:=img.save_png(DIRECTORY+title+".png")
	print("FRAME ",title," ",result," ",img.get_size())
