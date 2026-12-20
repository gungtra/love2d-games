local StateManager = require("src.core.StateManager")
local Gameplay = require("src.states.Gameplay")

local MainMenu = {}

local function drawCar(x, y, angle, color, isPlayer, scale, timer)
    scale = scale or 1.5
    timer = timer or 0
    
    -- Drop Shadow
    love.graphics.push()
    love.graphics.translate(x + 6, y + 6)
    love.graphics.rotate(angle)
    love.graphics.scale(scale, scale)
    love.graphics.setColor(0, 0, 0, 0.4)
    love.graphics.rectangle("fill", -18, -8, 40, 24, 4, 4)
    love.graphics.pop()
    
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(angle)
    love.graphics.scale(scale, scale)
    
    love.graphics.setColor(color)
    love.graphics.rectangle("fill", -20, -12, 40, 24, 4, 4)
    love.graphics.setColor(color[1]*0.8, color[2]*0.8, color[3]*0.8)
    love.graphics.rectangle("fill", -10, -10, 20, 20, 3, 3)
    love.graphics.setColor(40/255, 40/255, 45/255)
    love.graphics.polygon("fill", 10, -10, 15, -8, 15, 8, 10, 10)
    love.graphics.polygon("fill", -10, -10, -14, -8, -14, 8, -10, 10)
    love.graphics.setColor(color)
    love.graphics.rectangle("fill", 6, -14, 4, 3, 1, 1)
    love.graphics.rectangle("fill", 6, 11, 4, 3, 1, 1)
    
    if isPlayer then
        love.graphics.setColor(1, 1, 0.8)
        love.graphics.rectangle("fill", 18, -11, 2, 4)
        love.graphics.rectangle("fill", 18, 7, 2, 4)
        
        -- Animated Volumetric Headlights
        local pulse = 0.15 + math.sin(timer * 5) * 0.05
        love.graphics.setBlendMode("add", "premultiplied")
        love.graphics.setColor(1, 1, 0.8, pulse)
        love.graphics.polygon("fill", 20, -10, 150, -60, 150, 0)
        love.graphics.polygon("fill", 20, 10, 150, 0, 150, 60)
        love.graphics.setBlendMode("alpha")
    else
        love.graphics.setColor(0.8, 0.8, 0.8)
        love.graphics.rectangle("fill", 18, -11, 2, 4)
        love.graphics.rectangle("fill", 18, 7, 2, 4)
    end
    
    love.graphics.setColor(0.8, 0.1, 0.1)
    love.graphics.rectangle("fill", -20, -11, 2, 4)
    love.graphics.rectangle("fill", -20, 7, 2, 4)
    
    love.graphics.pop()
end

local function drawTree(x, y, timer)
    timer = timer or 0
    local sway = math.sin(timer * 2 + x) * 0.05
    
    -- Drop Shadow
    love.graphics.setColor(0, 0, 0, 0.3)
    love.graphics.circle("fill", x + 8, y + 8, 25)
    
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.scale(1 + sway, 1 - sway)
    
    love.graphics.setColor(70/255, 110/255, 50/255)
    love.graphics.circle("fill", 0, 0, 25)
    love.graphics.setColor(90/255, 130/255, 60/255)
    love.graphics.circle("fill", -4, -4, 18)
    love.graphics.setColor(110/255, 150/255, 70/255)
    love.graphics.circle("fill", -8, -8, 10)
    
    love.graphics.pop()
end

function MainMenu:enter()
    self.fontTitle = love.graphics.newFont(80)
    self.fontSub = love.graphics.newFont(55)
    self.fontPrompt = love.graphics.newFont(24)
    self.timer = 0
    
    self.oilStains = {}
    for i=1, 20 do
        table.insert(self.oilStains, {
            x = math.random(0, 800),
            y = math.random(150, 540),
            r = math.random(5, 20),
            alpha = 0.05 + math.random() * 0.07
        })
    end
    
    self.exhaustParticles = {}
end

