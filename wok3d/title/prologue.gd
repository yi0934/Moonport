extends RefCounted
# The prologue follows the original 16 s stereo mix, with no video decoder.
const Panels=preload("res://title/panels.gd")
const CLIP="res://title/arrival.ogg"
const DURATION=16.
var player:AudioStreamPlayer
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
	var cold=not s.mentor.stage
	s.mentor.warm_stage()
	was_paused=s.g.audio.midnight.stream_paused
	s.g.audio.midnight.stream_paused=true
	active=true
	if DisplayServer.get_name()=="headless":return
	if cold:
		s.mentor.stage.view.render_target_update_mode=SubViewport.UPDATE_ONCE
		s.g.service.line.street.view.render_target_update_mode=SubViewport.UPDATE_ONCE
		RenderingServer.force_draw(false)
		s.g.service.line.street.view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	player=AudioStreamPlayer.new()
	player.stream=preload(CLIP)
	player.volume_db=-4.5
	s.g.add_child(player)
	player.play()

func finish(s):
	if not active:return
	active=false
	if player:
		player.stop()
		player.queue_free()
		player=null
	s.g.audio.midnight.stream_paused=was_paused

func advance(s,dt):
	elapsed+=dt
	time=player.get_playback_position() if player else elapsed
	if time>=DURATION or (player and not player.playing) or elapsed>DURATION+1.:finish(s)

func draw(a,_s):
	Panels.opening(a.ui,time)
