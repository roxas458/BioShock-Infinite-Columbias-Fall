class_name HUD
extends "res://ui/instruments.gd"
var shop:=-1
var first_row:=0
var state:Patrol
var me:=0
var cam:Camera3D
var notice:=""
var note_time:=0.
var location_time:=0.
var place:=""
const PLACES_RU={
	"Fairhaven Police Station":"Участок Фэйрхейвена",
	"North Terminal":"Северная пристань",
	"Franklin Avenue":"Франклин-авеню",
	"Bellevue Hotel":"Гостиница «Бельвю»",
	"Liberty Square":"Площадь Свободы"
}
var recording:=0.
var found:=false
var last_kills:=0
var hit_time:=0.
var heading:=""
var faded:=false
const MID=Vector2(800,450)
var shop_pointer:=MID
const BLACK=Color("120f10")
const BRASS=Color("ad7941")
const BONE=Color("ffe7ae")
const PLATE=Color("1a1415df")
const MAROON=Color("6d1917")
const HEALTH=Color("ea3420")
const ZINC=Color("131e29")
const LIGHT=Color("83e1f8")

func l(en:String,ru:String) -> String:
	return Prefs.local(en,ru)

func toast(t:String,d:=2.5) -> void:
	notice=t
	note_time=d

func icon(p:Vector2,r:float,kind:int) -> void:
	seal(p/U,r/U,[11,12,14,13,-1,15][kind])

func ribbon(t:String,y:float) -> void:
	plate(BANNER,602,y/U-68,716,130)
	etched(t,Vector2(960,y/U-1.),28,555,PAPER,.69,3)

func hint(t:String,y:float,sz:=21) -> void:
	var w:=clampf(TYPE.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz*1.22).x*.83+159.,220.,1120.)
	plate(SMOKE,960.-w/2,y/U-26.,w,51,.93)
	etched(t,Vector2(960.,y/U),roundi(sz*1.22),w-54,PAPER,.77,4)