function MainMenu:update(dt)
    self.timer = self.timer + dt
    
    -- Calculate dynamic car position (same as draw)
    local startX = 40
    local spacing = 80
    local slant = 80
    local topY = 220
    local botY = 420
    local midY = (topY + botY) / 2
    
    local leftTopX = startX + (3 - 1) * spacing
    local rightTopX = startX + 3 * spacing
    local midTopX = (leftTopX + rightTopX) / 2
    local midBotX = midTopX + slant
    local emptyCx = (midTopX + midBotX) / 2
    local emptyCy = midY
    
    local angle = math.atan2(botY - topY, slant)
    local carAngle = angle - 0.6
    local carX = emptyCx - 50
    local carY = emptyCy + 90
    
    -- Car is scaled by 1.5, rear bumper is at local x = -20
    local rearOffset = -20 * 1.5
    local rearX = carX + math.cos(carAngle) * rearOffset
    local rearY = carY + math.sin(carAngle) * rearOffset
    
    -- Exhaust particles for hero car
    if math.random() < 0.3 then
        table.insert(self.exhaustParticles, {
            x = rearX + (math.random()-0.5)*10,
            y = rearY + (math.random()-0.5)*10,
            r = math.random(4, 8),
            life = 1.0,
            maxLife = 1.0,
            driftX = -math.cos(carAngle) * 15 + (math.random()-0.5)*5,
            driftY = -math.sin(carAngle) * 15 + (math.random()-0.5)*5 - 10 -- Slight upward drift
        })
    end
    
    for i = #self.exhaustParticles, 1, -1 do
        local p = self.exhaustParticles[i]
        p.life = p.life - dt
        p.r = p.r + 5 * dt
        p.x = p.x + p.driftX * dt
        p.y = p.y + p.driftY * dt
        if p.life <= 0 then table.remove(self.exhaustParticles, i) end
    end
end

local function drawTextWithOutline(text, font, y, color, outlineColor, xOffset)
    xOffset = xOffset or 0
    love.graphics.setFont(font)
    love.graphics.setColor(outlineColor)
    local offsets = {{-3,-3}, {3,-3}, {-3,3}, {3,3}, {0,-4}, {0,4}, {-4,0}, {4,0}}
    for _, off in ipairs(offsets) do
        love.graphics.printf(text, xOffset + off[1], y + off[2], 800, "center")
    end
    love.graphics.setColor(color)
    love.graphics.printf(text, xOffset, y, 800, "center")
end

