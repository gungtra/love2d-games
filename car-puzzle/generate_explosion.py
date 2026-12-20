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
            
            # Explosion: White noise with a sharp decay and a low frequency boom
            noise = random.uniform(-1.0, 1.0)
            boom = math.sin(2 * math.pi * 40 * t) * math.exp(-t * 2)
            
            env = math.exp(-t * 3)
            
            val = (noise * 0.6 + boom * 0.4) * env
            
            value = int(val * 32767.0)
            value = max(-32768, min(32767, value))
            data = struct.pack('<h', value)
            wav_file.writeframesraw(data)

generate_wav('assets/audio/explosion.wav', 2.0)
print("explosion.wav generated.")