func _draw() -> void:
	if not state or not state.players.has(me): return
	var p:Dictionary=state.players[me]
	if state.phase in [Patrol.Phase.WON,Patrol.Phase.LOST]:
		draw_rect(Rect2(0,0,1600,900),Color("100e16c9"))
		var success:=state.phase==Patrol.Phase.WON
		label(l("EVACUATED","ЭВАКУАЦИЯ") if success else l("PATROL LOST","ОТРЯД ПОГИБ"),Vector2(800,319),71,BONE,947,HORIZONTAL_ALIGNMENT_CENTER,SERIF)
		rule(Vector2(800,366),580,GOLD)
		label(l("Squad eliminations","Победы отряда")+"  %d"%state.squad_kills,Vector2(800,411),32,CREAM)
		var row:=0
		for member in state.players.values():
			label("%s     %s %d     %s %d"%[Prefs.NAMES[member.slot],l("Kills","Врагов"),member.kills,l("Revives","Спасений"),member.rescues],Vector2(800,458+row*36),23,CREAM)
			row+=1
		if state.rescue==Patrol.Rescue.SAFE:
			label(l("Bellevue Hotel   •   40 passengers rescued","Гостиница «Бельвю»   •   Спасено 40 человек"),Vector2(800,618),25,GOLD)
		elif state.rescue!=Patrol.Rescue.UNKNOWN:
			label(l("Bellevue Hotel   •   The car left empty","Гостиница «Бельвю»   •   Вагон ушёл пустым"),Vector2(800,618),25,BONE)
		hint(l("ENTER    Return to menu","ENTER    Главное меню"),683)
		return
	if faded: return
	vitals(p)
	loadout(p)
	# Interaction scenes leave the upper right and the level title clear.
	var details:=Input.is_key_pressed(KEY_TAB)
	if p.search<0 and shop<0:
		if state.phase!=Patrol.Phase.PREP or state.time<7. or state.timer<=15. or details:
			var wave_info:=l("WAVE","ВОЛНА")+"  %d / %d"%[maxi(1,state.wave+int(state.phase==Patrol.Phase.PREP)),Patrol.WAVES]
			if state.phase==Patrol.Phase.FIGHT: wave_info+="    •    %d"%state.remaining
			elif state.phase==Patrol.Phase.EXIT: wave_info=l("AIRSHIP","ДИРИЖАБЛЬ")+"    %d"%ceili(state.timer)
			else: wave_info+="     %d:%02d"%[floori(state.timer/60.),int(state.timer)%60]
			etched(wave_info,Vector2(1866,50),25,291,PAPER,.74,4,HORIZONTAL_ALIGNMENT_RIGHT)
		if details:
			etched("%d $     •     "%p.coins+l("Lives","Жизни")+"  %d"%p.life,Vector2(1866,88),24,295,BONE,.8,4,HORIZONTAL_ALIGNMENT_RIGHT)
		var y:=111.
		for k in state.players:
			if k==me: continue
			var m:Dictionary=state.players[k]
			etched(Prefs.NAMES[m.slot]+("   +" if m.down>0 else ""),Vector2(53,y),21,206,PAPER,.75,3,HORIZONTAL_ALIGNMENT_LEFT)
			gauge(60,y+22,102,m.hp/100.,1)
			y+=61.
		if p.reload>0: hint(l("Reloading","Перезарядка"),631)
	if p.hp<=0:
		hint(l("Waiting for rescue","Ожидание помощи")+"   %d"%ceili(p.down) if p.down>0 else l("Spectating","Наблюдение"),597)
	elif p.search>=0: search_list(p.search)
	elif shop<0:
		sights(p.gun,hit_time)
		if state.phase==Patrol.Phase.PREP and (state.time<6. or state.wave>0 and state.timer>40.):
			ribbon(l("HOLD LIBERTY SQUARE","УДЕРЖИВАЙТЕ ПЛОЩАДЬ СВОБОДЫ"),137)
		if state.phase==Patrol.Phase.EXIT:
			ribbon(l("BOARD AT NORTH TERMINAL","НА ПОСАДКУ У СЕВЕРНОЙ ПРИСТАНИ"),137)
			mark(District.EXIT+Vector3.UP*2,"%d m   %.1f / 3"%[p.pos.distance_to(District.EXIT),state.hold])
		elif state.phase==Patrol.Phase.FIGHT and state.remaining<=2:
			for enemy in state.foes.values(): mark(enemy.pos+Vector3.UP*2.15,"%d m"%p.pos.distance_to(enemy.pos))
		if state.phase!=Patrol.Phase.EXIT:
			dispatch_guide(p)
		if state.mark_time>0: mark(state.marker,"•")
		var near:=state.focus(me)
		if not near.is_empty():
			var relay:=l("Find the recording at Bellevue Hotel","Найдите запись в гостинице «Бельвю»")
			if state.rescue==Patrol.Rescue.REPORTED:
				relay=l("Divert car   −25 salts","Перевести стрелку   −25 солей") if p.salts>=25 else l("Need 25 salts","Нужно 25 солей")
			var verb:String={"relay":relay,"record":l("Listen to Nora Bell","Слушать запись Норы Белл"),"med":l("Medical station","Аптечный автомат"),"shop":l("Supplies","Торговый автомат"),"cache":l("Search","Обыскать"),"revive":l("Revive","Поднять товарища"),"ride":l("Ride sky-line","Зацепиться за рельс")}[near[0]]
			if near[0]=="relay" and (state.rescue==Patrol.Rescue.UNKNOWN or p.salts<25):
				hint(verb,744)
			elif near[0]!="record" or recording<=0.:
				hint("[%s]   %s"%[Prefs.key_name("use"),verb],744)
		elif p.line>=0.: hint("[%s]   "%Prefs.key_name("jump")+l("Jump off","Спрыгнуть"),744)
		elif state.phase==Patrol.Phase.PREP and note_time<=0. and (state.time<12. or state.timer<15. or details):
			hint("[%s]   "%Prefs.key_name("ready")+(l("Ready","Готов") if p.ready else l("Ready for the wave","Начать волну")),747,19)
		elif p.salts<25 and note_time<=0.: hint(l("Low on salts. Search for supplies.","Соли на исходе. Поищите припасы."),711)
		if note_time>0.: hint(notice,692)
		if location_time>0. and state.time>6. and state.rescue!=Patrol.Rescue.ROUTING:
			label(l(place,PLACES_RU.get(place,place)).to_upper(),Vector2(800,79),24,BONE,410,HORIZONTAL_ALIGNMENT_CENTER,SERIF,5)
	if shop>=0: shop_panel(p)
	if recording>0. and Prefs.subtitles: etched(heading,Vector2(960,953),26,1290,PAPER,.79,4)
	if found and recording<=0 and note_time>0 and "[J]" in notice:
		icon(Vector2(1510,530),38,5)
		label(l("Clerk Nora Bell","Диспетчер Нора Белл"),Vector2(1470,591),19,CREAM,225,HORIZONTAL_ALIGNMENT_CENTER,TYPE,4)

