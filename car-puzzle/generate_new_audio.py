import wave
import math
import struct
import random

def generate_wav(filename, duration, sample_rate=44100, func=None):
    num_samples = int(duration * sample_rate)
    with wave.open(filename, 'w') as wav_file:
        wav_file.setnchannels(1)
        wav_file.setsampwidth(2)
        wav_file.setframerate(sample_rate)
        
        for i in range(num_samples):
            t = float(i) / sample_rate
            val = func(t)
            value = int(val * 32767.0)
            value = max(-32768, min(32767, value))
            data = struct.pack('<h', value)
            wav_file.writeframesraw(data)

# 1. Melodic BGM (Simple Synth Arpeggio to not sound like a car)
def bgm_func(t):
    # 120 BPM = 2 beats per second. 
    beat = int(t * 4) % 16
    notes = [261.63, 329.63, 392.00, 523.25] # C major arpeggio
    freq = notes[beat % 4]
    
    # Change chord every 4 beats
    if (beat // 4) == 1: freq *= 1.333 # F major approx
    elif (beat // 4) == 2: freq *= 1.5 # G major approx
    
    # Synth pluck envelope
    env = math.exp(-(t % 0.25) * 10)
    
    # Sine wave with some harmonics
    val = math.sin(2 * math.pi * freq * t) * 0.5
    val += math.sin(2 * math.pi * freq * 2 * t) * 0.25
    return val * env * 0.3

generate_wav('assets/audio/bgm.wav', 4.0, func=bgm_func)

# 2. Engine Idle (Low pulsing rumble)
def idle_func(t):
    # 40 Hz base, modulated by 10 Hz
    base = math.sin(2 * math.pi * 40 * t)
    mod = 0.5 + 0.5 * math.sin(2 * math.pi * 10 * t)
    return base * mod * 0.4

generate_wav('assets/audio/engine_idle.wav', 0.5, func=idle_func)

# 3. Engine Roar (Higher pitch, aggressive)
def roar_func(t):
    # 100 Hz base with noise and fast modulation
    base = math.sin(2 * math.pi * 100 * t)
    noise = random.uniform(-0.2, 0.2)
    mod = 0.7 + 0.3 * math.sin(2 * math.pi * 30 * t)
    return (base + noise) * mod * 0.5

generate_wav('assets/audio/engine_roar.wav', 0.5, func=roar_func)

print("New audio files generated.")
