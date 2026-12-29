class_name Patrol
extends RefCounted

enum Phase { LOBBY, PREP, FIGHT, EXIT, WON, LOST }
enum Rescue { UNKNOWN, REPORTED, ROUTING, SAFE }
const RELAY_COST=25
const RELAY_SECONDS=10.
const FARE=30
var rescue:=Rescue.UNKNOWN
var route_time:=0.
var departed:=-1.

const RUN=1
const DUCK=2
const JUMP=4
const FIRE=8
const ADS=16
const WAVES=3
const ENEMIES=[[0,1,0,0,1,0],[1,2,0,1,2,0,1,0],[3,0,1,2,0,3,2,1,0,1]]
const OFFSETS=[Vector3.ZERO,Vector3(1.3,0,.4),Vector3(-1.3,0,.4),Vector3(0,0,1.5)]
const HEALTH=[68,81,155,100]
const ARMS=[0,1,3,2]
const COOLDOWN=[1.44,2.52,2.19,1.55]
const HARM=[16,10,19,13]
const SPEED=[3.35,2.46,2.07,2.87]
const REACH=[1.53,13.,7.,10.]
const PULSE=25
const PRICE=[36,14,67,19,8,11,13,16]
const STOCK=[80,20,100,25,12,30,8,8]
const GOODS=["Field kit","Bandage","Salts bottle","Salts vial","Revolver rounds","SMG magazine","Shotgun shells","Rifle rounds"]
const GOODS_RU=["Аптечный набор","Бинт","Бутыль солей","Флакон солей","Патроны к револьверу","Магазин для ПП","Картечь","Патроны к винтовке"]
# Each cache has a health, salts and coin slot. Zero means an empty slot.
const LOOT=[[25,25,12],[0,30,18],[45,0,14],[25,25,12],[15,0,0],[0,50,21],[15,0,0]]
signal effect(key:String,source:int,at:Vector3,hit:Vector3)
var town:=District.new()
var phase:=Phase.LOBBY
var players:Dictionary={}
var foes:Dictionary={}
var away:Dictionary={}
var token:Dictionary={}
var queue:Array=[]
var paths:Dictionary={}
var wave:=0
var remaining:=0
var time:=0.
var timer:=0.
var spawn_timer:=0.
var serial:=0
var looted:=0
var hold:=0.
var marker:=Vector3.ZERO
var mark_time:=0.
var squad_kills:=0
var rng:=RandomNumberGenerator.new()

func enlist(id:int,slot:int,identity:int) -> bool:
	if players.has(id) or players.size()>=4 or identity<1: return false
	var used:=[]
	for officer in players.values(): used.append(officer.slot)
	if identity in token.values(): return false
	if away.has(identity):
		var back:Dictionary=away[identity]
		if back.slot not in used: slot=back.slot
	slot=clampi(slot,0,3)
	while used.has(slot): slot=(slot+1)%4
	var p:Dictionary={
		"search":-1,"slot":slot,"pos":District.SPAWN+OFFSETS[slot],"yaw":0.,"pitch":0.,"move":Vector2.ZERO,"flags":0,"vy":0.,"speed":0.,
		"hp":100,"shield":50.,"salts":100,"coins":89,"gun":1,"previous":2,"power":0,"ammo":Arsenal.CLIP.duplicate(),"reserve":Arsenal.RESERVE.duplicate(),
		"ready":false,"reload":0.,"cool":0.,"grace":2.,"last_hurt":0.,"life":2,"down":0.,"kills":0,
		"line":-1.,"dir":0,"count":0,"cast":0.,"rest":0.,"ack":0,"rescues":0}
	if away.has(identity):
		p=away[identity]
		p.slot=slot
		p.ack=0
		p.ready=false
		p.move=Vector2.ZERO
		p.flags=0
		away.erase(identity)
	players[id]=p
	token[id]=identity
	return true

func leave(id:int) -> void:
	if not players.has(id): return
	if phase!=Phase.LOBBY: away[token[id]]=players[id]
	players.erase(id)
	token.erase(id)

func all_ready() -> bool:
	for p in players.values():
		if not p.ready and p.life>0: return false
	return not players.is_empty()

func begin() -> bool:
	if phase!=Phase.LOBBY or not all_ready(): return false
	phase=Phase.PREP
	timer=105.
	for p in players.values(): p.ready=false
	return true

func attack_wave() -> void:
	queue=ENEMIES[wave].duplicate()
	for i in (players.size()-1)*(wave+2): queue.append(rng.randi_range(0,mini(3,wave+1)))
	wave+=1
	remaining=queue.size()
	phase=Phase.FIGHT
	timer=0.
	spawn_timer=0.
	for p in players.values(): p.ready=false

