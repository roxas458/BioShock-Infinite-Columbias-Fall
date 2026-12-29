class_name Skyline
extends Node3D
const D=preload("res://world/deco.gd")
const AX=Vector3(PI/2,0,0)
const SIDE=Vector3(0,0,PI/2)
const SAND="dec199"
const MILK="eddaba"
const COPPER="417573"
const SLATE="294050"
const RED="b1362d"
const OCEAN="15445e"
var rng=RandomNumberGenerator.new()
var boats:Array[Node3D]=[]
var sky:WorldEnvironment
var sun:DirectionalLight3D
var pier:Node3D
var stage:Node3D
var tower_clock:Node3D
var on_duty:=false
var shift_time:=0.
var approach:=0.
var docked:=false
var trams:Array[Node3D]=[]
var vigil:OmniLight3D
var crowd:Array[Rig]=[]
var time:=0.
var flags:Dictionary={}
var dispatch:=preload("res://world/dispatch.gd").new()
var rescue:=Patrol.Rescue.UNKNOWN
var route_time:=0.
var departed:=-1.
var lighting:=-1

func set_shift(wave:int) -> void:
	if lighting==wave: return
	lighting=wave
	var dusk:float=[0.,.09,.45,1.][wave]
	sun.light_color=Color("ffe1ad").lerp(Color("ff9754"),dusk)
	sun.rotation_degrees=Vector3(-50.+dusk*31.,-37.+dusk*15.,0)
	var env:=sky.environment
	env.ambient_light_color=Color("a7bbdc").lerp(Color("a68caf"),dusk)
	env.fog_light_color=Color("cadcfc").lerp(Color("eda57a"),dusk)
	env.sky.sky_material.set_shader_parameter("dusk",dusk)


func _ready() -> void:
	rng.seed=1912
	sky=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var pano:=ShaderMaterial.new()
	pano.shader=preload("res://world/sky.gdshader")
	pano.set_shader_parameter("clouds",preload("res://assets/art/FairhavenSky.hdr"))
	env.sky.sky_material=pano
	env.sky_rotation.y=1.3
	env.background_energy_multiplier=1.0
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("a7bbdc")
	env.ambient_light_energy=.53
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.92
	env.tonemap_white=4.
	env.fog_enabled=true
	env.fog_light_color=Color("cadcfc")
	env.fog_light_energy=.83
	env.fog_density=.0054
	env.fog_sky_affect=.025
	env.fog_sun_scatter=.066
	sky.environment=env
	add_child(sky)
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.add_to_group("sun")
	sun.light_color=Color("ffe1ad")
	sun.light_energy=Prefs.brightness*.0047
	sun.light_specular=.39
	sun.rotation_degrees=Vector3(-50,-37,0)
	sun.shadow_enabled=Prefs.shadows
	sun.directional_shadow_max_distance=78.
	sun.shadow_blur=1.6
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias=.046
	for row in [[30,3,-86,1.26],[-39,4,-68,.88],[59,2,-33,.97],[-54,-5,-11,1.05],[1,-5,-146,1.36],[-9,-7,-66,.48],[31,6,74,1.05],[-30,1,69,.9]]:
		var platform:=D.Layout.new()
		add_child(platform)
		platform.position=Vector3(row[0],row[1],row[2])
		platform.scale=Vector3.ONE*row[3]
		island(platform)
		D.batch(platform)
		for batch in platform.find_children("*","GeometryInstance3D",true,false):
			batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 3:
		var ship:=D.Layout.new()
		add_child(ship)
		airship(ship)
		ship.scale=Vector3.ONE*[1.05,.64,.41][i]
		ship.rotation.y=[-.34,.38,-.2][i]
		D.batch(ship)
		boats.append(ship)
	cloud_banks()
	stage=D.Layout.new()
	add_child(stage)
	ground()
	for h in District.HOUSES: house(h)
	terminal()
	railway()
	furniture()
	add_detail()
	transport()
	sanctuary()
	add_child(dispatch)
	D.batch(stage,30.)
	_process(0.)

func _process(dt:float) -> void:
	time=shift_time if on_duty else time+dt
	dispatch.update_dispatch(rescue,route_time,time,departed)
	boats[0].position=Vector3(13+sin(time*.023)*32,20+sin(time*.47)*.33,-51)
	boats[1].position=Vector3(35+sin(time*.033)*8,13+cos(time*.4)*.42,-27)
	boats[2].position=Vector3(-19+cos(time*.051)*7,11+sin(time*.5)*.37,-35)
	var arrival:=1.-smoothstep(0.,2.8,approach) if docked else 1.
	pier.position=Vector3(-14.*arrival,6.45+.19*sin(time*.89)+arrival*5.,-36.-arrival*26.)
	tower_clock.rotation.z=-time*.095
	for i in trams.size():
		var phase:=fposmod(time*.053+i*.333,1.)
		trams[i].position=Vector3(-3.2,11.3,-36.+phase*68.)
	vigil.light_energy=1.38+.046*sin(time*11.)+.056*sin(time*5.7)

func airship(g:Node3D) -> void:
	D.ball(g,Vector3.ZERO,Vector3(20,5.25,5.25),"e3bc7d")
	for j in 12:
		var a:=j*TAU/12
		for i in range(1,11):
			var t:=i*PI/12.
			var u:=(i+1)*PI/12.
			var dir:=Vector3(0,sin(a),cos(a))*2.655
			D.rod(g,Vector3.RIGHT*10.*cos(t)+dir*sin(t),Vector3.RIGHT*10.*cos(u)+dir*sin(u),.026,"trim")
	for k in range(1,12):
		var x:=cos(k*PI/12)*10.
		var r:=sin(k*PI/12)*2.65
		D.disc(g,Vector3(x,0,0),r,.156,"trim" if k%3 else OCEAN,SIDE)
	for k in 6:
		var a:=k*PI/3
		var fin:=D.pivot(g)
		fin.rotation.x=a
		D.box(fin,Vector3(7.7,1.86,0),Vector3(3.12,2.4,.15),RED,Vector3(0,0,-.32))
		D.box(fin,Vector3(7.76,2.54,.0),Vector3(3.48,.21,.17),MILK,Vector3(0,0,-.32))
		D.rod(fin,Vector3(6,1.6,0),Vector3(9.9,0,0),.09,SLATE)
	for x in [-9.55,9.55]: D.ball(g,Vector3(x,0,0),Vector3(1.2,1.8,1.8),"brass")
	for s in [-1,1]:
		for t in [-1,1]:
			D.rod(g,Vector3(t*4.5,-1.5,s*1.63),Vector3(t*2.8,-3.2,s*.8),.046,SLATE)
		D.ball(g,Vector3(2,-2.32,s*1.63),Vector3(2.6,.69,.69),SLATE)
		D.disc(g,Vector3(3,-2.32,s*1.63),.28,.6,"brass",SIDE)
	D.box(g,Vector3(-.6,-2.95,0),Vector3(7.9,1.05,1.63),SLATE)
	D.box(g,Vector3(-.6,-3.5,0),Vector3(7.5,.15,1.7),"brass")
	for i in 12:
		D.box(g,Vector3(-4+i*.59,-2.91,0),Vector3(.32,.43,1.66),"bulb")
	for s in [-1,1]:
		D.disc(g,Vector3(0,0,2.6*s),1.25,.11,OCEAN,AX)
		D.disc(g,Vector3(0,0,2.67*s),.93,.11,"brass",AX)
		D.box(g,Vector3(0,0,2.75*s),Vector3(1.07,1.07,.07),RED,Vector3(0,0,PI*.25))

