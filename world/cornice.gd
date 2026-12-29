extends Node3D
## A short return of the station balcony visible from the street menu camera.
const D=preload("res://world/deco.gd")
const BORDER=[
	Vector2(.0,.08),Vector2(.23,-.19),Vector2(.59,-.23),
	Vector2(.48,.12),Vector2(.54,.21),Vector2(.91,.42),
	Vector2(.93,.57),Vector2(1.13,.77),Vector2(.64,.69),
	Vector2(.33,.56),Vector2(.31,.96),Vector2(.15,1.14),
	Vector2(0,1.54),Vector2(-.18,1.07),Vector2(-.27,.97),
	Vector2(-.33,.58),Vector2(-.65,.71),Vector2(-1.09,.77),
	Vector2(-.97,.59),Vector2(-.89,.43),Vector2(-.54,.21),
	Vector2(-.49,.12),Vector2(-.63,-.23),Vector2(-.3,-.17)]
var rng:=RandomNumberGenerator.new()
var leaves:=SurfaceTool.new()

func _ready() -> void:
	rng.seed=1212
	var wall:=D.Layout.new()
	add_child(wall)
	D.box(wall,Vector3(-1.56,0,-2.36),Vector3(.79,2.7,.58),"brick")
	for i in 12:
		D.box(wall,Vector3(-1.213,i*.214-1.11,-2.29),Vector3(.16,.208,.68),"stone")
	for y in [-.96,.79]:
		D.box(wall,Vector3(-1.54,y,-2.24),Vector3(.88,.112,.68),"stone")
		for side in [-1,1]:
			D.box(wall,Vector3(-1.54,y+side*.073,-2.24),Vector3(.92,.032,.738),"stone")
			D.box(wall,Vector3(-1.54,y+side*.097,-2.24),Vector3(.93,.012,.742),"iron")
		D.box(wall,Vector3(-1.54,y+.123,-2.24),Vector3(1.,.04,.822),"stone")
	for y in [-.597,.598]:
		D.box(wall,Vector3(-1.17,y,-1.92),Vector3(.094,.22,.07),"iron")
		for side in [-1,1]:
			D.ball(wall,Vector3(-1.17,y+side*.078,-1.878),Vector3.ONE*.025,"brass")
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.8
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaves.set_material(mat)
	for i in 14:
		var root:=Vector3(-1.812+i*.055,rng.randf_range(.27,.827),rng.randf_range(-1.913,-1.72))
		var pos:=root
		var amount:=rng.randi_range(17,35)
		for j in amount:
			var last:=pos
			pos=Vector3(root.x+sin(.52*j+i)*.047,root.y-.063*j,root.z+sin(j*.8)*.04)
			if last.distance_squared_to(pos)>.000001: D.rod(wall,last,pos,.0048,"554332")
			var turn:=rng.randf_range(-.43,.46)+(.8 if j%2 else -.8)
			var radius:=rng.randf_range(.042,.083)*minf(1.,.5+.09*(amount-j))
			var stem:=Vector3(sin(turn)*.049,-.018,.032)
			D.rod(wall,pos,pos+stem,.0023,"635d31")
			leaf(pos+stem,turn,radius)
	D.batch(wall)
	var bush:=MeshInstance3D.new()
	bush.mesh=leaves.commit()
	add_child(bush)
	for part in find_children("*","GeometryInstance3D",true,false):
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func leaf(root:Vector3,angle:float,radius:float) -> void:
	# A folded, lobed blade with raised ribs tapering out to its tips.
	var rot:=Basis.from_euler(Vector3(rng.randf_range(-.49,.61),rng.randf_range(-.85,.85),angle))
	var n:=rot.z
	var center:=root-rot.y*radius*.32+n*radius*.18
	var hue:=Color("344520").lerp(Color("acac42"),rng.randf_range(.0,1.))
	if root.z< -1.777: hue=hue.darkened(.29)
	var points:=PackedVector3Array()
	for coord:Vector2 in BORDER:
		points.append(root+rot*Vector3(coord.x,-coord.y,.168*absf(coord.x)-.24*coord.y*coord.y)*radius)
	for i in points.size():
		var a:=points[i]
		var b:=points[(i+1)%points.size()]
		var normal:=(b-center).cross(a-center).normalized()
		leaves.set_normal(normal.lerp(n,.46).normalized())
		leaves.set_color(hue.darkened(.24))
		leaves.add_vertex(center)
		leaves.set_color(hue.lightened(.045))
		leaves.add_vertex(a)
		leaves.add_vertex(b)
		if i in [2,7,12,17,22]:
			var half:=(a-center).cross(n).normalized()*radius*.015
			leaves.set_color(hue.lightened(.28))
			for p in [center-half,center+half,a]:
				leaves.add_vertex(p+n*.00048)