func dispatch_guide(p:Dictionary) -> void:
	if state.rescue==Patrol.Rescue.SAFE: return
	if state.rescue==Patrol.Rescue.ROUTING:
		var close:bool=p.pos.distance_to(District.RELAY)<=4.5
		var text:=l("GUARD THE SWITCH","ОХРАНЯЙТЕ ПУЛЬТ") if close else l("RETURN TO THE SWITCH","ВЕРНИТЕСЬ К ПУЛЬТУ")
		ribbon(text+"   %.1f / 10"%state.route_time,165)
		if close: return
	var first:=state.rescue==Patrol.Rescue.UNKNOWN
	if first and (state.phase!=Patrol.Phase.PREP or state.time<7. or (state.time>16. and not Input.is_key_pressed(KEY_TAB))): return
	var point:=District.RECORD if first else District.RELAY
	var delta:Vector3=point-p.pos
	if delta.length()<2.72: return
	var local:=cam.global_basis.inverse()*delta
	var bearing:=atan2(local.x,-local.z)
	var at:=Vector2(800.+clampf(bearing*303.,-452.,452.),182 if state.rescue!=Patrol.Rescue.ROUTING else 223)
	var task:=l("Recording","Запись") if first else l("Switch","Пульт")
	diamond(at,11.,BLACK)
	diamond(at,8.,GOLD)
	diamond(at,4.,ZINC)
	if absf(bearing)>1.49:
		for dy in [-1,1]:
			draw_line(at+Vector2(signf(bearing)*14.,dy*5.),at+Vector2(signf(bearing)*20.,0),BONE,2.)
	label(task+"   %d "%roundi(delta.length())+l("m","м"),at+Vector2(0,23),18,BONE,220,HORIZONTAL_ALIGNMENT_CENTER,TYPE,4)

func mark(p:Vector3,t:String) -> void:
	if not cam or cam.is_position_behind(p): return
	var at:=cam.unproject_position(p)
	diamond(at,8,BLACK)
	diamond(at,6,GOLD)
	label(t,at-Vector2(0,22),17,BONE,165,HORIZONTAL_ALIGNMENT_CENTER,TYPE,4)

const MACHINE=preload("res://assets/interface/machine.svg")
const PRICES=preload("res://assets/interface/prices.svg")
const VISIBLE_ROWS=6

func set_shop(index:int,opening:=false) -> void:
	shop=posmod(index,Patrol.PRICE.size())
	if opening:
		first_row=0
		shop_pointer=MID
	first_row=clampi(first_row,maxi(0,shop-VISIBLE_ROWS+1),mini(shop,Patrol.PRICE.size()-VISIBLE_ROWS))
	queue_redraw()