func island(g:Node3D) -> void:
	for band in [[0.,15.,1.1,MILK],[-.91,14.4,.78,"trim"],[-2.,13.4,1.45,SLATE],[-3.2,11.,1.1,COPPER],[-4.5,7.8,2.,SLATE],[-6.,4.7,1.9,"trim"]]:
		D.disc(g,Vector3(0,band[0],0),band[1],band[2],band[3])
	for i in 15:
		var spoke:=D.pivot(g,Vector3.ZERO,i*TAU/15)
		D.rod(spoke,Vector3(0,-.5,14),Vector3(0,-6,4.7),.28,"trim")
		if i%2==0:
			var h:=rng.randf_range(3.,10.)
			var b:=D.pivot(spoke,Vector3(0,.35,9.))
			D.box(b,Vector3(0,h/2,0),Vector3(5.3,h,5.4),SAND if i%4==0 else MILK)
			for j in 3:
				D.box(b,Vector3((j-1)*1.47,h*.51,2.71),Vector3(.64,h*.68,.1),OCEAN)
			D.box(b,Vector3(0,h,0),Vector3(5.84,.39,5.96),"trim")
			D.draw(b,Vector3(0,h+1.23,0),Vector3(6,2.61,6),RED if i%4 else COPPER,"cone")
	var h:=rng.randf_range(14.,21.)
	D.disc(g,Vector3(0,h*.5,0),4.6,h,MILK)
	for i in 16:
		var col:=D.pivot(g,Vector3.ZERO,i*TAU/16.)
		D.box(col,Vector3(0,h*.52,4.55),Vector3(.94,h*.83,.14),OCEAN)
		D.disc(col,Vector3(.78,h*.5,4.66),.22,h,SAND)
	for j in [5.,10.,h-1.,h]: D.disc(g,Vector3(0,j,0),5.24,.42,SAND)
	D.ball(g,Vector3(0,h+.25,0),Vector3(9.7,10.,9.7),COPPER)
	for j in [0.,1.]: D.disc(g,Vector3(0,h+.55+j*.69,0),4.94,.18,"gold")
	D.disc(g,Vector3(0,h+5.33,0),1.,1.69,SAND)
	D.draw(g,Vector3(0,h+7.13,0),Vector3(2.9,2.9,2.9),"brass","cone")
	D.rod(g,Vector3(0,h+8.1,0),Vector3(0,h+11,0),.084,"trim")
	D.box(g,Vector3(1.31,h+10.,0),Vector3(2.6,1.4,.12),RED)

func ground() -> void:
	D.box(stage,Vector3(0,-.62,2),Vector3(44,1.16,50),"street")
	D.box(stage,Vector3(0,-.45,-28),Vector3(11.9,.86,10.1),"parquet")
	for s in [-1,1]:
		D.box(stage,Vector3(s*15.51,-.092,2),Vector3(12.99,.23,50),"onyx")
		for x in [5.1,5.44,8.94]:
			D.box(stage,Vector3(x*s,-.022,1),Vector3(.12,.052,44),"trim" if x<6 else SAND)
		for z in range(-22,26,2):
			D.box(stage,Vector3(s*9.24,.034,z),Vector3(.52,.11,1.95),SAND)
		for z in [-17.,-12.,-1.,9.,13.]:
			lamp(Vector3(s*9.42,0,z))
		for pair in [[Vector3(s*22,0,-23),Vector3(s*22,0,14)],[Vector3(s*6.,0,-23),Vector3(s*22,0,-23)],[Vector3(s*5.86,0,-23),Vector3(s*5.86,0,-33)],[Vector3(s*9.,0,14),Vector3(s*22.,0,14)]]:
			fence(pair[0],pair[1])
	for z in [-17.,-3.,10.]:
		bunting(Vector3(-12.4,8,z+1),Vector3(12.4,8,z-1))

func fence(a:Vector3,b:Vector3) -> void:
	var steps:=ceili(a.distance_to(b)/.6)
	for i in steps+1:
		var p:=a.lerp(b,float(i)/steps)
		D.disc(stage,p+Vector3.UP*.62,.055 if i%5 else .12,1.24,SLATE)
		if i%5==0: D.ball(stage,p+Vector3.UP*1.29,Vector3.ONE*.32,"brass")
	for y in [.21,1.,1.21]:
		D.rod(stage,a+Vector3.UP*y,b+Vector3.UP*y,.058,SLATE if y<1.2 else "brass")

func cloth(p:Vector3,wide:bool,ink:String,yaw:float) -> void:
	var n:=MeshInstance3D.new()
	var q:=QuadMesh.new()
	q.size=Vector2(2.5,1.55) if wide else Vector2(.76,1.08)
	n.mesh=q
	var key:=ink+str(wide)
	if not flags.has(key):
		var m:=ShaderMaterial.new()
		m.shader=preload("res://world/banner.gdshader")
		m.set_shader_parameter("flag",wide)
		m.set_shader_parameter("ink",Color(ink))
		flags[key]=m
	n.material_override=flags[key]
	n.rotation.y=yaw
	n.position=p
	add_child(n)

func bunting(a:Vector3,b:Vector3) -> void:
	var prev:=a
	for i in 25:
		var t:float=(i+1)/25.
		var p:=a.lerp(b,t)-Vector3.UP*1.17*sin(PI*t)
		D.rod(stage,prev,p,.017,SLATE)
		cloth((prev+p)/2-Vector3.UP*.53,false,[RED,MILK,OCEAN,MILK][i%4],.08)
		prev=p

