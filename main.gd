extends Node

const LOG_EN=["Fairhaven dispatch. Nora Bell, night shift.","I signed for forty seats on that airship.","They loaded forty crates of machine parts.","The families are still here, in the Bellevue.","If you’re listening, keep the north pier open. Please."]
const LOG_RU=["Диспетчерская Фэйрхейвена. Нора Белл, ночная смена.","Я расписалась за сорок мест на дирижабле.","Они погрузили сорок ящиков с деталями для станков.","А семьи всё ещё здесь, в «Бельвю».","Если меня кто-нибудь слышит, не закрывайте северную пристань. Прошу."]
const NO_DISPLAY="headless"
var link:=Link.new()
var world:Skyline
var menu:Playbill
var hud:HUD
var cam:Camera3D
var balcony:Node3D
var hands:Viewmodel
var grading:=ShaderMaterial.new()
var actors:Dictionary={}
var theme:AudioStreamPlayer
var air:AudioStreamPlayer
var voice:AudioStreamPlayer
var in_game:=false
var complete:=false
var look:=false
var cumulative:=0.
var walk_clock:=0.
var kick:=0.
var pain:=0.
var samples:=PackedFloat32Array()
var input_armed:=true
var previous_line:=-1.
var previous_area:=""
var last_rescue:=Patrol.Rescue.UNKNOWN
var last_phase:=Patrol.Phase.LOBBY
var manual_camera:=false
var net:Patrol:
	get: return link.sim

func _ready() -> void:
	link.name="Link"
	add_child(link)
	link.updated.connect(update_session)
	link.problem.connect(on_problem)
	link.sound.connect(cue)
	if DisplayServer.get_name()==NO_DISPLAY:
		if "--patrol-smoke" in OS.get_cmdline_user_args():
			link.enter("solo","",0,1)
			link.command("ready")
			for i in 12: net.tick(1./60.)
			var started:=net.phase==Patrol.Phase.FIGHT and net.foes.size()==1
			print("Packaged patrol started ",started)
			get_tree().quit(0 if started else 1)
		return
	menu=Playbill.new()
	hud=HUD.new()
	cam=Camera3D.new()
	hands=Viewmodel.new()
	theme=AudioStreamPlayer.new()
	air=AudioStreamPlayer.new()
	voice=AudioStreamPlayer.new()
	world=Skyline.new()
	add_child(world)
	add_child(cam)
	cam.near=.025
	cam.far=235.
	balcony=preload("res://world/cornice.gd").new()
	cam.add_child(balcony)
	cam.add_child(hands)
	hands.visible=false
	var filter:=ColorRect.new()
	filter.size=Vector2(1600,900)
	grading.shader=preload("res://world/atmosphere.gdshader")
	filter.material=grading
	filter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(filter)
	add_child(hud)
	hud.cam=cam
	hud.visible=false
	add_child(menu)
	menu.chosen.connect(select)
	menu.changed.connect(volume)
	for player in [theme,air,voice]: add_child(player)
	theme.stream=preload("res://assets/audio/fairhaven.ogg")
	air.stream=preload("res://assets/audio/wind.ogg")
	voice.stream=preload("res://assets/audio/nora.ogg")
	theme.finished.connect(func(): if not in_game: theme.play())
	air.finished.connect(air.play)
	volume()
	theme.play()
	air.play()
	at_home()
	menu.show_page("home")

func volume() -> void:
	theme.volume_db=linear_to_db(Prefs.music*.0045)
	air.volume_db=linear_to_db(Prefs.ambience*.008)
	voice.volume_db=linear_to_db(Prefs.voices*.012)

func at_home() -> void:
	balcony.visible=true
	world.on_duty=false
	world.rescue=Patrol.Rescue.UNKNOWN
	world.set_shift(0)
	world.docked=false
	for bystander in world.crowd: bystander.visible=true
	cam.position=Vector3(3.9+.43*sin(cumulative*.09),5.45+.12*cos(cumulative*.13),7.15)
	cam.look_at(Vector3(1.,6.38,-36))
	cam.fov=55
	grading.set_shader_parameter("sun",Vector2(.534,.084))
	grading.set_shader_parameter("flare",1.33)
	grading.set_shader_parameter("damage",0.)
	grading.set_shader_parameter("warmth",.38)

