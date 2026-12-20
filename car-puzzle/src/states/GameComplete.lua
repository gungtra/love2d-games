local StateManager = require("src.core.StateManager")

local GameComplete = {}

function GameComplete:enter(totalMoves)
    self.totalMoves = totalMoves or 0
    self.timer = 0
    
    -- Setup Confetti
    local canvas = love.graphics.newCanvas(4, 4)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(1, 1, 1, 1)
    love.graphics.setCanvas()
    
    self.confettiSystem = love.graphics.newParticleSystem(canvas, 500)
    self.confettiSystem:setParticleLifetime(2.0, 4.0)
    self.confettiSystem:setEmissionArea("uniform", 400, 0)
    self.confettiSystem:setDirection(math.pi / 2)
    self.confettiSystem:setSpread(math.pi / 4)
    self.confettiSystem:setSpeed(100, 300)
    self.confettiSystem:setLinearDamping(1, 2)
    self.confettiSystem:setSizes(1, 2, 1, 0)
    self.confettiSystem:setColors(1, 1, 0, 1, 0, 1, 0.5, 1, 0, 0.7, 1, 1, 1, 1, 1, 0)
    
    self.confettiSystem:setPosition(400, -50)
    self.confettiSystem:emit(300)
    
    sounds.win:play()
end

function GameComplete:update(dt)
    self.timer = self.timer + dt
    self.confettiSystem:update(dt)
    if self.timer % 0.5 < dt then
        self.confettiSystem:emit(20)
    end
end

function GameComplete:draw()
    love.graphics.clear(40/255, 40/255, 50/255)
    
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(self.confettiSystem, 0, 0)
    
    local font = love.graphics.getFont()
    
    love.graphics.setColor(220/255, 180/255, 50/255)
    love.graphics.print("CONGRATULATIONS!", 400, 150, 0, 4, 4, font:getWidth("CONGRATULATIONS!")/2, font:getHeight()/2)
    
    love.graphics.setColor(1, 1, 1)
    local msg = "You beat all 5 levels!"
    love.graphics.print(msg, 400, 220, 0, 2, 2, font:getWidth(msg)/2, font:getHeight()/2)
    
    local stats = "Total Moves: " .. self.totalMoves
    love.graphics.print(stats, 400, 270, 0, 1.5, 1.5, font:getWidth(stats)/2, font:getHeight()/2)
    
    -- Draw a Golden Trophy Reward
    love.graphics.push()
    love.graphics.translate(400, 380)
    love.graphics.scale(3, 3)
    
    -- Trophy Base
    love.graphics.setColor(100/255, 100/255, 100/255)
    love.graphics.rectangle("fill", -20, 20, 40, 10)
    love.graphics.rectangle("fill", -5, 0, 10, 20)
    
    -- Trophy Cup
    love.graphics.setColor(255/255, 215/255, 0)
    love.graphics.polygon("fill", -25, -20, 25, -20, 15, 0, -15, 0)
    
    -- Trophy Handles
    love.graphics.setLineWidth(3)
    love.graphics.circle("line", -20, -10, 8)
    love.graphics.circle("line", 20, -10, 8)
    
    love.graphics.pop()
    
    if self.timer > 2 then
        love.graphics.setColor(1, 1, 1, math.abs(math.sin(self.timer * 3)))
        local prompt = "Press ESC to return to Main Menu"
        love.graphics.print(prompt, 400, 520, 0, 1.5, 1.5, font:getWidth(prompt)/2, font:getHeight()/2)
    end
end

function GameComplete:keypressed(key)
    if key == "escape" or key == "space" or key == "return" then
        local MainMenu = require("src.states.MainMenu")
        StateManager.switch(MainMenu)
    end
end

return GameComplete
