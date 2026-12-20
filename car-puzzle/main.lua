local StateManager = require("src.core.StateManager")
local MainMenu = require("src.states.MainMenu")

-- Global Audio
sounds = {}

function love.load()
    -- Load Audio
    sounds.bgm = love.audio.newSource("assets/audio/bgm.wav", "stream")
    sounds.bgm:setLooping(true)
    sounds.bgm:setVolume(0.5)
    love.audio.play(sounds.bgm)
    
    sounds.slide = love.audio.newSource("assets/audio/slide.wav", "static")
    sounds.crash = love.audio.newSource("assets/audio/crash.wav", "static")
    sounds.win = love.audio.newSource("assets/audio/win.wav", "static")
    sounds.break_wood = love.audio.newSource("assets/audio/break.wav", "static")
    sounds.explosion = love.audio.newSource("assets/audio/explosion.wav", "static")
    sounds.powerup = love.audio.newSource("assets/audio/powerup.wav", "static")
    sounds.repair = love.audio.newSource("assets/audio/repair.wav", "static")
    
    sounds.engine_idle = love.audio.newSource("assets/audio/engine_idle.wav", "stream")
    sounds.engine_idle:setLooping(true)
    
    sounds.engine_roar = love.audio.newSource("assets/audio/engine_roar.wav", "stream")
    sounds.engine_roar:setLooping(true)

    StateManager.switch(MainMenu)
end

function love.update(dt)
    StateManager.update(dt)
end

function love.draw()
    StateManager.draw()
end

function love.keypressed(key)
    StateManager.keypressed(key)
end
