local StateManager = require("src.core.StateManager")

local GameOver = {}

function GameOver:enter()
    self.timer = 0
    sounds.crash:stop()
    sounds.crash:setPitch(0.5) -- Deep explosion sound
    sounds.crash:play()
end

function GameOver:update(dt)
    self.timer = self.timer + dt
end

function GameOver:draw()
    love.graphics.clear(80/255, 20/255, 20/255) -- Dark red background
    
    local font = love.graphics.getFont()
    
    love.graphics.setColor(1, 0.2, 0.2)
    -- Reduced scale from 5 to 3
    love.graphics.print("GAME OVER", 400, 200, 0, 3, 3, font:getWidth("GAME OVER")/2, font:getHeight()/2)
    
    love.graphics.setColor(1, 1, 1)
    local msg = "Your car was completely destroyed!"
    -- Reduced scale from 2 to 1.5
    love.graphics.print(msg, 400, 280, 0, 1.5, 1.5, font:getWidth(msg)/2, font:getHeight()/2)
    
    if self.timer > 1.5 then
        love.graphics.setColor(1, 1, 1, math.abs(math.sin(self.timer * 3)))
        local prompt = "Press SPACE to return to Main Menu"
        love.graphics.print(prompt, 400, 400, 0, 1.2, 1.2, font:getWidth(prompt)/2, font:getHeight()/2)
    end
end

function GameOver:keypressed(key)
    if self.timer > 1.5 and (key == "space" or key == "return" or key == "escape") then
        local MainMenu = require("src.states.MainMenu")
        StateManager.switch(MainMenu)
    end
end

return GameOver
