class_name Link
extends Node

const PORT=28712
const VERSION=1
signal problem(message:String)
signal updated
signal sound(cue:String,id:int,a:Vector3,b:Vector3)
var sim:=Patrol.new()
var mode:="idle"
var uid:=1
var peer:ENetMultiplayerPeer
var seq:=0
var frame:=0
var sender:=Replication.new()
var wait_until:=0
var last_packet:=0
var ping:=0
var cooldowns:={}
var predicted:Dictionary={}
var pending:Array=[]
var paused:=false
var axis:=Vector2.ZERO
var buttons:=0
var yaw:=0.
var pitch:=0.
var packets:=0
var sent:=0
var net_time:=0.

func _ready() -> void:
	multiplayer.connected_to_server.connect(connected)
	multiplayer.connection_failed.connect(failed)
	multiplayer.server_disconnected.connect(failed)
	multiplayer.peer_disconnected.connect(depart)

func stop() -> void:
	mode="idle"
	wait_until=0
	if peer: peer.close()
	peer=null
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	uid=1
	last_packet=0
	ping=0
	paused=false
	axis=Vector2.ZERO
	buttons=0
	cooldowns.clear()
	predicted={}
	pending.clear()
	sender=Replication.new()
	seq=0
	frame=0
	packets=0
	sent=0
	net_time=0.
	yaw=0.
	pitch=0.

func enter(style:String,host:String,slot:int,identity:int) -> void:
	stop()
	sim=Patrol.new()
	sim.effect.connect(emit_effect)
	mode=style
	if mode=="solo":
		sim.enlist(1,slot,identity)
		sim.action(1,"ready")
		sim.begin()
		updated.emit()
		return
	peer=ENetMultiplayerPeer.new()
	var result:=peer.create_server(PORT,3) if mode=="host" else peer.create_client(host,PORT)
	if result!=OK:
		stop()
		problem.emit("udp")
		return
	multiplayer.server_relay=false
	multiplayer.multiplayer_peer=peer
	if mode=="host":
		sim.enlist(1,slot,identity)
		updated.emit()
	else:
		wait_until=Time.get_ticks_msec()+15000
		set_meta("join",[slot,identity])

func connected() -> void:
	if mode=="client":
		uid=multiplayer.get_unique_id()
		var args:Array=get_meta("join")
		hello.rpc_id(1,VERSION,args[0],args[1])

func failed() -> void:
	if mode!="client": return
	stop()
	problem.emit("failed")

func depart(id:int) -> void:
	if mode=="host":
		sim.leave(id)
		cooldowns.erase(id)
		updated.emit()

@rpc("any_peer","call_remote","reliable")
func hello(version:int,slot:int,identity:int) -> void:
	if mode!="host": return
	var id:=multiplayer.get_remote_sender_id()
	if sim.players.has(id): return
	if version!=VERSION or not sim.enlist(id,slot,identity):
		peer.disconnect_peer(id)
		return
	updated.emit()

func emit_effect(cue:String,id:int,a:Vector3,b:Vector3) -> void:
	sound.emit(cue,id,a,b)
	if mode=="host" and sim.players.size()>1: deliver.rpc(cue,id,a,b)

@rpc("authority","call_remote","unreliable",1)
func deliver(cue:String,id:int,a:Vector3,b:Vector3) -> void:
	sound.emit(cue,id,a,b)

func command(action:String,value:=0) -> void:
	if mode=="client":
		if sim.players.has(uid): request.rpc_id(1,action,value,yaw,pitch)
	elif sim.players.has(uid):
		sim.players[uid].yaw=yaw
		sim.players[uid].pitch=pitch
		sim.action(uid,action,value)
		if sim.phase==Patrol.Phase.LOBBY: updated.emit()

@rpc("any_peer","call_remote","reliable")
func request(action:String,value:int,heading:float,elevation:float) -> void:
	var id:=multiplayer.get_remote_sender_id()
	if mode!="host" or not sim.players.has(id) or not is_finite(heading) or not is_finite(elevation): return
	var now:=Time.get_ticks_msec()
	if action.length()>10 or now<cooldowns.get(id,0): return
	cooldowns[id]=now+9
	sim.players[id].yaw=wrapf(heading,-PI,PI)
	sim.players[id].pitch=clampf(elevation,-1.47,1.47)
	sim.action(id,action,value)
	if sim.phase==Patrol.Phase.LOBBY: updated.emit()

@rpc("any_peer","call_remote","unreliable_ordered",2)
func steer(v:Vector2,flags:int,h:float,tilt:float,serial:int) -> void:
	if mode=="host": sim.steer(multiplayer.get_remote_sender_id(),v,flags,h,tilt,serial)

@rpc("authority","call_remote","unreliable",3)
func accept(stamp:int,index:int,total:int,packet:PackedByteArray) -> void:
	if mode!="client": return
	var data:=sender.accept(stamp,index,total,packet)
	if data.is_empty() or not data[4].has(uid): return
	sim.receive(data)
	last_packet=Time.get_ticks_msec()
	wait_until=0
	packets+=1
	var old:=predicted
	predicted=sim.players[uid].duplicate()
	if old.is_empty():
		yaw=predicted.yaw
		pitch=predicted.pitch
	while pending.size()>0 and pending[0][0]<=predicted.ack: pending.pop_front()
	for entry in pending:
		predicted.move=entry[1]
		predicted.flags=entry[2]
		predicted.yaw=entry[3]
		sim.walk(predicted,entry[4])
	if not old.is_empty() and old.pos.distance_to(predicted.pos)<.7:
		predicted.pos=old.pos.lerp(predicted.pos,.28)
	updated.emit()

func broadcast() -> void:
	frame+=1
	var parts:=Replication.encode(sim.snapshot())
	for player in sim.players:
		if player==1: continue
		for i in parts.size(): accept.rpc_id(player,frame,i,parts.size(),parts[i])
	sent+=1

func _physics_process(dt:float) -> void:
	if mode=="idle" or (mode=="solo" and paused): return
	if wait_until>0:
		if Time.get_ticks_msec()>wait_until: failed()
		return
	if not sim.players.has(uid): return
	net_time+=dt
	seq+=1
	var active:=sim.phase in [Patrol.Phase.PREP,Patrol.Phase.FIGHT,Patrol.Phase.EXIT]
	if mode=="client":
		if active and not predicted.is_empty():
			predicted.move=axis
			predicted.flags=buttons
			predicted.yaw=yaw
			sim.walk(predicted,dt)
			pending.append([seq,axis,buttons,yaw,dt])
			if pending.size()>90: pending.pop_front()
			if seq%2==0: steer.rpc_id(1,axis,buttons,yaw,pitch,seq)
		if seq%60==0 and peer.get_peer(1):
			ping=peer.get_peer(1).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
		return
	if active:
		sim.steer(1,axis,buttons,yaw,pitch,seq)
		var before:=sim.phase
		sim.tick(dt)
		if before!=sim.phase: updated.emit()
	if mode=="host" and sim.players.size()>1 and net_time>=(.05 if active else .16):
		net_time=0.
		broadcast()