func hover_shop(mouse:Vector2) -> void:
	# Releasing the captured cursor can synthesize motion at the crosshair.
	# Keep the selected row until the pointer really moves.
	if shop_pointer.distance_squared_to(mouse)<.5: return
	shop_pointer=mouse
	var index:=visible_item(mouse)
	if index>=0 and shop!=index: set_shop(index)

func visible_item(mouse:Vector2) -> int:
	mouse/=U
	var row:=roundi((mouse.y-376)/55.)
	if row<0 or row>=VISIBLE_ROWS or mouse.x<633 or mouse.x>992: return -1
	return first_row+row

func shop_panel(p:Dictionary) -> void:
	draw_rect(Rect2(0,0,1600,900),Color("090607d9"))
	plate(MACHINE,480,185,960,602)
	var goods:=Patrol.GOODS_RU if Prefs.ru else Patrol.GOODS
	var pictures:=[11,11,12,12,6,7,8,9]
	for line in VISIBLE_ROWS:
		var i:=first_row+line
		var y:=376.+line*55.
		var on:=shop==i
		draw_texture_rect_region(PRICES,Rect2(662*U,(y-25)*U,330*U,50*U),Rect2(0,100 if on else 0,660,100))
		seal(Vector2(663,y),28,pictures[i],not on)
		var unit:="%" if i<4 else ""
		var title:String=goods[i].to_upper()+"  [%d%s]"%[Patrol.STOCK[i],unit]
		etched(title,Vector2(693,y-1),26,223,Color("22180f") if on else Color("332517"),.69,0,HORIZONTAL_ALIGNMENT_LEFT)
		etched("%d $"%Patrol.PRICE[i],Vector2(964,y),24,44,PAPER if p.coins>=Patrol.PRICE[i] else Color("ff8264"),.71,2)
	draw_line(Vector2(997,349)*U,Vector2(997,681)*U,Color("493124"),4.)
	var top:=349.+first_row*41.5
	draw_line(Vector2(997,top)*U,Vector2(997,top+249)*U,GOLD,2.)
	seal(Vector2(1154,381),87,pictures[shop])
	var amount:=str(Patrol.STOCK[shop])+("%" if shop<4 else "")
	etched(goods[shop].to_upper()+"  ["+amount+"]",Vector2(1154,492),28,236,PAPER,.71,2)
	var gain:=Patrol.available(p,shop)
	etched([l("Restores health.","Восстанавливает здоровье."),l("Replenishes salts.","Восполняет запас солей."),l("Supplies ammunition.","Пополняет боезапас.")][mini(2,shop/2)],Vector2(1154,531),24,231,PAPER,.81,2)
	var status:=l("Full","Полный") if gain<=0 else (l("Too costly","Дорого") if p.coins<Patrol.PRICE[shop] else l("Buy","Купить"))
	etched(status,Vector2(1157,704),27,99,Color("1b0e08"),.81,0)
	chain(Vector2(814,706)*U,33*U,[LINE,BRASS,INK,OXIDE])
	etched("$",Vector2(814,684),19,27,PAPER,.99,1)
	var pocket:="%05d"%p.coins
	draw_rect(Rect2(751*U,694*U,125*U,37*U),LINE)
	for i in 5:
		var x:=762+i*21
		draw_rect(Rect2(x*U,699*U,20*U,27*U),Color("b78d5a"))
		draw_rect(Rect2(x*U,704*U,20*U,15*U),BONE)
		etched(pocket[i],Vector2(x+10,712),24,20,Color("271609"),.92,0)
	if gain>0 and p.coins>=Patrol.PRICE[shop]:
		etched(l("[ENTER]   Buy","[ENTER]   Купить"),Vector2(1045,753),22,171,PAPER,.78,3)
	prompt_button(Vector2(912 if gain<=0 or p.coins<Patrol.PRICE[shop] else 832,755),"B",true,l("Back","Назад"))
