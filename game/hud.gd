extends Node2D
var stick=Vector2.ZERO
var run=false
var fingers={}
var origin=Vector2.ZERO
@onready var game=get_parent()
func buttons():
 var s=get_viewport_rect().size
 var keys={KEY_Q: [Vector2(s.x-90,53),game.settings[game.quality]], KEY_SHIFT:[s-Vector2(103,95),"Тормоз" if game.driving else "Бег"]}
 keys[KEY_T]=[Vector2(s.x-90,160),game.profiles[game.mode]]
 keys[KEY_B]=[Vector2(s.x-229,160),"Blur ON" if game.blur else "Blur OFF"]
 keys[KEY_G]=[Vector2(s.x-370,160),"Зерно +" if game.grain else "Зерно −"]
 if game.near or game.driving:keys[KEY_E]=[s-Vector2(105,219),"Выйти" if game.driving else "За руль"]
 if game.driving:
  keys[KEY_C]=[Vector2(s.x-230,53),"Камера"]
  keys[KEY_F]=[Vector2(s.x-370,53),"Фары"]
 return keys

func _input(e):
 if e is InputEventScreenTouch:
  if e.pressed:
   var keys=buttons()
   for k in keys:
    if e.position.distance_to(keys[k][0])<61:
     fingers[e.index]=k
     if k==KEY_SHIFT:run=true
     else:game.action(k)
     return
   if e.position.x<get_viewport_rect().size.x*.42:
    origin=e.position
    fingers[e.index]="move"
   else:fingers[e.index]="look"
  else:
   var k=fingers.get(e.index)
   if k is String and k=="move":stick=Vector2.ZERO
   if k is int and k==KEY_SHIFT:run=false
   fingers.erase(e.index)
 if e is InputEventScreenDrag:
  var id=fingers.get(e.index)
  if id is String:
   if id=="move":stick=((e.position-origin)/84).limit_length()
   else:game.look(e.relative)

func label_at(p,t,size=21):
 draw_string(ThemeDB.fallback_font,p+Vector2(-150,size*.35),t,HORIZONTAL_ALIGNMENT_CENTER,300,size,Color.WHITE)
func _draw():
 var s=get_viewport_rect().size
 var p=origin if fingers.values().has("move") else Vector2(145,s.y-140)
 var dark=Color(.04,.07,.08,.54)
 draw_circle(p,85,dark)
 draw_arc(p,85,0,TAU,64,Color(1,1,1,.5),2,true)
 draw_circle(p+stick*78,34,Color(1,1,1,.55),true,-1,true)
 for pair in buttons().values():
  draw_circle(pair[0],53 if pair[0].y>180 else 45,dark,true,-1,true)
  label_at(pair[0],pair[1],14 if pair[1].length()>8 else 17)
 draw_rect(Rect2(15,18,249,42),dark)
 label_at(Vector2(139,39),"ГНЁЗДОВО   /   СМОЛЕНСК",16)
 if game.driving:
  draw_rect(Rect2(s.x/2-82,s.y-83,164,58),dark)
  label_at(Vector2(s.x/2,s.y-55),("%d км/ч" % round(abs(game.speed)*3.6)),28)
 label_at(Vector2(151,s.y-14),"© OpenStreetMap contributors · ODbL",13)
