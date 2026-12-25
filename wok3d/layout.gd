extends RefCounted
var g
var editing=false
var draft=[]
var pick=-1
var pressed=-1
var cursor=Vector2.ZERO
const BASE=[11,2,0,1,8,9,10,7,3,4,5,6]
func _init(game):g=game
func available():
	var list=BASE.duplicate()
	if g.service:
		var gear=g.service.book.get_value("v2","gear",[])
		if 5 in gear:list.append(12)
		if 6 in gear:list.append(13)
	return list
func saved():
	var all=available()
	var order=g.service.book.get_value("counter","order",BASE).duplicate()
	var clean=[]
	for k in order+all:
		if k in all and k not in clean:clean.append(k)
	return clean
func places():
	var order=saved()
	var results=[]
	results.resize(15)
	results[13]=Vector3(7,-10,0)
	results[14]=Vector3(8,-10,0)
	for i in order.size():
		var k=order[i]
		var row=2-int(i/4.) if i<12 else 13-i
		var x=3.91+(i%4)*1.55
		if row==1 and order.size()>12 or row==0 and order.size()>13:
			x=3.76+(i%4 if i<12 else 4)*1.245
		var pos=g.shelf_slot(x,.46 if k in [10,1] else (.33 if k==11 else .36),row)
		if k==11:
			results[1]=pos-Vector3.RIGHT*.31
			results[2]=pos+Vector3.RIGHT*.31
		else:results[[5,6,7,3,8,9,10,11,4,12,0,1,13,14][k]]=pos
	return results
func rect(i):
	var row=int(i/4.) if i<12 else i-11
	var w=194 if row>0 and draft.size()>=12+row else 244
	return Rect2(157+w*(i%4 if i<12 else 4),191+109*row,w-14,95)
func input(e):
	var click=e is InputEventMouseButton and e.button_index==1
	var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else 0
	if not editing:
		if g.service.screen!="home" and not g.after_hours():return false
		if key==KEY_B or (click and e.pressed and Rect2(468,625 if not g.after_hours() else 586,344,48).has_point(e.position)):
			editing=true
			draft=saved()
			pressed=-1
			pick=-1
			return true
		return false
	if e is InputEventMouse:cursor=e.position
	if key==KEY_ESCAPE or (click and e.pressed and Rect2(141,557,210,60).has_point(cursor)):editing=false
	elif key==KEY_ENTER or (click and e.pressed and Rect2(875,557,253,60).has_point(cursor)):
		g.service.book.set_value("counter","order",draft.duplicate())
		g.service.save()
		editing=false
	elif click:
		if e.pressed and Rect2(502,557,270,60).has_point(cursor):
			draft=available()
			pick=-1
		var n=-1
		for i in draft.size():
			if rect(i).has_point(cursor):n=i
		if e.pressed:
			pressed=n
			if pick<0:pick=n
		elif pressed>=0:
			if n>=0 and pick>=0 and n!=pick:
				var a=draft[n]
				draft[n]=draft[pick]
				draft[pick]=a
				pick=-1
			elif n<0:pick=-1
			pressed=-1
	return true
func button(y):
	g.box(468,y,344,48,"175b54",17)
	g.t(468,y+32,344,"B   ·   摆放备菜台",20,"fff1d6")
func draw():
	g.box(0,0,1280,720,"140e1efa",0)
	g.box(112,69,1056,580,"30202e",30)
	g.t(130,125,1020,"摆放备菜台",32,"ffd286")
	g.t(130,164,1020,"拖动交换位置，或依次点击两样食材    ·    上排靠顾客，下排靠自己",18)
	var ui=g.get_node("HUD/Panel")
	for i in draft.size():
		var r=rect(i)
		var p=r.position
		g.box(p.x,p.y,r.size.x,95,"146456" if pick==i else ("745040" if r.has_point(cursor) else "513245"),20)
		g.pantry.icon(ui,draft[i],p+Vector2(57,47))
		g.t(p.x+73,p.y+55,98,g.pantry.ITEMS[draft[i]],24)
	if pressed>=0:g.pantry.icon(ui,draft[pressed],cursor)
	for item in [[141,210,"Esc   取消"],[502,270,"恢复默认"],[875,253,"Enter   保存"]]:
		g.box(item[0],557,item[1],60,"b7492a" if item[0]==875 else "693b48",20)
		g.t(item[0],596,item[1],item[2],20)

