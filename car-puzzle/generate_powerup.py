import wave
import math
import struct

def generate_wav(filename, duration, sample_rate=44100):
    num_samples = int(duration * sample_rate)
    with wave.open(filename, 'w') as wav_file:
        wav_file.setnchannels(1)
        wav_file.setsampwidth(2)
        wav_file.setframerate(sample_rate)
        
        for i in range(num_samples):
            t = float(i) / sample_rate
            
            # Happy ascending arpeggio
            if t < 0.1: freq = 440.0 # A4
            elif t < 0.2: freq = 554.37 # C#5
            else: freq = 659.25 # E5
            
            val = math.sin(2 * math.pi * freq * t) * math.exp(-t * 5)
            
            value = int(val * 32767.0)
            value = max(-32768, min(32767, value))
            data = struct.pack('<h', value)
            wav_file.writeframesraw(data)

generate_wav('assets/audio/powerup.wav', 0.4)
print("powerup.wav generated.")
