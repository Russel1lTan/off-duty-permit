extends Node
var muted: bool = false
var player: AudioStreamPlayer
var streams: Dictionary = {}
var counts: Dictionary = {}
var previous: Dictionary = {}
const BUS = "GameEffects"

func _ready() -> void:
	if AudioServer.get_bus_index(BUS) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,BUS)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS),false)
	player = AudioStreamPlayer.new()
	player.bus = BUS
	player.volume_db = -12
	add_child(player)
	for cue in ["interact","pickup","open"]:
		streams[cue] = make_tone(cue)

func make_tone(cue: String) -> AudioStreamWAV:
	var rate := 22050
	var duration := 0.10 if cue == "interact" else 0.22
	var data := PackedByteArray()
	data.resize(int(rate * duration) * 2)
	for i in data.size()/2:
		var t: float = float(i)/rate
		var base: float = {"interact":520.0,"pickup":880.0,"open":220.0}[cue]
		var frequency: float = base * (1.25 if cue == "pickup" and t > 0.11 else 1.0)
		var envelope: float = minf(t/0.008,1.0) * pow(1.0-t/duration,2.0)
		var sample: float = sin(TAU*frequency*t) * envelope * 0.5
		data.encode_s16(i*2,int(sample*32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream

func play(cue: String) -> void:
	if muted or not streams.has(cue):
		return
	counts[cue] = counts.get(cue,0)+1
	# A Dummy backend has no output mixer to retire queued playback objects.
	if AudioServer.get_driver_name() == "Dummy":
		return
	player.stop()
	player.stream = streams[cue]
	player.play()

func toggle() -> void:
	muted = not muted
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS),muted)
	if muted:
		player.stop()
	else:
		play("interact")

func observe(model: GameStateModel, transitioning: bool) -> void:
	var now: Dictionary = model.to_save_dict()
	if not previous.is_empty() and not transitioning:
		if (now.cabinet_open and not previous.cabinet_open) or (now.gate_resolved and not previous.gate_resolved):
			play("open")
		elif now.applied_effect_ids.size() > previous.applied_effect_ids.size():
			play("pickup")
	previous = now

func _exit_tree() -> void:
	player.stop()
	player.stream = null
	streams.clear()
