class_name Playbill
extends "res://ui/letterpress.gd"

signal chosen(action:String)
signal changed
var page:="home"
var selected:=0
var rows:Array=[]
var lines:Array=[]
var message:=""
var lobby:=[]
var self_id:=1
var local_host:=false
var suspended:=false
var listening:=""
var ip:=LineEdit.new()
var paper:Texture2D
const PLACARD=preload("res://assets/interface/placard.svg")
const POINT=preload("res://assets/interface/point.svg")
const BASE=preload("res://assets/interface/smoke.svg")
const X=576.
const WIDTH=490.
var start:=0.
var gap:=0.
var gold_ink:=Color("996231")
var edge:=Color("79472d")

func _ready() -> void:
	size=Vector2(1600,900)
	ip.position=Vector2(X-166,317)
	ip.size=Vector2(332,60)
	ip.max_length=15
	ip.alignment=HORIZONTAL_ALIGNMENT_CENTER
	ip.add_theme_font_override("font",TYPE)
	ip.add_theme_font_size_override("font_size",29)
	ip.text=Prefs.address
	ip.text_submitted.connect(func(_s): activate("connect"))
	add_child(ip)
	# Keep the paper and print marks stationary as the street moves.
	var rng:=RandomNumberGenerator.new()
	rng.seed=707
	var sheet:=Image.create(490,808,false,Image.FORMAT_RGB8)
	var noise:=FastNoiseLite.new()
	noise.frequency=.061
	for y in 808:
		for x in 490:
			var border:=minf(minf(x,489-x),minf(y,807-y))
			var stain:=.5*exp(-border/18.)+.11*exp(-border/89.)+.03*noise.get_noise_2d(x,y)+rng.randf_range(-.034,.034)
			sheet.set_pixel(x,y,Color("ffe7b4").lerp(Color("8e441a"),stain))
	paper=ImageTexture.create_from_image(sheet)
	show_page("home")

func l(en:String,ru:String) -> String:
	return Prefs.local(en,ru)

func row(key:String,en:String,ru:String,value:="") -> void:
	rows.append([key,l(en,ru),value])

func toggle(v:bool) -> String:
	return l("On","Вкл.") if v else l("Off","Выкл.")

func show_page(target:String,note:="") -> void:
	page=target
	selected=0
	listening=""
	message=note
	visible=true
	ip.visible=target=="join"
	if ip.visible:
		ip.text=Prefs.address
		ip.grab_focus()
		ip.select_all()
	else: ip.release_focus()
	rebuild()

