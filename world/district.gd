class_name District
extends RefCounted

# Visible architecture, ballistic occlusion and walkable cells use one plan.
const SPAWN = Vector3(0,0,18)
const EXIT = Vector3(0,0,-30)
const RECORD = Vector3(19.8,0,-4)
const RELAY = Vector3(-19.89,0,3)
const SHOP = Vector3(3.7,0,15.7)
const MED = Vector3(-3.7,0,15.7)
const POSTS = [Vector3(-6,0,12),Vector3(-6,0,-23)]
const STORES = [Vector3(-11,0,1),Vector3(10,0,-10),Vector3(-4,0,-20),Vector3(5,0,11),Vector3(2.84,0,12.19),Vector3(-3.2,0,-28.3),Vector3(-5.84,0,24.88)]
const ENTRY = [
	Vector3(-11,0,-17), Vector3(11,0,-17), Vector3(17,0,-6),
	Vector3(-16,0,3), Vector3(3,0,-27), Vector3(-9,0,-10)]
const BENCH_Z = [-19.,-1.6]
const RADIUS = .32
var passages: Array[AABB] = []
const HOUSES = [
	[Vector3(0,0,20),0.,16.,12.,"FAIRHAVEN   •   POLICE","224861"],
	[Vector3(17,0,-4),PI/2,24.,9.,"BELLEVUE    HOTEL","873631"],
	[Vector3(-17,0,3),-PI/2,18.,9.,"FRANKLIN   •   EXCHANGE","24585a"]]
var walls: Array[AABB] = []
var navigation := AStarGrid2D.new()

func _init() -> void:
	for building in HOUSES:
		var p:Vector3=building[0]
		var b:=Basis(Vector3.UP,building[1])
		var w:float=building[2]
		var d:float=building[3]
		block(p+b*Vector3(0,2,d/2),abs(b*Vector3(w,4,.45)))
		for side in [-1,1]:
			block(p+b*Vector3(side*w/2,2,0),abs(b*Vector3(.45,4,d)))
			block(p+b*Vector3(side*(w+5)/4,2,-d/2),abs(b*Vector3((w-5)/2,4,.45)))
			block(p+b*Vector3(side*3.4,2,-d/2-1),abs(b*Vector3(.55,4,.55)))
			block(p+b*Vector3(3.*side,.51,d*.16),abs(b*Vector3(1.49,1.02,1.01)))
		block(p+Vector3.UP*8.15,abs(b*Vector3(w,8.3,d)))
	for side in [-1,1]:
		block(STORES[6]+Vector3(side*1.72,1.5,-.77),Vector3(.154,3.,2.97))
	block(RELAY+Vector3.UP*1.07,Vector3(1.09,2.14,1.93))
	block(RECORD+Vector3(0,.52,0),Vector3(1.7,1.04,4.92))
	for i in STORES.size():
		var h:=.86 if i<4 else 1.59
		block(STORES[i]+Vector3.UP*h*.5,Vector3(.93,h,.72))
	for p in [SHOP,MED]: block(p+Vector3.UP,Vector3(1.25,2,1.05))
	for x in [-1,1]:
		block(Vector3(x*8.92,3.,-20.71),Vector3(2.71,6.,2.71))
		block(Vector3(x*10.43,1.65,-13.),Vector3(1.3,3.3,1.3))
		for z in [-29,-25]: block(Vector3(x*4.5,1.,z),Vector3(1.24,2.,1.16))
		for z in BENCH_Z: block(Vector3(x*10.48,.55,z),Vector3(.56,1.1,2.45))
		for z in [-15,6]: block(Vector3(x*7.9,.61,z),Vector3(3.1,1.22,2.1))
	block(Vector3(0,.54,-4),Vector3(4.2,1.08,4.2))
	block(Vector3(0,3,-4),Vector3(1.25,6,1.25))
	# Match the cut-outs in the walkable platform when steering around corners.
	for side in [-1,1]:
		passages.append(AABB(Vector3(-25 if side<0 else 5.5,-1,-33),Vector3(19.5,2,9.999)))
		passages.append(AABB(Vector3(-25 if side<0 else 10,-1,14.001),Vector3(15,2,15)))
	navigation.region=Rect2i(-22,-32,45,60)
	navigation.cell_size=Vector2.ONE
	navigation.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	for x in range(-22,23):
		for z in range(-32,28):
			if blocked(Vector3(x,0,z)):
				navigation.set_point_solid(Vector2i(x,z))