func on_problem(why:String) -> void:
	home(Prefs.local("Check address and UDP 28712","Проверь адрес и UDP 28712") if why=="failed" else Prefs.local("UDP 28712 is busy","UDP 28712 занят"))

func home(note:="") -> void:
	link.stop()
	for actor in actors.values(): actor.queue_free()
	actors.clear()
	in_game=false
	complete=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if not world: return
	voice.stop()
	if not theme.playing: theme.play()
	hud.visible=false
	menu.suspended=false
	hands.visible=false
	menu.show_page("home",note)
	world.sun.light_color=Color("ffe1ad")
	at_home()

func select(action:String) -> void:
	match action:
		"quit": get_tree().quit()
		"solo","host","connect":
			if action=="connect": menu.show_page("connecting")
			link.enter("client" if action=="connect" else action,Prefs.address,Prefs.officer,Prefs.seat)
		"leave": home()
		"ready": link.command("ready")
		"start":
			if net.begin(): update_session()
			else:
				menu.message=Prefs.local("Everyone must be ready","Сначала все должны быть готовы")
				menu.queue_redraw()
		"resume": resume()

func resume() -> void:
	menu.visible=false
	hud.shop=-1
	look=false
	hud.visible=true
	link.paused=false
	input_armed=false
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	voice.stream_paused=false

func update_session() -> void:
	if net.phase==Patrol.Phase.LOBBY:
		if not world: return
		var roster:=[]
		for id in net.players:
			var p:Dictionary=net.players[id]
			roster.append([id,p.slot,p.ready])
		if menu.page!="lobby":
			menu.local_host=link.mode=="host"
			menu.self_id=link.uid
			menu.show_page("lobby")
		if roster!=menu.lobby:
			menu.lobby=roster
			menu.message=""
			menu.rebuild()
		return
	if not in_game:
		in_game=true
		complete=false
		kick=0.
		look=false
		pain=0.
		previous_line=-1.
		previous_area=""
		last_rescue=Patrol.Rescue.UNKNOWN
		last_phase=net.phase
		walk_clock=0.
		samples.clear()
		if not world: return
		balcony.visible=false
		hud.state=net
		hud.me=link.uid
		hud.found=false
		hud.location_time=0.
		hud.recording=0.
		hud.last_kills=0
		hud.faded=false
		menu.suspended=true
		theme.stop()
		resume()
		hud.toast(Prefs.local("Command   •   Civilians evacuated. Hold the north pier.","Штаб   •   Гражданские эвакуированы. Удерживайте северную пристань."),5.2)
	if net.phase in [Patrol.Phase.WON,Patrol.Phase.LOST] and not complete:
		complete=true
		if not world: return
		hud.visible=true
		hud.shop=-1
		menu.visible=false
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		Prefs.rounds+=1
		Prefs.wins+=int(net.phase==Patrol.Phase.WON)
		Prefs.kills+=net.players[link.uid].kills
		Prefs.save()

