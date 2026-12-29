extends "res://ui/letterpress.gd"
## HUD artwork uses the reference's 1920 × 1080 coordinates. The menu and
## the full-screen panels keep the 1600 × 900 logical canvas.
const SOCKET=preload("res://assets/interface/socket.svg")
const SEALS=preload("res://assets/interface/emblems.svg")
const FORK=preload("res://assets/interface/fork.svg")
const FILL=preload("res://assets/interface/fill.svg")
const RULE=preload("res://assets/interface/ruling.svg")
const TAB_PLATE=preload("res://assets/interface/tab.svg")
const KEYCAP=preload("res://assets/interface/keycap.svg")
const SMOKE=preload("res://assets/interface/smoke.svg")
const BANNER=preload("res://assets/interface/ribbon.svg")
const U=5./6.
const PAPER=Color("f8eddb")
const LINE=Color("130a07")

func etched(t:String,pos:Vector2,sz:int,limit:float,c:=PAPER,xscale:=.73,outline:=4,align:=HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var width:=TYPE.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	var sx:=minf(xscale,limit/maxf(width,1.))
	var x:float=0. if align==HORIZONTAL_ALIGNMENT_LEFT else -width*(.5 if align==HORIZONTAL_ALIGNMENT_CENTER else 1.)
	draw_set_transform(pos*U,0,Vector2(sx,1.)*U)
	var at:=Vector2(x,sz*.35)
	if outline>0:
		draw_string_outline(TYPE,at+Vector2(1,1.6),t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,outline,LINE)
		draw_string_outline(TYPE,at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,outline,LINE)
	draw_string(TYPE,at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)
	draw_set_transform(Vector2.ZERO)

func plate(pic:Texture2D,x:float,y:float,w:float,h:float,alpha:=1.) -> void:
	draw_texture_rect(pic,Rect2(x*U,y*U,w*U,h*U),false,Color(1,1,1,alpha))

func seal(center:Vector2,r:float,id:int,dark:=false) -> void:
	var bounds:=Rect2((center-Vector2.ONE*r)*U,Vector2.ONE*2.*r*U)
	draw_texture_rect(SOCKET,bounds,false)
	if id<0: return
	var px:=SEALS.get_width()/4.
	var region:=Rect2((id%4)*px,floori(id/4.)*px,px,px)
	draw_texture_rect_region(SEALS,bounds,region,Color(.64,.62,.56) if dark else Color.WHITE)

func gauge(x:float,y:float,w:float,value:float,idx:int,slots:=1) -> void:
	var v:=clampf(value,0.,1.)
	draw_rect(Rect2((x-8)*U,(y-10)*U,(w+15)*U,20*U),Color("0b0607"))
	draw_rect(Rect2((x-5)*U,(y-8.8)*U,(w+10)*U,17.6*U),Color("716454"))
	draw_rect(Rect2((x-4)*U,(y-7.9)*U,(w+8)*U,15.8*U),LINE)
	for shade in [4,idx]:
		var progress:=1. if shade==4 else v
		if progress>0.:
			draw_texture_rect_region(FILL,Rect2(x*U,(y-7)*U,w*progress*U,14*U),Rect2(0,40*shade,400,32))
	for i in range(1,slots):
		var mid:=Vector2(x+w*i/slots,y)*U
		draw_line(mid-Vector2(1,7),mid+Vector2(-1,7),Color("afdcff"),1.)
		draw_line(mid-Vector2(0,7),mid+Vector2(0,7),Color("080e1d"),2.)
	for cap in [x-7,x+w]:
		draw_texture_rect_region(FILL,Rect2(cap*U,(y-10)*U,7*U,20*U),Rect2(0,200,24,42))

func vitals(p:Dictionary) -> void:
	if p.shield>0.:
		plate(FORK,92,27,52,47)
		draw_circle(Vector2(114,51)*U,5.*U,Color("948572"),false,1.,true)
		gauge(141,40,65,p.shield/50.,0)
		gauge(141,61,126,p.hp/100.,3)
	else:
		plate(FORK,95,36,39,30)
		gauge(137,51,104,p.hp/100.,1)
	seal(Vector2(80,51),30.6,0 if p.shield>0. else 1)

func loadout(p:Dictionary) -> void:
	seal(Vector2(66,970),29.,4 if p.power==0 else 2,true)
	plate(FORK,116,1002,42,26)
	draw_circle(Vector2(139,1015)*U,4.2*U,Color("9d8b73"),false,1.,true)
	gauge(158,1015,186,p.salts/100.,2,5)
	seal(Vector2(91,1015),38.5,2 if p.power==0 else 3)
	seal(Vector2(1849,977),31.5,5+p.previous,true)
	plate(TAB_PLATE,1652,982,160,69)
	seal(Vector2(1828,1016),39.,5+p.gun)
	if p.gun>0:
		var left:int=p.ammo[p.gun]
		var reserve:int=p.reserve[p.gun]
		etched(str(left),Vector2(1746,1017),36,44,PAPER if left>0 else Color("f25238"),.67,3,HORIZONTAL_ALIGNMENT_RIGHT)
		etched("/"+str(reserve),Vector2(1747,1012),19,30,Color("d7472a") if reserve<Arsenal.CLIP[p.gun] else PAPER,.7,2,HORIZONTAL_ALIGNMENT_LEFT)

func prompt_button(pos:Vector2,letter:String,back:bool,caption:String) -> void:
	draw_texture_rect_region(KEYCAP,Rect2((pos-Vector2.ONE*16)*U,Vector2.ONE*32*U),Rect2(80 if back else 0,0,80,80))
	etched(letter,pos-Vector2(0,.66),19,16,Color("ffb29f") if back else Color("aec3ff"),1.,1)
	etched(caption,pos+Vector2(18,0),27,137,PAPER,.65,4,HORIZONTAL_ALIGNMENT_LEFT)

func search_list(i:int) -> void:
	draw_circle(Vector2(800,450),2.6,LINE)
	draw_circle(Vector2(800,450),1.52,PAPER)
	for j in 3:
		var center:=Vector2(1025+(52 if j==1 else 0),489+57*j)
		var count:int=Patrol.LOOT[i][j]
		var fruit:=j==0 and i in [4,6]
		var text:=Prefs.local("Empty","Пусто")
		var id:=-1
		if count>0:
			text=[Prefs.local("MEDICAL KIT  [%d%%]","АПТЕЧНЫЙ НАБОР  [%d%%]"),Prefs.local("SALTS  [%d]","СОЛИ  [%d]"),Prefs.local("SILVER EAGLES  [%d]","СЕРЕБРЯНЫЕ ОРЛЫ  [%d]")][j]%count
			id=[11,12,13][j]
			if fruit:
				text=Prefs.local("BANANA  [+HEALTH]","БАНАН  [+ЗДОРОВЬЕ]")
				id=10
		plate(RULE,center.x+62,center.y-22,211 if count>0 else 106,44)
		plate(FORK,center.x+29,center.y-22,46,44)
		seal(center,44,id)
		etched(text,center+Vector2(66,.5),28,238,PAPER,.64,2,HORIZONTAL_ALIGNMENT_LEFT)
	prompt_button(Vector2(1073,679),"X",false,Prefs.local("TAKE ALL","ВЗЯТЬ ВСЁ"))
	prompt_button(Vector2(1247,679),"B",true,Prefs.local("CANCEL","ОТМЕНА"))

func sights(gun:int,hit:float) -> void:
	var mid:=Vector2(800,450)
	var wide:=gun==3
	if not wide:
		draw_circle(mid,6.1*U,LINE,false,2.1*U,true)
		draw_circle(mid,6.1*U,PAPER,false,1.*U,true)
		draw_circle(mid,1.2*U,PAPER)
	for j in 4:
		var n:=Vector2.UP.rotated(j*PI*.5)
		var tangent:=n.rotated(PI*.5)
		var a:=mid+n*U*(43 if wide else 8)
		var b:=mid+n*U*(55 if wide else 14)
		for edge in [true,false]:
			var col:=LINE if edge else PAPER
			var w:=2.7*U if edge else 1.15*U
			draw_line(a,b,col,w,true)
			if wide: draw_line(b-tangent*U*8,b+tangent*U*8,col,w,true)
		if hit>0.: draw_line(mid+n.rotated(.785)*8,mid+n.rotated(.785)*16,Color("ff492f"),2.)
