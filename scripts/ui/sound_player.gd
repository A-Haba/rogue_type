class_name SoundPlayer
extends Node

# 音声ファイルを持たず、起動時に短い効果音の波形を作る。
const MIX_RATE := 22050
const VOICE_COUNT := 6
const VOLUME := 0.28
# notesは周波数（Hz）の並びで、lengthは1音の秒数。
const SOUND_DEFINITIONS := {
	"key": {"notes": [880.0], "length": 0.035, "volume": 0.35},
	"miss": {"notes": [180.0, 140.0], "length": 0.07, "volume": 0.8},
	"correct": {"notes": [659.3, 880.0, 1318.5], "length": 0.06, "volume": 0.8},
	"confirm": {"notes": [987.8], "length": 0.05, "volume": 0.6},
	"warning": {"notes": [1046.5], "length": 0.08, "volume": 0.6},
	"row": {"notes": [587.3], "length": 0.04, "volume": 0.45},
	"factor": {"notes": [659.3, 987.8], "length": 0.045, "volume": 0.7},
	"big_score": {"notes": [784.0, 1046.5, 1318.5, 1568.0, 2093.0], "length": 0.07, "volume": 1.0},
	"stage_clear": {"notes": [523.3, 659.3, 784.0, 1046.5], "length": 0.11, "volume": 1.0},
	"stage_failed": {"notes": [392.0, 349.2, 293.7, 220.0], "length": 0.14, "volume": 0.9},
	"reward": {"notes": [784.0, 987.8, 1174.7, 1568.0], "length": 0.07, "volume": 0.9},
	"game_clear": {"notes": [523.3, 659.3, 784.0, 1046.5, 784.0, 1046.5, 1318.5], "length": 0.13, "volume": 1.0},
}

var enabled := true
var streams := {}
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0

func _ready() -> void:
	for sound_name in SOUND_DEFINITIONS:
		streams[sound_name] = _build_stream(SOUND_DEFINITIONS[sound_name])
	for index in VOICE_COUNT:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)

func _exit_tree() -> void:
	for voice in voices:
		voice.stop()
		voice.stream = null

func play(sound_name: String, pitch: float = 1.0) -> void:
	if not enabled or not streams.has(sound_name):
		return
	var voice := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	voice.stream = streams[sound_name]
	voice.pitch_scale = pitch
	voice.play()

func _build_stream(definition: Dictionary) -> AudioStreamWAV:
	var data := PackedByteArray()
	var frames := int(float(definition["length"]) * MIX_RATE)
	for frequency in definition["notes"]:
		var offset := data.size()
		data.resize(offset + frames * 2)
		for frame in frames:
			var time := float(frame) / MIX_RATE
			var progress := float(frame) / frames
			# 音の頭と終わりを滑らかにして、プツッという雑音を防ぐ。
			var envelope := minf(time / 0.004, 1.0) * pow(1.0 - progress, 1.5)
			var wave := (sin(TAU * float(frequency) * time) + 0.3 * sin(TAU * float(frequency) * 2.0 * time)) / 1.3
			data.encode_s16(offset + frame * 2, int(wave * envelope * float(definition["volume"]) * VOLUME * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.data = data
	return stream
