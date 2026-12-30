extends Node

var menu:=Playbill.new()
var hud:=HUD.new()
var emitted:=""
var failures:=0
var checks:=0

func check(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func press(code:Key) -> void:
	var event:=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	event.physical_keycode=code
	menu._input(event)

func pad(button:JoyButton) -> void:
	var event:=InputEventJoypadButton.new()
	event.pressed=true
	event.button_index=button
	menu._input(event)

func click(row:int) -> void:
	var event:=InputEventMouseButton.new()
	event.pressed=true
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=Vector2(Playbill.X,menu.start+row*menu.gap)
	menu._input(event)

func _ready() -> void:
	add_child(menu)
	add_child(hud)
	menu.chosen.connect(func(action:String): emitted=action)
	for russian in [false,true]:
		Prefs.ru=russian
		menu.show_page("home")
		check(menu.rows.size()==5 and menu.rows[0][1]==("Игра" if russian else "Game"),"home translation")
		press(KEY_ENTER)
		check(menu.page=="game" and menu.rows.size()==5,"game submenu")
		press(KEY_ENTER)
		check(emitted=="solo","solo via keyboard")
		press(KEY_DOWN)
		press(KEY_ENTER)
		check(emitted=="host","host via keyboard")
		click(2)
		check(menu.page=="join" and menu.ip.visible,"join via mouse")
		press(KEY_ESCAPE)
		check(menu.page=="game" and not menu.ip.visible,"back from join")
		click(3)
		check(menu.page=="characters" and menu.rows.size()==5,"four characters")
		pad(JOY_BUTTON_B)
		pad(JOY_BUTTON_B)
		pad(JOY_BUTTON_DPAD_DOWN)
		pad(JOY_BUTTON_A)
		check(menu.page=="settings","settings via controller")
		menu.activate("controls")
		menu.activate("keys")
		check(menu.rows.size()==Prefs.KEYS.size()+1 and Prefs.bindings.has("switch"),"key list")
		menu.show_page("pause")
		press(KEY_ESCAPE)
		check(emitted=="resume","back from pause")
		emitted=""
	hud.set_shop(4,true)
	hud.hover_shop(hud.MID)
	check(hud.shop==4,"cursor release preserves ammunition selection")
	hud.hover_shop(Vector2(830,431)*hud.U)
	check(hud.shop==1,"mouse motion selects the indicated row")
	hud.set_shop(2)
	hud.hover_shop(Vector2(830,431)*hud.U)
	check(hud.shop==2,"stationary pointer preserves keyboard selection")
	hud.hover_shop(hud.MID)
	check(hud.shop==3,"moving back to the middle selects salts")
	hud.set_shop(0,true)
	hud.hover_shop(hud.MID)
	check(hud.shop==0,"cursor release preserves medical selection")
	check(hud.visible_item(Vector2(830,376)*hud.U)==0,"first price mouse target")
	check(hud.visible_item(Vector2(1090,376)*hud.U)==-1,"no purchase outside price column")
	hud.set_shop(-1)
	check(hud.shop==7 and hud.visible_item(Vector2(820,651)*hud.U)==7,"shop wraps and scrolls")
	hud.set_shop(8)
	check(hud.shop==0 and hud.first_row==0,"shop returns to first item")
	print("INTERFACE CHECKS ",checks," FAILED ",failures)
	get_tree().quit(1 if failures>0 else 0)