func _input(e:InputEvent) -> void:
	if not world or not in_game or menu.visible or not net.players.has(link.uid): return
	var p:Dictionary=net.players[link.uid]
	if complete:
		if e is InputEventKey and e.pressed and e.keycode in [KEY_ENTER,KEY_ESCAPE]:
			get_viewport().set_input_as_handled()
			home()
		return
	if p.search>=0:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.physical_keycode==KEY_X or e.is_action_pressed("use"): link.command("use")
			elif e.keycode==KEY_ESCAPE or e.physical_keycode==KEY_B: link.command("cancel")
		if e is InputEventJoypadButton and e.pressed:
			if e.button_index==JOY_BUTTON_X: link.command("use")
			if e.button_index==JOY_BUTTON_B: link.command("cancel")
		if e is InputEventMouseButton and e.pressed:
			if e.button_index==MOUSE_BUTTON_LEFT: link.command("use")
			if e.button_index==MOUSE_BUTTON_RIGHT: link.command("cancel")
		input_armed=false
		return
	if hud.shop>=0:
		if e is InputEventKey and e.pressed and not e.echo:
			match e.keycode:
				KEY_ESCAPE: resume()
				KEY_UP: hud.set_shop(hud.shop-1)
				KEY_DOWN: hud.set_shop(hud.shop+1)
				KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: link.command("buy",hud.shop)
				_:
					if e.physical_keycode==KEY_B: resume()
		elif e is InputEventJoypadButton and e.pressed:
			match e.button_index:
				JOY_BUTTON_B: resume()
				JOY_BUTTON_A: link.command("buy",hud.shop)
				JOY_BUTTON_DPAD_UP: hud.set_shop(hud.shop-1)
				JOY_BUTTON_DPAD_DOWN: hud.set_shop(hud.shop+1)
		elif e is InputEventMouseMotion:
			hud.hover_shop(e.position)
		elif e is InputEventMouseButton and e.pressed:
			match e.button_index:
				MOUSE_BUTTON_RIGHT: resume()
				MOUSE_BUTTON_LEFT:
					var item:=hud.visible_item(e.position)
					if item>=0:
						hud.set_shop(item)
						link.command("buy",item)
				MOUSE_BUTTON_WHEEL_UP: hud.set_shop(hud.shop-1)
				MOUSE_BUTTON_WHEEL_DOWN: hud.set_shop(hud.shop+1)
		return
	if e is InputEventMouseMotion:
		var factor:float=Prefs.sensitivity*.00047*(.5 if look else 1.)
		link.yaw-=e.relative.x*factor
		link.pitch=clampf(link.pitch-e.relative.y*factor*(-1 if Prefs.invert else 1),-1.42,1.42)
	elif e is InputEventMouseButton:
		if e.button_index==2:
			if Prefs.hold_aim: look=e.pressed
			elif e.pressed: look=not look
		elif e.pressed and e.button_index in [4,5]:
			link.command("weapon",posmod(p.gun+(1 if e.button_index==5 else -1),5))
		elif e.pressed and e.button_index==1 and input_armed: link.command("fire")
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			if p.search>=0: link.command("cancel")
			else:
				link.paused=true
				if link.mode=="solo": voice.stream_paused=true
				hud.visible=false
				Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
				menu.show_page("pause")
		elif e.keycode==KEY_F8: report()
		elif e.keycode==KEY_F10: hud.faded=not hud.faded
		elif e.physical_keycode==KEY_J and hud.found: listen()
		elif e.physical_keycode>=KEY_1 and e.physical_keycode<=KEY_5: link.command("weapon",(e.physical_keycode-KEY_1+1)%5)
		elif e.is_action_pressed("use"): use(p)
		else:
			for action in ["reload","ready","power","switch","ping"]:
				if e.is_action_pressed(action): link.command(action)

func use(p:Dictionary) -> void:
	if p.hp<=0: return
	var focus:=net.focus(link.uid)
	if not focus.is_empty() and focus[0]=="revive":
		link.command("use")
	elif not focus.is_empty() and focus[0]=="record":
		link.command("use")
		listen()
	elif not focus.is_empty() and focus[0] in ["med","shop"] and p.search<0:
		hud.set_shop(0 if focus[0]=="med" else 4,true)
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	else: link.command("use")

func listen() -> void:
	hud.found=true
	voice.play()
	hud.recording=24.
	hud.toast(Prefs.local("[J]   Replay Nora Bell’s recording","[J]   Повторить запись Норы Белл"),4.)