func rebuild() -> void:
	rows.clear()
	lines.clear()
	match page:
		"home":
			row("game","Game","Игра")
			row("settings","Settings","Настройки")
			row("stats","Statistics","Статистика")
			row("credits","Credits","Авторы")
			row("quit","Exit Game","Выход из игры")
		"game":
			row("solo","Single Player","Одиночная игра")
			row("host","Host Game","Создать игру")
			row("join","Join Game","Подключиться")
			row("characters","Character Selection","Выбор персонажа")
		"pause":
			row("resume","Resume","Продолжить")
			row("settings","Settings","Настройки")
			row("leave","Return to menu","Главное меню")
		"characters":
			for i in 4:
				var rank:String=[l("Sgt.","Сержант"),l("Officer","Патрульный"),l("Officer","Патрульный"),l("Rookie","Новобранец")][i]
				row("pick"+str(i),Prefs.NAMES[i],Prefs.NAMES[i],rank+("  ✓" if Prefs.officer==i else ""))
		"join":
			lines=[l("HOST IPv4 ADDRESS","АДРЕС IPv4 ВЕДУЩЕГО"),"","LAN   /   RADMIN VPN   /   ZEROTIER","UDP   •   28712"]
			row("connect","Connect","Подключиться")
		"connecting":
			lines=[l("Contacting host…","Соединение…"),Prefs.address]
			row("leave","Cancel","Отмена")
		"lobby":
			lines=[l("PRECINCT 07   /   ROLL CALL","УЧАСТОК 07   /   ПЕРЕКЛИЧКА")]
			for entry in lobby:
				lines.append(("•  " if entry[0]==self_id else "")+Prefs.NAMES[entry[1]]+"    "+(l("Ready","Готов") if entry[2] else "…"))
			lines.append("UDP 28712   •   "+str(lobby.size())+" / 4")
			row("ready","Toggle ready","Готовность")
			if local_host: row("start","Start patrol","Начать дежурство")
			row("leave","Leave","Выйти")
		"settings":
			row("language","Language","Язык","Русский" if Prefs.ru else "English")
			row("graphics","Graphics","Графика")
			row("sound","Sound","Звук")
			row("controls","Controls","Управление")
			row("subtitles","Subtitles","Субтитры",toggle(Prefs.subtitles))
			row("subs_ru","Subtitle language","Язык субтитров","Русский" if Prefs.subs_ru else "English")
		"graphics":
			var res:Vector2i=Prefs.SIZES[Prefs.resolution]
			row("resolution","Window size","Размер окна","%d × %d"%[res.x,res.y])
			row("fullscreen","Fullscreen","Полный экран",toggle(Prefs.fullscreen))
			row("vsync","VSync","Вертикальная синхр.",toggle(Prefs.vsync))
			row("limit","Frame limit","Лимит FPS",str(Prefs.limit) if Prefs.limit else "∞")
			row("scale_3d","3D scale","Масштаб 3D",str(Prefs.scale_3d)+"%")
			row("shadows","Shadows","Тени",toggle(Prefs.shadows))
			row("aa","Anti-aliasing","Сглаживание",[l("Off","Выкл."),"MSAA ×2","MSAA ×4"][Prefs.aa])
			row("fov","Field of view","Поле зрения",str(Prefs.fov)+"°")
			row("brightness","Brightness","Яркость",str(Prefs.brightness)+"%")
		"sound":
			row("volume","Master","Общая громкость",str(Prefs.volume)+"%")
			row("music","Music","Музыка",str(Prefs.music)+"%")
			row("ambience","Ambience","Окружение",str(Prefs.ambience)+"%")
			row("voices","Dialogue","Диалоги",str(Prefs.voices)+"%")
			row("effects","Weapons & effects","Оружие и эффекты",str(Prefs.effects)+"%")
		"controls":
			row("sensitivity","Mouse sensitivity","Чувствительность",str(Prefs.sensitivity))
			row("invert","Invert Y","Инверсия мыши",toggle(Prefs.invert))
			row("hold_aim","Aim","Прицеливание",l("Hold","Удержание") if Prefs.hold_aim else l("Toggle","Нажатие"))
			row("keys","Rebind keys","Назначение клавиш")
		"keys":
			var i:=0
			for action in Prefs.KEYS:
				var en:String=["Forward","Back","Left","Right","Sprint","Jump","Crouch","Use","Use ability","Switch ability","Reload","Vote ready","Mark"][i]
				var rus:String=["Вперёд","Назад","Влево","Вправо","Бег","Прыжок","Присесть","Действие","Способность","Сменить способность","Перезарядить","Готовность","Метка"][i]
				row("key_"+action,en,rus,"…" if listening==action else Prefs.key_name(action))
				i+=1
		"stats":
			lines=[l("PATROL RECORD","ПОСЛУЖНОЙ СПИСОК"),Prefs.NAMES[Prefs.officer],"",l("Completed patrols","Завершено смен")+"    "+str(Prefs.rounds),l("Evacuations","Эвакуации")+"    "+str(Prefs.wins),l("Eliminations","Побеждено противников")+"    "+str(Prefs.kills)]
		"credits":
			lines=[l("A FAN PROJECT BY","ФАНАТСКИЙ ПРОЕКТ"),"ROXAS   •   CODEX","","GODOT ENGINE   4.7.2","MAKEHUMAN   /   POLY HAVEN","OPENAI SOUND","OSWALD   /   OLD STANDARD",l("Licenses in THIRD_PARTY.md","Лицензии в THIRD_PARTY.md")]
	if page not in ["home","pause","lobby","connecting"]: row("back","Back","Назад")
	var top:=248.+lines.size()*43.
	if page=="keys": top=212.
	gap=minf(66.,(747.-top)/maxi(rows.size(),1))
	start=top+(747.-top-gap*(rows.size()-1))*.5
	if page in ["home","game","pause"]:
		gap=62.5
		start=431.-gap*(rows.size()-1)*.5
	selected=clampi(selected,0,rows.size()-1)
	queue_redraw()

