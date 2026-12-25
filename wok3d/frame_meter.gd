extends CanvasLayer
var label=Label.new()
var last=0
var period=0
var frames=0
var worst=0
var game
var bg=ColorRect.new()
func _ready():
	game=get_parent()
	layer=60
	bg.color=Color("16182af4")
	bg.position=Vector2(421,161)
	bg.size=Vector2(438,31)
	add_child(bg)
	label.position=bg.position
	label.size=bg.size
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",17)
	add_child(label)
func stage():
	if game.service.screen=="stock":return "备菜"
	if game.after_hours():return "打烊"
	if game.phase=="plate":return "交餐" if game.service.line.paid else "装盘"
	if game.phase=="prep" and game.service.mode=="order":return "接单"
	if game.phase!="cook":return "备菜"
	if game.rice and game.rice.pouring:return "倒饭"
	if game.launch_t>=0:return "颠锅"
	if game.noodles and game.MAIN in game.entered:
		if game.elapsed_item(game.MAIN)<.6:return "下面"
		if game.lift>.15:return "挑面"
	if game.MAIN in game.entered:return "翻炒"
	return "下料"
func _process(_dt):
	bg.position.y=161 if game.service.screen=="" and not game.after_hours() else 10
	label.position=bg.position
	var now=Time.get_ticks_usec()
	if last:
		period+=now-last
		worst=maxi(worst,now-last)
		frames+=1
	last=now
	if period>=300000:
		var rate=frames*1000000./period
		label.text="%s     %.1f FPS     %.2f ms    峰值 %.2f ms"%[stage(),rate,period*.001/frames,worst*.001]
		label.modulate=Color("83ffcf" if rate>=59.5 else "ffbb78")
		period=0
		frames=0
		worst=0
