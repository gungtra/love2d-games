-- graphics.lua
local graphics = {}

local function setColor(r, g, b, a)
    love.graphics.setColor(r, g, b, a or 1)
end

function graphics.drawBackground(width, height)
    -- Tsunami / Deep Ocean theme: Dark blue gradient
    setColor(0.05, 0.1, 0.3)
    love.graphics.rectangle("fill", 0, 0, width, height)
    
    -- Draw Tsunami Waves in the background
    local t = love.timer.getTime()
    
    -- Back wave (darker)
    setColor(0.1, 0.3, 0.6, 0.6)
    for x = 0, width, 10 do
        local y = height - 200 + math.sin(x * 0.02 + t) * 30
        love.graphics.rectangle("fill", x, y, 10, height - y)
    end
    
    -- Front wave (lighter, moving faster)
    setColor(0.2, 0.5, 0.8, 0.8)
    for x = 0, width, 10 do
        local y = height - 150 + math.sin(x * 0.03 - t * 1.5) * 40
        love.graphics.rectangle("fill", x, y, 10, height - y)
    end
    
    -- Floor (Sand)
    setColor(0.8, 0.7, 0.4)
    love.graphics.rectangle("fill", 0, height - 80, width, 80)

    -- Chute: Rusty underwater pipe
    local chuteWidth = 120
    local chuteHeight = 150
    local chuteX = 40
    local chuteY = height - chuteHeight
    
    setColor(0.4, 0.3, 0.2)
    love.graphics.rectangle("fill", chuteX, chuteY, chuteWidth, chuteHeight, 10, 10)
    setColor(0.3, 0.2, 0.1)
    love.graphics.rectangle("fill", chuteX - 10, chuteY, chuteWidth + 20, 30, 5, 5)
    
    -- Pipe hole
    setColor(0, 0, 0, 0.8)
    love.graphics.rectangle("fill", chuteX + 10, chuteY + 30, chuteWidth - 20, chuteHeight - 30)
    
    -- Bubbles rising
    setColor(1, 1, 1, 0.3)
    for i = 1, 15 do
        local bx = (math.sin(i * 123) * 0.5 + 0.5) * width
        local by = (height - ((t * 50 + i * 40) % height))
        love.graphics.circle("line", bx, by, (i % 5) + 2)
    end
end

function graphics.drawClaw(x, y, isOpen)
    -- Industrial yellow submarine claw
    setColor(0.2, 0.2, 0.2)
    love.graphics.setLineWidth(4)
    love.graphics.line(x, 0, x, y)
    
    -- Main housing
    setColor(0.9, 0.8, 0.1)
    love.graphics.rectangle("fill", x - 20, y - 15, 40, 20, 5, 5)
    setColor(0.1, 0.1, 0.1)
    love.graphics.circle("fill", x, y + 5, 8)
    
    -- Prongs
    love.graphics.setLineWidth(6)
    love.graphics.setLineJoin("bevel")
    
    local spread = isOpen and 35 or 10
    local drop = isOpen and 30 or 45
    local tipInward = isOpen and 10 or 25
    
    setColor(0.6, 0.6, 0.6)
    -- Left
    love.graphics.line(x - 10, y + 10, x - spread, y + drop, x - spread + tipInward, y + drop + 15)
    -- Right
    love.graphics.line(x + 10, y + 10, x + spread, y + drop, x + spread - tipInward, y + drop + 15)
end

