extends SceneTree
var failures:=0
var checks:=0

func check(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func _init() -> void:
	var sim:=Patrol.new()
	for i in 4: check(sim.enlist(i+1,0,10+i),"join")
	check(not sim.enlist(5,2,15),"four seats only")
	check(sim.players[4].slot==3,"resolve competing officer requests")
	check(not sim.begin(),"ready gate")
	for i in 4: sim.action(i+1,"ready")
	check(sim.begin(),"start")
	var p:Dictionary=sim.players[1]
	var q:Dictionary=sim.players[2]
	p.pos=Vector3(3.66,0,17.1)
	var money:int=p.coins
	sim.action(1,"buy",0)
	check(p.coins==money,"full item is free of charges")
	p.hp=10
	sim.action(1,"buy",0)
	check(p.coins==money-36 and p.hp==90,"pay once for kit")
	p.coins=0
	sim.action(1,"buy",4)
	check(p.reserve[1]==60,"no overdraft")
	p.coins=89
	p.pos=District.SPAWN
	sim.action(1,"buy",1)
	check(p.coins==89,"remote purchase refused")
	p.pos=Vector3(2.84,0,13.43)
	check(sim.focus(1)==["cache",4],"doorway selects cabinet, not shop through wall")
	sim.action(1,"use")
	sim.action(1,"cancel")
	check(p.search==-1 and sim.looted==0,"cancel leaves cache untouched")
	p.pos=District.STORES[0]+Vector3.BACK
	q.pos=p.pos
	for id in [1,2]: sim.action(id,"use")
	check(p.search==0 and q.search==0,"preview from two peers")
	sim.action(1,"use")
	sim.action(2,"use")
	check(p.coins==101 and q.coins==89 and q.search==-1,"atomic loot")
	q.grace=0.
	sim.damage(2,200)
	check(q.down>0. and q.hp==0,"down")
	sim.action(1,"use")
	check(q.hp==55 and q.life==2 and p.rescues==1,"rescue")
	sim.leave(2)
	check(sim.enlist(99,2,11) and sim.players[99].hp==55,"rejoin retains resources")
	p.pos=District.POSTS[0]
	sim.action(1,"use")
	for i in 120: sim.tick(1./60.)
	check(p.pos.y>6. and p.line>0.,"riding")
	for i in 170: sim.tick(1./60.)
	check(p.pos.distance_to(District.POSTS[1])<.1 and p.line<0.,"arrival")
	sim.action(1,"power")
	check(p.salts==75,"power cost")
	sim.action(1,"power")
	check(p.salts==75,"power rate")
	sim.steer(1,Vector2(12.,0.),0,0.,0.,7)
	sim.steer(1,Vector2.ZERO,0,0.,0.,4)
	check(p.move==Vector2.RIGHT,"clamped input ignores obsolete packet")
	for i in [1,3,4,99]: sim.action(i,"ready")
	sim.tick(.0167)
	check(sim.phase==Patrol.Phase.FIGHT,"unanimous start")
	var stream:=Replication.new()
	var parts:=Replication.encode(sim.snapshot())
	var out:Array=[]
	for i in range(parts.size()-1,-1,-1): out=stream.accept(7,i,parts.size(),parts[i])
	check(out.size()==15 and out[4].size()==4,"snapshot")
	check(stream.accept(6,0,1,parts[0]).is_empty(),"old snapshot")
	var solo:=Patrol.new()
	solo.enlist(1,0,1)
	solo.action(1,"ready")
	solo.begin()
	for i in [1,0]:
		solo.players[1].grace=0.
		solo.damage(1,300)
		solo.tick(.02)
		check(solo.players[1].life==i,"reserve life")
	check(solo.phase==Patrol.Phase.LOST,"defeat")
	check_dispatch()
	check_equipment()
	check_routes()
	run_shift()
	print("PATROL CHECKS ",checks," FAILED ",failures)
	quit(1 if failures else 0)

func run_shift() -> void:
	var sim:=Patrol.new()
	sim.rng.seed=707
	sim.enlist(1,0,1)
	sim.action(1,"ready")
	sim.begin()
	var p:Dictionary=sim.players[1]
	var step:=0
	for tick in 60*260:
		if sim.phase==Patrol.Phase.PREP: sim.action(1,"ready")
		var axis:=Vector2.ZERO
		var flags:=0
		var yaw:=0.
		var pitch:=0.
		if sim.phase==Patrol.Phase.FIGHT:
			var best:=INF
			for e in sim.foes.values():
				var a:=sim.eye(p)
				var target:Vector3=e.pos+Vector3.UP*1.35
				var distance:=a.distance_to(target)
				if distance<best and sim.town.clear(a,target):
					best=distance
					var dir:=a.direction_to(target)
					yaw=atan2(-dir.x,-dir.z)
					pitch=asin(dir.y)
					flags=Patrol.FIRE|Patrol.ADS
			if best==INF and p.ammo[p.gun]<5: sim.action(1,"reload")
		elif sim.phase==Patrol.Phase.EXIT:
			var waypoints:=[Vector3(0,0,10),Vector3(-4,0,6),Vector3(-4,0,-12),Vector3.ZERO+Vector3.FORWARD*23, District.EXIT]
			if step<waypoints.size():
				var direction:Vector3=waypoints[step]-p.pos
				if direction.length()<.32: step+=1
				else: axis=Vector2(direction.x,direction.z).normalized()
				flags=Patrol.RUN
		elif sim.phase in [Patrol.Phase.LOST,Patrol.Phase.WON]: break
		sim.steer(1,axis,flags,yaw,pitch,tick+1)
		sim.tick(1./60.)
	print("SOLO phase=",sim.phase," waves=",sim.wave," kills=",p.kills," alive=",p.life," at=",p.pos," time=",sim.time)
	if not sim.foes.is_empty():
		for e in sim.foes.values(): print("Remaining ",e.pos)
	check(sim.phase==Patrol.Phase.WON and sim.wave==3 and p.kills==24,"full three-wave patrol with normal inputs")


func check_routes() -> void:
	var sim:=Patrol.new()
	sim.enlist(1,0,1)
	var p:Dictionary=sim.players[1]
	var targets:=[District.SPAWN,District.EXIT,Vector3(-17,0,3),Vector3(17,0,-4),Vector3(4,0,3)]
	for spot in District.ENTRY:
		check(not sim.town.blocked(spot),"free entry %s"%spot)
		if sim.town.blocked(spot): continue
		for target in targets:
			p.pos=target
			sim.spawn(0,spot)
			var enemy:Dictionary=sim.foes[sim.serial]
			for frame in 60*24:
				sim.time+=1./60.
				sim.enemy_turn(sim.serial,enemy,1./60.)
				if enemy.attack>0.: break
			check(enemy.attack>0.,"melee route %s to %s stopped at %s"%[spot,target,enemy.pos])
			sim.foes.clear()
			sim.paths.clear()

func check_dispatch() -> void:
	var sim:=Patrol.new()
	for id in [1,2]:
		sim.enlist(id,id-1,id)
		sim.action(id,"ready")
	sim.begin()
	var a:Dictionary=sim.players[1]
	var b:Dictionary=sim.players[2]
	a.pos=District.RELAY+Vector3.RIGHT*2.
	sim.action(1,"use")
	check(sim.rescue==Patrol.Rescue.UNKNOWN and a.salts==100,"cannot redirect before discovery")
	b.pos=District.RECORD+Vector3.LEFT*2.
	sim.action(2,"use")
	check(sim.rescue==Patrol.Rescue.REPORTED,"dispatch shared")
	a.salts=0
	sim.action(1,"use")
	check(sim.rescue==Patrol.Rescue.REPORTED,"relay needs power")
	a.salts=50
	sim.action(1,"use")
	sim.action(1,"use")
	check(a.salts==25 and sim.rescue==Patrol.Rescue.ROUTING,"charge once for signal")
	for i in 180: sim.tick(1./60.)
	a.pos=District.SPAWN
	for i in 120: sim.tick(1./60.)
	check(is_equal_approx(sim.route_time,2.),"unguarded relay loses charge")
	b.pos=District.RELAY+Vector3.RIGHT*2.
	for i in 540: sim.tick(1./60.)
	check(sim.rescue==Patrol.Rescue.SAFE and a.coins==119 and b.coins==119,"relief officer completes rescue")
	sim.action(2,"use")
	check(a.coins==119 and sim.departed>0.,"no repeat credit")
	var copy:=Patrol.new()
	copy.receive(sim.snapshot())
	check(copy.rescue==Patrol.Rescue.SAFE and copy.departed==sim.departed,"late join sees rescue")
	for i in 4:
		var point:Vector3=District.MED+Vector3(-.25,0,1.43)+Patrol.OFFSETS[i]
		check(not sim.town.blocked(point),"clear respawn %d"%i)
	a.pos=District.STORES[3]+Vector3.UP*3.
	for i in 80: sim.tick(1./60.)
	check(is_equal_approx(a.pos.y,.86) and not sim.town.blocked(a.pos),"landing on supply crate")

func check_equipment() -> void:
	var sim:=Patrol.new()
	sim.enlist(1,0,9)
	sim.action(1,"ready")
	sim.begin()
	var p:Dictionary=sim.players[1]
	p.pos=Vector3(-5.74,0,23.011)
	check(not sim.town.blocked(p.pos),"approach station cabinet")
	p.hp=50
	sim.action(1,"weapon",2)
	check(p.previous==1 and p.gun==2,"current and reserve weapon badges")
	sim.action(1,"use")
	sim.action(1,"weapon",3)
	sim.action(1,"power")
	check(p.search==6 and p.gun==2 and p.salts==100,"searching locks equipment")
	sim.action(1,"use")
	sim.action(1,"use")
	check(p.hp==65 and p.search==-1,"food is only consumed once")
	p.pos=Vector3(4.,0,8.)
	sim.spawn(1,Vector3(4.,0,2.))
	sim.spawn(1,Vector3(4.5,0,2.))
	sim.action(1,"switch")
	sim.action(1,"power")
	check(p.power==1 and sim.foes.is_empty() and p.kills==2,"fire burst hits a group")
	check(p.salts==100-Patrol.PULSE+2*4,"fire burst costs one cast and rewards both kills")
	sim.action(1,"switch")
	check(p.power==1,"cannot switch during cast")
	for i in 60: sim.tick(1./60.)
	sim.action(1,"switch")
	check(p.power==0,"switch back to electric arc")
	for flags in [Patrol.RUN,Patrol.DUCK]:
		p.pos=District.POSTS[0]
		p.line=-1.
		sim.action(1,"use")
		p.flags=flags
		for i in 60: sim.walk(p,1./60.)
		check(p.line>.3 if flags==Patrol.RUN else p.line<.16 and p.line>0.,"rail speed control")