func _physics_process(_dt:float) -> void:
	if not in_game or not world or manual_camera: return
	link.axis=Vector2.ZERO
	link.buttons=0
	if complete or menu.visible or hud.shop>=0 or net.players[link.uid].search>=0: return
	link.axis=Input.get_vector("left","right","forward","back")
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): input_armed=true
	if Input.is_action_pressed("sprint"): link.buttons|=Patrol.RUN
	if Input.is_action_pressed("duck"): link.buttons|=Patrol.DUCK
	if Input.is_action_pressed("jump"): link.buttons|=Patrol.JUMP
	if input_armed and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): link.buttons|=Patrol.FIRE
	if look: link.buttons|=Patrol.ADS

func _process(dt:float) -> void:
	if not world: return
	cumulative+=dt
	if not in_game:
		at_home()
		return
	if manual_camera or (link.mode=="solo" and link.paused) or not net.players.has(link.uid): return
	samples.append(dt*1000.)
	if samples.size()>900: samples.remove_at(0)
	update_view(dt)

func update_view(dt:float) -> void:
	var p:Dictionary=net.players[link.uid]
	var body:Dictionary=link.predicted if link.mode=="client" and not link.predicted.is_empty() else p
	var inspect:bool=net.phase==Patrol.Phase.PREP and Input.is_physical_key_pressed(KEY_F6) and p.hp>0
	var spectate:bool=p.life<=0
	if spectate:
		for id in net.players:
			if net.players[id].hp>0:
				body=net.players[id]
				break
	if previous_line<0. and p.line>=0.:
		link.yaw=0. if p.dir==1 else PI
		play_sound("rail",p.pos,true)
	if previous_line>=0. and p.line<0.: play_sound("rail",p.pos,true)
	previous_line=p.line
	var t:=clampf(dt,0.,.11)
	world.on_duty=true
	world.rescue=net.rescue
	world.route_time=net.route_time
	world.departed=net.departed
	world.set_shift(net.wave)
	world.shift_time=net.time
	world.docked=net.phase in [Patrol.Phase.EXIT,Patrol.Phase.WON]
	world.approach=126.-net.timer
	var stride:=floori(walk_clock/PI)
	walk_clock+=body.speed*t*1.93
	if stride!=floori(walk_clock/PI) and body.pos.y<.03 and body.hp>0:
		play_sound("step",body.pos,true)
	var punch:=kick*.055
	kick=maxf(0.,kick-t*5.6)
	pain=maxf(0.,pain-t*1.62)
	cam.rotation=Vector3(link.pitch+punch,link.yaw,0)
	var pos:=net.eye(body)
	pos.y+=sin(walk_clock)*minf(.022,body.speed*.004)
	if p.hp<=0 and not spectate: pos.y=.62
	if inspect or spectate:
		pos=net.town.trace(pos,pos+cam.basis.z*3.+Vector3.UP*.43)
		pos-=cam.basis.z*.12
	cam.position=cam.position.lerp(pos,minf(1.,t*27.)) if body.pos.distance_to(cam.position)<2.6 and not inspect else pos
	var aiming:bool=p.search<0 and look and p.reload==0. and p.cast<=0. and p.gun>0
	hands.precision=move_toward(hands.precision,float(aiming),t*6.4)
	cam.fov=lerpf(Prefs.fov,34. if p.gun==4 else Prefs.fov*.77,hands.precision)
	hands.position.z=-.2294*(tan(deg_to_rad(38.5))/tan(deg_to_rad(Prefs.fov*.5))-1.)
	hands.visible=p.hp>0 and not inspect and not complete
	hands.motion(t,p.gun,p.power,p.speed,p.reload,p.cast>.38)
	hands.lower_for_search(t,p.search>=0)
	actors_update(t,inspect or spectate)
	grading.set_shader_parameter("damage",pain)
	var facing:Vector3=-cam.basis.z
	var sun:=Vector3(.34,.48,-1.).normalized()
	var sky_factor:=maxf(0.,facing.dot(sun))
	var clear:=net.town.clear(cam.position,cam.position+sun*42.)
	grading.set_shader_parameter("flare",.57*pow(sky_factor,5.) if clear else 0.)
	if sky_factor>.1:
		var center:=cam.unproject_position(cam.position+sun*50.)/Vector2(1600,900)
		grading.set_shader_parameter("sun",Vector2(center.x,1.-center.y))
	grading.set_shader_parameter("warmth",net.wave*.136)
	for bystander in world.crowd:
		bystander.visible=net.wave==0
		if bystander.visible: bystander.pose(t,0.,false,false,-1)
	if p.kills>hud.last_kills: hud.hit_time=.24
	hud.last_kills=p.kills
	hud.note_time-=t
	hud.hit_time-=t
	hud.location_time-=t
	var place:=District.location(p.pos)
	if previous_area!=place:
		previous_area=place
		hud.place=place
		hud.location_time=2.52
	if hud.shop>=0 and (p.hp<=0 or net.focus(link.uid).is_empty()): resume()
	if last_phase!=net.phase:
		last_phase=net.phase
		if net.phase==Patrol.Phase.EXIT:
			play_sound("signal",p.pos,true)
			hud.toast(Prefs.local("Last call! Board together at North Terminal.","Последний рейс! Соберитесь на северной пристани."),5.)
	if last_rescue!=net.rescue:
		last_rescue=net.rescue
		match net.rescue:
			Patrol.Rescue.REPORTED:
				hud.found=true
				hud.toast(Prefs.local("40 civilians left behind. Divert a car at Franklin Exchange.","В отеле осталось 40 человек. Переведите стрелку на бирже Франклина."),6.)
			Patrol.Rescue.ROUTING:
				hud.toast(Prefs.local("Guard the switch for ten seconds.","Охраняйте пульт десять секунд."),3.)
			Patrol.Rescue.SAFE:
				hud.toast(Prefs.local("Car dispatched. All 40 passengers aboard.    +30 $","Вагон отправлен. Все 40 пассажиров на борту.    +30 $"),6.)
	if voice.playing:
		var now:=voice.get_playback_position()
		var ix:=clampi([4.96,9.52,14.18,18.48].bsearch(now),0,4)
		hud.recording=24.-now
		hud.heading=(LOG_RU if Prefs.subs_ru else LOG_EN)[ix]
	elif hud.recording>0:
		hud.recording=0.
		hud.toast(Prefs.local("[J]   Play the recording again","[J]   Снова прослушать запись"),4.)
	hud.queue_redraw()