func spawn(kind:int,at:Vector3) -> void:
	serial+=1
	foes[serial]={"pos":at,"yaw":0.,"hp":HEALTH[kind],"kind":kind,"cool":1.2,"stun":0.,"speed":0.,"attack":0.,"target":0,"flash":0.}
	paths[serial]={"points":PackedVector2Array(),"due":0.}

func eye(p:Dictionary) -> Vector3:
	return p.pos+Vector3.UP*(1.15 if p.flags&DUCK else 1.67)

static func look(yaw:float,pitch:float) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.RIGHT,pitch).rotated(Vector3.UP,yaw)

func steer(id:int,axis:Vector2,flags:int,yaw:float,pitch:float,seq:int) -> void:
	if not players.has(id) or not axis.is_finite() or not is_finite(yaw) or not is_finite(pitch): return
	var p:Dictionary=players[id]
	if seq<=p.ack: return
	p.ack=seq
	p.move=axis.limit_length()
	p.flags=flags&31
	p.yaw=wrapf(yaw,-PI,PI)
	p.pitch=clampf(pitch,-1.47,1.47)
	p.rest=0.

func walk(p:Dictionary,dt:float) -> void:
	if p.hp<=0: return
	if p.line>=0:
		var rate:=.241*(1.46 if p.flags&RUN else (.57 if p.flags&DUCK else 1.))
		p.line+=p.dir*dt*rate
		p.pos=District.cable(clampf(p.line,0.,1.))-Vector3.UP*2.35
		p.speed=35.*rate
		if p.line<0. or p.line>1. or p.flags&JUMP:
			p.line=-1.
			p.vy=2.2 if p.flags&JUMP else 0.
		return
	var pace:=2.2 if p.flags&DUCK or p.flags&ADS else (7.5 if p.flags&RUN else 4.65)
	var v:=Vector3(p.move.x,0,p.move.y).rotated(Vector3.UP,p.yaw)*pace
	p.speed=v.length()
	if p.flags&JUMP and p.vy==0. and p.pos.y<=town.landing_height(p.pos)+.01: p.vy=5.8
	p.vy-=16.5*dt
	p.pos=town.move(p.pos,v*dt)
	var floor_y:=town.landing_height(p.pos) if p.pos.y>0. and p.vy<0. else 0.
	p.pos.y=maxf(floor_y,p.pos.y+p.vy*dt)
	if p.pos.y==floor_y: p.vy=0.

func damage(id:int,amount:int) -> void:
	if not players.has(id): return
	var p:Dictionary=players[id]
	if p.hp<=0 or p.grace>0: return
	p.last_hurt=4.
	var absorb:=mini(floori(p.shield),amount)
	p.shield-=absorb
	p.hp=maxi(0,p.hp-amount+absorb)
	effect.emit("pain",id,p.pos,p.pos)
	if p.hp==0:
		p.down=16.
		p.search=-1
		p.pos.y=town.landing_height(p.pos)
		p.line=-1.
		p.reload=0.
		p.speed=0.

func defeat(key:int,attacker:Dictionary,harm:int) -> void:
	if not foes.has(key): return
	var enemy:Dictionary=foes[key]
	enemy.hp-=harm
	enemy.flash=.18
	if enemy.hp>0: return
	attacker.coins+=7+enemy.kind*2
	attacker.kills+=1
	squad_kills+=1
	attacker.salts=mini(100,attacker.salts+4)
	foes.erase(key)
	paths.erase(key)
	remaining=maxi(0,remaining-1)

func fire(id:int,p:Dictionary) -> void:
	var w:int=p.gun
	if p.cool>0. or p.cast>0. or p.search>=0: return
	if p.reload>0. and (w!=3 or p.ammo[w]==0): return
	if w>0 and p.ammo[w]==0:
		reload_weapon(p)
		return
	p.reload=0.
	p.cool=Arsenal.DELAY[w]
	p.count+=1
	if w>0: p.ammo[w]-=1
	var from:=eye(p)
	var to:Vector3
	for pellet in (8 if w==3 else 1):
		var scatter:float=Arsenal.SPREAD[w]*(.32 if p.flags&ADS else 1.)
		var dir:=look(p.yaw+rng.randf_range(-scatter,scatter),p.pitch+rng.randf_range(-scatter,scatter))
		to=town.trace(from,from+dir*(2.45 if w==0 else 96.))
		var enemy_id:=0
		for k in foes:
			var base:Vector3=foes[k].pos
			var radius:=.61 if w==0 else .355
			var box:=AABB(base-Vector3(radius,0,radius),Vector3(radius*2,1.89,radius*2))
			var hit:Variant=box.intersects_segment(from,to)
			if hit!=null and from.distance_squared_to(hit)<from.distance_squared_to(to):
				enemy_id=k
				to=hit
		if enemy_id:
			defeat(enemy_id,p,Arsenal.DAMAGE[w]*(2 if to.y>1.48 else 1))
	effect.emit(Arsenal.SFX[w],id,from,to)

