import wave
import math
import struct
import random

def generate_wav(filename, duration, sample_rate=44100):
    num_samples = int(duration * sample_rate)
    
    with wave.open(filename, 'w') as wav_file:
        wav_file.setnchannels(1)
        wav_file.setsampwidth(2)
        wav_file.setframerate(sample_rate)
        
        for i in range(num_samples):
            t = float(i) / sample_rate
            
            # Wood breaking sound: burst of white noise with sharp decay and low frequency thud
            noise = random.uniform(-1.0, 1.0)
            thud = math.sin(2.0 * math.pi * 150 * t) * math.exp(-t * 20)
            
            vol = math.exp(-t * 15) # Sharp decay
            
            val = (noise * 0.5 + thud * 0.5) * vol
            
            value = int(val * 32767.0)
            value = max(-32768, min(32767, value))
            data = struct.pack('<h', value)
            wav_file.writeframesraw(data)

generate_wav('assets/audio/break.wav', 0.3)
print("break.wav generated.")
