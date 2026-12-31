extends RefCounted
# A self-contained movie with its own stereo mix. The service screen remains
# "home" throughout, so no menu actions or kitchen simulation can run behind it.
const CLIP="res://title/first_light.ogv"
const DURATION=16.
var player:VideoStreamPlayer
var time=0.
var elapsed=0.
var active=false
var was_paused=false

func playing():
	return active

func start(s):
	if active:finish(s)
	s.g.keys.clear()
	s.g.mouse_cook.reset()
	s.g.audio.fry.volume_db=-80.
	time=0.
	elapsed=0.
	if not ResourceLoader.exists(CLIP):
		push_warning("No opening movie available, opening main menu")
		return
	s.mentor.warm_stage()
	was_paused=s.g.audio.midnight.stream_paused
	s.g.audio.midnight.stream_paused=true
	active=true
	if DisplayServer.get_name()=="headless":return
	var hud=s.g.get_node("HUD")
	player=VideoStreamPlayer.new()
	player.name="FirstLight"
	player.mouse_filter=Control.MOUSE_FILTER_IGNORE
	player.expand=true
	player.stream=load(CLIP)
	hud.add_child(player)
	hud.move_child(player,0)
	player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player.volume_db=-4.5
	player.tree_exiting.connect(release_decoder.bind(weakref(player)),CONNECT_ONE_SHOT)
	player.play()
	if not player.is_playing():finish(s)

func release_decoder(node):
	# A window can also be closed without ever reaching the last frame.
	var leaving=node.get_ref()
	if leaving and leaving.stream:
		leaving.stop()
		leaving.stream=null

func finish(s):
	if not active:return
	active=false
	if player:
		player.hide()
		player.stop()
		player.stream=null
		player.queue_free()
		player=null
	s.g.audio.midnight.stream_paused=was_paused

func advance(s,dt):
	elapsed+=dt
	if not player:
		time=elapsed
		if elapsed>=DURATION:finish(s)
		return
	time=player.stream_position
	# Trust the decoder for the end of the movie, with a timeout for stalled playback.
	if time>=DURATION or not player.is_playing() or elapsed>DURATION+1.:
		finish(s)

func draw(a,_s):
	if not player or time<=.0:
		a.ui.draw_rect(a.SCREEN,Color.BLACK)