func actors_update(dt:float,local_body:bool) -> void:
	var keep:={}
	for side in [0,1]:
		var source:Dictionary=net.players if side==0 else net.foes
		for i in source:
			if side==0 and i==link.uid and not local_body: continue
			var id:int=i if side==0 else -i
			var d:Dictionary=source[i]
			keep[id]=true
			var r:Rig=actors.get(id)
			if not r:
				r=Rig.new()
				add_child(r)
				r.build(d.kind if side else d.slot,side==1,false,i%3)
				actors[id]=r
				r.position=d.pos
			r.position=r.position.lerp(d.pos,minf(1.,dt*17.))
			r.rotation.y=lerp_angle(r.rotation.y,d.yaw,minf(1.,dt*14.))
			if side:
				r.hit=clampf(d.flash*5.,0.,1.)
				r.pose(dt,d.speed,false,d.stun>0.,Patrol.ARMS[d.kind],0.,d.attack>0.)
				if d.kind==0 and d.attack>0.: r.melee(d.attack/.62,0)
			else:
				r.pose(dt,d.speed,bool(d.flags&Patrol.DUCK),d.hp<=0,d.gun,d.pitch,bool(d.flags&Patrol.ADS),d.reload/Arsenal.RELOAD[d.gun])
				r.visible=d.life>0
	for id in actors.keys():
		if not keep.has(id):
			actors[id].queue_free()
			actors.erase(id)