func lamp(p:Vector3) -> void:
	var g:=D.pivot(stage,p)
	D.disc(g,Vector3(0,1.77,0),.065,3.54,SLATE)
	for j in [[.1,.26,.2],[.4,.165,.58],[.72,.19,.076],[3.25,.14,.12],[3.45,.31,.12]]:
		D.disc(g,Vector3(0,j[0],0),j[1],j[2],SLATE)
	D.ball(g,Vector3(0,3.81,0),Vector3(.54,.77,.54),"bulb")
	for i in 4:
		var n:=D.pivot(g,Vector3.ZERO,i*PI/2)
		D.rod(n,Vector3(.17,3.44,0),Vector3(.31,4.14,0),.028,"trim")
	D.draw(g,Vector3(0,4.23,0),Vector3(.8,.36,.8),SLATE,"cone")
	D.ball(g,Vector3(0,4.49,0),Vector3.ONE*.17,"brass")
func house(spec:Array) -> void:
	var base:Vector3=spec[0]
	var yaw:float=spec[1]
	var w:float=spec[2]
	var depth:float=spec[3]
	var color:String=spec[5]
	var g:=D.pivot(stage,base,yaw)
	var wall:=D.pivot(g,Vector3(0,0,-depth*.5))
	var stone:="stone" if yaw>0 else "render"
	D.box(g,Vector3(0,8.15,0),Vector3(w,8.3,depth),stone)
	if yaw==0.:
		D.box(g,Vector3(2.,2.,depth*.5),Vector3(w-4.,4.,.45),"stucco")
		D.box(g,Vector3(-6.,.615,depth*.5),Vector3(4.,1.23,.45),"wood")
		D.box(g,Vector3(-6.,3.541,depth*.5),Vector3(4.,.918,.45),"wood")
		for x in [-7.86,-6.25,-5.95,-4.29,-4.12]:
			D.box(g,Vector3(x,2.1,depth*.5),Vector3(.14,1.94,.39),"wood")
		for y in [1.35,2.88]:
			D.box(g,Vector3(-6.,y,depth*.5-.19),Vector3(4.,.142,.214),"wood")
		D.box(g,Vector3(-6.,1.25,depth*.5-.36),Vector3(4.,.092,.61),"trim")
		for j in 12:
			var x:float=-8.+j*.36
			D.disc(g,Vector3(x,.66,depth*.5+1.23),.038,1.36,SLATE)
		D.box(g,Vector3(-6.,1.39,depth*.5+1.23),Vector3(4.5,.1,.091),"trim")
		D.box(g,Vector3(-6.,.015,depth*.5+1.23),Vector3(4.55,.09,2.52),"stone")
	else:
		D.box(g,Vector3(0,2,depth*.5),Vector3(w,4,.45),"stucco")
	D.box(g,Vector3(0,.01,0),Vector3(w,.11,depth),"parquet")
	for s in [-1,1]:
		D.box(g,Vector3(s*w*.5,2,0),Vector3(.45,4,depth),stone)
		D.box(wall,Vector3(s*(w+5)*.25,2,0),Vector3((w-5)*.5,4,.45),stone)
		for y in [.24,1.04,3.8]:
			D.box(wall,Vector3(s*(w+5)*.25,y,-.235),Vector3((w-5)*.5,.18,.26),SAND if y>1 else COPPER)
		for j in 3:
			var panel:=D.pivot(g,Vector3(s*(w/2-.28),1.89,(j-1)*depth*.27),-s*PI/2)
			D.box(panel,Vector3.ZERO,Vector3(2.4,2.4,.11),"wood")
			D.box(panel,Vector3(0,0,.068),Vector3(2.23,2.23,.04),color)
			D.sign_text(panel,Vector3(0,0,.1),["1912","FAIRHAVEN","PATROL"][j],.29,"ivory")
		for x in [3.4,w*.5-.3]:
			var column:=D.pivot(wall,Vector3(s*x,0,-1.))
			D.disc(column,Vector3(0,2.,0),.285,4.,stone)
			for y in [.19,.44,3.54,3.87]:
				D.disc(column,Vector3(0,y,0),.427,.194,SAND)
				D.disc(column,Vector3(0,y+.11,0),.365,.04,"brass")
			for i in 12:
				D.disc(column,Vector3(.28*sin(i*PI/6),2,.28*cos(i*PI/6)),.033,2.93,SAND)
		for i in range(1,4):
			D.box(wall,Vector3(2.51*s,2,-.25+i*.12),Vector3(.19,4,.11),"wood")
		D.box(g,Vector3(s*3.,.54,depth*.16),Vector3(1.48,1.,1.),"wood")
		D.box(g,Vector3(s*3.,1.07,depth*.16),Vector3(1.6,.096,1.1),"trim")
		D.rod(wall,Vector3(s*5.51,4.,-.4),Vector3(s*5.51,5.9,-3.15),.049,"trim")
		var pos:=wall.global_transform*Vector3(s*5.51,5.,-3.1)
		cloth(pos+Basis(Vector3.UP,yaw-s*.23)*Vector3(1.25,0,0),true,RED,yaw-s*.23)
	for level in [4.1,4.49,8.18,11.98,12.42]:
		D.box(g,Vector3(0,level,0),Vector3(w+.99,.28,depth+1.31),SAND)
		D.box(g,Vector3(0,level+.19,0),Vector3(w+.84,.09,depth+1.17),"trim")
	for s in [-1,1]:
		var awning:=D.pivot(wall,Vector3(s*(w*.25+1.52),3.49,-.25))
		var span:float=(w*.5-3.78)/11.
		for k in 11:
			var canvas:=color if k%2==0 else "d69959"
			D.box(awning,Vector3((k-5)*span,0,-.76),Vector3(span,.07,1.65),canvas,Vector3(-.25,0,0))
			D.box(awning,Vector3((k-5)*span,-.31,-1.55),Vector3(span,.24,.05),canvas)
		for y in [.18,.94,1.31]:
			D.box(wall,Vector3(s*(w+5)*.25,y,.29),Vector3((w-5)*.5,.1,.23),"wood")
		for i in roundi(w):
			var x:float=2.57+i*(w-5.)/(w*2.)
			D.box(wall,Vector3(s*x,.69,.27),Vector3((w-5.)/(w*2.)-.011,1.34,.1),"wood")
	D.box(wall,Vector3(0,4.1,-.7),Vector3(w+.52,.35,2.12),stone)
	D.box(wall,Vector3(0,4.23,-1.74),Vector3(8.63,1.12,.25),"brass")
	D.box(wall,Vector3(0,4.23,-1.89),Vector3(8.42,.97,.061),color)
	D.sign_text(wall,Vector3(0,4.24,-1.95),spec[4],.493,"white",PI)
	var count:=roundi(w/3.15)
	for i in count:
		var x:float=(float(i)+.5)*w/count-w*.5
		for j in 3:
			if j==0 and absf(x)<3.54: continue
			window(wall,x,[1.91,6.17,9.9][j],color,j!=0)
		D.box(wall,Vector3(x,12.8,-.25),Vector3(.47,.67,.67),SAND)
		if i%2: D.box(g,Vector3(x,13.07,1),Vector3(.79,2,.81),"brick")
	for j in 2:
		var side:=D.pivot(g,Vector3((1-2*j)*w/2,0,0),PI*(j-.5))
		for k in 3:
			for y in [2.,6.17,9.9]: window(side,(k-1)*2.65,y,color,y>3.)
	for i in roundi(w*2.1):
		var x:float=(float(i)+.5)*w/roundi(w*2.1)-w*.5
		D.box(wall,Vector3(x,11.68,-.355),Vector3(.23,.41,.69),SAND)
		D.box(wall,Vector3(x,8.008,-.32),Vector3(.18,.146,.56),SAND)
	D.box(g,Vector3(0,12.67,0),Vector3(w-.21,.82,depth-.39),SLATE)
	for x in [-2.9,0,2.9]:
		D.rod(g,Vector3(x,4,1),Vector3(x,3.07,1),.029,"trim")
		D.ball(g,Vector3(x,3.,1),Vector3.ONE*.43,"bulb")
	if yaw>0: return
	D.box(g,Vector3(0,1.85,depth/2-.27),Vector3(4.,2.,.09),"wood")
	D.box(g,Vector3(0,1.85,depth/2-.36),Vector3(3.82,1.82,.12),color)
	D.sign_text(g,Vector3(0,1.94,depth/2-.45),"DISTRICT  07" if yaw==0 else "FAIRHAVEN",.48,"ivory",PI)
	D.sign_text(g,Vector3(0,1.39,depth/2-.45),"C O L U M B I A",.23,"white",PI)

