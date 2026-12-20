-- Simple State Manager
local GameState = {
    states = {},
    current = nil
}

function GameState.register(name, state)
    GameState.states[name] = state
end

function GameState.switch(name)
    if GameState.current and GameState.current.leave then
        GameState.current:leave()
    end
    GameState.current = GameState.states[name]
    if GameState.current and GameState.current.enter then
        GameState.current:enter()
    end
end

function GameState.update(dt)
    if GameState.current and GameState.current.update then
        GameState.current:update(dt)
    end
end

function GameState.draw()
    if GameState.current and GameState.current.draw then
        GameState.current:draw()
    end
end

function GameState.keypressed(key)
    if GameState.current and GameState.current.keypressed then
        GameState.current:keypressed(key)
    end
end

return GameState