func back() -> void:
	match page:
		"home": return
		"pause": chosen.emit("resume")
		"lobby","connecting": chosen.emit("leave")
		"join","characters": show_page("game")
		"keys": show_page("controls")
		"controls","graphics","sound": show_page("settings")
		_: show_page("pause" if suspended else "home")

func activate(key:String,dir:=1) -> void:
	message=""
	if key.begins_with("pick"):
		Prefs.officer=int(key[-1])
		Prefs.save()
		show_page("game")
		return
	if key.begins_with("key_"):
		listening=key.substr(4)
		rebuild()
		return
	match key:
		"back": back(); return
		"game","characters","credits","stats","settings","graphics","controls","keys","sound","join": show_page(key); return
		"connect":
			if not ip.text.is_valid_ip_address() or not ip.text.contains("."):
				message=l("Enter an IPv4 address","Введи адрес IPv4")
				queue_redraw()
				return
			Prefs.address=ip.text
			Prefs.save()
			chosen.emit(key)
			return
		"language": Prefs.ru=not Prefs.ru
		"resolution": Prefs.resolution=posmod(Prefs.resolution+dir,Prefs.SIZES.size())
		"limit":
			var rates:=[0,30,60,90,120,144,165,240]
			Prefs.limit=rates[posmod(rates.find(Prefs.limit)+dir,rates.size())]
		"aa": Prefs.aa=posmod(Prefs.aa+dir,3)
		"volume","effects","ambience","music","voices": Prefs.set(key,clampi(Prefs.get(key)+dir*5,0,100))
		"scale_3d": Prefs.scale_3d=clampi(Prefs.scale_3d+dir*5,50,100)
		"fov": Prefs.fov=clampi(Prefs.fov+dir,60,95)
		"brightness": Prefs.brightness=clampi(Prefs.brightness+dir*5,55,135)
		"sensitivity": Prefs.sensitivity=clampi(Prefs.sensitivity+dir,1,16)
		"vsync","fullscreen","shadows","subtitles","subs_ru","invert","hold_aim": Prefs.set(key,not Prefs.get(key))
		_: chosen.emit(key); return
	Prefs.apply(key in ["resolution","fullscreen"])
	Prefs.save()
	changed.emit()
	rebuild()

func _input(e:InputEvent) -> void:
	if not visible or rows.is_empty(): return
	if listening!="":
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode!=KEY_ESCAPE:
				var old:int=Prefs.bindings[listening]
				var other:Variant=Prefs.bindings.find_key(e.physical_keycode)
				if other!=null: Prefs.bind_key(other,old)
				Prefs.bind_key(listening,e.physical_keycode)
				Prefs.save()
			listening=""
			rebuild()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_DOWN: selected=posmod(selected+1,rows.size())
			JOY_BUTTON_DPAD_UP: selected=posmod(selected-1,rows.size())
			JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT:
				if rows[selected][2]!="": activate(rows[selected][0],1 if e.button_index==JOY_BUTTON_DPAD_RIGHT else -1)
			JOY_BUTTON_A: activate(rows[selected][0])
			JOY_BUTTON_B: back()
			_: return
		get_viewport().set_input_as_handled()
		queue_redraw()
	elif e is InputEventMouse:
		var hit:=roundi((e.position.y-start)/gap)
		if absf(e.position.x-X)<209 and hit>=0 and hit<rows.size() and absf(e.position.y-start-hit*gap)<gap*.5:
			if selected!=hit:
				selected=hit
				queue_redraw()
			if e is InputEventMouseButton and e.pressed and e.button_index in [1,4,5]:
				get_viewport().set_input_as_handled()
				activate(rows[selected][0],-1 if e.button_index==5 or (e.button_index==1 and e.position.x<X and rows[selected][2]!="") else 1)
	elif e is InputEventKey and e.pressed:
		if ip.has_focus() and e.keycode!=KEY_ESCAPE: return
		match e.keycode:
			KEY_DOWN: selected=posmod(selected+1,rows.size())
			KEY_UP: selected=posmod(selected-1,rows.size())
			KEY_RIGHT,KEY_LEFT:
				if rows[selected][2]!="": activate(rows[selected][0],1 if e.keycode==KEY_RIGHT else -1)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: activate(rows[selected][0])
			KEY_ESCAPE: back()
			_: return
		get_viewport().set_input_as_handled()
		queue_redraw()