func block(middle:Vector3,size:Vector3) -> void:
	var wall:=AABB(middle-size*.5,size)
	walls.append(wall)
	if wall.position.y<1.7 and wall.end.y>0.:
		var margin:=Vector3(RADIUS,0.,RADIUS)
		passages.append(AABB(wall.position-margin,wall.size+margin*2.))

# Movement tests use the body footprint, unlike sight lines or bullets.
func walkable_segment(a:Vector3,b:Vector3) -> bool:
	a.y=.12
	b.y=.12
	for volume in passages:
		if volume.intersects_segment(a,b)!=null: return false
	return true

func landing_height(p:Vector3) -> float:
	var result:=0.
	for wall in walls:
		if wall.end.y>p.y+.0001 or wall.end.y<=result: continue
		if p.x>wall.position.x-RADIUS and p.x<wall.end.x+RADIUS and p.z>wall.position.z-RADIUS and p.z<wall.end.z+RADIUS:
			result=wall.end.y
	return result

func blocked(p:Vector3) -> bool:
	if absf(p.x)>21.65 or p.z>26.6 or p.z< -32.5 or (p.z< -23. and absf(p.x)>5.5) or (p.z>14. and absf(p.x)>10.0): return true
	for wall in walls:
		if p.y<wall.end.y and p.y+1.7>wall.position.y and p.x>wall.position.x-RADIUS and p.x<wall.end.x+RADIUS and p.z>wall.position.z-RADIUS and p.z<wall.end.z+RADIUS:
			return true
	return false

func move(p:Vector3,delta:Vector3) -> Vector3:
	if not blocked(p+Vector3(delta.x,0,0)): p.x+=delta.x
	if not blocked(p+Vector3(0,0,delta.z)): p.z+=delta.z
	return p

func trace(a:Vector3,b:Vector3) -> Vector3:
	for wall in walls:
		var hit:Variant=wall.intersects_segment(a,b)
		if hit!=null: b=hit
	return b

func clear(a:Vector3,b:Vector3) -> bool:
	for wall in walls:
		if wall.intersects_segment(a,b)!=null: return false
	return true

func path_to(a:Vector3,b:Vector3) -> PackedVector2Array:
	var p:=cell(a)
	var q:=cell(b)
	var route:=navigation.get_point_path(p,q,true)
	# Cut only corners wide enough for a body, including over low benches.
	for i in range(route.size()-1,0,-1):
		if walkable_segment(a,Vector3(route[i].x,0,route[i].y)):
			return route.slice(i)
	return route

func cell(pos:Vector3) -> Vector2i:
	var p:=Vector2i(roundi(pos.x),roundi(pos.z))
	for offset in [Vector2i.ZERO,Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.ONE,-Vector2i.ONE]:
		var c:Vector2i=p+offset
		if navigation.is_in_boundsv(c) and not navigation.is_point_solid(c): return c
	return Vector2i(0,10)

static func cable(t:float) -> Vector3:
	return POSTS[0].lerp(POSTS[1],t)+Vector3(-3.3*sin(PI*t),2.6+6.6*sin(PI*t),0)

static func location(p:Vector3) -> String:
	if p.z>=13.: return "Fairhaven Police Station"
	if p.z< -21.: return "North Terminal"
	if p.x< -10.: return "Franklin Avenue"
	if p.x>10.: return "Bellevue Hotel"
	return "Liberty Square"

