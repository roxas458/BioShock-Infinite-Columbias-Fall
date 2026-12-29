class_name HUD
extends "res://ui/letterpress.gd"
var shop:=-1
var state:Patrol
var me:=0
var cam:Camera3D
var notice:=""
var note_time:=0.
var location_time:=0.
var place:=""
var recording:=0.
var found:=false
var last_kills:=0
var hit_time:=0.
var heading:=""
var faded:=false
const MID=Vector2(800,450)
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
	var fill:Color=[MAROON,Color("22435a"),Color("28525a"),Color("703a1c"),Color("171313"),Color("3c583d")][kind]
	chain(p,r,[BLACK,BRASS,BLACK,BONE,OXIDE,INK,fill])
	var z:=r/26.
	var c:=BONE if kind!=1 else LIGHT
	match kind:
		0:
			for a in [Vector2(16,5),Vector2(5,16)]: draw_rect(Rect2(p-a*z*.5,a*z),c)
		1:
			var poly:=PackedVector2Array()
			for v in [Vector2(-1,-11),Vector2(6,-11),Vector2(1,-2),Vector2(7,-2),Vector2(-5,12),Vector2(-2,2),Vector2(-8,2)]: poly.append(p+v*z)
			draw_colored_polygon(poly,c)
		2:
			for i in [-1,0,1]:
				var at:=p+Vector2(i*6,-1)*z
				draw_rect(Rect2(at+Vector2(-2,-5)*z,Vector2(4,13)*z),c)
				draw_circle(at+Vector2.UP*5*z,2*z,c)
		3: label("$",p,roundi(r*.88),c,r*1.1)
		5: star(p,r*.46,c)

func meter(p:Vector2,w:float,pct:float,c:Color,segments:=1) -> void:
	draw_rect(Rect2(p-Vector2(6,7),Vector2(w+12,14)),BLACK)
	draw_rect(Rect2(p-Vector2(4,5),Vector2(w+8,10)),Color("453a39"))
	var amt:=w*clampf(pct,0.,1.)
	draw_rect(Rect2(p-Vector2(0,4),Vector2(amt,9)),c)
	draw_rect(Rect2(p-Vector2(0,3),Vector2(amt,2)),c.lightened(.48))
	for i in segments+1:
		var x:=Vector2(i*w/segments,0)
		draw_line(p+x-Vector2(0,6),p+x+Vector2(0,6),BRASS if i==0 or i==segments else BLACK,2.)

func ribbon(t:String,y:float) -> void:
	var w:=clampf(TYPE.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+89.,339.,690.)
	var a:=Vector2(800,y)
	for s in [-1,1]:
		var end:=a+Vector2(s*(w/2-5),8)
		var flap:=PackedVector2Array()
		for q in [Vector2(-18,-16),Vector2(34,-16),Vector2(22,0),Vector2(36,24),Vector2(-13,15)]:
			flap.append(end+Vector2(q.x*s,q.y))
		draw_colored_polygon(flap,Color("581a12"))
		draw_polyline(flap,BLACK,2.,true)
	var b:=Rect2(a-Vector2(w/2,17),Vector2(w,34))
	draw_rect(b.grow(4),BLACK)
	draw_rect(b.grow(2),BRASS)
	draw_rect(b,MAROON)
	draw_rect(Rect2(b.position+Vector2(0,2),Vector2(w,12)),Color("93271f"))
	for s in [-1,1]: star(a+Vector2(s*(w/2-17),0),6,GOLD)
	label(t,a-Vector2(0,1),22,CREAM,w-52,HORIZONTAL_ALIGNMENT_CENTER,TYPE,3)

