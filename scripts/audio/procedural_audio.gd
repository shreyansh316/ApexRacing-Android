class_name ProceduralAudio
extends RefCounted

## Generates lightweight, license-free AudioStreamWAV buffers for engine,
## tire skid, brake, collision, countdown, and UI feedback.

const SAMPLE_RATE: int = 22050


static func create_engine_loop() -> AudioStreamWAV:
	var duration: float = 0.25
	var count: int = int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var freq: float = 88.0
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = (
			0.55 * sin(TAU * freq * t)
			+ 0.30 * sin(TAU * freq * 2.0 * t)
			+ 0.15 * sin(TAU * freq * 3.0 * t)
		)
		var sample_i: int = clampi(int(s * 14000.0), -32767, 32767)
		data.encode_s16(i * 2, sample_i)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	wav.data = data
	return wav


static func create_noise_loop(freq_emphasis: float = 900.0) -> AudioStreamWAV:
	var duration: float = 0.4
	var count: int = int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var prev: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var white: float = rng.randf_range(-1.0, 1.0)
		var tone: float = sin(TAU * freq_emphasis * t) * 0.35
		prev = lerpf(prev, white * 0.65 + tone, 0.35)
		var sample_i: int = clampi(int(prev * 12000.0), -32767, 32767)
		data.encode_s16(i * 2, sample_i)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	wav.data = data
	return wav


static func create_impact_sfx() -> AudioStreamWAV:
	var duration: float = 0.22
	var count: int = int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-t * 18.0)
		var thud: float = sin(TAU * 75.0 * t) * 0.7 + rng.randf_range(-0.4, 0.4)
		var sample_i: int = clampi(int(thud * env * 24000.0), -32767, 32767)
		data.encode_s16(i * 2, sample_i)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav


static func create_beep_sfx(freq: float = 660.0, duration: float = 0.14) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = clampf(1.0 - (t / duration), 0.0, 1.0)
		var s: float = sin(TAU * freq * t) * env
		var sample_i: int = clampi(int(s * 18000.0), -32767, 32767)
		data.encode_s16(i * 2, sample_i)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav
