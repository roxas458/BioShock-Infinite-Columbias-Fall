extends Node

## One ENet endpoint per process. Each officer issues ordinary inputs based on
## its own replicated view. Only the host chooses a seed and starts the round.
const ROUTE:=[Vector3(0,0,10),Vector3(-4,0,6),Vector3(-4,0,-12),Vector3(0,0,-23),District.EXIT]
const TOTAL:=51 # 12 + 17 + 22 for a full squad
var link:=Link.new()
var seat:=0
var voted:=-2
var step:=0
var bought:=false
var requested:=false
var confirmed:=false
var observed_supplies:=false
var waves:=0
var next_reload:=0.
var previous_phase:=Patrol.Phase.LOBBY
var started:=0

func _ready() -> void:
	seat=int(OS.get_cmdline_user_args()[0])
	started=Time.get_ticks_msec()
	link.name="Link"
	add_child(link)
	link.problem.connect(fail)
	link.enter("host" if seat==0 else "client","127.0.0.1",seat,1201+seat)
	if link.mode=="host":
		link.sim.rng.seed=707
		print("HOST LISTENING")

func fail(why:String) -> void:
	var sim:=link.sim
	printerr("NETWORK FAILURE ",seat," ",why," phase=",sim.phase," time=",sim.time,
		" wave=",sim.wave," kills=",sim.squad_kills," step=",step)
	for p in sim.players.values():
		printerr("  ",p.slot," pos=",p.pos," hp=",p.hp," ammo=",p.ammo," ready=",p.ready)
	get_tree().quit(1)

func move_to(p:Dictionary,goal:Vector3,margin:=.55) -> bool:
	var diff:Vector3=goal-p.pos
	if diff.length()<margin: return true
	link.yaw=0.
	link.pitch=0.
	link.axis=Vector2(diff.x,diff.z).normalized()
	if diff.length()>2.: link.buttons=Patrol.RUN
	return false

func collect(p:Dictionary) -> bool:
	var sim:=link.sim
	# Different peers buy rounds and search the booth. Everyone waits for
	# the charge, stock and loot state to replicate before voting.
	if seat==1 and not bought:
		if move_to(p,Vector3(3.6,0,17.2)) and sim.focus(link.uid)==["shop",0]:
			bought=true
			link.command("buy",4)
		return false
	if seat==2 and not confirmed:
		if not move_to(p,Vector3(-5.65,0,23.1)): return false
		if not requested and sim.focus(link.uid)==["cache",6]:
			requested=true
			link.command("use")
		elif p.search==6:
			confirmed=true
			link.command("use")
		return false
	if not move_to(p,District.SPAWN+Patrol.OFFSETS[seat]): return false
	if not (sim.looted & (1<<6)): return false
	for member in sim.players.values():
		if member.slot==1 and member.coins==81 and member.reserve[1]==72:
			observed_supplies=true
	return observed_supplies

func fight(p:Dictionary) -> void:
	var sim:=link.sim
	var origin:=sim.eye(p)
	var closest:=INF
	for foe in sim.foes.values():
		var target:Vector3=foe.pos+Vector3.UP*1.6
		var distance:=origin.distance_to(target)
		if distance>=closest or not sim.town.clear(origin,target): continue
		closest=distance
		var direction:=origin.direction_to(target)
		link.yaw=atan2(-direction.x,-direction.z)
		link.pitch=asin(direction.y)
		link.buttons=Patrol.ADS|Patrol.FIRE
	if closest==INF and p.ammo[p.gun]<5 and p.reload==0. and sim.time>next_reload:
		next_reload=sim.time+.5
		link.command("reload")

func _physics_process(_dt:float) -> void:
	var sim:=link.sim
	if Time.get_ticks_msec()-started>180000:
		fail("timeout")
		return
	if not sim.players.has(link.uid): return
	var p:Dictionary=sim.players[link.uid]
	link.axis=Vector2.ZERO
	link.buttons=0
	if sim.phase!=previous_phase:
		print("PEER ",seat," phase=",Patrol.Phase.keys()[sim.phase]," wave=",sim.wave,
			" kills=",sim.squad_kills," t=",snappedf(sim.time,.1))
		previous_phase=sim.phase
	match sim.phase:
		Patrol.Phase.LOBBY:
			if voted==-2:
				voted=-1
				link.command("ready")
			if seat==0 and sim.players.size()==4 and sim.all_ready(): sim.begin()
		Patrol.Phase.PREP:
			if voted==sim.wave: return
			if sim.wave==0 and not collect(p): return
			voted=sim.wave
			link.command("ready")
		Patrol.Phase.FIGHT:
			waves|=1<<(sim.wave-1)
			fight(p)
		Patrol.Phase.EXIT:
			if step<ROUTE.size() and move_to(p,ROUTE[step],.7): step+=1
		Patrol.Phase.LOST: fail("squad lost")
		Patrol.Phase.WON:
			if not observed_supplies or sim.players.size()!=4 or sim.squad_kills!=TOTAL or waves!=7 or sim.hold<3.:
				fail("incorrect shared result")
				return
			var total:=0
			for member in sim.players.values():
				if member.hp<=0 or member.pos.distance_to(District.EXIT)>3.8 or member.count==0:
					fail("missing officer or shots")
					return
				total+=member.kills
			if total!=TOTAL:
				fail("individual totals disagree")
				return
			print("NETWORK PASS ",seat," purchase, search, 3 waves, ",total," defeats, 4 evacuated")
			set_physics_process(false)
			await get_tree().create_timer(1.5 if seat==0 else .7).timeout
			link.stop()
			get_tree().quit(0)