func window(root:Node3D,x:float,y:float,ink:String,flowers:bool) -> void:
	var g:=D.pivot(root,Vector3(x,y,-.29))
	for s in [-1,1]:
		D.box(g,Vector3(.88*s,0.,-.06),Vector3(.12,2.2,.23),MILK)
		D.box(g,Vector3(.88*s,1.01,-.06),Vector3(.27,.18,.38),"trim")
	for i in 11:
		var t:=PI*i/10.
		D.box(g,Vector3(.88*cos(t),1.+.88*sin(t),-.03),Vector3(.18,.26,.23),MILK if i%2 else SAND,Vector3(0,0,t))
	D.box(g,Vector3.ZERO,Vector3(1.74,2.16,.19),SAND)
	D.box(g,Vector3(0,0,-.093),Vector3(1.49,2.01,.1),SLATE)
	for k in [-1,1]:
		for t in [-1,1]:
			D.box(g,Vector3(.354*t,.458*k,-.152),Vector3(.625,.85,.042),"547b8d" if k>0 else "355568")
	D.disc(g,Vector3(0,.98,0),.87,.2,SAND,AX)
	D.disc(g,Vector3(0,.98,-.051),.72,.14,SLATE,AX)
	for i in 5: D.rod(g,Vector3(0,.98,-.148),Vector3(.69*cos(i*PI*.25),.98+.69*sin(i*PI*.25),-.148),.028,"trim")
	for j in [-1,1]:
		D.box(g,Vector3(.37*j,0,-.186),Vector3(.019,1.91,.042),"b7a280")
	D.box(g,Vector3(0,-1.11,-.06),Vector3(2.13,.185,.55),SAND)
	D.box(g,Vector3(0,1.79,-.08),Vector3(.24,.34,.28),MILK)
	if flowers and x> -21:
		D.box(g,Vector3(0,-.88,-.28),Vector3(1.69,.29,.45),ink)
		D.box(g,Vector3(0,-.76,-.34),Vector3(1.61,.14,.42),"3f5123")
		for i in 6:
			flowers(g,Vector3(.3*i-.76,rng.randf_range(-.797,-.629),-.509),.93,i*1.78)

func railway() -> void:
	for i in 48:
		var a:=District.cable(i/48.)
		var b:=District.cable((i+1)/48.)
		D.rod(stage,a,b,.079,SLATE)
		D.rod(stage,a+Vector3.UP*.15,b+Vector3.UP*.15,.055,"trim")
		if i%5==1: D.disc(stage,a+Vector3.UP*.08,.087,.23,SLATE)
	for p in District.POSTS:
		var g:=D.pivot(stage,p)
		D.disc(g,Vector3(-.69,1.48,0),.125,2.96,SLATE)
		D.box(g,Vector3(-.38,2.88,0),Vector3(1.1,.19,.29),"trim")
		D.disc(g,Vector3(0,2.62,0),.44,.28,"brass",AX)
		D.disc(g,Vector3(0,2.62,0),.37,.31,OCEAN,AX)
		for yaw in [0.,PI]: D.sign_text(g,Vector3(0,2.62,.17*cos(yaw)),"07",.41,"white",yaw)
		D.box(g,Vector3(-.66,1.7,0),Vector3(.89,.64,.35),RED)
		for yaw in [0.,PI]: D.sign_text(g,Vector3(-.66,1.7,.2*cos(yaw)),"SKY LINE",.19,"white",yaw)

func terminal() -> void:
	pier=D.Layout.new()
	add_child(pier)
	pier.position=Vector3(0,6.45,-36)
	airship(pier)
	pier.scale=Vector3.ONE*1.14
	D.batch(pier)
	for s in [-1,1]:
		for z in [-22.7,-30.7]:
			var p:=Vector3(s*4.4,0,z)
			D.disc(stage,p+Vector3.UP*2.35,.24,4.7,COPPER)
			D.disc(stage,p+Vector3.UP*.61,.41,1.22,SLATE)
			D.ball(stage,p+Vector3.UP*4.86,Vector3.ONE*.53,"bulb")
			D.rod(stage,p+Vector3.UP*3.1,p+Vector3.UP*4.5-Vector3.RIGHT*s*1.96,.14,"trim")
			D.box(stage,p+Vector3.UP*1.37,Vector3(.67,.15,.65),"neon")
	D.box(stage,Vector3(0,4.42,-22.7),Vector3(9.9,1.26,.45),"brass")
	D.box(stage,Vector3(0,4.42,-22.48),Vector3(9.69,1.06,.17),OCEAN)
	D.sign_text(stage,Vector3(0,4.41,-22.32),"N O R T H    T E R M I N A L",.51,"white")
	for z in [-24,-26,-28,-30]:
		for s in [-1,1]: D.box(stage,Vector3(s*3.,.008,z),Vector3(.12,.07,1.91),"neon")
	D.box(stage,Vector3(0,.04,-32.62),Vector3(8,.19,.46),"trim")