function MainMenu:draw()
    -- Asphalt Background
    love.graphics.clear(80/255, 85/255, 95/255)
    
    -- Oil stains
    for _, stain in ipairs(self.oilStains) do
        love.graphics.setColor(0, 0, 0, stain.alpha)
        love.graphics.circle("fill", stain.x, stain.y, stain.r)
    end
    
    -- Top Median (Green grass - moved to top to remove black bar look)
    love.graphics.setColor(50/255, 140/255, 40/255)
    love.graphics.rectangle("fill", 0, 0, 800, 140)
    
    -- Yellow curbs
    love.graphics.setColor(220/255, 180/255, 50/255)
    for i=0, 800, 60 do
        love.graphics.rectangle("fill", i, 135, 30, 5)
    end
    
    -- Trees on median
    for i=50, 800, 120 do
        drawTree(i, 60, self.timer)
    end
    
    -- Bottom Median (Moved to bottom edge)
    love.graphics.setColor(50/255, 140/255, 40/255)
    love.graphics.rectangle("fill", 0, 550, 800, 50)
    love.graphics.setColor(220/255, 180/255, 50/255)
    for i=0, 800, 60 do
        love.graphics.rectangle("fill", i, 545, 30, 5)
    end
    
    -- Angled Parking Lines (Centered)
    local startX = 40
    local spacing = 80
    local slant = 80
    local topY = 220
    local botY = 420
    local midY = (topY + botY) / 2
    
    love.graphics.setColor(230/255, 230/255, 230/255)
    love.graphics.setLineWidth(4)
    love.graphics.line(0, topY, 800, topY) -- Top horizontal line
    
    for i=0, 9 do
        local lx = startX + i * spacing
        love.graphics.line(lx, topY, lx + slant, botY)
    end
    
    -- Function to get the exact mathematical center of a parallelogram parking spot
    local function getSpotCenter(spotIndex)
        local leftTopX = startX + (spotIndex - 1) * spacing
        local rightTopX = startX + spotIndex * spacing
        local midTopX = (leftTopX + rightTopX) / 2
        local midBotX = midTopX + slant
        return (midTopX + midBotX) / 2, midY
    end
    
    -- Calculate exact angle of the parking lines
    local angle = math.atan2(botY - topY, slant)
    
    -- Parked Cars
    local cx, cy
    cx, cy = getSpotCenter(1); drawCar(cx, cy, angle, {0.2, 0.6, 0.8}) -- Blue
    cx, cy = getSpotCenter(2); drawCar(cx, cy, angle, {0.9, 0.9, 0.9}) -- White
    -- Spot 3 is empty for the player
    cx, cy = getSpotCenter(4); drawCar(cx, cy, angle, {0.1, 0.2, 0.3}) -- Dark Blue
    cx, cy = getSpotCenter(5); drawCar(cx, cy, angle, {0.9, 0.4, 0.2}) -- Orange
    cx, cy = getSpotCenter(7); drawCar(cx, cy, angle, {0.8, 0.1, 0.1}) -- Red
    cx, cy = getSpotCenter(8); drawCar(cx, cy, angle, {0.4, 0.8, 0.3}) -- Green
    cx, cy = getSpotCenter(9); drawCar(cx, cy, angle, {0.6, 0.4, 0.8}) -- Purple
    
    -- Player Car (About to park into the empty spot 3!)
    local emptyCx, emptyCy = getSpotCenter(3)
    
    -- Draw Exhaust Particles
    for _, p in ipairs(self.exhaustParticles) do
        local alpha = (p.life / p.maxLife) * 0.4
        love.graphics.setColor(200/255, 200/255, 200/255, alpha)
        love.graphics.circle("fill", p.x, p.y, p.r)
    end
    
    drawCar(emptyCx - 50, emptyCy + 90, angle - 0.6, {0.9, 0.8, 0.2}, true, 1.5, self.timer)
    
    -- Draw Title "PARKING ADVENTURE"
    local floatY = math.sin(self.timer * 2) * 5
    local titleY = 20 + floatY
    local scalePulse = 1.0 + math.sin(self.timer * 4) * 0.02
    
    -- Pseudo-3D Extrusion
    love.graphics.push()
    love.graphics.translate(400, titleY)
    love.graphics.scale(scalePulse, scalePulse)
    
    for i=1, 6 do
        drawTextWithOutline("PARKING", self.fontTitle, i, {0.1, 0.1, 0.2}, {0, 0, 0}, -400)
        drawTextWithOutline("ADVENTURE", self.fontSub, 85 + i, {0.1, 0.1, 0.2}, {0, 0, 0}, -400)
    end
    
    -- Top Layer
    drawTextWithOutline("PARKING", self.fontTitle, 0, {1, 1, 1}, {0, 0, 0}, -400)
    drawTextWithOutline("ADVENTURE", self.fontSub, 85, {1, 0.3, 0.3}, {0, 0, 0}, -400)
    
    love.graphics.pop()
    
    -- Blinking Prompt
    local promptAlpha = 0.4 + 0.6 * math.abs(math.sin(self.timer * 4))
    local promptScale = 1.0 + 0.05 * math.sin(self.timer * 4)
    
    love.graphics.push()
    love.graphics.translate(400, 510)
    love.graphics.scale(promptScale, promptScale)
    
    -- Dark semi-transparent backing plate (pill shape)
    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle("fill", -160, -15, 320, 30, 15, 15)
    
    -- Text with outline
    local promptText = "Press SPACE to Start"
    drawTextWithOutline(promptText, self.fontPrompt, -12, {1, 1, 0.2, promptAlpha}, {0, 0, 0, promptAlpha}, -400)
    
    love.graphics.pop()
end

function MainMenu:keypressed(key)
    if key == "space" then
        StateManager.switch(Gameplay, 1, 0, 3, 0) -- Start at level 1, 0 total moves, 3 lives, 0 damage
    end
end

return MainMenu
