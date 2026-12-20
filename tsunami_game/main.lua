local GameState = require("src.states.manager")

-- Load states
local PlayState = require("src.states.play")
GameState.register("play", PlayState)

function love.load()
    love.graphics.setDefaultFilter("nearest", "nearest")
    math.randomseed(os.time())
    
    GameState.switch("play")
end

function love.update(dt)
    GameState.update(dt)
end

function love.draw()
    GameState.draw()
end

function love.keypressed(key)
    if key == "escape" then
        love.event.quit()
    end
    -- Pass keypressed to GameState
    GameState.keypressed(key)
end