func furniture() -> void:
	var g:=D.pivot(stage,Vector3(0,0,-4))
	for j in [[.12,2.42,.24,SAND],[.35,2.25,.25,MILK],[.79,2.05,.82,SAND],[1.11,2.24,.19,MILK],[1.22,2.03,.05,"469792"],[1.52,.88,.67,"trim"],[3.,.54,3.,COPPER],[4.3,.77,.24,"brass"]]:
		D.disc(g,Vector3(0,j[0],0),j[1],j[2],"stone" if j[3]==SAND else j[3])
	D.contact(g,Vector3(0,-.045,0),Vector2(7.6,7.6))
	for band in [[.255,2.32],[.492,2.12],[1.004,2.16],[1.2,2.21],[1.89,.71],[3.91,.63],[4.12,.7]]:
		D.disc(g,Vector3.UP*band[0],band[1],.057,"brass")
	for i in 16:
		var spoke:=D.pivot(g,Vector3.ZERO,i*PI/8.)
		D.disc(spoke,Vector3(0,.747,2.019),.199,.087,"trim",AX)
		D.disc(spoke,Vector3(0,.747,2.072),.139,.048,COPPER,AX)
		D.box(spoke,Vector3(0,.747,2.107),Vector3(.126,.126,.037),"brass",Vector3(0,0,.785))
		D.disc(spoke,Vector3(0,2.93,.519),.032,2.21,"trim")
	for a in [0.,PI]:
		var f:=D.pivot(g,Vector3.ZERO,a)
		D.disc(f,Vector3(0,5.35,0),1.19,.67,SLATE,AX)
		D.disc(f,Vector3(0,5.35,.37),1.125,.13,"trim",AX)
		D.disc(f,Vector3(0,5.35,.445),1.,.045,"bulb",AX)
		for i in 12:
			var hour:=D.pivot(f,Vector3(0,5.35,.48))
			hour.rotation.z=i*PI/6
			D.sign_text(hour,Vector3(0,.79,.023),["XII","XI","X","IX","VIII","VII","VI","V","IV","III","II","I"][i],.152,"ink")
			for j in 5:
				var ang:=j*PI/30.
				D.disc(hour,Vector3(.943*sin(ang),.943*cos(ang),0),.027 if j==0 else .014,.034,SLATE,AX)
		D.disc(f,Vector3(0,5.35,.55),.102,.067,SLATE,AX)
		D.rod(f,Vector3(0,5.35,.51),Vector3(-.51,5.54,.51),.056,SLATE)
		D.rod(f,Vector3(0,5.35,.52),Vector3(.57,5.88,.52),.044,SLATE)
	tower_clock=Node3D.new()
	add_child(tower_clock)
	tower_clock.position=Vector3(0,5.35,-3.45)
	D.box(tower_clock,Vector3(0,.32,0),Vector3(.023,.99,.032),RED)
	D.ball(g,Vector3(0,6.73,0),Vector3.ONE*.59,"brass")
	for s in [-1,1]:
		for z in [-15,6]:
			var planter:=D.pivot(stage,Vector3(s*7.9,0,z))
			D.box(planter,Vector3(0,.57,0),Vector3(3.1,1.14,2.1),"stone")
			for y in [.14,1.07]: D.box(planter,Vector3(0,y,0),Vector3(3.3,.17,2.29),MILK)
			for i in 17:
				var p:=Vector3(rng.randf_range(-1.22,1.22),rng.randf_range(1.2,1.4),rng.randf_range(-.75,.75))
				D.ball(planter,p,Vector3(.85,.51,.73),"556831" if i%2 else "818e3b")
				flowers(planter,p+Vector3.UP*.161,1.51,i*2.85)
			for i in 8:
				for side in [-1,1]:
					flowers(planter,Vector3((i-3.5)*.359,1.169,side*.88),1.25,side*i*2.06)
			for side in [-1,1]:
				for i in [-1,0,1]: flowers(planter,Vector3(side*1.426,1.183,.544*i),1.22,i*2.76)
			for y in [.25,.966]:
				D.box(planter,Vector3(0,y,0),Vector3(3.19,.041,2.182),"trim")
			for i in 11:
				D.box(planter,Vector3((i-5)*.255,.6,0),Vector3(.117,.681,2.14),"stone")
	for p in [District.SHOP,District.MED]:
		var unit:=D.pivot(stage,p)
		var shop:bool=p==District.SHOP
		D.box(unit,Vector3(0,1.,0),Vector3(1.26,2.,1.02),RED if shop else COPPER)
		for y in [.13,.87,1.93]:
			D.box(unit,Vector3(0,y,0),Vector3(1.4,.1,1.15),"brass")
		for s in [-1,1]:
			D.disc(unit,Vector3(.57*s,1.07,.53),.048,1.71,"trim")
		D.box(unit,Vector3(0,.5,.5),Vector3(.87,.41,.12),SLATE)
		D.disc(unit,Vector3(0,1.42,.51),.42,.16,"bulb",AX)
		D.sign_text(unit,Vector3(0,1.45,.62),"$$" if shop else "+",.49,"ink")
		D.box(unit,Vector3(0,2.26,0),Vector3(1.54,.53,.49),SLATE)
		D.sign_text(unit,Vector3(0,2.26,.26),"ARMORY" if shop else "FIRST AID",.28,"white")
	for i in District.STORES.size():
		var p:Vector3=District.STORES[i]
		var c:=D.pivot(stage,p)
		if i>=4:
			if i==6:
				c.rotation.y=PI
				for j in 17:
					D.box(c,Vector3((j-8)*.21,.66,-.742),Vector3(.202,1.31,.071),"wood")
				for y in [.11,1.25,1.36]:
					D.box(c,Vector3(0,y,-.696),Vector3(3.61,.083,.086),"wood")
				for k in 2:
					var direction:=1. if k else -1.
					for j in 16:
						D.box(c,Vector3(1.71*direction,.67,.193*j-.67),Vector3(.08,1.31,.183),"wood")
					for y in [.11,1.25,1.36]:
						D.box(c,Vector3(1.668*direction,y,.76),Vector3(.14,.08,2.98),"wood")
					D.box(c,Vector3(1.82*direction,2.19,.76),Vector3(.085,1.63,2.99),"547688")
					for zz in [-.65,.599,2.18]:
						D.box(c,Vector3(1.69*direction,2.03,zz),Vector3(.18,2.04,.16),"wood")
				D.lamp(self,p+Vector3(.66,1.6,-1.34),"ffcca2",1.62,3.8)
			cabinet(c)
			continue
		D.box(c,Vector3(0,.34,0),Vector3(.91,.67,.68),"wood")
		for s in [-1,1]: D.box(c,Vector3(s*.32,.34,0),Vector3(.07,.71,.71),"brass")
		D.box(c,Vector3(0,.56,0),Vector3(.96,.055,.72),"trim")
		D.box(c,Vector3(0,.38,0),Vector3(.08,.27,.71),"white")
		D.box(c,Vector3(0,.38,0),Vector3(.27,.08,.712),"white")