func _draw() -> void:
	if suspended: draw_rect(Rect2(0,0,1600,900),Color("0c172d78"))
	if page in ["home","game","pause"]:
		front()
		return
	var board:=Rect2(X-WIDTH*.5,46,WIDTH,808)
	for j in 9:
		draw_rect(Rect2(board.position+Vector2(8,9),board.size).grow(12+j*2),Color(0.07,.03,.01,.044))
	for j in [[15,DARK],[13,edge],[10,GOLD],[8,OXIDE],[4,DARK]]:
		draw_rect(board.grow(j[0]),j[1])
	draw_texture(paper,board.position)
	for j in [10,14,24]:
		draw_rect(board.grow(-j),edge,false,1.8 if j==14 else 1.)
	for corner:Vector2 in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
		var pos:=Vector2(X,450)+Vector2(221,380)*corner
		chain(pos+Vector2(31,31)*corner,5.6,[DARK,OXIDE,GOLD])
		for a:Vector2 in [Vector2(corner.x,0),Vector2(0,corner.y)]:
			var b:Vector2=corner-a
			draw_arc(pos-38*a-10*b,10,0,TAU,28,edge,1.6,true)
			draw_arc(pos-72*a-7*b,7,0,TAU,26,edge,1.2,true)
			draw_line(pos-39*a-4*b,pos-107*a-4*b,edge,1.4,true)
			diamond(pos-111*a-4*b,3.,edge)
		var pin:=pos-Vector2(16,16)*corner
		draw_circle(pin,17.,edge,false,1.7,true)
		star(pin,13,RED)
	var crest:=Vector2(X,108)
	for s in [-1,1]:
		for i in 4:
			var a:=crest+Vector2(s*30,-12+i*7)
			draw_colored_polygon(PackedVector2Array([a,a+Vector2((64-i*11)*s,-4),a+Vector2((57-i*11)*s,2),a+Vector2(0,5)]),INK)
		star(crest+Vector2(s*109,0),5,gold_ink)
	chain(crest,28,[INK,GOLD,CREAM,INK])
	star(crest,17,GOLD)
	var heading:String={"characters":l("Officers","Патрульные"),"settings":l("Settings","Настройки"),"pause":l("Pause","Пауза"),"lobby":l("Squad","Отряд"),"join":l("Join game","Подключение"),"connecting":l("Join game","Подключение"),"controls":l("Controls","Управление"),"stats":l("Statistics","Статистика"),"sound":l("Sound","Звук"),"graphics":l("Graphics","Графика"),"credits":l("Credits","Авторы"),"keys":l("Key bindings","Клавиши")}.get(page,"")
	label(heading.to_upper(),Vector2(X,172),43,INK,390,HORIZONTAL_ALIGNMENT_CENTER,SERIF)
	rule(Vector2(X,206),342,gold_ink)
	for i in lines.size(): label(lines[i],Vector2(X,255+i*43),25,RED if i==0 else INK,380)
	for i in rows.size():
		var y:=start+i*gap
		var text_color:=INK
		var focus:=selected==i
		if focus:
			var h:=minf(gap*.46,27)
			for s in [-1,1]:
				var point:=Vector2(X+194*s,y)
				diamond(point,10.,RED)
				diamond(point,5.,CREAM)
				draw_line(point,point-Vector2(18*s,0),RED,3.)
			draw_rect(Rect2(X-177,y-h,354,h*2),RED)
			for j in [-1,1]: draw_line(Vector2(X-177,y+j*(h-3)),Vector2(X+177,y+j*(h-3)),GOLD,1.)
			text_color=CREAM
		var text:String=rows[i][1]
		if rows[i][2]=="":
			label(text.to_upper(),Vector2(X,y-1),mini(36,roundi(gap*.67)),text_color,340)
		else:
			label(text,Vector2(X-163,y-1),mini(28,roundi(gap*.6)),text_color,204,HORIZONTAL_ALIGNMENT_LEFT)
			label(rows[i][2],Vector2(X+163,y-1),mini(25,roundi(gap*.54)),text_color if focus else RED,119,HORIZONTAL_ALIGNMENT_RIGHT)
	rule(Vector2(X,769),304,gold_ink)
	label(message if message!="" else l("ESC    Back","ESC    Назад"),Vector2(X,796),19,RED if message!="" else OXIDE,322)
	label("0.1.0   /   PRE-ALPHA  2",Vector2(1561,871),17,CREAM,233,HORIZONTAL_ALIGNMENT_RIGHT,TYPE,4)