function graphics.drawToy(x, y, rarity)
    love.graphics.push()
    if rarity == "common" then
        -- Orange Starfish
        setColor(1, 0.5, 0.1)
        love.graphics.polygon("fill", x, y-12, x+4, y-2, x+14, y, x+6, y+6, x+8, y+16, x, y+10, x-8, y+16, x-6, y+6, x-14, y, x-4, y-2)
        setColor(0, 0, 0)
        love.graphics.circle("fill", x-3, y+2, 1.5)
        love.graphics.circle("fill", x+3, y+2, 1.5)
        
    elseif rarity == "uncommon" then
        -- Blue Jellyfish
        setColor(0.2, 0.6, 1, 0.8)
        love.graphics.arc("fill", x, y, 14, math.pi, math.pi*2)
        love.graphics.setLineWidth(2)
        love.graphics.line(x-8, y, x-10, y+15)
        love.graphics.line(x, y, x, y+18)
        love.graphics.line(x+8, y, x+10, y+15)
        setColor(0, 0, 0)
        love.graphics.circle("fill", x-5, y-5, 2)
        love.graphics.circle("fill", x+5, y-5, 2)
        
    elseif rarity == "rare" then
        -- Pearl in a Clam
        setColor(0.7, 0.5, 0.8)
        love.graphics.arc("fill", x, y+8, 16, math.pi, math.pi*2)
        setColor(1, 0.9, 0.9)
        love.graphics.circle("fill", x, y, 6)
        setColor(0.5, 0.3, 0.6)
        love.graphics.setLineWidth(2)
        love.graphics.line(x-16, y+8, x+16, y+8)
        
    elseif rarity == "mystery" then
        -- Sunken Treasure Chest
        setColor(0.5, 0.3, 0.1)
        love.graphics.rectangle("fill", x-12, y-8, 24, 16, 2, 2)
        setColor(0.8, 0.7, 0.1)
        love.graphics.rectangle("line", x-12, y-8, 24, 16, 2, 2)
        love.graphics.line(x-12, y, x+12, y)
        love.graphics.rectangle("fill", x-3, y-2, 6, 4)
    end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.pop()
end

function graphics.drawObstacle(x, y, radius)
    -- Naval Mine (Spiky underwater bomb)
    setColor(0.2, 0.2, 0.25)
    love.graphics.circle("fill", x, y, radius)
    
    -- Highlight
    setColor(1, 1, 1, 0.3)
    love.graphics.circle("fill", x - radius*0.3, y - radius*0.3, radius*0.2)
    
    -- Spikes (Detonators)
    setColor(0.4, 0.4, 0.45)
    love.graphics.setLineWidth(4)
    local t = love.timer.getTime() * 1.5
    for i=1, 6 do
        local angle = i * (math.pi / 3) + t
        local x1 = x + math.cos(angle) * radius
        local y1 = y + math.sin(angle) * radius
        local x2 = x + math.cos(angle) * (radius + 6)
        local y2 = y + math.sin(angle) * (radius + 6)
        love.graphics.line(x1, y1, x2, y2)
        love.graphics.circle("fill", x2, y2, 3)
    end
end

function graphics.drawCoin(x, y, radius)
    setColor(1, 0.9, 0.1)
    love.graphics.circle("fill", x, y, radius)
    setColor(0.8, 0.6, 0)
    love.graphics.setLineWidth(2)
    love.graphics.circle("line", x, y, radius)
    setColor(1, 1, 1, 0.5)
    love.graphics.circle("fill", x - radius*0.3, y - radius*0.3, radius*0.2)
end

function graphics.drawPanel(x, y, w, h, title)
    -- Deep sea UI panels
    setColor(0.05, 0.15, 0.25, 0.9)
    love.graphics.rectangle("fill", x, y, w, h, 10, 10)
    
    setColor(0.2, 0.6, 0.8)
    love.graphics.setLineWidth(3)
    love.graphics.rectangle("line", x, y, w, h, 10, 10)
    
    if title and title ~= "" then
        setColor(0.1, 0.3, 0.5)
        love.graphics.rectangle("fill", x, y, w, 35, 10, 10)
        -- Square off bottom of header
        love.graphics.rectangle("fill", x, y + 20, w, 15)
        
        setColor(0.8, 0.9, 1)
        local font = love.graphics.getFont()
        local textW = font:getWidth(title)
        local textH = font:getHeight()
        love.graphics.print(title, x + (w - textW) / 2, y + (35 - textH) / 2)
    end
end

return graphics