func cloud_banks() -> void:
	var vapor:=NoiseTexture2D.new()
	var n:=FastNoiseLite.new()
	n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency=.015
	n.fractal_octaves=5
	vapor.noise=n
	vapor.seamless=true
	vapor.width=512
	vapor.height=512
	for i in 23:
		var g:=MeshInstance3D.new()
		var q:=QuadMesh.new()
		q.size=Vector2(52.+rng.randf_range(-10,16),rng.randf_range(14.,25.))
		g.mesh=q
		var m:=ShaderMaterial.new()
		m.shader=preload("res://world/mist.gdshader")
		m.set_shader_parameter("vapor",vapor)
		m.set_shader_parameter("phase",i*.117)
		g.material_override=m
		var angle:=i*TAU/23.
		g.rotation.y=angle
		g.position=Vector3(0,rng.randf_range(-6.,-1.),-rng.randf_range(39.,63.)).rotated(Vector3.UP,angle)
		g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)

func cabinet(c:Node3D) -> void:
	D.box(c,Vector3(0,.71,0),Vector3(.93,1.42,.73),"wood")
	D.box(c,Vector3(0,.62,.374),Vector3(.67,.78,.024),"leather")
	D.box(c,Vector3(0,.62,.394),Vector3(.59,.7,.03),"wood")
	for s in [-1,1]:
		D.box(c,Vector3(s*.416,.74,.387),Vector3(.084,1.31,.1),"wood")
		D.box(c,Vector3(s*.408,.7,.446),Vector3(.012,1.16,.009),"trim")
	for i in 3:
		D.box(c,Vector3(0,1.43+.06*i,0),Vector3(1.09-.106*i,.061,.935-.11*i),"wood")
	D.box(c,Vector3(0,.099,0),Vector3(1.02,.16,.85),"wood")
	D.box(c,Vector3(0,1.199,.391),Vector3(.68,.24,.051),"030201")
	for x in [-.36,.36]:
		D.box(c,Vector3(x,1.163,.42),Vector3(.06,.452,.042),"wood")
	D.box(c,Vector3(0,1.365,.424),Vector3(.263,.036,.027),"hide")
	D.box(c,Vector3(0,.636,.427),Vector3(.61,.71,.029),"leather")
	D.box(c,Vector3(0,.636,.449),Vector3(.562,.669,.039),"wood")
	for y in [1.32,1.09]:
		D.box(c,Vector3(0,y,.422),Vector3(.69,.023,.04),"brass")
	D.disc(c,Vector3(0,.856,.481),.055,.061,"brass",AX)
	for i in 4:
		D.disc(c,Vector3(.53+i*.06,.088,.29+cos(i)*.08),.035,.013,"gilt")
	D.disc(c,Vector3(.59,.194,.02),.073,.28,"sea")
	D.disc(c,Vector3(.59,.343,.02),.033,.143,"sea")
	D.disc(c,Vector3(.59,.421,.02),.037,.018,"brass")
	D.disc(c,Vector3(.59,.176,.02),.075,.127,"ivory")

func add_detail() -> void:
	for s in [-1,1]:
		ticket_house(s)
		for z in [-15,6]: tree(Vector3(8.13*s,1.15,z))
		for z in [-29,-25]:
			var boxes:=D.pivot(stage,Vector3(4.5*s,0,z),.12*s)
			for k in 2:
				D.box(boxes,Vector3(.17*k,.48+.95*k,0),Vector3(1.18,.92,1.1),"wood")
				for end in [-1,1]:
					D.box(boxes,Vector3(.17*k+.44*end,.48+.95*k,0),Vector3(.071,.95,1.15),"iron")
					D.box(boxes,Vector3(.17*k,.48+.95*k+.37*end,.56),Vector3(1.2,.093,.092),"wood")
		for i in 6:
			var a:=Vector3(s*(6.1+i*2.6),.2,-22.94)
			for j in 10:
				var p:=PI*j/10.
				var q:=PI*(j+1)/10.
				D.rod(stage,a+Vector3((1.-cos(p))*1.28*s,.76*sin(p),0),a+Vector3((1.-cos(q))*1.28*s,.76*sin(q),0),.059,COPPER)
		for z in District.BENCH_Z:
			var base:=D.pivot(stage,Vector3(s*10.48,0,z),-s*PI/2)
			for x in [-1,1]:
				D.box(base,Vector3(x*.92,.29,0),Vector3(.14,.57,.45),SLATE)
			for k in 3:
				D.box(base,Vector3(0,.53,.2-k*.2),Vector3(2.42,.095,.173),"wood")
				D.box(base,Vector3(0,.71+.17*k,-.27),Vector3(2.42,.14,.08),"wood")
	for s in [-1,1]:
		var place:=D.pivot(stage,Vector3(10.43*s,0,-13),.52*s)
		for h in [0.,1.]: D.disc(place,Vector3(0,.21+h*2.91,0),.86,.34,"stone")
		D.box(place,Vector3(0,1.65,0),Vector3(1.06,2.88,1.06),"render")
		for h in [.64,2.58,2.77]:
			D.box(place,Vector3(0,h,0),Vector3(1.24,.106,1.24),"trim")
		D.box(place,Vector3(0,1.64,.558),Vector3(.92,1.52,.066),OCEAN)
		D.sign_text(place,Vector3(0,1.77,.61),"07",.51,"ivory")
		D.sign_text(place,Vector3(0,1.36,.61),"PATROL",.16,"ivory")
		monument(Vector3(10.43*s,3.27,-13),s)

