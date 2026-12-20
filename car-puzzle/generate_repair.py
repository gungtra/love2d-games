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
            val = 0
            
            # 3 quick ratchet clicks (like a wrench turning)
            for click_time in [0.0, 0.1, 0.2]:
                if t >= click_time and t < click_time + 0.08:
                    dt = t - click_time
                    # Metallic clank
                    ring = math.sin(2 * math.pi * 1200 * dt) * math.exp(-dt * 40)
                    ring += math.sin(2 * math.pi * 2500 * dt) * math.exp(-dt * 60)
                    noise = random.uniform(-1, 1) * math.exp(-dt * 80) * 0.5
                    val += (ring + noise) * 0.6
            
            value = int(val * 32767.0)
            value = max(-32768, min(32767, value))
            data = struct.pack('<h', value)
            wav_file.writeframesraw(data)

generate_wav('assets/audio/repair.wav', 0.4)
print("repair.wav generated.")