func reload_weapon(p:Dictionary) -> void:
	var w:int=p.gun
	if w and p.ammo[w]<Arsenal.CLIP[w] and p.reserve[w]>0 and p.reload<=0. and p.cast<=0.:
		p.reload=Arsenal.RELOAD[w]

func action(id:int,key:String,value:=0) -> void:
	if not players.has(id): return
	var p:Dictionary=players[id]
	if key=="ready" and phase in [Phase.LOBBY,Phase.PREP]:
		p.ready=not p.ready
		return
	if phase not in [Phase.PREP,Phase.FIGHT,Phase.EXIT] or p.hp<=0: return
	if p.search>=0 and key not in ["cancel","use"]: return
	match key:
		"switch":
			if p.cast==0.: p.power=1-p.power
		"weapon":
			if value>=0 and value<5 and value!=p.gun:
				p.previous=p.gun
				p.gun=value
				p.reload=0.
				p.cool=maxf(.26,p.cool)
		"reload": reload_weapon(p)
		"fire": fire(id,p)
		"power":
			if p.salts<PULSE or p.cast>0. or p.reload>0.: return
			p.cast=.78
			p.salts-=PULSE
			var start:=eye(p)
			var forward:=look(p.yaw,p.pitch)
			if p.power==1:
				var target:=town.trace(start,start+forward*11.)
				for e in foes.values():
					var at:Vector3=e.pos+Vector3.UP
					var d:=start.distance_to(at)
					if d<start.distance_to(target) and forward.dot(start.direction_to(at))>.965 and town.clear(start,at):
						target=at
				var epicenter:=target-forward*.07
				for k in foes.keys():
					var at:Vector3=foes[k].pos+Vector3.UP
					var d:=epicenter.distance_to(at)
					if d<4.2 and town.clear(epicenter,at): defeat(k,p,roundi(117.-17.*d))
				effect.emit("flame",id,start,epicenter)
				return
			var any:=false
			for i in foes.keys():
				var e:Dictionary=foes[i]
				var q:Vector3=e.pos+Vector3.UP
				if start.distance_to(q)<13. and forward.dot(start.direction_to(q))>.48 and town.clear(start,q):
					e.stun=2.6
					e.attack=0.
					effect.emit("arc",id,start,q)
					any=true
					defeat(i,p,57)
			if not any: effect.emit("arc",id,start,town.trace(start,start+forward*11.))
			effect.emit("shock",id,start,start)
		"ping":
			marker=town.trace(eye(p),eye(p)+look(p.yaw,p.pitch)*35.)
			mark_time=6.
		"use": interact(id,p)
		"buy": purchase(id,p,value)
		"cancel": p.search=-1

func focus(id:int) -> Array:
	if not players.has(id): return []
	var p:Dictionary=players[id]
	if p.hp<1 or p.line>=0.: return []
	if p.search>=0 and p.pos.distance_to(District.STORES[p.search])<=2.42:
		return ["cache",p.search]
	for k in players:
		var mate:Dictionary=players[k]
		if mate.down>0. and p.pos.distance_to(mate.pos)<2.6 and town.clear(eye(p),mate.pos+Vector3.UP):
			return ["revive",k]
	if p.pos.distance_to(District.RECORD)<2.78: return ["record",0]
	if p.pos.distance_to(District.RELAY)<2.72 and rescue<Rescue.ROUTING:
		return ["relay",0]
	# Near the station doorway several interaction radii overlap. A machine
	# behind a wall must never take priority over the cabinet in front of us.
	var best:=[]
	var reach:=INF
	var here:Vector3=p.pos+Vector3.UP*2.18
	for item in [["ride",0,District.POSTS[0],2.38],["ride",1,District.POSTS[1],2.38],["shop",0,District.SHOP,2.52],["med",0,District.MED,2.52]]:
		var d:float=p.pos.distance_to(item[2])
		if d<reach and d<item[3] and town.clear(here,item[2]+Vector3.UP*2.18):
			reach=d
			best=[item[0],item[1]]
	for i in District.STORES.size():
		if looted&(1<<i): continue
		var d:float=p.pos.distance_to(District.STORES[i])
		if d<minf(reach,2.4) and town.clear(here,District.STORES[i]+Vector3.UP*2.18):
			reach=d
			best=["cache",i]
	return best