func monument(p:Vector3,s:int) -> void:
	var man:=Rig.new()
	add_child(man)
	man.build(2,false)
	man.position=p
	man.rotation.y=PI-.49*s
	man.scale=Vector3.ONE*2.1
	man.rotate_joint(4,-.14,0,-.17)
	man.rotate_joint(7,.19,0,.12)
	man.rotate_joint(10,.25,.23,-.33)
	man.rotate_joint(11,1.28,0.,.26)
	man.rotate_joint(13,1.24,-.14,.36)
	man.rotate_joint(14,.95,.18,.13)
	man.rotate_joint(3,.19,.3,.04)
	for m in man.find_children("*","GeometryInstance3D",true,false):
		if m is Sprite3D: m.visible=false
		elif m is MeshInstance3D:
			for j in m.mesh.get_surface_count(): m.set_surface_override_material(j,D.material("stone"))

func tree(p:Vector3) -> void:
	var g:=D.pivot(stage,p)
	D.rod(g,Vector3.ZERO,Vector3(.17,3.4,.01),.132,"wood")
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.roughness=1.
	st.set_material(m)
	for j in 24:
		var dir:=Vector3(rng.randf_range(-1.,1.),rng.randf_range(.04,1.26),rng.randf_range(-1.,1.)).normalized()
		var target:=Vector3(0,2.16,0)+dir*Vector3(1.75,2.2,1.56)
		var fork:=Vector3(.1,1.2+j*.061,0)
		D.rod(g,fork,target,.035,"wood")
		for k in 106:
			var n:=Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
			var center:=target+n*rng.randf_range(.17,.95)
			var u:=n.cross(Vector3.UP).normalized()*rng.randf_range(.066,.196)
			var v:=n.cross(u)*1.62
			var light:=clampf(.27+center.y*.127+n.y*.25+rng.randf_range(-.26,.19),.0,1.)
			var leaf:=Color("153628").lerp(Color("bec143"),light)
			st.set_color(leaf)
			st.set_normal((n+Vector3.UP*.7).normalized())
			for at in [center-u,center+v,center+u,center-u,center+u,center-v]: st.add_vertex(at)
	var tree_mesh:=MeshInstance3D.new()
	tree_mesh.mesh=st.commit()
	g.add_child(tree_mesh)

func transport() -> void:
	for s in [-1,1]:
		var x:float=-3.2+s*.79
		D.rod(stage,Vector3(x,13.2,-52),Vector3(x,13.2,46),.065,SLATE)
		D.rod(stage,Vector3(x,13.29,-52),Vector3(x,13.29,46),.051,"trim")
	for i in 3:
		var g:=D.Layout.new()
		add_child(g)
		D.box(g,Vector3.ZERO,Vector3(2.07,1.66,4.59),"wood")
		for x in [-.82,.82]:
			D.box(g,Vector3(x,-.89,0),Vector3(.15,.16,4.58),SLATE)
			for k in 6:
				D.disc(g,Vector3(x,-.98,k*.74-1.85),.051,.045,"brass")
		for j in 5:
			D.box(g,Vector3(0,-.856,j*.96-1.92),Vector3(1.86,.052,.059),"trim")
		for s in [-1,1]:
			for x in [-.76,.76]:
				D.box(g,Vector3(x,0,s*2.33),Vector3(.069,1.46,.1),"brass")
				D.ball(g,Vector3(x,.66,s*2.42),Vector3.ONE*.15,"bulb")
		for y in [-.81,.02,.78]:
			D.box(g,Vector3(0,y,0),Vector3(2.2,.11,4.69),"trim")
		for s in [-1,1]:
			for t in [-1,1]:
				D.box(g,Vector3(s*.97,0,t*2.22),Vector3(.22,1.79,.24),SLATE)
				D.rod(g,Vector3(s*.94,.91,t*1.95),Vector3(s*.79,1.72,t*1.52),.091,SLATE)
				D.disc(g,Vector3(s*.79,1.74,t*1.52),.34,.21,SLATE,SIDE)
			for k in 6:
				D.box(g,Vector3(s*1.05,.34,k*.67-1.68),Vector3(.06,.53,.52),OCEAN)
			D.disc(g,Vector3(0,.01,s*2.35),.63,.092,SLATE,AX)
			D.disc(g,Vector3(0,.01,s*2.42),.52,.092,"brass",AX)
			D.sign_text(g,Vector3(0,.03,s*2.48),"0"+str(i+1),.59,"ink",0 if s==1 else PI)
		D.batch(g)
		trams.append(g)
	for i in 9:
		var g:=D.Layout.new()
		add_child(g)
		g.position=Vector3(-107+i*26.,rng.randf_range(-6.,15.),-128-rng.randf_range(0.,36.))
		g.scale=Vector3.ONE*rng.randf_range(.66,1.31)
		island(g)
		D.batch(g)
		for m in g.find_children("*","GeometryInstance3D",true,false): m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 4:
		var person:=Rig.new()
		add_child(person)
		person.build(i,false,true,i)
		person.position=[Vector3(-8.8,.06,2.1),Vector3(-8.26,.06,1.4),Vector3(8.7,.06,-10.8),Vector3(8.9,.06,-11.65)][i]
		person.rotation.y=[-.45,2.45,-.08,2.96][i]
		crowd.append(person)

func sanctuary() -> void:
	var room:=D.pivot(stage,Vector3(19.8,0,-4),-PI/2)
	D.box(room,Vector3(0,1.82,-1.47),Vector3(7.88,3.8,.28),"wood")
	for s in [-1,1]:
		for i in 3:
			var x:float=(1.61+i*.69)*s
			D.box(room,Vector3(x,1.43,-1.3),Vector3(.59,2.73,.14),"leather")
			D.box(room,Vector3(x,1.43,-1.21),Vector3(.53,2.51,.06),"wood")
	for i in 3:
		var y:=.99+.34*i
		var z:float=-.22-.39*i
		D.box(room,Vector3(0,y,z),Vector3(5.,.13,.46),"wood")
		D.box(room,Vector3(0,y-.08,z-.22),Vector3(5.,.044,.94),"brass")
		for j in 17:
			var h:=rng.randf_range(.11,.35)
			var x:=.28*(j-8)+rng.randf_range(-.05,.05)
			var at:=Vector3(x,y+.06,z+rng.randf_range(-.137,.14))
			D.disc(room,at+Vector3.UP*h*.5,.073,h,"wax")
			D.disc(room,at+Vector3.UP*.004,.099,.009,"wax")
			candle(room,at+Vector3.UP*(h+.07))
			D.ball(room,at+Vector3.UP*(h+.07),Vector3(.05,.17,.05),"bulb")
	D.box(room,Vector3(0,.53,.62),Vector3(1.48,1.05,.64),"wood")
	D.box(room,Vector3(0,1.04,.62),Vector3(1.63,.072,.77),"trim")
	D.box(room,Vector3(0,1.19,.59),Vector3(.53,.21,.34),SLATE)
	for x in [-.15,.15]:
		D.disc(room,Vector3(x,1.33,.59),.109,.054,"brass")
	D.disc(room,Vector3(0,2.65,-1.22),.62,.12,SLATE,AX)
	D.sign_text(room,Vector3(0,2.65,-1.1),"1912",.37,"ivory")
	vigil=D.lamp(self,Vector3(19.69,1.88,-4),"ff902a",1.,4.3)
	for z in [-6,-2]:
		D.lamp(self,Vector3(20.,1.62,z),"ff8532",.52,2.79)

