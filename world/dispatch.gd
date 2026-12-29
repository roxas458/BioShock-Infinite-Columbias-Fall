extends Node3D
## Franklin's interlocking machine and the hotel evacuation service.
const D=preload("res://world/deco.gd")
const AX=Vector3(PI/2,0,0)
const SIDE=Vector3(0,0,PI/2)
const BLUE="173147"
const RED="9c3525"
var pointer:=Node3D.new()
var passenger:=D.Layout.new()
var switch_lamps:Array[MeshInstance3D]=[]
var lever:=Node3D.new()
var last:=-1

func _ready() -> void:
	var board:=D.Layout.new()
	add_child(board)
	board.position=District.RELAY
	board.rotation.y=PI/2
	D.box(board,Vector3(0,1.26,-.32),Vector3(3.21,2.54,.41),"wood")
	D.box(board,Vector3(0,1.4,-.08),Vector3(2.46,2.08,.12),BLUE)
	for s in [-1,1]:
		var x:float=1.27*s
		D.disc(board,Vector3(x,1.3,0),.093,2.46,"trim")
		for y in [.49,.62,2.28,2.39]:
			D.disc(board,Vector3(x,y,0),.148,.067,"brass")
		for j in 8:
			D.disc(board,Vector3(s*1.075,.74+j*.201,.042),.044,.063,"bulb",AX)
	for row in [[.14,2.85,.19],[.48,2.58,.11],[2.46,2.97,.071],[2.59,3.21,.19]]:
		D.box(board,Vector3(0,row[0],-.15),Vector3(row[1],row[2],.54),"wood")
		D.box(board,Vector3(0,row[0]+.052,.137),Vector3(row[1],.018,.04),"brass")
	D.box(board,Vector3(0,2.217,.026),Vector3(2.03,.319,.063),RED)
	D.sign_text(board,Vector3(0,2.219,.067),"B E L L E V U E    •    0 7",.138,"white")
	for ring in [[.59,.07,"trim"],[.56,.116,"ink"],[.523,.156,"brass"],[.487,.207,"white"]]:
		D.disc(board,Vector3(0,1.46,ring[1]),ring[0],.086,ring[2],AX)
	for i in 41:
		var tick:=D.pivot(board,Vector3(0,1.46,.263))
		tick.rotation.z=(i-20)*.076
		D.box(tick,Vector3(0,.419,0),Vector3(.013,.108 if i%5==0 else .046,.01),"ink" if i>6 else RED)
	D.sign_text(board,Vector3(0,1.26,.261),"P A S S E N G E R S",.064,"ink")
	board.add_child(pointer)
	pointer.position=Vector3(0,1.459,.296)
	D.box(pointer,Vector3(0,.158,0),Vector3(.023,.466,.026),RED)
	D.disc(pointer,Vector3.ZERO,.058,.099,"ink",AX)
	D.disc(pointer,Vector3(0,0,.062),.033,.036,"brass",AX)
	for s in [-1,1]:
		for i in 3:
			var q:=Vector3(.811*s,1.131+i*.332,.069)
			D.disc(board,q,.133,.16,"trim",AX)
			var bulb:=D.ball(self,board.transform*(q+Vector3.BACK*.125),Vector3.ONE*.173,RED)
			switch_lamps.append(bulb)
	D.box(board,Vector3(0,.482,.244),Vector3(2.092,.828,.74),"wood")
	D.box(board,Vector3(0,.913,.225),Vector3(2.24,.13,.9),"trim")
	for s in [-1,1]:
		for j in 4:
			D.disc(board,Vector3(s*(.29+j*.19),.998,.384),.075,.093,"ink")
			D.disc(board,Vector3(s*(.29+j*.19),1.052,.384),.053,.046,"brass")
	board.add_child(lever)
	lever.position=Vector3(0,.97,.499)
	D.disc(lever,Vector3(0,.128,0),.032,.265,"trim")
	D.disc(lever,Vector3(0,.26,0),.061,.234,RED,SIDE)
	for s in [-1,1]: D.disc(lever,Vector3(.12*s,.26,0),.059,.028,"brass",SIDE)
	D.lamp(self,board.transform*Vector3(0,2.16,1.25),"ffb955",.91,3.2)
	D.batch(board)
	build_car()
	update_dispatch(Patrol.Rescue.UNKNOWN,0.,0.,-1.)

func build_car() -> void:
	add_child(passenger)
	var tracks:=D.Layout.new()
	add_child(tracks)
	D.box(tracks,Vector3(11.25,8.231,-4),Vector3(3.6,.27,6.6),"wood")
	for k in 6:
		var z:float=-6.66+k*1.05
		D.rod(tracks,Vector3(9.71,8.31,z),Vector3(9.71,9.13,z),.055,BLUE)
	D.rod(tracks,Vector3(9.71,9.13,-6.79),Vector3(9.71,9.13,-1.22),.056,"brass")
	for s in [-1,1]:
		var x:float=8.5+s*.82
		D.rod(tracks,Vector3(x,11.3,-91),Vector3(x,11.3,.5),.066,"trim")
		D.box(passenger,Vector3(0,0,s*3.1),Vector3(2.12,2.17,.169),BLUE)
		D.box(passenger,Vector3(0,.02,s*3.211),Vector3(1.81,1.42,.09),"trim")
		D.box(passenger,Vector3(0,.02,s*3.271),Vector3(1.73,1.34,.04),RED)
		D.sign_text(passenger,Vector3(0,.14,s*3.312),"07",.533,"white",0 if s==1 else PI)
		D.sign_text(passenger,Vector3(0,-.331,s*3.312),"BELLEVUE",.156,"white",0 if s==1 else PI)
		for j in [-1,1]:
			D.disc(passenger,Vector3(s*.82,1.633,j*2.08),.286,.151,"trim",SIDE)
			D.rod(passenger,Vector3(s*.82,1.633,j*2.08),Vector3(s*.82,1.107,j*2.52),.08,BLUE)
			D.ball(passenger,Vector3(s*.759,-.813,j*3.255),Vector3.ONE*.209,"bulb")
		for i in 8:
			D.box(passenger,Vector3(s*1.073,.386,(i-3.5)*.732),Vector3(.082,.925,.632),"bulb")
			D.box(passenger,Vector3(s*1.133,.512,(i-3.5)*.732),Vector3(.045,.054,.642),"wood")
	D.box(passenger,Vector3.ZERO,Vector3(2.13,2.16,6.2),BLUE)
	for y in [-1.04,-.211,1.047]:
		D.box(passenger,Vector3(0,y,0),Vector3(2.32,.132,6.43),"trim")
	D.box(passenger,Vector3(0,-.636,0),Vector3(2.16,.671,6.25),RED)
	D.batch(passenger)
	D.batch(tracks)

func update_dispatch(stage:int,seconds:float,clock:float,departed:float) -> void:
	var pct:=seconds/Patrol.RELAY_SECONDS
	pointer.rotation.z=lerpf(1.52,-1.52,pct)
	lever.rotation.x=.8 if stage<Patrol.Rescue.ROUTING else -.59
	var lit:=ceili(pct*6.)
	if lit!=last:
		last=lit
		for i in 6: switch_lamps[i].material_override=D.material("neon" if i<lit else "wine")
	var t:=maxf(0.,clock-departed) if stage==Patrol.Rescue.SAFE else 0.
	passenger.position=Vector3(8.5,9.51,-4.-minf(4.,t)*minf(4.,t)*.907-maxf(0.,t-4.)*7.256)
	passenger.visible=t<13.
