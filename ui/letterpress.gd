class_name Letterpress
extends Control

const TYPE = preload("res://assets/fonts/Oswald.ttf")
const SERIF = preload("res://assets/fonts/OldStandard-Bold.ttf")
const INK=Color("202e40")
const RED=Color("982e25")
const GOLD=Color("d4a053")
const CREAM=Color("fff1c8")
const OXIDE=Color("835331")
const DARK=Color("201917")

func label(txt:String,p:Vector2,sz:int,c:Color,width:float=500.,align:=HORIZONTAL_ALIGNMENT_CENTER,font:Font=TYPE,outline:=0) -> void:
	var actual:=sz
	while actual>12 and font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,actual).x>width:
		actual-=1
	var at:=Vector2(p.x-width/2 if align==HORIZONTAL_ALIGNMENT_CENTER else (p.x if align==HORIZONTAL_ALIGNMENT_LEFT else p.x-width),p.y+actual*.35)
	if outline>0: draw_string_outline(font,at,txt,align,width,actual,outline,DARK)
	draw_string(font,at,txt,align,width,actual,c)

func star(at:Vector2,r:float,c:Color,n:=5,inner:=.46) -> void:
	var poly:=PackedVector2Array()
	for i in 2*n: poly.append(at+Vector2.UP.rotated(i*PI/n)*r*(inner if i%2 else 1.))
	draw_colored_polygon(poly,c)

func chain(at:Vector2,r:float,colors:Array) -> void:
	for i in colors.size():
		draw_circle(at,r-float(i)*r*.075,colors[i],true,-1,true)

func diamond(p:Vector2,r:float,c:Color) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0)]),c)

func rule(p:Vector2,w:float,c:Color) -> void:
	for side in [-1,1]:
		draw_line(p+Vector2(13*side,0),p+Vector2(w*.5*side,0),c,1.3,true)
		diamond(p+Vector2((w*.5+3)*side,0),2.6,c)
	diamond(p,5,c)