var fire_glow:QuadMesh
func candle(room:Node3D,at:Vector3) -> void:
	if not fire_glow:
		fire_glow=QuadMesh.new()
		fire_glow.size=Vector2(.59,.71)
		var glow:=ShaderMaterial.new()
		glow.shader=preload("res://world/candle.gdshader")
		fire_glow.material=glow
	var spark:=MeshInstance3D.new()
	spark.mesh=fire_glow
	spark.position=at+Vector3(0,0,.037)
	spark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(spark)

# The paired ticket houses mark the boundary between the street and the pier.
func ticket_house(side:int) -> void:
	var g:=D.pivot(stage,Vector3(side*8.92,0,-20.71),-.19*side)
	var plaster:="b6603d" if side==1 else "bd6940"
	D.box(g,Vector3(0,1.91,0),Vector3(2.42,3.8,2.42),plaster)
	for band in [[.17,.31,2.72,"stone"],[.413,.119,2.57,MILK],[2.65,.18,2.64,SAND],[2.794,.09,2.71,"trim"],[3.77,.23,2.71,MILK],[3.966,.16,2.88,"trim"],[4.101,.15,2.97,MILK]]:
		D.box(g,Vector3(0,band[0],0),Vector3(band[2],band[1],band[2]),band[3])
	for i in 4:
		var face:=D.pivot(g,Vector3.ZERO,i*PI*.5)
		var col:=D.pivot(face,Vector3(1.11,0,1.11))
		D.disc(col,Vector3(0,1.45,0),.148,2.2,SAND)
		for y in [.47,.599,2.42,2.54]: D.disc(col,Vector3(0,y,0),.205,.122,MILK)
		D.disc(face,Vector3(0,1.64,1.22),.64,.15,MILK,AX)
		D.disc(face,Vector3(0,1.64,1.31),.533,.062,"trim",AX)
		D.disc(face,Vector3(0,1.64,1.35),.47,.051,SLATE,AX)
		D.disc(face,Vector3(0,1.64,1.395),.18,.042,"brass",AX)
		for j in 8:
			var a:=j*TAU/8.
			D.rod(face,Vector3(0,1.64,1.4),Vector3(cos(a)*.5,1.64+sin(a)*.5,1.4),.026,SAND)
		D.box(face,Vector3(0,3.26,1.256),Vector3(1.99,.65,.16),MILK)
		D.box(face,Vector3(0,3.26,1.351),Vector3(1.84,.5,.04),OCEAN)
		if i!=2: D.sign_text(face,Vector3(0,3.26,1.38),"DEPARTURES" if side==1 else "ARRIVALS",.25,"ivory")
		for j in 8: D.box(face,Vector3((j-3.5)*.303,3.614,1.27),Vector3(.126,.169,.175),SAND)
	for j in 15:
		var d:=2.881-.178*j
		D.box(g,Vector3(0,4.23+j*.15,0),Vector3(d,.169,d),SLATE if j%3!=0 else OCEAN)
	for i in [-1,1]:
		for j in [-1,1]: D.rod(g,Vector3(i*1.48,4.18,j*1.48),Vector3(0,6.66,0),.055,"brass")
	D.disc(g,Vector3(0,6.69,0),.087,.86,"trim")
	D.ball(g,Vector3(0,7.07,0),Vector3.ONE*.301,"brass")

# One shared flower mesh with per-vertex shading, repeated at the windows
# and across the raised beds. Leaves and petals take two triangles each.
var sprig:ArrayMesh
func flowers(at:Node3D,p:Vector3,size:float,heading:float) -> void:
	if not sprig:
		var gen:=RandomNumberGenerator.new()
		gen.seed=163
		var b:=SurfaceTool.new()
		b.begin(Mesh.PRIMITIVE_TRIANGLES)
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.roughness=.91
		b.set_material(mat)
		for k in 59:
			var radial:=Vector3.FORWARD.rotated(Vector3.UP,gen.randf_range(0,TAU))
			var origin:=radial*gen.randf_range(.046,.289)+Vector3.UP*gen.randf_range(.001,.131)
			var n:=(radial+Vector3.UP*gen.randf_range(.32,1.)).normalized()
			if k<52:
				var u:=radial.cross(Vector3.UP)*gen.randf_range(.027,.051)
				var v:=radial*.092+Vector3.UP*gen.randf_range(-.079,.115)
				b.set_color(Color("143225").lerp(Color("879e39"),origin.y*5.+gen.randf_range(0.,.32)))
				b.set_normal(n)
				for pt in [origin-u,origin+v,origin+u,origin-u,origin+u,origin-v]: b.add_vertex(pt)
			else:
				var center:=origin+Vector3.UP*.096
				var hue:=Color(["ed5927","cf2720","ffe7c0","f6ac21"][k%4])
				for j in 5:
					var v:=n.cross(Vector3.UP).normalized().rotated(n,j*TAU/5.)*.064
					var u:=n.cross(v)*.36
					var tip:=center+v+n*.024
					b.set_normal((n+v*5.).normalized())
					b.set_color(hue.darkened(.22))
					b.add_vertex(center)
					b.set_color(hue)
					for pt in [tip+u,tip-u,tip-u,tip+u,tip+v*.28]: b.add_vertex(pt)
		sprig=b.commit()
	var cluster:=MeshInstance3D.new()
	cluster.mesh=sprig
	cluster.position=p
	cluster.scale=Vector3.ONE*size
	cluster.rotation.y=heading
	at.add_child(cluster)