func interact(id:int,p:Dictionary) -> void:
	var target:=focus(id)
	if target.is_empty(): return
	var i:int=target[1]
	match target[0]:
		"revive":
			var ally:Dictionary=players[i]
			ally.down=0.
			ally.hp=55
			ally.grace=3.
			p.rescues+=1
			p.coins+=16
		"record":
			if rescue==Rescue.UNKNOWN: rescue=Rescue.REPORTED
			return
		"relay":
			if rescue!=Rescue.REPORTED or p.salts<RELAY_COST: return
			p.salts-=RELAY_COST
			rescue=Rescue.ROUTING
			effect.emit("action",id,p.pos,p.pos)
			return
		"ride":
			p.line=float(i)
			p.dir=1-i*2
			p.vy=0.
			p.yaw=0. if i==0 else PI
		"cache":
			if p.search!=i:
				p.search=i
				effect.emit("action",id,p.pos,p.pos)
				return
			looted|=1<<i
			p.coins+=LOOT[i][2]
			p.hp=mini(100,p.hp+LOOT[i][0])
			p.salts=mini(100,p.salts+LOOT[i][1])
			for other in players.values():
				if other.search==i: other.search=-1
	effect.emit("coin",id,p.pos,p.pos)

static func available(p:Dictionary,i:int) -> int:
	if i<0 or i>=PRICE.size(): return 0
	if i<2: return mini(STOCK[i],100-p.hp)
	if i<4: return mini(STOCK[i],100-p.salts)
	return mini(STOCK[i],Arsenal.RESERVE[i-3]*2-p.reserve[i-3])

func purchase(id:int,p:Dictionary,i:int) -> void:
	var offer:=focus(id)
	if offer.is_empty() or offer[0] not in ["shop","med"]: return
	var n:=available(p,i)
	if n<=0 or p.coins<PRICE[i]: return
	if i<2: p.hp+=n
	elif i<4: p.salts+=n
	else: p.reserve[i-3]+=n
	p.coins-=PRICE[i]
	effect.emit("coin",id,p.pos,p.pos)

func nearest(at:Vector3) -> int:
	var best:=INF
	var target:=0
	for k in players:
		var p:Dictionary=players[k]
		if p.hp<=0: continue
		var d:=at.distance_squared_to(p.pos)
		if d<best:
			best=d
			target=k
	return target

func enemy_turn(k:int,e:Dictionary,dt:float) -> void:
	e.flash=maxf(0.,e.flash-dt)
	e.cool=maxf(0.,e.cool-dt)
	e.stun=maxf(0.,e.stun-dt)
	e.speed=0.
	if e.stun>0: return
	var target:int=e.target if e.attack>0. else nearest(e.pos)
	if not players.has(target) or players[target].hp<=0:
		e.attack=0.
		return
	var p:Dictionary=players[target]
	var a:Vector3=e.pos+Vector3.UP*1.41
	var b:=eye(p)
	var dir:=a.direction_to(b)
	var delta:=a.distance_to(b)
	var kind:int=e.kind
	var clear:=town.clear(a,b)
	e.yaw=atan2(-dir.x,-dir.z)
	if e.attack>0.:
		e.attack=maxf(0.,e.attack-dt)
		if e.attack<=0.:
			e.cool=COOLDOWN[kind]
			if clear and delta<REACH[kind]+.5:
				damage(target,HARM[kind])
				effect.emit(Arsenal.SFX[ARMS[kind]],-k,a,b)
		return
	if clear and delta<REACH[kind]:
		e.target=target
		if e.cool<=0.: e.attack=.62 if kind==0 else .85
		return
	var path:Dictionary=paths[k]
	var goal:Vector3=p.pos
	goal.y=0.
	if not town.walkable_segment(e.pos,goal) or path.get("stuck",false):
		if path.due<=time:
			path.due=time+.47
			path.points=town.path_to(e.pos,goal)
		while path.points.size():
			var pt:Vector2=path.points[0]
			goal=Vector3(pt.x,0,pt.y)
			if e.pos.distance_to(goal)>.065: break
			path.points.remove_at(0)
	var v:Vector3=e.pos.direction_to(goal)
	for other in foes:
		if other==k: continue
		var diff:Vector3=e.pos-foes[other].pos
		if diff.length_squared()<.56: v+=diff.normalized()*.65
	v=v.normalized()
	var next:=town.move(e.pos,v*dt*SPEED[kind])
	path.stuck=e.pos.distance_squared_to(next)<.00001
	e.pos=next
	e.speed=SPEED[kind]
	e.yaw=atan2(-v.x,-v.z)