func cue(key:String,id:int,a:Vector3,b:Vector3) -> void:
	if not world: return
	var own:=id==link.uid
	if own and key=="pain": pain=.92
	if key=="flame":
		var burst:=CPUParticles3D.new()
		burst.amount=57
		burst.one_shot=true
		burst.explosiveness=.93
		burst.lifetime=.54
		burst.mesh=SphereMesh.new()
		burst.mesh.material=Deco.material("flame")
		burst.initial_velocity_min=2.
		burst.initial_velocity_max=6.4
		burst.spread=180.
		burst.gravity=Vector3.UP*4.
		burst.scale_amount_min=.036
		burst.scale_amount_max=.22
		add_child(burst)
		burst.position=b
		burst.finished.connect(burst.queue_free)
		var light:=Deco.lamp(world,b,"ff7521",2.4,6.)
		var tween:=create_tween()
		tween.tween_property(light,"light_energy",0.,.51)
		tween.tween_callback(light.queue_free)
	if key in ["shock","flame"]:
		if own: hands.casting=1.
		elif actors.has(id): actors[id].field.casting=1.
	if key in Arsenal.SFX:
		if own:
			hands.recoil=1.
			kick=1.
		elif actors.has(id):
			actors[id].kick=1.
			actors[id].field.fire()
		if key!="pipe" and a.distance_to(b)>.3:
			var from:=a
			if own and is_instance_valid(hands.tip): from=hands.tip.global_position
			elif actors.has(id) and is_instance_valid(actors[id].muzzle): from=actors[id].muzzle.global_position
			tracer(from,b,false)
	if key=="arc":
		tracer(a+cam.basis*Vector3(-.15,-.13,-.32) if own else a,b,true)
		return
	play_sound(key,a,own or key=="signal")

func tracer(a:Vector3,b:Vector3,arc:bool) -> void:
	var prev:=a
	var life:=Node3D.new()
	add_child(life)
	var count:=24 if arc else 1
	for i in count:
		var next:=a.lerp(b,float(i+1)/count)
		if arc and i<count-1:
			var wobble:=minf(.233,.012+i*.024)
			next+=Vector3(randf_range(-wobble,wobble),randf_range(-wobble,wobble),0)
		Deco.rod(life,prev,next,minf(.013,.002+i*.001) if arc else .005,"arc" if arc else "bulb")
		prev=next
	get_tree().create_timer(.25 if arc else .052).timeout.connect(life.queue_free)

func play_sound(key:String,at:Vector3,local:bool) -> void:
	var s:=AudioStreamPlayer3D.new()
	s.stream=load("res://assets/audio/"+key+(".ogg" if key in ["rail","signal"] else ".wav"))
	s.unit_size=4.
	s.max_distance=50.
	s.volume_db=linear_to_db(Prefs.effects*.008)
	s.pitch_scale=randf_range(.965,1.03)
	if key=="step":
		s.volume_db-=7.
		s.pitch_scale*=.81 if absf(at.x)>12.5 or at.z>14. or at.z< -23. else 1.07
	add_child(s)
	s.position=cam.position if local else at
	s.finished.connect(s.queue_free)
	s.play()

func report() -> void:
	if samples.is_empty(): return
	var ms:=samples.duplicate()
	ms.sort()
	var f:=FileAccess.open("user://FrameReport.txt",FileAccess.WRITE)
	if not f: return
	f.store_line("Columbia's Fall 0.1.0-pre.2 • "+OS.get_name()+" • "+RenderingServer.get_video_adapter_name())
	f.store_line("FPS %d | frame %.2f ms | p95 %.2f ms | physics %.2f ms"%[Engine.get_frames_per_second(),samples[-1],ms[floori(ms.size()*.95)],Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.])
	f.store_line("3D %d%% | draw calls %d | ping %d ms | enemies %d | players %d"%[Prefs.scale_3d,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),link.ping,net.foes.size(),net.players.size()])
	f.close()
	hud.toast(Prefs.local("Saved FrameReport.txt","Отчёт FrameReport.txt сохранён"))
