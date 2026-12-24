extends Node
## Sprachchat in Hoerweite. Mikrofon nur im Koop und nur, wenn man V haelt oder "immer an" gewaehlt hat.

enum Mode { PUSH, OPEN, OFF }

const RATE := 12000
const CHUNK := 720  # 60 ms

var game: Node
var mode := Mode.PUSH
var talking := false
var level := 0.0
var _cap: AudioEffectCapture
var _mic: AudioStreamPlayer
var _acc := 0.0
var _sum := 0.0
var _cnt := 0
var _buf := PackedByteArray()
var _hang := 0.0
var _capturing:=false
var _owns_mic_bus:=false


func setup(g: Node) -> void:
	game = g
	var bus:=AudioServer.get_bus_index("Mic")
	if bus<0:
		bus=AudioServer.bus_count
		AudioServer.add_bus(bus)
		AudioServer.set_bus_name(bus,"Mic")
		_owns_mic_bus=true
	_cap = AudioEffectCapture.new()
	_cap.buffer_length = 0.5
	AudioServer.add_bus_effect(bus, _cap)
	AudioServer.set_bus_mute(bus, true)
	_mic = AudioStreamPlayer.new()
	_mic.bus = "Mic"
	add_child(_mic)


func _want_mic() -> bool:
	# Push-to-talk must not leave the microphone recording while V is released.
	return game.phase!=game.Phase.MENU and game.names.size()>1 and (mode==Mode.OPEN or (mode==Mode.PUSH and Input.is_action_pressed("talk")))


func _exit_tree()->void:
	if is_instance_valid(_mic):
		_mic.stop()
		_mic.stream=null
	var bus:=AudioServer.get_bus_index("Mic")
	if bus>=0:
		if _owns_mic_bus:AudioServer.remove_bus(bus)
		else:
			for i in range(AudioServer.get_bus_effect_count(bus)-1,-1,-1):
				if AudioServer.get_bus_effect(bus,i)==_cap:AudioServer.remove_bus_effect(bus,i)
	_cap=null


func _process(delta: float) -> void:
	if game == null:
		return
	var wanted:=_want_mic()
	if wanted!=_capturing:
		_capturing=wanted
		_mic.stop()
		_mic.stream=null
		_cap.clear_buffer()
		_buf.clear()
		_acc=0.
		_sum=0.
		_cnt=0
		_hang=0.
		level=0.
		talking=false
		if wanted:
			_mic.stream=AudioStreamMicrophone.new()
			_mic.play()
	if not wanted or not _mic.playing:
		talking=false
		level=0.
		return
	var n := _cap.get_frames_available()
	if n <= 0:
		return
	var frames := _cap.get_buffer(n)
	var step := float(RATE) / AudioServer.get_mix_rate()
	var peak := 0.0
	for f in frames:
		_sum += (f.x + f.y) * 0.5
		_cnt += 1
		_acc += step
		if _acc >= 1.0:
			_acc -= 1.0
			var s := clampf(_sum / _cnt * 1.6, -1.0, 1.0)
			peak = maxf(peak, absf(s))
			_sum = 0.0
			_cnt = 0
			_buf.append(encode(s))
	level = peak
	_hang = 0.35 if peak > 0.035 else maxf(0.0, _hang - delta)
	talking = Input.is_action_pressed("talk") if mode == Mode.PUSH else _hang > 0.0
	while _buf.size() >= CHUNK:
		var pkt := _buf.slice(0, CHUNK)
		_buf = _buf.slice(CHUNK)
		if talking:
			game.rpc("_voice", pkt)


## mu-law, 8 Bit pro Abtastwert
static func encode(s: float) -> int:
	var m := log(1.0 + 255.0 * absf(s)) / log(256.0)
	return clampi(int(m * 127.0), 0, 127) + (128 if s < 0.0 else 0)


static func decode(b: int) -> float:
	var m := float(b & 127) / 127.0
	var s := (pow(256.0, m) - 1.0) / 255.0
	return -s if b & 128 else s


static func make_speaker() -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	var g := AudioStreamGenerator.new()
	g.mix_rate = RATE
	g.buffer_length = 0.6
	a.stream = g
	a.bus = "Stimmen"
	a.unit_size = 7.0
	a.max_distance = 62.0
	a.volume_db = 5.0
	a.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	return a


static func feed(a: AudioStreamPlayer3D, pkt: PackedByteArray) -> void:
	if not a.playing:
		a.play()
	var p: AudioStreamGeneratorPlayback = a.get_stream_playback()
	if p == null or p.get_frames_available() < pkt.size():
		return
	var out := PackedVector2Array()
	out.resize(pkt.size())
	for i in pkt.size():
		var s := decode(pkt[i])
		out[i] = Vector2(s, s)
	p.push_buffer(out)
