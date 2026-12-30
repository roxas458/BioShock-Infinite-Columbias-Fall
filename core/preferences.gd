extends Node

const FILE = "user://precinct.cfg"
const NAMES = ["Thomas Reed", "Henry Collins", "Arthur Bennett", "William Hayes"]
const SETTINGS = ["ru","officer","volume","voices","music","effects","ambience","fov","sensitivity","invert","fullscreen","vsync","shadows","scale_3d","limit","brightness","aa","address","wins","kills","rounds","subtitles","subs_ru","seat","bindings","resolution","hold_aim"]
const KEYS = {"forward":KEY_W, "back":KEY_S, "left":KEY_A, "right":KEY_D, "sprint":KEY_SHIFT, "jump":KEY_SPACE, "duck":KEY_CTRL, "use":KEY_E, "power":KEY_Q, "switch":KEY_C, "reload":KEY_R, "ready":KEY_G,"ping":KEY_T}
var ru := false
var officer := 0
var volume := 80
var music := 55
var voices := 95
var effects := 80
var ambience := 50
var fov := 73
var sensitivity := 5
var invert := false
var fullscreen := false
var vsync := true
var shadows := true
var scale_3d := 100
var limit := 120
var brightness := 100
var aa := 1
var address := "127.0.0.1"
var wins := 0
var kills := 0
var rounds := 0
var subtitles := true
var subs_ru := false
var seat := 0
var bindings := KEYS.duplicate()
var resolution := 1
var hold_aim := true
const SIZES = [Vector2i(1024,576),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440)]

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(FILE)==OK:
		for key in SETTINGS:
			var option: Variant = cfg.get_value("local",key,get(key))
			if typeof(option)==typeof(get(key)): set(key,option)
	officer=clampi(officer,0,3)
	resolution=clampi(resolution,0,SIZES.size()-1)
	for key in KEYS:
		if not bindings.has(key): bindings[key]=KEYS[key]
		InputMap.add_action(key)
		bind_key(key,bindings[key])
	if seat==0:
		seat=randi_range(1,2147483646)
		save()
	apply(true)

func bind_key(action:String,key:int) -> void:
	bindings[action]=key
	InputMap.action_erase_events(action)
	var ev := InputEventKey.new()
	ev.physical_keycode=key
	InputMap.action_add_event(action,ev)

func key_name(action:String) -> String:
	return OS.get_keycode_string(bindings[action]).to_upper()

func save() -> void:
	var cfg := ConfigFile.new()
	for key in SETTINGS: cfg.set_value("local",key,get(key))
	if cfg.save(FILE)!=OK: push_warning("Cannot save preferences")

func apply(resize:=false) -> void:
	Engine.max_fps=limit
	AudioServer.set_bus_volume_db(0,linear_to_db(volume*.01))
	if DisplayServer.get_name()=="headless": return
	get_viewport().scaling_3d_scale=clampf(scale_3d*.01,.5,1.)
	get_viewport().msaa_3d=clampi(aa,0,2) as Viewport.MSAA
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	if resize:
		# Resize the root Window so its canvas and pointer transform also update.
		var window:=get_window()
		window.mode=Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
		if not fullscreen:
			window.size=SIZES[resolution]
			var screen:=DisplayServer.screen_get_usable_rect(window.current_screen)
			window.position=screen.position+((screen.size-window.size)/2).max(Vector2i.ZERO)
	for light in get_tree().get_nodes_in_group("sun"):
		light.shadow_enabled=shadows
		light.light_energy=brightness*.0047

func local(en:String,rus:String) -> String:
	return rus if ru else en
