extends AudioStreamPlayer

func play_track(stream: AudioStream):
	self.stream = stream
	play()
	
func stop_track():
	stop()
