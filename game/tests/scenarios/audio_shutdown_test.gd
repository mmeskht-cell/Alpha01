extends SceneTree
const FeedbackScript = preload("res://src/presentation/commit_feedback.gd")
const MainScore = preload("res://src/presentation/score_resource.gd")
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",label)

func count_playing(node: Node) -> int:
	var count: int = 0
	for child: Node in node.get_children():
		if child is AudioStreamPlayer and child.playing:
			count += 1
	return count

func run() -> void:
	var master_mute := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0,false)
	var feedback := FeedbackScript.new()
	feedback.enable_headless_audio_for_test = true
	root.add_child(feedback)
	await process_frame
	await create_timer(0.15,true,false,true).timeout
	var selected:AudioStreamOggVorbis=MainScore.build()
	check(selected!=null and selected.loop and absf(selected.get_length()-124.4)<0.15,
		"exact selected main-theme resource loads, loops, and has correct duration")
	check(feedback.diagnostic_view().music_starts == 1 and count_playing(feedback) == 3,"actual two ambient and one music playbacks")
	check(feedback._score!=null and feedback._music!=null and
		feedback._music.stream.resource_path==MainScore.PATH,
		"startup music player references current EXIT NOT INCLUDED lobby master")
	feedback.prime(0)
	check(feedback.committed("next_visit",0,1,true),"cue emitted")
	feedback.local_page()
	check(count_playing(feedback) >= 4,"active one-shot playback")
	var started := feedback.diagnostic_view()
	check(not feedback.committed_cue("",1,2,true) and feedback.diagnostic_view().revision==2,
		"an unmapped confirmed action consumes its presentation revision")
	check(not feedback.committed_cue("settlement",2,3,false) and feedback.diagnostic_view().played==started.played,
		"failed persistence consumes the revision without dispatch")
	feedback.prime(3)
	check(not feedback.committed_cue("settlement",2,3,true),"restoring the cursor does not replay the previous action")
	feedback.set_level("sfx",0)
	feedback.set_level("ui",0)
	check(feedback.committed_cue("service",3,4,true),"valid commit resumes after an unmapped and an unsaved event")
	feedback.local_page()
	var silent := feedback.diagnostic_view()
	check(silent.played==started.played and silent.pages_played==started.pages_played
		and silent.presented==started.presented+1 and silent.motions==started.motions+1,
		"zero levels suppress both audio routes and leave motion independent")
	check(not feedback.committed_cue("service",3,4,true) and feedback.diagnostic_view()==silent,"duplicate revision cannot replay the cue")
	feedback.set_motion(false)
	feedback.set_level("sfx",80)
	feedback.set_level("ui",50)
	check(feedback.committed_cue("settlement",4,5,true),"enabled cue dispatches under reduced motion")
	feedback.local_page()
	var reduced := feedback.diagnostic_view()
	check(reduced.played==silent.played+1 and reduced.pages_played==silent.pages_played+1
		and reduced.motions==silent.motions,"reduced motion preserves enabled sound and tracks local pages separately")
	AudioServer.set_bus_mute(0,true)
	check(feedback.committed_cue("paper",5,6,true) and feedback.diagnostic_view().played==reduced.played,
		"Master mute suppresses cue dispatch without interrupting revision tracking")
	AudioServer.set_bus_mute(0,false)
	check(feedback.committed_cue("settlement",6,7,true),"active playback exists at shutdown")
	feedback.set_phase("workshop")
	feedback.shutdown_audio()
	feedback.shutdown_audio()
	check(count_playing(feedback)==0,"all players stopped, idempotent")
	for child: Node in feedback.get_children():
		if child is AudioStreamPlayer:
			check(child.stream == null,"stream reference detached")
	check(not feedback.committed("next_visit",7,8,true),"closed cue guard")
	feedback.local_page()
	check(count_playing(feedback)==0,"no restart after stop")
	await create_timer(0.25,true,false,true).timeout
	feedback.queue_free()
	await process_frame
	await create_timer(0.10,true,false,true).timeout
	AudioServer.set_bus_mute(0,master_mute)
	print("ZT_ACTIVE_AUDIO_SHUTDOWN: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
