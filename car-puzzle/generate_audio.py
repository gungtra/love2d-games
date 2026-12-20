import wave
import math
import struct
import os

def generate_wav(filename, duration, freq_func, vol_func, sample_rate=44100):
    num_samples = int(duration * sample_rate)
    
    with wave.open(filename, 'w') as wav_file:
        wav_file.setnchannels(1)
        wav_file.setsampwidth(2)
        wav_file.setframerate(sample_rate)
        
        for i in range(num_samples):
            t = float(i) / sample_rate
            freq = freq_func(t)
            vol = vol_func(t)
            
            # Sine wave
            value = int(vol * 32767.0 * math.sin(2.0 * math.pi * freq * t))
            
            # Clamp
            value = max(-32768, min(32767, value))
            data = struct.pack('<h', value)
            wav_file.writeframesraw(data)

# 1. Slide sound (white noise / low rumble) - approximating with a low freq sweep
def slide_freq(t): return 100 + 50 * math.sin(t * 50)
def slide_vol(t): return 0.3 * (1.0 - t/0.3) if t < 0.3 else 0
generate_wav('assets/audio/slide.wav', 0.3, slide_freq, slide_vol)

# 2. Crash sound (abrupt low thud)
def crash_freq(t): return 80 - 60 * (t/0.2)
def crash_vol(t): return 0.8 * (1.0 - t/0.2) if t < 0.2 else 0
generate_wav('assets/audio/crash.wav', 0.2, crash_freq, crash_vol)

# 3. Win sound (uplifting chime - major arpeggio)
def win_freq(t):
    if t < 0.1: return 440.0 # A4
    if t < 0.2: return 554.37 # C#5
    if t < 0.4: return 659.25 # E5
    return 880.0 # A5
def win_vol(t): 
    if t > 0.8: return 0
    return 0.5 * (1.0 - t/0.8)
generate_wav('assets/audio/win.wav', 0.8, win_freq, win_vol)

# 4. BGM (Simple looping ambient drone)
def bgm_freq(t): return 220.0 + 5.0 * math.sin(t * 2.0 * math.pi / 4.0)
def bgm_vol(t): return 0.1
generate_wav('assets/audio/bgm.wav', 4.0, bgm_freq, bgm_vol)

print("Audio files generated successfully.")
