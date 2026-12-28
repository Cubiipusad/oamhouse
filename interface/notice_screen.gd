extends Control
## A single card is rendered once per publication, even when a dozen TVs
## are tuned to it. Body text is plain text and can never execute markup.
const B=preload("res://build.gd")
var _display=B.ui_face(520)
var _text=B.ui_face()
var _label=B.sign_face(.105,536)
var current={}
func update(data):
	current=data
	queue_redraw()
func _draw():
	var urgent=current.get("urgent",false)
	var bg=Color("721a18") if urgent else Color("151b1f")
	var gold=Color("ffffff") if urgent else Color("d8bd88")
	var pale=Color("f3f0e8")
	draw_rect(Rect2(Vector2.ZERO,size),bg)
	if current.get("blank",false):return
	var w=size.x
	var h=size.y
	var left=roundf(w*.081)
	var content=w-left*2
	var header=current.get("label","OAM HOUSE")
	var top=roundf(h*.13)
	var portrait=h>w
	var t=current.get("title","")
	var body=current.get("body","")
	var title_size=54 if portrait else 64
	var max_height=172. if portrait else 106.
	while title_size>17 and _display.get_multiline_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,content,title_size).y>max_height:title_size-=1
	var label_size=23
	while label_size>12 and _label.get_string_size(header.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,label_size).x>content*.75:label_size-=1
	draw_line(Vector2(left,top+32),Vector2(w-left,top+32),Color(gold,.5),2.)
	draw_string(_label,Vector2(left,top),header.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,content*.75,label_size,gold)
	draw_string(_label,Vector2(left,top),current.get("page",""),HORIZONTAL_ALIGNMENT_RIGHT,content,22,gold)
	var head=_display.get_multiline_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,content,title_size)
	var heading_y=top+67+title_size
	draw_multiline_string(_display,Vector2(left,heading_y),t,HORIZONTAL_ALIGNMENT_LEFT,content,title_size,-1,pale)
	var body_y=heading_y+46+head.y-title_size*.8
	var pt=43
	while pt>13 and _text.get_multiline_string_size(body,HORIZONTAL_ALIGNMENT_LEFT,content,pt).y>h-body_y-62.:pt-=1
	draw_multiline_string(_text,Vector2(left,body_y),body,HORIZONTAL_ALIGNMENT_LEFT,content,pt,-1,Color("fff9ec") if urgent else Color("dce0df"))
	draw_line(Vector2(left,h-56),Vector2(left+70,h-56),gold,5.)
	draw_string(_label,Vector2(left+96,h-49),"OAM HOUSE",HORIZONTAL_ALIGNMENT_LEFT,content-97,18,gold)