# Upper street sign in the same 1600 × 900 logical coordinates as the hit tests.
func front() -> void:
	var board:=Rect2(X-215,141,430,631)
	for k in 2:
		var y:=board.position.y+26.+k*586
		draw_rect(Rect2(X-294,y-7,91,16),Color("583421"))
		draw_rect(Rect2(X-294,y-5,91,3),Color("b17a50"))
		draw_rect(Rect2(X-294,y+5,91,4),Color("35222a"))
		chain(Vector2(X-294,y),13,[DARK,OXIDE,GOLD,OXIDE,INK])
	for j in 10:
		draw_rect(Rect2(board.position+Vector2(-1,7),board.size).grow(4+j*1.6),Color(.16,.063,.029,.037))
	draw_rect(board.grow(3.),Color("583825"))
	draw_texture_rect(paper,board,false)
	draw_texture_rect(PLACARD,board,false)
	for i in rows.size():
		var y:=start+i*gap
		var text:String=rows[i][1].to_upper()
		if selected==i:
			draw_texture_rect(POINT,Rect2(X-190,y-23,380,48),false,Color(1,1,1,.65))
		var ink:=Color("85421b") if i==selected else Color("8a502b")
		var w:=TYPE.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,46).x
		draw_set_transform(Vector2(X,y),0.,Vector2(minf(.59,264./maxf(1.,w)),1))
		draw_string(TYPE,Vector2(-w*.5,16.9),text,HORIZONTAL_ALIGNMENT_LEFT,-1,46,Color("ffffc874"))
		draw_string(TYPE,Vector2(-w*.5,16.),text,HORIZONTAL_ALIGNMENT_LEFT,-1,46,ink)
		draw_set_transform(Vector2.ZERO)
	if message!="": label(message,Vector2(X,617),23,RED,316)
	draw_texture_rect(BASE,Rect2(641,802,318,47),false)
	chain(Vector2(752,825),12.8,[DARK,GOLD,INK,Color("54711e"),Color("7e9f20")])
	draw_arc(Vector2(752,825),8.,3.8,5.75,16,Color("ffe891"),1.1,true)
	label("A",Vector2(752,824),17,DARK,22)
	label(l("SELECT","ВЫБОР"),Vector2(768,825),20,CREAM,124,HORIZONTAL_ALIGNMENT_LEFT,TYPE,3)
	label("COLUMBIA’S FALL    •    0.1.0-pre.2",Vector2(1567,871),15,CREAM,273,HORIZONTAL_ALIGNMENT_RIGHT,TYPE,3)
