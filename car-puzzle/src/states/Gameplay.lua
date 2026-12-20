local StateManager = require("src.core.StateManager")
local LevelGenerator = require("src.core.LevelGenerator")

local Gameplay = {}

-- Math helpers
local function lerp(a, b, t) return a + (b - a) * t end
local function lerpAngle(a, b, t)
    local diff = (b - a + math.pi) % (math.pi * 2) - math.pi
    return a + diff * t
end
local function smoothstep(t) return t * t * (3 - 2 * t) end
local function easeOutElastic(x)
    local c4 = (2 * math.pi) / 3
    if x == 0 then return 0 end
    if x == 1 then return 1 end
    return math.pow(2, -10 * x) * math.sin((x * 10 - 0.75) * c4) + 1
end

local TILE_SIZE = 64

local colors = {
    asphalt = {158/255, 154/255, 139/255},
    paintWhite = {230/255, 230/255, 230/255, 0.6},
    paintYellow = {220/255, 180/255, 50/255},
    curb = {200/255, 200/255, 200/255},
    dirt = {130/255, 120/255, 100/255},
    treeBase = {70/255, 110/255, 50/255},
    treeMid = {90/255, 130/255, 60/255},
    treeHigh = {110/255, 150/255, 70/255},
    wood = {139/255, 90/255, 43/255},
    woodLight = {160/255, 105/255, 50/255},
    window = {40/255, 40/255, 45/255},
    smoke = {200/255, 200/255, 200/255},
    skid = {30/255, 30/255, 30/255}
}

local carColors = {
    {0.8, 0.2, 0.2}, {0.8, 0.8, 0.8}, {0.2, 0.2, 0.2}, {0.9, 0.7, 0.1}, {0.1, 0.6, 0.3}
}

local function deepCopy(orig)
    local orig_type = type(orig)
    local copy
    if orig_type == 'table' then
        copy = {}
        for orig_key, orig_value in next, orig, nil do
            copy[deepCopy(orig_key)] = deepCopy(orig_value)
        end
        setmetatable(copy, deepCopy(getmetatable(orig)))
    else
        copy = orig
    end
    return copy
end

local function degradeLight(state)
    if state == 0 then return 1
    elseif state == 1 then return 2
    else return 2 end
end