# The dispatch line is a squad objective. The server alone charges the
# operator, checks presence, and books passengers onto the departing car.
func update_dispatch(dt:float) -> void:
	if rescue!=Rescue.ROUTING: return
	var defended:=false
	for member in players.values():
		if member.hp>0 and member.pos.distance_to(District.RELAY)<=4.5:
			defended=true
			break
	route_time=clampf(route_time+(dt if defended else -dt*.5),0.,RELAY_SECONDS)
	if route_time<RELAY_SECONDS: return
	rescue=Rescue.SAFE
	departed=time
	for member in players.values(): member.coins+=FARE
	effect.emit("signal",0,District.RELAY,District.RELAY)

func tick(dt:float) -> void:
	if phase not in [Phase.PREP,Phase.FIGHT,Phase.EXIT]: return
	time+=dt
	timer=maxf(0.,timer-dt)
	mark_time=maxf(0.,mark_time-dt)
	var standing:=0
	var alive:=0
	for p in players.values():
		if p.hp>0: standing+=1
	for id in players:
		var p:Dictionary=players[id]
		if p.life<=0: continue
		if p.down>0.:
			p.down=maxf(0.,p.down-dt)
			if standing==0: p.down=0.
			if p.down==0.:
				p.life-=1
				if p.life==0: continue
				p.pos=District.MED+Vector3(-.25,0,1.43)+OFFSETS[p.slot]
				p.vy=0.
				p.hp=100
				p.shield=50.
				p.grace=4.
		alive+=1
		if p.hp==0: continue
		p.rest+=dt
		if p.rest>.4:
			p.flags=0
			p.move=Vector2.ZERO
		walk(p,dt)
		if p.search>=0 and p.pos.distance_to(District.STORES[p.search])>2.42: p.search=-1
		for prop in ["cool","grace","last_hurt","cast"]: p[prop]=maxf(0.,p[prop]-dt)
		if p.last_hurt==0.: p.shield=minf(50.,p.shield+dt*11.)
		if p.reload>0.:
			p.reload=maxf(0.,p.reload-dt)
			if p.reload==0.:
				var w:int=p.gun
				var n:=mini(1 if w==3 else Arsenal.CLIP[w]-p.ammo[w],p.reserve[w])
				p.ammo[w]+=n
				p.reserve[w]-=n
				effect.emit("action",id,p.pos,p.pos)
				if w==3 and p.ammo[w]<5 and p.reserve[w]>0 and not p.flags&FIRE:
					reload_weapon(p)
		if p.flags&FIRE: fire(id,p)
	if alive==0:
		phase=Phase.LOST
		return
	update_dispatch(dt)
	if phase==Phase.PREP:
		if all_ready() or timer==0.: attack_wave()
	elif phase==Phase.FIGHT:
		spawn_timer-=dt
		if not queue.is_empty() and spawn_timer<=0. and foes.size()<10:
			var spot:Vector3=District.ENTRY[rng.randi_range(0,District.ENTRY.size()-1)]
			for attempt in 8:
				var closest:=nearest(spot)
				if closest==0 or players[closest].pos.distance_to(spot)>9.: break
				spot=District.ENTRY[rng.randi_range(0,District.ENTRY.size()-1)]
			spawn(queue.pop_front(),spot)
			spawn_timer=rng.randf_range(1.02,2.1)
		for id in foes: enemy_turn(id,foes[id],dt)
		if queue.is_empty() and foes.is_empty():
			if wave==WAVES:
				phase=Phase.EXIT
				timer=126.
			else:
				phase=Phase.PREP
				timer=45.
				looted=0
				for p in players.values():
					p.coins+=17
					p.salts=mini(100,p.salts+30)
	elif phase==Phase.EXIT:
		var together:=true
		for p in players.values():
			if p.life>0 and (p.hp<=0 or p.pos.distance_to(District.EXIT)>3.8): together=false
		hold=hold+dt if together else 0.
		if hold>=3.: phase=Phase.WON
		elif timer<=0.: phase=Phase.LOST

func snapshot() -> Array:
	return [phase,wave,timer,remaining,players,foes,time,hold,looted,marker,mark_time,squad_kills,rescue,route_time,departed]

func receive(data:Array) -> void:
	phase=data[0]
	wave=data[1]
	timer=data[2]
	remaining=data[3]
	players=data[4]
	foes=data[5]
	time=data[6]
	hold=data[7]
	looted=data[8]
	marker=data[9]
	mark_time=data[10]
	squad_kills=data[11]
	rescue=data[12]
	route_time=data[13]
	departed=data[14]
