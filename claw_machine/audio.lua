local audio = {}

local SAMPLE_RATE = 44100

-- Helper function to generate a SoundData object and wrap it in a Source
local function createSource(duration, generator)
    local samples = math.floor(duration * SAMPLE_RATE)
    local data = love.sound.newSoundData(samples, SAMPLE_RATE, 16, 1)
    
    for i = 0, samples - 1 do
        local t = i / SAMPLE_RATE
        local sample = generator(t, i, samples)
        -- Clamp sample to prevent clipping distortion
        sample = math.max(-1, math.min(1, sample))
        data:setSample(i, sample)
    end
    
    return love.audio.newSource(data, "static")
end

local sources = {}

-- Generate all sounds procedurally upon module load

-- 1. Coin Insert: High-pitched "ding" (Sine wave with exponential decay)
sources.coin = createSource(0.6, function(t)
    local freq = 1046.50 -- C6
    local env = math.exp(-t * 12)
    return math.sin(t * math.pi * 2 * freq) * env * 0.5
end)

-- 2. Claw Move: Low mechanical hum (Two slightly detuned square waves for a beating buzz effect)
sources.move = createSource(0.3, function(t)
    local wave1 = ((t * 55) % 1 < 0.5) and 1 or -1
    local wave2 = ((t * 56) % 1 < 0.5) and 1 or -1
    local env = 1 - (t / 0.3) -- Slight fade out to avoid popping
    return ((wave1 + wave2) / 2) * env * 0.15
end)

-- 3. Claw Grab: Quick mechanical snap (White noise with very fast decay)
sources.grab = createSource(0.2, function(t)
    local env = math.exp(-t * 25)
    local noise = love.math.random() * 2 - 1
    return noise * env * 0.5
end)

-- 4. Win: Happy little arpeggio (C5, E5, G5, C6)
sources.win = createSource(1.0, function(t)
    local step = 0.15
    local note = math.floor(t / step)
    local freqs = {523.25, 659.25, 783.99, 1046.50}
    local freq = freqs[math.min(note + 1, #freqs)]
    
    local env
    if note < 3 then
        -- Short decay for the first three notes
        env = math.exp(-(t % step) * 15)
    else
        -- Longer sustain and decay for the final note
        env = math.exp(-(t - step * 3) * 5)
    end
    
    return math.sin(t * math.pi * 2 * freq) * env * 0.4
end)

-- 5. Lose: Low descending tone (Triangle wave sliding down in frequency)
sources.lose = createSource(1.5, function(t)
    -- Frequency slides from 250Hz down to 100Hz
    local freq = 250 - 100 * t
    local env = math.exp(-t * 2)
    
    -- Generate a triangle wave
    local phase = (t * freq) % 1
    local wave = math.abs(phase * 2 - 1) * 2 - 1
    
    return wave * env * 0.4
end)

-- 6. Bonk: Hitting an obstacle
sources.bonk = createSource(0.3, function(t)
    local freq = 150 - 300 * t
    local env = math.exp(-t * 10)
    local wave = ((t * freq) % 1 < 0.5) and 1 or -1
    return wave * env * 0.4
end)

-- Exported playback functions

function audio.playCoinInsert()
    sources.coin:stop()
    love.audio.play(sources.coin)
end

function audio.playClawMove()
    sources.move:stop()
    love.audio.play(sources.move)
end

function audio.playClawGrab()
    sources.grab:stop()
    love.audio.play(sources.grab)
end

function audio.playWin()
    sources.win:stop()
    love.audio.play(sources.win)
end

function audio.playLose()
    sources.lose:stop()
    love.audio.play(sources.lose)
end

function audio.playBonk()
    sources.bonk:stop()
    love.audio.play(sources.bonk)
end

return audio