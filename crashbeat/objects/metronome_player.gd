extends AudioStreamPlayer

func play_tick(stream: AudioStream):
	self.stream = stream
	play()

func stop_metronome():
	stop()