func hint(t:String,y:float,sz:=21) -> void:
	var width:=minf(840.,TYPE.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x+68)
	draw_rect(Rect2(800-width*.5,y-17,width,35),Color("180f10a0"))
	draw_line(Vector2(817-width*.5,y-17),Vector2(783+width*.5,y-17),Color("fac4778a"))
	label(t,Vector2(800,y),sz,CREAM,width-20,HORIZONTAL_ALIGNMENT_CENTER,TYPE,3)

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
		hint(l("ENTER    Return to menu","ENTER    Главное меню"),683)
		return
	if faded: return
	var a:=Vector2(62,45)
	for h in [-9,9]: draw_line(a,a+Vector2(43,h),BLACK,11.)
	meter(Vector2(101,35),91,p.shield/50.,Color("ffbf23"))
	meter(Vector2(101,54),132,p.hp/100.,HEALTH)
	icon(a,26,0)
	for i in p.life: diamond(Vector2(56+i*13,79),4.,BONE)
	var y:=103.
	for k in state.players:
		if k==me: continue
		var m:Dictionary=state.players[k]
		label(Prefs.NAMES[m.slot]+("   +" if m.down>0 else ""),Vector2(44,y),17,CREAM,165,HORIZONTAL_ALIGNMENT_LEFT,TYPE,4)
		meter(Vector2(48,y+21),91,m.hp/100.,HEALTH)
		y+=53
	var wave_info:=l("WAVE","ВОЛНА")+"  %d / %d"%[maxi(1,state.wave+int(state.phase==Patrol.Phase.PREP)),Patrol.WAVES]
	if state.phase==Patrol.Phase.FIGHT: wave_info+="    •    %d"%state.remaining
	elif state.phase==Patrol.Phase.EXIT: wave_info=l("AIRSHIP","ДИРИЖАБЛЬ")+"    %d"%ceili(state.timer)
	else: wave_info+="     %d:%02d"%[floori(state.timer/60.),int(state.timer)%60]
	label(wave_info,Vector2(1551,46),22,CREAM,280,HORIZONTAL_ALIGNMENT_RIGHT,TYPE,5)
	label("%d   $"%p.coins,Vector2(1551,76),20,BONE,190,HORIZONTAL_ALIGNMENT_RIGHT,TYPE,4)
	if shop<0:
		icon(Vector2(68,841),32,1)
		draw_line(Vector2(97,842),Vector2(119,842),BLACK,8.)
		meter(Vector2(117,842),163,p.salts/100.,Color("258cf5"),4)
		draw_rect(Rect2(1411,823,113,36),PLATE)
		icon(Vector2(1534,841),33,2)
		if p.gun>0:
			label(str(p.ammo[p.gun]),Vector2(1450,840),33,BONE,56)
			label("/ "+str(p.reserve[p.gun]),Vector2(1486,841),17,CREAM,47)
		else: label(l("Baton","Дубинка"),Vector2(1453,841),21,CREAM,80)
		if p.reload>0: hint(l("Reloading","Перезарядка"),631)
	if p.hp<=0:
		hint(l("Waiting for rescue","Ожидание помощи")+"   %d"%ceili(p.down) if p.down>0 else l("Spectating","Наблюдение"),597)
	elif p.search>=0: contents(p.search)
	elif shop<0:
		draw_circle(MID,2.,CREAM)
		for j in 4:
			var dir:=Vector2.UP.rotated(j*PI*.5)
			var r:=15. if p.gun==3 else 6.
			draw_line(MID+dir*r,MID+dir*(r+6),BLACK,3.)
			draw_line(MID+dir*r,MID+dir*(r+6),CREAM,1.)
			if hit_time>0.: draw_line(MID+dir.rotated(.785)*7,MID+dir.rotated(.785)*16,HEALTH,2.)
		if state.phase==Patrol.Phase.PREP and (state.time<6. or state.wave>0 and state.timer>40.):
			ribbon(l("HOLD LIBERTY SQUARE","УДЕРЖИВАЙТЕ ПЛОЩАДЬ СВОБОДЫ"),111)
		if state.phase==Patrol.Phase.EXIT:
			ribbon(l("BOARD AT NORTH TERMINAL","НА ПОСАДКУ У СЕВЕРНОЙ ПРИСТАНИ"),111)
			mark(District.EXIT+Vector3.UP*2,"%d m   %.1f / 3"%[p.pos.distance_to(District.EXIT),state.hold])
		elif state.phase==Patrol.Phase.FIGHT and state.remaining<=2:
			for enemy in state.foes.values(): mark(enemy.pos+Vector3.UP*2.15,"%d m"%p.pos.distance_to(enemy.pos))
		if state.mark_time>0: mark(state.marker,"•")
		var near:=state.focus(me)
		if not near.is_empty():
			var verb:String={"med":l("Medical station","Аптечный автомат"),"shop":l("Supplies","Торговый автомат"),"cache":l("Search","Обыскать"),"revive":l("Revive","Поднять товарища"),"ride":l("Ride sky-line","Зацепиться за рельс")}[near[0]]
			hint("[%s]   %s"%[Prefs.key_name("use"),verb],744)
		elif p.line>=0.: hint("[%s]   "%Prefs.key_name("jump")+l("Jump off","Спрыгнуть"),744)
		elif state.phase==Patrol.Phase.PREP and note_time<=0.:
			hint("[%s]   "%Prefs.key_name("ready")+(l("Ready","Готов") if p.ready else l("Ready for the wave","Начать волну")),747,19)
		elif p.salts<25 and note_time<=0.: hint(l("Low on salts. Search for supplies.","Соли на исходе. Поищите припасы."),711)
		if note_time>0.: hint(notice,692)
		if location_time>0. and state.time>6.:
			label(place.to_upper(),Vector2(800,79),24,BONE,410,HORIZONTAL_ALIGNMENT_CENTER,SERIF,5)
	if shop>=0: shop_panel(p)
	if recording>0. and Prefs.subtitles: hint(heading,792)
	if found and recording<=0 and note_time>0:
		icon(Vector2(1510,530),38,5)
		label(l("Clerk Nora Bell","Диспетчер Нора Белл"),Vector2(1470,591),19,CREAM,225,HORIZONTAL_ALIGNMENT_CENTER,TYPE,4)

func mark(p:Vector3,t:String) -> void:
	if not cam or cam.is_position_behind(p): return
	var at:=cam.unproject_position(p)
	diamond(at,8,BLACK)
	diamond(at,6,GOLD)
	label(t,at-Vector2(0,22),17,BONE,165,HORIZONTAL_ALIGNMENT_CENTER,TYPE,4)

func contents(i:int) -> void:
	for j in 3:
		var at:=MID+Vector2(56+(42 if j==1 else 0),-57+55*j)
		var amount:int=Patrol.LOOT[i][j]
		var desc:String=[l("Health","Здоровье"),l("Salts","Соли"),l("Silver Eagles","Серебряные орлы")][j]
		draw_rect(Rect2(at+Vector2(16,-14),Vector2(202,28)),PLATE)
		icon(at,32,([0,1,3][j] if amount else 4))
		label(desc+"  +%d"%amount if amount else l("Empty","Пусто"),at+Vector2(38,0),20,CREAM,176,HORIZONTAL_ALIGNMENT_LEFT)
	hint("[%s]  "%Prefs.key_name("use")+l("Take all      [Esc]  Cancel","Взять всё      [Esc]  Отмена"),589)

func shop_panel(p:Dictionary) -> void:
	draw_rect(Rect2(0,0,1600,900),Color("100911be"))
	for s in [-1,1]:
		var mid:=MID+Vector2(s*266,0)
		chain(mid,183,[BLACK,BRASS,OXIDE,DARK])
		for i in 9:
			var a:=Vector2(s*169,0).rotated((i-4)*.231)
			chain(mid+a,12,[BLACK,OXIDE,GOLD,BONE if i==4 else OXIDE])
	chain(Vector2(800,338),177,[BLACK,BRASS,DARK,OXIDE,ZINC])
	var frame:=Rect2(430,252,740,396)
	for j in [[24,BLACK],[20,OXIDE],[14,BONE],[12,BRASS],[5,BLACK],[0,ZINC]]:
		draw_rect(frame.grow(j[0]),j[1])
	for x in [423,1177]:
		for y in [245,655]:
			chain(Vector2(x,y),11,[BLACK,OXIDE,BRASS,GOLD])
			draw_line(Vector2(x-4,y+4),Vector2(x+4,y-4),BLACK,2.)
	label(l("FAIRHAVEN SUPPLY","СНАБЖЕНИЕ"),Vector2(800,210),25,BONE,225,HORIZONTAL_ALIGNMENT_CENTER,SERIF)
	var goods:=Patrol.GOODS_RU if Prefs.ru else Patrol.GOODS
	for i in 8:
		var y:=292.+i*44
		var on:=shop==i
		draw_rect(Rect2(477,y-18,320,36),BONE if on else Color("af9164"))
		draw_rect(Rect2(739,y-18,62,36),Color("465634") if p.coins>=Patrol.PRICE[i] else MAROON)
		icon(Vector2(475,y),22,mini(2,i/2))
		label(goods[i].to_upper()+"   +"+str(Patrol.STOCK[i]),Vector2(503,y),20,INK,226,HORIZONTAL_ALIGNMENT_LEFT)
		label(str(Patrol.PRICE[i])+" $",Vector2(769,y),18,BONE,56)
	draw_line(Vector2(827,257),Vector2(827,643),BRASS,6)
	icon(Vector2(996,334),72,mini(2,shop/2))
	label(goods[shop].to_upper(),Vector2(996,442),26,CREAM,287)
	rule(Vector2(996,471),211,BRASS)
	var gain:=Patrol.available(p,shop)
	label([l("Restores health","Восстанавливает здоровье"),l("Refills salts","Пополняет соли"),l("Adds ammunition","Добавляет боеприпасы")][mini(2,shop/2)],Vector2(996,507),21,BONE,289)
	var status:=l("Full","Полный запас") if gain<=0 else (l("Too expensive","Не хватает монет") if p.coins<Patrol.PRICE[shop] else "[ENTER]   "+l("Purchase","Купить"))
	label(status,Vector2(996,591),23,CREAM,268)
	draw_rect(Rect2(548,626,164,50),BRASS)
	draw_rect(Rect2(551,629,158,44),BLACK)
	label("$  %05d"%p.coins,Vector2(630,650),26,BONE,148,HORIZONTAL_ALIGNMENT_CENTER,SERIF)
	hint(l("↑ ↓   Choose      Enter   Buy      Esc   Back","↑ ↓   Выбор      Enter   Купить      Esc   Назад"),727)
