local StateManager = {}

StateManager.currentState = nil

function StateManager.switch(newState, ...)
    if StateManager.currentState and StateManager.currentState.exit then
        StateManager.currentState:exit()
    end
    StateManager.currentState = newState
    if StateManager.currentState and StateManager.currentState.enter then
        StateManager.currentState:enter(...)
    end
end

function StateManager.update(dt)
    if StateManager.currentState and StateManager.currentState.update then
        StateManager.currentState:update(dt)
    end
end

function StateManager.draw()
    if StateManager.currentState and StateManager.currentState.draw then
        StateManager.currentState:draw()
    end
end

function StateManager.keypressed(key)
    if StateManager.currentState and StateManager.currentState.keypressed then
        StateManager.currentState:keypressed(key)
    end
end

return StateManager