function Gameplay:enter(levelId, totalMoves, lives, damage, leftLightState, rightLightState)
    self.levelId = levelId
    self.totalMoves = totalMoves or 0
    
    -- Ensure the level is solvable, if not, regenerate
    local maxAttempts = 10
    local attempt = 0
    repeat
        self.levelData = LevelGenerator.generate(levelId)
        attempt = attempt + 1
    until self.levelData or attempt >= maxAttempts
    
    -- Fallback if generation completely fails (shouldn't happen with the solver loop in LevelGenerator)
    if not self.levelData then
        self.levelData = LevelGenerator.generate(1) -- Fallback to level 1 logic
    end
    
    self.map = deepCopy(self.levelData.grid)
    
    self.gameState = "playing"
    self.winTimer = 0
    self.moves = 0
    self.shakeTimer = 0
    self.shakeMagnitude = 0
    self.hitStopTimer = 0
    self.lives = lives or 3
    self.initialLives = self.lives
    self.gameOverTimer = 0
    self.lifeLostTimer = 0
    
    self.fontHUD = love.graphics.newFont(16)
    
    self.car = {
        gridX = self.levelData.playerStart.x, 
        gridY = self.levelData.playerStart.y,
        facing = self.levelData.playerStart.facing,
        visX = 0, visY = 0, visAngle = self.levelData.playerStart.facing * (math.pi / 2),
        isMoving = false, won = false,
        startX = 0, startY = 0, targetX = 0, targetY = 0,
        moveProgress = 0, moveDuration = 0,
        color = {0.2, 0.5, 0.9},
        hitBarricade = false,
        barricadeX = 0,
        barricadeY = 0,
        damage = damage or 0,
        leftLightState = leftLightState or 0,
        rightLightState = rightLightState or 0,
        pendingPickups = {},
        ghosts = {}
    }
    self.initialDamage = self.car.damage
    self.initialLeftLightState = self.car.leftLightState
    self.initialRightLightState = self.car.rightLightState
    
    self.autoPlaying = false
    self.autoPlayIndex = 1
    self.autoPlayTimer = 0
    
    sounds.engine_idle:setVolume(0.5)
    sounds.engine_idle:play()
    sounds.engine_roar:setVolume(0)
    sounds.engine_roar:play()
    
    self.car.visX = (self.car.gridX - 0.5) * TILE_SIZE
    self.car.visY = (self.car.gridY - 0.5) * TILE_SIZE
    self.car.startX = self.car.visX
    self.car.startY = self.car.visY
    self.car.targetX = self.car.visX
    self.car.targetY = self.car.visY
    
    self.particles = {}
    self.skidmarks = {}
    self.lastSkidX, self.lastSkidY = self.car.visX, self.car.visY
    
    self.oilStains = {}
    for i=1, 40 do
        table.insert(self.oilStains, {
            x = math.random(0, 800), y = math.random(0, 600),
            r = math.random(5, 15), alpha = 0.05 + math.random() * 0.10
        })
    end
    
    self.parkedCars = {}
    for y = 1, #self.map do
        for x = 1, #self.map[1] do
            if self.map[y][x] == 4 then
                table.insert(self.parkedCars, {
                    x = (x - 0.5) * TILE_SIZE, y = (y - 0.5) * TILE_SIZE,
                    color = carColors[math.random(1, #carColors)],
                    angle = math.random(0, 3) * (math.pi / 2)
                })
            end
        end
    end
    
    if not self.confettiSystem then
        local canvas = love.graphics.newCanvas(4, 4)
        love.graphics.setCanvas(canvas)
        love.graphics.clear(1, 1, 1, 1)
        love.graphics.setCanvas()
        self.confettiSystem = love.graphics.newParticleSystem(canvas, 200)
        self.confettiSystem:setParticleLifetime(1.0, 2.5)
        self.confettiSystem:setEmissionArea("ellipse", 10, 10)
        self.confettiSystem:setDirection(0)
        self.confettiSystem:setSpread(math.pi * 2)
        self.confettiSystem:setSpeed(200, 500)
        self.confettiSystem:setLinearDamping(4, 6)
        self.confettiSystem:setSizes(1, 1.5, 0.5, 0)
        self.confettiSystem:setColors(1, 1, 0, 1, 0, 1, 0.5, 1, 0, 0.7, 1, 1, 1, 1, 1, 0)
    end
    self.confettiSystem:reset()
end

function Gameplay:exit()
    sounds.engine_idle:stop()
    sounds.engine_roar:stop()
end

function Gameplay:collectPickup(px, py)
    self.lives = math.min(3, self.lives + 1)
    self.car.damage = 3 - self.lives
    self.car.leftLightState = 0
    self.car.rightLightState = 0
    
    sounds.repair:stop()
    sounds.repair:play()
    
    for j=1, 20 do
        table.insert(self.particles, {
            x = px + (math.random()-0.5)*20,
            y = py + (math.random()-0.5)*20,
            r = math.random(3, 6), life = 0.6, maxLife = 0.6,
            color = {0.2, 1.0, 0.2}
        })
    end
end

function Gameplay:update(dt)
    if self.lifeLostTimer > 0 then
        self.lifeLostTimer = self.lifeLostTimer - dt
    end

    if self.hitStopTimer > 0 then
        self.hitStopTimer = self.hitStopTimer - dt
        return -- Freeze frame!
    end

    self.confettiSystem:update(dt)
    if self.gameState == "level_complete" then self.winTimer = self.winTimer + dt end

    if self.gameState == "game_over" then
        self.gameOverTimer = self.gameOverTimer + dt
        if self.gameOverTimer > 1.5 then
            local GameOver = require("src.states.GameOver")
            StateManager.switch(GameOver)
        end
    end

    if self.shakeTimer > 0 then
        self.shakeTimer = self.shakeTimer - dt
    end
    
    if self.autoPlaying and self.gameState == "playing" and not self.car.isMoving then
        self.autoPlayTimer = self.autoPlayTimer - dt
        if self.autoPlayTimer <= 0 then
            local move = self.levelData.solution[self.autoPlayIndex]
            if move then
                self:tryMove(move.dx, move.dy, move.facing)
                self.autoPlayIndex = self.autoPlayIndex + 1
                self.autoPlayTimer = 0.3 -- delay between auto moves
            else
                self.autoPlaying = false
            end
        end
    end
    
    -- Damage smoke and fire
    if self.car.damage >= 2 then
        -- Fire
        if math.random() < (self.car.damage * dt * 30) then
            table.insert(self.particles, {
                x = self.car.visX + math.cos(self.car.visAngle)*12 + (math.random()-0.5)*12,
                y = self.car.visY + math.sin(self.car.visAngle)*12 + (math.random()-0.5)*12,
                r = math.random(3, 7), life = 0.5, maxLife = 0.5,
                color = {math.random(200, 255)/255, math.random(50, 150)/255, 0} -- Orange/Red
            })
        end
        -- Black cloud trail when moving
        if self.car.isMoving and math.random() < 0.6 then
            table.insert(self.particles, {
                x = self.car.visX - math.cos(self.car.visAngle)*18 + (math.random()-0.5)*12,
                y = self.car.visY - math.sin(self.car.visAngle)*18 + (math.random()-0.5)*12,
                r = math.random(6, 12), life = 1.0, maxLife = 1.0,
                color = {30/255, 30/255, 30/255} -- Thick black smoke
            })
        end
    end

    local targetAngle = self.car.facing * (math.pi / 2)
    -- Clamp rotation speed to prevent spin-out on lag
    self.car.visAngle = lerpAngle(self.car.visAngle, targetAngle, math.min(1, 20 * dt))
    
    if self.car.isMoving then
        sounds.engine_idle:setVolume(0)
        sounds.engine_roar:setVolume(0.5)
        
        self.car.moveProgress = self.car.moveProgress + (dt / self.car.moveDuration)
        
        for i = #self.car.pendingPickups, 1, -1 do
            local pickup = self.car.pendingPickups[i]
            local px = (pickup.x - 0.5) * TILE_SIZE
            local py = (pickup.y - 0.5) * TILE_SIZE
            local dist = math.sqrt((self.car.visX - px)^2 + (self.car.visY - py)^2)
            
            if dist < TILE_SIZE * 0.6 then
                self.map[pickup.y][pickup.x] = 0
                self:collectPickup(px, py)
                table.remove(self.car.pendingPickups, i)
            end
        end
        
        if self.car.moveProgress >= 1 then
            self.car.moveProgress = 1
            self.car.isMoving = false
            
            for i = #self.car.pendingPickups, 1, -1 do
                local pickup = self.car.pendingPickups[i]
                local px = (pickup.x - 0.5) * TILE_SIZE
                local py = (pickup.y - 0.5) * TILE_SIZE
                self.map[pickup.y][pickup.x] = 0
                self:collectPickup(px, py)
                table.remove(self.car.pendingPickups, i)
            end
            
            if self.car.hitBarricade then
                -- Break the barricade
                self.map[self.car.barricadeY][self.car.barricadeX] = 0
                self.car.hitBarricade = false
                
                sounds.break_wood:stop()
                sounds.break_wood:setPitch(math.random(90, 110) / 100)
                sounds.break_wood:play()
                
                -- Wood splinters
                for i=1, 15 do
                    table.insert(self.particles, {
                        x = (self.car.barricadeX - 0.5) * TILE_SIZE + (math.random()-0.5)*20,
                        y = (self.car.barricadeY - 0.5) * TILE_SIZE + (math.random()-0.5)*20,
                        r = math.random(3, 6), life = 0.4, maxLife = 0.4,
                        color = colors.woodLight
                    })
                end
            elseif self.car.won then
                -- Transition to win state and trigger confetti
                self.gameState = "level_complete"
                self.winTimer = 0
                self.confettiSystem:setPosition(self.car.visX, self.car.visY)
                self.confettiSystem:emit(200)
                sounds.win:play()
            else
                -- Just a normal stop, no damage or camera shake
                sounds.crash:stop()
                sounds.crash:setPitch(math.random(90, 110) / 100)
                sounds.crash:play()
            end
        end
    else
        sounds.engine_idle:setVolume(0.5)
        sounds.engine_roar:setVolume(0)
    end
    
    local ease = smoothstep(self.car.moveProgress)
    self.car.visX = lerp(self.car.startX, self.car.targetX, ease)
    self.car.visY = lerp(self.car.startY, self.car.targetY, ease)
    
    local distSinceLastSkid = math.sqrt((self.car.visX - self.lastSkidX)^2 + (self.car.visY - self.lastSkidY)^2)
    if distSinceLastSkid > 10 then
        table.insert(self.skidmarks, {x = self.car.visX, y = self.car.visY, angle = self.car.visAngle, life = 5})
        self.lastSkidX, self.lastSkidY = self.car.visX, self.car.visY
    end
    
    if self.car.isMoving then
        -- Ghost trails
        table.insert(self.car.ghosts, 1, {x = self.car.visX, y = self.car.visY, angle = self.car.visAngle})
        if #self.car.ghosts > 5 then
            table.remove(self.car.ghosts)
        end
        
        if math.random() < 0.4 then
            table.insert(self.particles, {
                x = self.car.visX - math.cos(self.car.visAngle)*18 + (math.random()-0.5)*8,
                y = self.car.visY - math.sin(self.car.visAngle)*18 + (math.random()-0.5)*8,
                r = math.random(4, 8), life = 0.6, maxLife = 0.6,
                color = colors.smoke
            })
        end
    else
        self.car.ghosts = {}
    end
    
    -- Age out particles
    for i = #self.particles, 1, -1 do
        local p = self.particles[i]
        p.life = p.life - dt
        p.r = p.r + 15 * dt
        if p.life <= 0 then table.remove(self.particles, i) end
    end
    for i = #self.skidmarks, 1, -1 do
        local s = self.skidmarks[i]
        s.life = s.life - dt
        if s.life <= 0 then table.remove(self.skidmarks, i) end
    end
end

function Gameplay:tryMove(dx, dy, newFacing)
    self.car.facing = newFacing
    local destX, destY = self.car.gridX, self.car.gridY
    local distance = 0
    
    while true do
        local nextX = destX + dx
        local nextY = destY + dy
        
        -- Check bounds explicitly
        if nextX < 1 or nextX > #self.map[1] or nextY < 1 or nextY > #self.map then break end
        
        local nextTile = self.map[nextY][nextX]
        
        if nextTile == 1 or nextTile == 3 or nextTile == 4 then break end
        
        if nextTile == 5 then
            self.car.hitBarricade = true
            self.car.barricadeX = nextX
            self.car.barricadeY = nextY
            break
        end
        
        if nextTile == 6 then
            self.map[nextY][nextX] = 7
            table.insert(self.car.pendingPickups, {x = nextX, y = nextY})
        end
        
        destX = nextX
        destY = nextY
        distance = distance + 1
        if nextTile == 2 then self.car.won = true break end
    end
    
    if distance > 0 or self.car.hitBarricade then
        self.moves = self.moves + 1
        self.car.gridX = destX
        self.car.gridY = destY
        self.car.startX = self.car.visX
        self.car.startY = self.car.visY
        self.car.targetX = (destX - 0.5) * TILE_SIZE
        self.car.targetY = (destY - 0.5) * TILE_SIZE
        self.car.moveProgress = 0
        self.car.moveDuration = math.max(0.1, distance * 0.12)
        self.car.isMoving = true
        
        sounds.slide:stop()
        sounds.slide:setPitch(math.random(90, 110) / 100)
        sounds.slide:play()
    else
        self.car.startX = self.car.visX
        self.car.startY = self.car.visY
        self.car.targetX = self.car.visX
        self.car.targetY = self.car.visY
        self.car.moveProgress = 0
        self.car.moveDuration = 0.1
        self.car.isMoving = true
        
        -- Apply damage and camera shake
        self.lives = self.lives - 1
        self.car.damage = 3 - self.lives
        
        local hitSide = math.random(1, 3)
        if hitSide == 1 or hitSide == 3 then self.car.leftLightState = degradeLight(self.car.leftLightState) end
        if hitSide == 2 or hitSide == 3 then self.car.rightLightState = degradeLight(self.car.rightLightState) end
        
        self.shakeTimer = 0.4
        self.shakeMagnitude = math.min(25, 10 + self.car.damage * 5)
        self.hitStopTimer = 0.3 -- Longer freeze frame for impact
        self.lifeLostTimer = 1.5 -- Trigger dramatic text and red flash
        
        if self.lives <= 0 then
            self.gameState = "game_over"
            sounds.explosion:stop()
            sounds.explosion:play()
            
            -- Kaboom particles
            for i=1, 50 do
                table.insert(self.particles, {
                    x = self.car.visX + (math.random()-0.5)*40,
                    y = self.car.visY + (math.random()-0.5)*40,
                    r = math.random(10, 30), life = math.random() * 1.0 + 0.5, maxLife = 1.5,
                    color = {math.random(200, 255)/255, math.random(50, 100)/255, 0}
                })
            end
        else
            sounds.crash:stop()
            sounds.crash:setPitch(math.random(80, 100) / 100)
            sounds.crash:play()
        end
    end
end

function Gameplay:keypressed(key)
    -- No input while the game-over sequence plays (R/P used to revive the car)
    if self.gameState == "game_over" then return end

    if key == "r" or key == "p" then
        -- R resets the level to its generated start, which the generator has already checked is solvable.
        -- Use the level's start coordinates
        self.car.gridX = self.levelData.playerStart.x
        self.car.gridY = self.levelData.playerStart.y
        self.car.facing = self.levelData.playerStart.facing
        self.car.visX = (self.car.gridX - 0.5) * TILE_SIZE
        self.car.visY = (self.car.gridY - 0.5) * TILE_SIZE
        self.car.startX = self.car.visX
        self.car.startY = self.car.visY
        self.car.targetX = self.car.visX
        self.car.targetY = self.car.visY
        self.car.visAngle = self.car.facing * (math.pi / 2)
        self.car.isMoving = false
        self.car.won = false
        self.car.hitBarricade = false
        self.car.damage = self.initialDamage
        self.car.leftLightState = self.initialLeftLightState
        self.car.rightLightState = self.initialRightLightState
        self.car.pendingPickups = {}
        self.gameState = "playing"
        self.winTimer = 0
        self.moves = 0
        self.shakeTimer = 0
        self.lives = self.initialLives
        self.gameOverTimer = 0
        self.lifeLostTimer = 0
        self.skidmarks = {}
        self.car.ghosts = {}
        self.particles = {}
        -- Update last skid position on reset
        self.lastSkidX, self.lastSkidY = self.car.visX, self.car.visY
        self.confettiSystem:reset()
        
        -- Restore map from deep copy
        self.map = deepCopy(self.levelData.grid)
        
        if key == "p" then
            self.autoPlaying = true
            self.autoPlayIndex = 1
            self.autoPlayTimer = 0.5 -- slight delay before starting
            sounds.powerup:stop()
            sounds.powerup:play()
        else
            self.autoPlaying = false
        end
        
        return
    end
    
    if key == "escape" then
        local MainMenu = require("src.states.MainMenu")
        StateManager.switch(MainMenu)
        return
    end

    if self.car.isMoving then return end
    
    if self.gameState == "level_complete" then
        if key == "space" or key == "return" then
            if self.levelId < 5 then
                local nextLevel = self.levelId + 1
                StateManager.switch(Gameplay, nextLevel, self.totalMoves + self.moves, self.lives, self.car.damage, self.car.leftLightState, self.car.rightLightState)
            else
                local GameComplete = require("src.states.GameComplete")
                StateManager.switch(GameComplete, self.totalMoves + self.moves)
            end
        end
        return
    end

    if key == "w" or key == "up" then self.autoPlaying = false self:tryMove(0, -1, 3)
    elseif key == "s" or key == "down" then self.autoPlaying = false self:tryMove(0, 1, 1)
    elseif key == "a" or key == "left" then self.autoPlaying = false self:tryMove(-1, 0, 2)
    elseif key == "d" or key == "right" then self.autoPlaying = false self:tryMove(1, 0, 0) end
end

local function drawPixelHeart(x, y, scale)
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.scale(scale, scale)
    
    local pixels = {
        {0,1,1,0,0,1,1,0},
        {1,1,1,1,1,1,1,1},
        {1,1,1,1,1,1,1,1},
        {0,1,1,1,1,1,1,0},
        {0,0,1,1,1,1,0,0},
        {0,0,0,1,1,0,0,0}
    }
    
    local pSize = 4
    
    -- Draw black outline/shadow for extreme visibility
    love.graphics.setColor(0, 0, 0, 0.8)
    for row = 1, #pixels do
        for col = 1, #pixels[row] do
            if pixels[row][col] == 1 then
                love.graphics.rectangle("fill", (col-1)*pSize - 2, (row-1)*pSize - 2, pSize+4, pSize+4)
            end
        end
    end
    
    -- Draw bright red heart
    love.graphics.setColor(1, 0.2, 0.3)
    for row = 1, #pixels do
        for col = 1, #pixels[row] do
            if pixels[row][col] == 1 then
                love.graphics.rectangle("fill", (col-1)*pSize, (row-1)*pSize, pSize, pSize)
            end
        end
    end
    
    -- Add a little white shine
    love.graphics.setColor(1, 1, 1, 0.9)
    love.graphics.rectangle("fill", 1*pSize, 1*pSize, pSize, pSize)
    
    love.graphics.pop()
end

local function drawCar(x, y, angle, color, isPlayer, damage, alpha, leftLightState, rightLightState)
    alpha = alpha or 1
    leftLightState = leftLightState or 0
    rightLightState = rightLightState or 0
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(angle)
    
    local bodyColor = {color[1], color[2], color[3], alpha}
    local roofColor = {color[1]*0.8, color[2]*0.8, color[3]*0.8, alpha}
    
    if damage and damage >= 3 then
        bodyColor = {0.15, 0.15, 0.15, alpha} -- Charred black
        roofColor = {0.1, 0.1, 0.1, alpha}
    end
    
    love.graphics.setColor(0, 0, 0, 0.4 * alpha)
    love.graphics.rectangle("fill", -18, -8, 40, 24, 4, 4)
    love.graphics.setColor(bodyColor)
    love.graphics.rectangle("fill", -20, -12, 40, 24, 4, 4)
    love.graphics.setColor(roofColor)
    love.graphics.rectangle("fill", -10, -10, 20, 20, 3, 3)
    love.graphics.setColor(colors.window[1], colors.window[2], colors.window[3], alpha)
    love.graphics.polygon("fill", 10, -10, 15, -8, 15, 8, 10, 10)
    love.graphics.polygon("fill", -10, -10, -14, -8, -14, 8, -10, 10)
    love.graphics.setColor(bodyColor)
    love.graphics.rectangle("fill", 6, -14, 4, 3, 1, 1)
    love.graphics.rectangle("fill", 6, 11, 4, 3, 1, 1)
    
    if isPlayer then
        local leftLightOn = true
        local rightLightOn = true
        
        if leftLightState == 1 then
            leftLightOn = math.random() > 0.85
        elseif leftLightState == 2 then
            leftLightOn = false
        end
        
        if rightLightState == 1 then
            rightLightOn = math.random() > 0.85
        elseif rightLightState == 2 then
            rightLightOn = false
        end
        
        if leftLightOn then
            love.graphics.setColor(1, 1, 0.8, alpha)
            love.graphics.rectangle("fill", 18, -11, 2, 4)
            love.graphics.setBlendMode("add", "premultiplied")
            love.graphics.setColor(1, 1, 0.8, 0.15 * alpha)
            love.graphics.polygon("fill", 20, -10, 120, -40, 120, -2)
            love.graphics.setBlendMode("alpha")
        else
            -- Broken light (dark glass)
            love.graphics.setColor(0.2, 0.2, 0.2, alpha)
            love.graphics.rectangle("fill", 18, -11, 2, 4)
        end
        
        if rightLightOn then
            love.graphics.setColor(1, 1, 0.8, alpha)
            love.graphics.rectangle("fill", 18, 7, 2, 4)
            love.graphics.setBlendMode("add", "premultiplied")
            love.graphics.setColor(1, 1, 0.8, 0.15 * alpha)
            love.graphics.polygon("fill", 20, 10, 120, 2, 120, 40)
            love.graphics.setBlendMode("alpha")
        else
            -- Broken light (dark glass)
            love.graphics.setColor(0.2, 0.2, 0.2, alpha)
            love.graphics.rectangle("fill", 18, 7, 2, 4)
        end
    else
        love.graphics.setColor(0.8, 0.8, 0.8, alpha)
        love.graphics.rectangle("fill", 18, -11, 2, 4)
        love.graphics.rectangle("fill", 18, 7, 2, 4)
    end
    
    love.graphics.setColor(0.8, 0.1, 0.1, alpha)
    love.graphics.rectangle("fill", -20, -11, 2, 4)
    love.graphics.rectangle("fill", -20, 7, 2, 4)
    
    if damage and damage > 0 then
        love.graphics.setColor(0.1, 0.1, 0.1, 0.8 * alpha)
        love.graphics.setLineWidth(1.5)
        -- Cracked windshield
        love.graphics.line(11, -6, 14, -2)
        love.graphics.line(14, -2, 12, 3)
        love.graphics.line(12, 3, 15, 7)
        
        if damage >= 2 then
            -- Dented hood
            love.graphics.setColor(0.2, 0.2, 0.2, 0.7 * alpha)
            love.graphics.polygon("fill", 16, -8, 12, -4, 17, 0, 13, 5, 16, 8)
        end
    end
    
    love.graphics.pop()
end

function Gameplay:draw()
    love.graphics.push()
    love.graphics.translate(20, 20)
    
    if self.shakeTimer > 0 then
        local dx = (math.random() - 0.5) * self.shakeMagnitude
        local dy = (math.random() - 0.5) * self.shakeMagnitude
        love.graphics.translate(dx, dy)
    end

    love.graphics.setColor(colors.asphalt)
    love.graphics.rectangle("fill", 0, 0, #self.map[1]*TILE_SIZE, #self.map*TILE_SIZE)
    
    for _, stain in ipairs(self.oilStains) do
        love.graphics.setColor(0, 0, 0, stain.alpha)
        love.graphics.circle("fill", stain.x, stain.y, stain.r)
    end

    love.graphics.setColor(colors.paintWhite)
    love.graphics.setLineWidth(2)
    for y = 1, #self.map do
        for x = 1, #self.map[1] do
            local px = (x-1) * TILE_SIZE
            local py = (y-1) * TILE_SIZE
            if self.map[y][x] == 0 or self.map[y][x] == 4 then
                love.graphics.line(px, py, px + 10, py)
                love.graphics.line(px, py, px, py + 10)
            end
        end
    end

    for _, s in ipairs(self.skidmarks) do
        local alpha = math.max(0, s.life / 5) * 0.5
        love.graphics.setColor(colors.skid[1], colors.skid[2], colors.skid[3], alpha)
        love.graphics.push()
        love.graphics.translate(s.x, s.y)
        love.graphics.rotate(s.angle)
        love.graphics.rectangle("fill", -5, -10, 10, 3)
        love.graphics.rectangle("fill", -5, 7, 10, 3)
        love.graphics.pop()
    end

    for y = 1, #self.map do
        for x = 1, #self.map[1] do
            local tile = self.map[y][x]
            local px = (x-1) * TILE_SIZE
            local py = (y-1) * TILE_SIZE
            local cx = px + TILE_SIZE/2
            local cy = py + TILE_SIZE/2
            
            if tile == 3 then
                love.graphics.setColor(colors.curb)
                love.graphics.rectangle("fill", px, py, TILE_SIZE, TILE_SIZE, 8, 8)
                love.graphics.setColor(colors.dirt)
                love.graphics.rectangle("fill", px + 4, py + 4, TILE_SIZE - 8, TILE_SIZE - 8, 4, 4)
            elseif tile == 1 then
                love.graphics.setColor(0, 0, 0, 0.3)
                love.graphics.circle("fill", cx + 6, cy + 6, TILE_SIZE/2 - 2)
                love.graphics.setColor(colors.treeBase)
                love.graphics.circle("fill", cx, cy, TILE_SIZE/2 - 2)
                love.graphics.setColor(colors.treeMid)
                love.graphics.circle("fill", cx - 4, cy - 4, TILE_SIZE/2 - 6)
                love.graphics.setColor(colors.treeHigh)
                love.graphics.circle("fill", cx - 8, cy - 8, TILE_SIZE/2 - 12)
            elseif tile == 5 then
                -- Fragile Barricade
                love.graphics.setColor(0, 0, 0, 0.3)
                love.graphics.rectangle("fill", px + 8, py + 12, TILE_SIZE - 16, TILE_SIZE - 20, 2, 2) -- shadow
                
                love.graphics.setColor(colors.wood)
                love.graphics.rectangle("fill", px + 8, py + 8, TILE_SIZE - 16, TILE_SIZE - 20, 2, 2)
                
                -- Wood planks detail
                love.graphics.setColor(colors.woodLight)
                love.graphics.setLineWidth(2)
                love.graphics.line(px + 12, py + 14, px + TILE_SIZE - 12, py + 14)
                love.graphics.line(px + 12, py + 22, px + TILE_SIZE - 12, py + 22)
                love.graphics.line(px + 12, py + 30, px + TILE_SIZE - 12, py + 30)
                
                -- Cross brace
                love.graphics.line(px + 12, py + 10, px + TILE_SIZE - 12, py + TILE_SIZE - 14)
                love.graphics.line(px + TILE_SIZE - 12, py + 10, px + 12, py + TILE_SIZE - 14)
            elseif tile == 2 then
                -- Goal (Yellow Painted Spot)
                love.graphics.setColor(colors.paintYellow)
                love.graphics.setLineWidth(4)
                love.graphics.rectangle("line", px + 6, py + 6, TILE_SIZE - 12, TILE_SIZE - 12)
                
                -- Draw a big 'P'
                love.graphics.push()
                love.graphics.translate(cx, cy)
                love.graphics.scale(2, 2)
                local font = love.graphics.getFont()
                love.graphics.print("P", -font:getWidth("P")/2, -font:getHeight()/2)
                love.graphics.pop()
            elseif tile == 6 or tile == 7 then
                -- Wrench (Repair Kit)
                local floatY = math.sin(love.timer.getTime() * 4) * 4
                love.graphics.push()
                love.graphics.translate(cx, cy + floatY)
                love.graphics.rotate(math.pi / 4) -- Angle it at 45 degrees
                
                -- Shadow
                love.graphics.setColor(0, 0, 0, 0.4)
                love.graphics.setLineWidth(4)
                love.graphics.line(2, -6, 2, 10)
                love.graphics.arc("line", "open", 2, -8, 5, math.pi*0.8, math.pi*2.2)
                love.graphics.arc("line", "open", 2, 12, 5, -math.pi*0.2, math.pi*1.2)
                
                -- Silver Wrench
                love.graphics.setColor(0.8, 0.8, 0.85)
                love.graphics.line(0, -8, 0, 8)
                love.graphics.arc("line", "open", 0, -10, 5, math.pi*0.8, math.pi*2.2)
                love.graphics.arc("line", "open", 0, 10, 5, -math.pi*0.2, math.pi*1.2)
                
                love.graphics.pop()
            end
        end
    end

    for _, pCar in ipairs(self.parkedCars) do
        drawCar(pCar.x, pCar.y, pCar.angle, pCar.color, false)
    end

    -- Draw Ghost Trails
    for i, ghost in ipairs(self.car.ghosts) do
        local alpha = 0.5 - (i * 0.1)
        if alpha > 0 then
            drawCar(ghost.x, ghost.y, ghost.angle, self.car.color, true, self.car.damage, alpha, self.car.leftLightState, self.car.rightLightState)
        end
    end

    drawCar(self.car.visX, self.car.visY, self.car.visAngle, self.car.color, true, self.car.damage, 1, self.car.leftLightState, self.car.rightLightState)

    for _, p in ipairs(self.particles) do
        local alpha = (p.life / p.maxLife) * 0.4
        local c = p.color or colors.smoke
        love.graphics.setColor(c[1], c[2], c[3], alpha)
        love.graphics.circle("fill", p.x, p.y, p.r)
    end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(self.confettiSystem, 0, 0)

    love.graphics.pop()
    
    if self.gameState == "playing" then
        love.graphics.setFont(self.fontHUD)
        love.graphics.setColor(1, 1, 1)
        love.graphics.print("Level " .. self.levelId .. ": " .. self.levelData.name, 10, 10)
        love.graphics.print("Moves: " .. self.moves .. " / Par: " .. self.levelData.parMoves, 10, 30)
        
        -- Draw Lives in top right corner
        love.graphics.setColor(1, 1, 1)
        love.graphics.print("LIVES:", 610, 20, 0, 1.5, 1.5)
        for i=1, self.lives do
            love.graphics.push()
            -- Shake the icons if life was just lost
            local iconShakeX, iconShakeY = 0, 0
            if self.lifeLostTimer > 0 then
                iconShakeX = (math.random() - 0.5) * 6
                iconShakeY = (math.random() - 0.5) * 6
            end
            drawPixelHeart(690 + (i-1)*35 + iconShakeX, 20 + iconShakeY, 1)
            love.graphics.pop()
        end
        
        love.graphics.setColor(1, 1, 1)
        love.graphics.print("W/A/S/D or Arrows : Slide", 10, 500)
        love.graphics.print("R : Reset Level | P : Auto-Solve | ESC : Menu", 10, 520)
        
        if self.autoPlaying then
            love.graphics.setColor(colors.paintYellow)
            love.graphics.print("AUTO-SOLVING...", 350, 20, 0, 1.5, 1.5)
        end
        
        -- Dramatic Life Lost Effect
        if self.lifeLostTimer > 0 and self.lives > 0 then
            -- Red screen flash
            love.graphics.setColor(1, 0, 0, self.lifeLostTimer * 0.3)
            love.graphics.rectangle("fill", 0, 0, 800, 600)
            
            -- Floating "-1 LIFE" text
            local font = love.graphics.getFont()
            local textScale = 2 + (1.5 - self.lifeLostTimer) * 2
            local textY = 300 - (1.5 - self.lifeLostTimer) * 50
            love.graphics.setColor(1, 0.2, 0.2, self.lifeLostTimer)
            love.graphics.print("-1 LIFE!", 400, textY, 0, textScale, textScale, font:getWidth("-1 LIFE!")/2, font:getHeight()/2)
        end
    elseif self.gameState == "level_complete" then
        local dimAlpha = math.min(0.7, self.winTimer)
        love.graphics.setColor(0, 0, 0, dimAlpha)
        love.graphics.rectangle("fill", 0, 0, 800, 600)
        
        if self.winTimer > 0.3 then
            local font = love.graphics.getFont()
            local t = math.min(1, self.winTimer - 0.3)
            local textScale = 5 - (easeOutElastic(t) * 3)
            
            love.graphics.setColor(colors.paintYellow)
            local text = "PARKED!"
            love.graphics.print(text, 400, 250, 0, textScale, textScale, font:getWidth(text)/2, font:getHeight()/2)
            
            if self.winTimer > 1.2 then
                local statsAlpha = math.min(1, (self.winTimer - 1.2) * 2)
                love.graphics.setColor(1, 1, 1, statsAlpha)
                local movesText = "Total Moves: " .. self.moves
                love.graphics.print(movesText, 400, 320, 0, 1.5, 1.5, font:getWidth(movesText)/2, 0)
                
                local restartText = "Press SPACE to Continue"
                love.graphics.print(restartText, 400, 380, 0, 1.2, 1.2, font:getWidth(restartText)/2, 0)
            end
        end
    end
end

return Gameplay
