extends AudioStreamPlayer

func play_track(stream: AudioStream):
	self.stream = stream
	# set music to loop
	if stream is AudioStreamMP3:
		stream.loop = true
	elif stream is AudioStreamOggVorbis:
		stream.loop = true
	elif stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	play()
	
func stop_track():
	stop()
