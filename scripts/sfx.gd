extends Node
## Kleine Sound-Zentrale.

var _cache := {}

func _ready() -> void:
	for bus_name in ["Musik","Effekte","Stimmen"]:
		if AudioServer.get_bus_index(bus_name)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus_name)


func release_cache()->void:
	_cache.clear()


func stream(sound: String, loop := false) -> AudioStream:
	var key := sound + ("#loop" if loop else "")
	if not _cache.has(key):
		var s: AudioStreamWAV = load("res://assets/audio/%s.wav" % sound)
		if loop:
			s = s.duplicate()
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * s.mix_rate)
		_cache[key] = s
	return _cache[key]


func at(sound: String, pos: Vector3, db := 0.0, pitch := 1.0, reach := 45.0) -> void:
	var a := AudioStreamPlayer3D.new()
	a.stream = stream(sound)
	a.bus = "Effekte"
	a.volume_db = db
	a.pitch_scale = pitch * randf_range(0.94, 1.06)
	a.max_distance = reach
	a.unit_size = 6.0
	add_child(a)
	a.global_position = pos
	a.finished.connect(a.queue_free)
	a.play()


func ui(sound: String, db := 0.0, pitch := 1.0) -> void:
	var a := AudioStreamPlayer.new()
	a.stream = stream(sound)
	a.bus = "Effekte"
	a.volume_db = db
	a.pitch_scale = pitch
	add_child(a)
	a.finished.connect(a.queue_free)
	a.play()


func looped(sound: String, parent: Node, db := 0.0, positional := true, bus_name := "Effekte") -> Node:
	var a: Node
	if positional:
		a = AudioStreamPlayer3D.new()
		a.unit_size = 5.0
		a.max_distance = 60.0
	else:
		a = AudioStreamPlayer.new()
	a.stream = stream(sound, true)
	a.bus = bus_name
	a.volume_db = db
	parent.add_child(a)
	a.play()
	return a
