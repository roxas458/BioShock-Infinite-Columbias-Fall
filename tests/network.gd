extends Node

# Exercise real UDP / ENet transport, including the lobby and an in-wave reconnect.
var link:=Link.new()
var seat:=0
var lobby_vote:=false
var next_wave:=false
var firing:=false
var passed:=false
var rejoined:=false
var join_after:=0
var original_peer:=0
var started:=0
var reported:=false
var redirected:=false
var placed:=false

func _ready() -> void:
	seat=int(OS.get_cmdline_user_args()[0])
	started=Time.get_ticks_msec()
	link.name="Link"
	add_child(link)
	link.problem.connect(fail)
	link.enter("host" if seat==0 else "client","127.0.0.1",seat,1001+seat)
	if link.mode=="host": print("HOST LISTENING")

func fail(reason:String) -> void:
	printerr("NETWORK FAILURE ",seat," ",reason)
	get_tree().quit(1)

func _physics_process(_dt:float) -> void:
	var stamp:=Time.get_ticks_msec()
	if stamp-started>40000:
		fail("timeout %d players, phase %d, time %.2f"%[link.sim.players.size(),link.sim.phase,link.sim.time])
		return
	if join_after>0:
		if stamp>join_after:
			join_after=0
			link.enter("client","127.0.0.1",seat,1001+seat)
		return
	var sim:=link.sim
	if not sim.players.has(link.uid): return
	if sim.phase==Patrol.Phase.LOBBY:
		if not lobby_vote:
			lobby_vote=true
			link.command("ready")
		if seat==0 and sim.players.size()==4 and sim.all_ready(): sim.begin()
		return
	if not next_wave and sim.time>.22:
		next_wave=true
		link.command("ready")
	if sim.time<1.25: link.axis=Vector2(0,-1)
	else: link.axis=Vector2.ZERO
	if not firing and sim.time>.85:
		firing=true
		link.command("fire")
	if not passed and sim.time>1.55 and sim.players.size()==4 and sim.phase==Patrol.Phase.FIGHT and sim.foes.size()>0:
		for p in sim.players.values():
			if p.ack<=0 or p.pos.z>16.9 or p.count!=1: return
		passed=true
		for id in sim.players:
			if sim.players[id].slot==3: original_peer=id
		print("REPLICATED ",seat," 4 players, movement, fire, enemies")
	if not passed: return
	if seat==3 and sim.time>2.25 and not rejoined:
		link.stop()
		rejoined=true
		join_after=stamp+340
		return
	if sim.time<4.2 or sim.players.size()!=4 or sim.players.has(original_peer): return
	# Fixture only places the clients. Discovery, payment and completion use
	# the same RPCs and replicated state as a real patrol.
	if seat==0 and not placed:
		placed=true
		for p in sim.players.values():
			if p.slot==1: p.pos=District.RECORD+Vector3.LEFT*2.
			if p.slot==2: p.pos=District.RELAY+Vector3.RIGHT*2.
	if seat==1 and not reported and link.sim.focus(link.uid)==["record",0]:
		reported=true
		link.command("use")
	if seat==2 and not redirected and sim.rescue==Patrol.Rescue.REPORTED:
		redirected=true
		link.command("use")
	if sim.rescue!=Patrol.Rescue.SAFE: return
	for p in sim.players.values():
		if p.coins!=119 or (p.slot==2 and p.salts!=75): fail("incorrect dispatch reward")

	for p in sim.players.values():
		if p.slot==3 and p.count==1 and p.pos.z<16.9 and p.ack>0:
			print("NETWORK PASS ",seat," reconnect and shared rescue confirmed, received=",link.packets," sent=",link.sent)
			set_physics_process(false)
			await get_tree().create_timer(1. if seat==0 else .45).timeout
			link.stop()
			get_tree().quit(0)
			return
