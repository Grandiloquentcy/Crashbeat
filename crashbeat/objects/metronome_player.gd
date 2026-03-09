extends AudioStreamPlayer

func play_tick(audio_stream: AudioStream):
	self.stream = audio_stream
	play()

func stop_metronome():
	stop()
