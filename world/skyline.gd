class_name Skyline
extends Node3D
const D=preload("res://world/deco.gd")
const AX=Vector3(PI/2,0,0)
const SIDE=Vector3(0,0,PI/2)
const SAND="f7deb1"
const MILK="fff0ce"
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
var time:=0.
var flags:Dictionary={}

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
	env.fog_light_color=Color("ffeccd")
	env.fog_light_energy=.83
	env.fog_density=.0031
	env.fog_sky_affect=.07
	env.fog_sun_scatter=.14
	sky.environment=env
	add_child(sky)
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.add_to_group("sun")
	sun.light_color=Color("ffe1ad")
	sun.light_energy=Prefs.brightness*.0053
	sun.light_specular=.45
	sun.rotation_degrees=Vector3(-41,-42,0)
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
	stage=D.Layout.new()
	add_child(stage)
	ground()
	for h in District.HOUSES: house(h)
	terminal()
	railway()
	furniture()
	D.batch(stage,30.)
	_process(0.)

func _process(dt:float) -> void:
	time+=dt
	boats[0].position=Vector3(13+sin(time*.023)*32,20+sin(time*.47)*.33,-51)
	boats[1].position=Vector3(35+sin(time*.033)*8,13+cos(time*.4)*.42,-27)
	boats[2].position=Vector3(-19+cos(time*.051)*7,11+sin(time*.5)*.37,-35)
	pier.position.y=6.45+.19*sin(time*.89)
	tower_clock.rotation.z=-time*.095

func airship(g:Node3D) -> void:
	D.ball(g,Vector3.ZERO,Vector3(20,5.25,5.25),SAND)
	for k in range(1,12):
		var x:=cos(k*PI/12)*10.
		var r:=sin(k*PI/12)*2.65
		D.disc(g,Vector3(x,0,0),r,.102,"trim" if k%3 else OCEAN,SIDE)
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
	D.box(stage,Vector3(0,-.62,2),Vector3(44,1.16,50),"brick")
	D.box(stage,Vector3(0,-.45,-28),Vector3(11.9,.86,10.1),"parquet")
	for s in [-1,1]:
		D.box(stage,Vector3(s*15.51,-.092,2),Vector3(12.99,.23,50),"onyx")
		for x in [5.1,5.44,8.94]:
			D.box(stage,Vector3(x*s,-.022,1),Vector3(.12,.052,44),"trim" if x<6 else SAND)
		for z in range(-22,26,2):
			D.box(stage,Vector3(s*9.24,.034,z),Vector3(.52,.11,1.95),SAND)
		for z in [-21.,-12.,-1.,9.,13.]:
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
	var stone:="ebc89a" if yaw<0 else MILK
	D.box(g,Vector3(0,8.15,0),Vector3(w,8.3,depth),stone)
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
		D.rod(wall,Vector3(s*4.58,4.,-.4),Vector3(s*4.58,5.9,-4.15),.049,"trim")
		var pos:=wall.global_transform*Vector3(s*4.58,5.,-4.1)
		cloth(pos+Basis(Vector3.UP,yaw-s*.23)*Vector3(1.25,0,0),true,RED,yaw-s*.23)
	for level in [4.1,4.49,8.18,11.98,12.42]:
		D.box(g,Vector3(0,level,0),Vector3(w+.99,.28,depth+1.31),SAND)
		D.box(g,Vector3(0,level+.19,0),Vector3(w+.84,.09,depth+1.17),"trim")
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
	D.box(g,Vector3(0,12.67,0),Vector3(w-.21,.82,depth-.39),SLATE)
	for x in [-2.9,0,2.9]:
		D.rod(g,Vector3(x,4,1),Vector3(x,3.07,1),.029,"trim")
		D.ball(g,Vector3(x,3.,1),Vector3.ONE*.43,"bulb")
	D.box(g,Vector3(0,1.85,depth/2-.27),Vector3(4.,2.,.09),"wood")
	D.box(g,Vector3(0,1.85,depth/2-.36),Vector3(3.82,1.82,.12),color)
	D.sign_text(g,Vector3(0,1.94,depth/2-.45),"DISTRICT  07" if yaw==0 else "FAIRHAVEN",.48,"ivory",PI)
	D.sign_text(g,Vector3(0,1.39,depth/2-.45),"C O L U M B I A",.23,"white",PI)

func window(root:Node3D,x:float,y:float,ink:String,flowers:bool) -> void:
	var g:=D.pivot(root,Vector3(x,y,-.29))
	D.box(g,Vector3.ZERO,Vector3(1.74,2.16,.19),SAND)
	D.box(g,Vector3(0,0,-.093),Vector3(1.49,2.01,.1),SLATE)
	for k in [-1,1]:
		for t in [-1,1]:
			D.box(g,Vector3(.354*t,.458*k,-.152),Vector3(.625,.85,.042),"547b8d" if k>0 else "355568")
	D.disc(g,Vector3(0,.98,0),.87,.2,SAND,AX)
	D.disc(g,Vector3(0,.98,-.051),.72,.14,SLATE,AX)
	for i in 5: D.rod(g,Vector3(0,.98,-.148),Vector3(.69*cos(i*PI*.25),.98+.69*sin(i*PI*.25),-.148),.028,"trim")
	D.box(g,Vector3(0,-1.11,-.06),Vector3(2.13,.185,.55),SAND)
	D.box(g,Vector3(0,1.79,-.08),Vector3(.24,.34,.28),MILK)
	if flowers and x> -21:
		D.box(g,Vector3(0,-.88,-.28),Vector3(1.69,.29,.45),ink)
		D.ball(g,Vector3(0,-.71,-.34),Vector3(1.88,.41,.58),"577036")
		for i in 6:
			D.ball(g,Vector3(.3*i-.76,rng.randf_range(-.74,-.56),-.54),Vector3(.24,.22,.21),[RED,MILK,"e99229"][i%3])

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
		D.disc(g,Vector3(0,j[0],0),j[1],j[2],j[3])
	for a in [0.,PI]:
		var f:=D.pivot(g,Vector3.ZERO,a)
		D.disc(f,Vector3(0,5.35,0),1.19,.67,SLATE,AX)
		D.disc(f,Vector3(0,5.35,.37),1.125,.13,"trim",AX)
		D.disc(f,Vector3(0,5.35,.445),1.,.045,"bulb",AX)
		for i in 12:
			var hour:=D.pivot(f,Vector3(0,5.35,.48))
			hour.rotation.z=i*PI/6
			D.box(hour,Vector3(0,.84,0),Vector3(.069,.19,.04),SLATE)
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
			D.box(planter,Vector3(0,.57,0),Vector3(3.1,1.14,2.1),SAND)
			for y in [.14,1.07]: D.box(planter,Vector3(0,y,0),Vector3(3.3,.17,2.29),MILK)
			for i in 17:
				var p:=Vector3(rng.randf_range(-1.22,1.22),rng.randf_range(1.2,1.4),rng.randf_range(-.75,.75))
				D.ball(planter,p,Vector3(.85,.51,.73),"556831" if i%2 else "818e3b")
				D.ball(planter,p+Vector3.UP*.25,Vector3.ONE*.26,[MILK,RED,"da6a44"][i%3])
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
	for p in District.STORES:
		var c:=D.pivot(stage,p)
		D.box(c,Vector3(0,.34,0),Vector3(.91,.67,.68),"wood")
		for s in [-1,1]: D.box(c,Vector3(s*.32,.34,0),Vector3(.07,.71,.71),"brass")
		D.box(c,Vector3(0,.56,0),Vector3(.96,.055,.72),"trim")
		D.box(c,Vector3(0,.38,0),Vector3(.08,.27,.71),"white")
		D.box(c,Vector3(0,.38,0),Vector3(.27,.08,.712),"white")

