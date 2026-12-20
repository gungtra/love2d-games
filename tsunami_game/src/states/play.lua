local PlayState = {}

function PlayState:enter()
    self.islandX = 0
    self.islandY = 0
    self.islandRadius = 3000

    self.player = {
        x = 3500, -- Start outside the island
        y = 0,
        radius = 20,
        mass = 100,
        vx = 0,
        vy = 0,
        speed = 300,
        friction = 0.85,
        surgeTimer = 0,
        bounceTimer = 0 -- mass-loss cooldown after bouncing off a building
    }
    
    self.camera = {
        x = 0,
        y = 0,
        zoom = 1
    }
    
    self.buildings = {}
    self.buildingSpawnTimer = 0
    
    self.shakeAmount = 0
    self.particles = {}
    self.trail = {}
    self.trailTimer = 0
    
    self:generateAudio()
    
    self.waterShader = love.graphics.newShader[[
        extern number time;
        vec4 effect(vec4 color, Image texture, vec2 texture_coords, vec2 screen_coords) {
            vec2 uv = screen_coords / 100.0;
            float wave = sin(uv.x + time) + cos(uv.y + time * 0.8);
            float wave2 = sin(uv.x * 0.5 - time * 0.5) + cos(uv.y * 0.5 + time * 0.3);
            float intensity = (wave + wave2) * 0.25 + 0.5;
            vec4 causticColor = vec4(0.88, 0.98, 0.99, color.a);
            return mix(color, causticColor, intensity * 0.5);
        }
    ]]
    
    -- Pre-spawn a dense city on the island
    for i = 1, 400 do
        self:spawnBuilding()
    end
end

function PlayState:generateAudio()
    local sampleRate = 44100
    
    -- 1. Water Rumble (Ambient)
    local rumbleLen = sampleRate * 2
    local rumbleData = love.sound.newSoundData(rumbleLen, sampleRate, 16, 1)
    local lastVal = 0
    for i = 0, rumbleLen - 1 do
        local white = (math.random() * 2 - 1)
        lastVal = (lastVal + (0.02 * white)) / 1.02
        local val = math.max(-1, math.min(1, lastVal * 5))
        rumbleData:setSample(i, val)
    end
    self.sfxRumble = love.audio.newSource(rumbleData, "static")
    self.sfxRumble:setLooping(true)
    self.sfxRumble:setVolume(0.5)
    self.sfxRumble:play()
    
    -- 2. Crash/Absorb Sound
    local crashLen = math.floor(sampleRate * 0.5)
    local crashData = love.sound.newSoundData(crashLen, sampleRate, 16, 1)
    for i = 0, crashLen - 1 do
        local noise = (math.random() * 2 - 1)
        local env = 1 - (i / crashLen)
        crashData:setSample(i, noise * env * env)
    end
    self.sfxCrash = love.audio.newSource(crashData, "static")
    
    -- 3. Bounce/Thud Sound
    local thudLen = math.floor(sampleRate * 0.3)
    local thudData = love.sound.newSoundData(thudLen, sampleRate, 16, 1)
    local phase = 0
    for i = 0, thudLen - 1 do
        local env = 1 - (i / thudLen)
        local freq = 150 * env + 50
        phase = phase + freq / sampleRate
        local sample = math.sin(phase * math.pi * 2) * env
        thudData:setSample(i, sample)
    end
    self.sfxThud = love.audio.newSource(thudData, "static")
    
    -- 4. Surge Sound
    local surgeLen = math.floor(sampleRate * 0.6)
    local surgeData = love.sound.newSoundData(surgeLen, sampleRate, 16, 1)
    local phase2 = 0
    for i = 0, surgeLen - 1 do
        local env = math.sin((i / surgeLen) * math.pi)
        local freq = 100 + (i / surgeLen) * 400
        phase2 = phase2 + freq / sampleRate
        local noise = (math.random() * 2 - 1) * 0.2
        local sample = (math.sin(phase2 * math.pi * 2) * 0.8 + noise) * env
        surgeData:setSample(i, sample)
    end
    self.sfxSurge = love.audio.newSource(surgeData, "static")
end

function PlayState:spawnBuilding()
    local w = math.random(40, 150)
    local h = math.random(40, 150)
    
    local x, y
    local valid = false
    local attempts = 0
    
    while not valid and attempts < 50 do
        -- Pick a random point inside the island
        local angle = math.random() * math.pi * 2
        local r = math.sqrt(math.random()) * (self.islandRadius - math.max(w, h))
        x = self.islandX + math.cos(angle) * r
        y = self.islandY + math.sin(angle) * r
        
        valid = true
        -- Don't spawn on top of player
        if math.abs(x - self.player.x) < 100 and math.abs(y - self.player.y) < 100 then
            valid = false
        end
        attempts = attempts + 1
    end
    
    if not valid then return end
    
    local z = math.random(50, 150)
    local rows = math.max(1, math.floor(z / 20))
    local cols = math.max(1, math.floor(w / 20))
    local leftCols = math.max(1, math.floor(h / 20))
    
    local windows = {}
    local leftWindows = {}
    
    for r = 1, rows do
        windows[r] = {}
        for c = 1, cols do
            windows[r][c] = math.random() > 0.3
        end
        
        leftWindows[r] = {}
        for c = 1, leftCols do
            leftWindows[r][c] = math.random() > 0.3
        end
    end
    
    local mass = (w * h) / 10
    
    table.insert(self.buildings, {
        x = x,
        y = y,
        width = w,
        height = h,
        z = z,
        rows = rows,
        cols = cols,
        leftCols = leftCols,
        windows = windows,
        leftWindows = leftWindows,
        mass = mass,
        health = mass,
        maxHealth = mass,
        hitTimer = 0,
        color = {math.random(0.3, 0.5), math.random(0.3, 0.5), math.random(0.3, 0.5)}
    })
end

function PlayState:spawnSplash(x, y, radius)
    for i = 1, math.random(10, 20) do
        local angle = math.random() * math.pi * 2
        local speed = math.random(50, 200)
        table.insert(self.particles, {
            type = "circle",
            x = x + math.cos(angle) * radius * 0.8,
            y = y + math.sin(angle) * radius * 0.8,
            vx = math.cos(angle) * speed,
            vy = math.sin(angle) * speed,
            radius = math.random(3, 8),
            life = 0.5 + math.random() * 1.0,
            maxLife = 1.5,
            color = {0.88, 0.98, 0.99, 1} -- Foam color
        })
    end
end

function PlayState:spawnDebris(x, y, w, h, color)
    for i = 1, math.random(15, 30) do
        local px = x + math.random() * w
        local py = y + math.random() * h
        local angle = math.random() * math.pi * 2
        local speed = math.random(100, 300)
        table.insert(self.particles, {
            type = "rect",
            x = px,
            y = py,
            vx = math.cos(angle) * speed,
            vy = math.sin(angle) * speed,
            w = math.random(4, 12),
            h = math.random(4, 12),
            rot = math.random() * math.pi * 2,
            vrot = (math.random() - 0.5) * 10,
            life = 0.5 + math.random() * 1.5,
            maxLife = 2.0,
            color = {color[1], color[2], color[3], 1}
        })
    end
end

function PlayState:checkCircleRectCollision(circle, rect)
    -- Find the closest point on the rectangle to the circle's center
    local closestX = math.max(rect.x, math.min(circle.x, rect.x + rect.width))
    local closestY = math.max(rect.y, math.min(circle.y, rect.y + rect.height))
    
    local distanceX = circle.x - closestX
    local distanceY = circle.y - closestY
    
    local distanceSquared = distanceX * distanceX + distanceY * distanceY
    return distanceSquared < (circle.radius * circle.radius), closestX, closestY
end

function PlayState:keypressed(key)
    -- Surge mechanic moved to keypressed for better responsiveness
    if key == "space" and self.player.surgeTimer <= 0 and self.player.mass > 30 then
        self.player.mass = self.player.mass - 15
        self.player.surgeTimer = 0.5 -- 0.5 second cooldown
        
        -- Determine direction based on current input or velocity
        local sx, sy = 0, 0
        if love.keyboard.isDown("left", "a") then sx = -1 end
        if love.keyboard.isDown("right", "d") then sx = 1 end
        if love.keyboard.isDown("up", "w") then sy = -1 end
        if love.keyboard.isDown("down", "s") then sy = 1 end
        
        if sx ~= 0 and sy ~= 0 then
            local length = math.sqrt(sx*sx + sy*sy)
            sx = sx / length
            sy = sy / length
        end
        
        if sx == 0 and sy == 0 then
            local len = math.sqrt(self.player.vx^2 + self.player.vy^2)
            if len > 0 then
                sx, sy = self.player.vx / len, self.player.vy / len
            else
                sx, sy = 1, 0
            end
        end
        
        -- Apply surge burst
        self.player.vx = self.player.vx + sx * 600
        self.player.vy = self.player.vy + sy * 600
        
        -- Screen shake on surge
        self.shakeAmount = 15
        
        -- Surge splash
        self:spawnSplash(self.player.x - sx * self.player.radius, self.player.y - sy * self.player.radius, self.player.radius)
        
        -- Play surge sound
        if self.sfxSurge then
            local s = self.sfxSurge:clone()
            s:setPitch(math.random(90, 110) / 100)
            s:play()
        end
    end
end

function PlayState:update(dt)
    -- Update rumble volume/pitch based on mass
    if self.sfxRumble then
        local targetVol = math.min(1.0, 0.2 + self.player.mass / 2000)
        self.sfxRumble:setVolume(targetVol)
        
        local targetPitch = math.max(0.5, 1.0 - self.player.mass / 5000)
        self.sfxRumble:setPitch(targetPitch)
    end

    -- Screen shake decay
    if self.shakeAmount > 0 then
        self.shakeAmount = math.max(0, self.shakeAmount - dt * 50)
    end

    -- Check if player is over land or ocean
    local distToCenter = math.sqrt((self.player.x - self.islandX)^2 + (self.player.y - self.islandY)^2)
    local isOverLand = distToCenter < self.islandRadius
    
    -- Mass decay (evaporation) or gain
    if isOverLand then
        self.player.mass = math.max(10, self.player.mass - 1.5 * dt)
    else
        -- Slowly gain mass in the ocean
        self.player.mass = self.player.mass + 5 * dt
    end
    self.player.radius = 2 * math.sqrt(self.player.mass)
    
    -- Surge cooldown
    if self.player.surgeTimer > 0 then
        self.player.surgeTimer = self.player.surgeTimer - dt
    end
    if self.player.bounceTimer > 0 then
        self.player.bounceTimer = self.player.bounceTimer - dt
    end
    
    -- Basic movement input
    local dx, dy = 0, 0
    if love.keyboard.isDown("left", "a") then dx = -1 end
    if love.keyboard.isDown("right", "d") then dx = 1 end
    if love.keyboard.isDown("up", "w") then dy = -1 end
    if love.keyboard.isDown("down", "s") then dy = 1 end
    
    -- Normalize
    if dx ~= 0 and dy ~= 0 then
        local length = math.sqrt(dx*dx + dy*dy)
        dx = dx / length
        dy = dy / length
    end
    
    -- Apply acceleration (slower acceleration when larger, but less punishing now)
    local speedMod = math.max(0.4, 30 / self.player.radius)
    self.player.vx = self.player.vx + dx * self.player.speed * speedMod * dt
    self.player.vy = self.player.vy + dy * self.player.speed * speedMod * dt
    
    -- Velocity is in pixels per 60 Hz frame; scale by dt so the wave moves
    -- at the same speed on 60 Hz and 120 Hz displays.
    local frames = dt * 60

    -- Apply friction (fluid momentum)
    local damping = self.player.friction ^ frames
    self.player.vx = self.player.vx * damping
    self.player.vy = self.player.vy * damping
    
    -- Update position
    self.player.x = self.player.x + self.player.vx * frames
    self.player.y = self.player.y + self.player.vy * frames
    
    -- Trail update
    self.trailTimer = self.trailTimer + dt
    if self.trailTimer > 0.05 then
        self.trailTimer = 0
        table.insert(self.trail, 1, {x = self.player.x, y = self.player.y, radius = self.player.radius, life = 1.0})
        if #self.trail > 15 then
            table.remove(self.trail)
        end
    end
    for i = #self.trail, 1, -1 do
        self.trail[i].life = self.trail[i].life - dt * 1.5
        if self.trail[i].life <= 0 then
            table.remove(self.trail, i)
        end
    end
    
    -- Update building hit timers
    for _, b in ipairs(self.buildings) do
        if b.hitTimer > 0 then
            b.hitTimer = b.hitTimer - dt
        end
    end
    
    -- Collision detection and logic
    for i = #self.buildings, 1, -1 do
        local b = self.buildings[i]
        local isColliding, cx, cy = self:checkCircleRectCollision(self.player, b)
        
        if isColliding then
            if self.player.mass > b.mass then
                -- Absorb building instantly
                self.player.mass = self.player.mass + b.mass * 0.2
                self:spawnSplash(cx, cy, self.player.radius * 0.5)
                self:spawnDebris(b.x, b.y, b.width, b.height, b.color)
                table.remove(self.buildings, i)
                
                -- Play crash/absorb sound
                if self.sfxCrash then
                    local s = self.sfxCrash:clone()
                    s:setPitch(math.random(80, 120) / 100)
                    s:setVolume(math.min(1.0, 0.5 + b.mass / 500))
                    s:play()
                end
            else
                -- Calculate impact speed
                local speed = math.sqrt(self.player.vx^2 + self.player.vy^2)
                -- Damage based on player mass and speed
                local damage = (self.player.mass * speed) / 500
                -- Minimum damage just from touching
                damage = math.max(damage, self.player.mass * 0.1)
                
                b.health = b.health - damage
                b.hitTimer = 0.2 -- For visual flash
                
                if b.health <= 0 then
                    -- Building collapses from damage!
                    self.player.mass = self.player.mass + b.mass * 0.2
                    self:spawnSplash(cx, cy, self.player.radius * 0.5)
                    self:spawnDebris(b.x, b.y, b.width, b.height, b.color)
                    table.remove(self.buildings, i)
                    
                    if self.sfxCrash then
                        local s = self.sfxCrash:clone()
                        s:setPitch(math.random(80, 120) / 100)
                        s:setVolume(math.min(1.0, 0.5 + b.mass / 500))
                        s:play()
                    end
                else
                    -- Bounce back
                    local nx = self.player.x - cx
                    local ny = self.player.y - cy
                    local len = math.sqrt(nx*nx + ny*ny)
                    if len > 0 then
                        nx = nx / len
                        ny = ny / len
                    else
                        nx, ny = 1, 0
                    end
                    
                    -- Push player out
                    self.player.x = cx + nx * self.player.radius
                    self.player.y = cy + ny * self.player.radius
                    
                    -- Bounce velocity
                    local dot = self.player.vx * nx + self.player.vy * ny
                    if dot < 0 then
                        self.player.vx = self.player.vx - 2 * dot * nx
                        self.player.vy = self.player.vy - 2 * dot * ny
                    end
                    
                    -- Lose mass, at most 10% of the wave per bounce, and only
                    -- once per 0.25s so overlapping buildings can't drain it
                    if self.player.bounceTimer <= 0 then
                        local loss = math.min(b.mass * 0.05, self.player.mass * 0.1)
                        self.player.mass = math.max(10, self.player.mass - loss)
                        self.player.bounceTimer = 0.25
                    end
                    
                    -- Screen shake on bounce
                    self.shakeAmount = math.min(20, b.mass * 0.05)
                    self:spawnSplash(cx, cy, self.player.radius * 0.3)
                    
                    -- Play bounce/thud sound
                    if self.sfxThud then
                        local s = self.sfxThud:clone()
                        s:setPitch(math.random(90, 110) / 100)
                        s:setVolume(math.min(1.0, 0.5 + b.mass / 500))
                        s:play()
                    end
                end
            end
        end
    end
    
    -- Update particles
    for i = #self.particles, 1, -1 do
        local p = self.particles[i]
        p.life = p.life - dt
        if p.life <= 0 then
            table.remove(self.particles, i)
        else
            p.x = p.x + p.vx * dt
            p.y = p.y + p.vy * dt
            if p.type == "rect" then
                p.rot = p.rot + p.vrot * dt
            end
            -- Fade out
            p.color[4] = p.life / p.maxLife
        end
    end
    
    -- Update camera
    local targetZoom = math.max(0.01, 5 / self.player.radius)
    self.camera.zoom = self.camera.zoom + (targetZoom - self.camera.zoom) * dt * 1.5
    
    local screenW, screenH = love.graphics.getDimensions()
    self.camera.x = self.player.x - (screenW / 2) / self.camera.zoom
    self.camera.y = self.player.y - (screenH / 2) / self.camera.zoom
end

function PlayState:draw()
    -- Base background: deep ocean water
    love.graphics.clear(0.05, 0.15, 0.25)
    
    love.graphics.push()
    
    -- Apply screen shake
    if self.shakeAmount > 0 then
        local dx = (math.random() - 0.5) * self.shakeAmount
        local dy = (math.random() - 0.5) * self.shakeAmount
        love.graphics.translate(dx, dy)
    end
    
    love.graphics.scale(self.camera.zoom)
    love.graphics.translate(-self.camera.x, -self.camera.y)
    
    -- Draw the Island
    love.graphics.setColor(0.76, 0.70, 0.50) -- Sand color
    love.graphics.circle("fill", self.islandX, self.islandY, self.islandRadius)
    
    -- Draw road markings ONLY inside the island
    love.graphics.stencil(function()
        love.graphics.circle("fill", self.islandX, self.islandY, self.islandRadius)
    end, "replace", 1)
    love.graphics.setStencilTest("greater", 0)
    
    love.graphics.setColor(0.9, 0.9, 0.9, 0.3)
    love.graphics.setLineWidth(4 / self.camera.zoom)
    
    local gridSize = 300
    local startX = math.floor((self.islandX - self.islandRadius) / gridSize) * gridSize
    local startY = math.floor((self.islandY - self.islandRadius) / gridSize) * gridSize
    local endX = self.islandX + self.islandRadius
    local endY = self.islandY + self.islandRadius
    
    local dashLength = 30
    local dashGap = 30
    
    for x = startX, endX, gridSize do
        for y = startY, endY, dashLength + dashGap do
            love.graphics.line(x, y, x, math.min(y + dashLength, endY))
        end
    end
    
    for y = startY, endY, gridSize do
        for x = startX, endX, dashLength + dashGap do
            love.graphics.line(x, y, math.min(x + dashLength, endX), y)
        end
    end
    
    love.graphics.setStencilTest() -- Disable stencil
    
    -- Sort buildings by Y coordinate for proper depth drawing
    local sortedBuildings = {}
    for _, b in ipairs(self.buildings) do
        table.insert(sortedBuildings, b)
    end
    table.sort(sortedBuildings, function(a, b)
        return (a.y + a.height) < (b.y + b.height)
    end)
    
    -- Draw buildings
    for _, b in ipairs(sortedBuildings) do
        local offsetX = b.z * 0.4
        local offsetY = -b.z
        
        local roofX = b.x + offsetX
        local roofY = b.y + offsetY
        
        local r, g, b_col = b.color[1], b.color[2], b.color[3]
        if b.hitTimer > 0 then
            r, g, b_col = 1, 0.3, 0.3 -- Flash red when hit
        end
        
        -- Draw left wall
        love.graphics.setColor(r * 0.6, g * 0.6, b_col * 0.6)
        love.graphics.polygon("fill", 
            b.x, b.y, 
            roofX, roofY, 
            roofX, roofY + b.height, 
            b.x, b.y + b.height
        )
        
        -- Draw front wall
        love.graphics.setColor(r * 0.8, g * 0.8, b_col * 0.8)
        love.graphics.polygon("fill", 
            b.x, b.y + b.height, 
            roofX, roofY + b.height, 
            roofX + b.width, roofY + b.height, 
            b.x + b.width, b.y + b.height
        )
        
        -- Draw windows
        love.graphics.setColor(0.9, 0.9, 0.6, 0.8)
        
        local winV = 1.0 / (b.rows * 2 + 1)
        
        -- Front wall windows
        local fWinW = b.width / (b.cols * 2 + 1)
        for r_idx = 1, b.rows do
            for c = 1, b.cols do
                if b.windows[r_idx] and b.windows[r_idx][c] then
                    local u = (c * 2 - 1) * fWinW
                    local v = (r_idx * 2 - 1) * winV
                    
                    local wx1 = b.x + u + v * offsetX
                    local wy1 = b.y + b.height + v * offsetY
                    
                    local wx2 = wx1 + fWinW
                    local wy2 = wy1
                    
                    local wx3 = wx2 + winV * offsetX
                    local wy3 = wy2 + winV * offsetY
                    
                    local wx4 = wx1 + winV * offsetX
                    local wy4 = wy1 + winV * offsetY
                    
                    love.graphics.polygon("fill", wx1, wy1, wx2, wy2, wx3, wy3, wx4, wy4)
                end
            end
        end
        
        -- Left wall windows
        local lWinW = b.height / (b.leftCols * 2 + 1)
        for r_idx = 1, b.rows do
            for c = 1, b.leftCols do
                if b.leftWindows[r_idx] and b.leftWindows[r_idx][c] then
                    local u = (c * 2 - 1) * lWinW
                    local v = (r_idx * 2 - 1) * winV
                    
                    local wx1 = b.x + v * offsetX
                    local wy1 = b.y + u + v * offsetY
                    
                    local wx2 = wx1
                    local wy2 = wy1 + lWinW
                    
                    local wx3 = wx2 + winV * offsetX
                    local wy3 = wy2 + winV * offsetY
                    
                    local wx4 = wx1 + winV * offsetX
                    local wy4 = wy1 + winV * offsetY
                    
                    love.graphics.polygon("fill", wx1, wy1, wx2, wy2, wx3, wy3, wx4, wy4)
                end
            end
        end
        
        -- Draw roof
        love.graphics.setColor(r, g, b_col)
        love.graphics.polygon("fill",
            roofX, roofY,
            roofX + b.width, roofY,
            roofX + b.width, roofY + b.height,
            roofX, roofY + b.height
        )
        love.graphics.setColor(0, 0, 0, 0.5)
        love.graphics.setLineWidth(2 / self.camera.zoom)
        love.graphics.polygon("line",
            roofX, roofY,
            roofX + b.width, roofY,
            roofX + b.width, roofY + b.height,
            roofX, roofY + b.height
        )
        
        -- Draw health bar if damaged
        if b.health < b.maxHealth then
            local hpPercent = math.max(0, b.health / b.maxHealth)
            local barW = b.width * 0.8
            local barH = 6 / self.camera.zoom
            local barX = roofX + (b.width - barW) / 2
            local barY = roofY - 15 / self.camera.zoom
            
            love.graphics.setColor(0, 0, 0, 0.7)
            love.graphics.rectangle("fill", barX, barY, barW, barH)
            
            love.graphics.setColor(1 - hpPercent, hpPercent, 0, 0.9)
            love.graphics.rectangle("fill", barX, barY, barW * hpPercent, barH)
        end
        
        -- Optional: Draw mass text on building if zoomed in enough
        if self.camera.zoom > 0.3 then
            love.graphics.setColor(1, 1, 1, 0.7)
            love.graphics.print(math.floor(b.mass), roofX + 5, roofY + 5, 0, 1/self.camera.zoom, 1/self.camera.zoom)
        end
    end
    
    -- Draw particles (debris below water)
    for _, p in ipairs(self.particles) do
        if p.type == "rect" then
            love.graphics.setColor(p.color)
            love.graphics.push()
            love.graphics.translate(p.x, p.y)
            love.graphics.rotate(p.rot)
            love.graphics.rectangle("fill", -p.w/2, -p.h/2, p.w, p.h)
            love.graphics.pop()
        end
    end
    
    -- Draw player trail (wake)
    for i, t in ipairs(self.trail) do
        love.graphics.setColor(0.08, 0.38, 0.43, 0.3 * t.life)
        love.graphics.circle("fill", t.x, t.y, t.radius * (0.5 + 0.5 * t.life))
    end
    
    -- Draw player (Tsunami) with undulating edge
    love.graphics.setColor(0.08, 0.38, 0.43, 0.8) -- Surging Teal (#15616D)
    
    local time = love.timer.getTime()
    
    if self.waterShader then
        self.waterShader:send("time", time)
        love.graphics.setShader(self.waterShader)
    end
    
    local segments = math.max(30, math.floor(self.player.radius))
    local vertices = {}
    for i = 1, segments do
        local angle = (i / segments) * math.pi * 2
        -- Undulation based on angle and time
        local offset = math.sin(angle * 8 + time * 5) * (self.player.radius * 0.05) +
                       math.cos(angle * 5 - time * 3) * (self.player.radius * 0.03)
        local r = self.player.radius + offset
        table.insert(vertices, self.player.x + math.cos(angle) * r)
        table.insert(vertices, self.player.y + math.sin(angle) * r)
    end
    
    if #vertices >= 6 then
        love.graphics.polygon("fill", vertices)
        
        love.graphics.setShader() -- Reset shader for the outline
        
        -- Draw foam edge
        love.graphics.setColor(0.88, 0.98, 0.99) -- Cresting Foam (#E0FBFC)
        love.graphics.setLineWidth(3 / self.camera.zoom)
        love.graphics.polygon("line", vertices)
    else
        -- Fallback if radius is too small
        love.graphics.circle("fill", self.player.x, self.player.y, self.player.radius)
        
        love.graphics.setShader() -- Reset shader
        
        love.graphics.setColor(0.88, 0.98, 0.99)
        love.graphics.setLineWidth(3 / self.camera.zoom)
        love.graphics.circle("line", self.player.x, self.player.y, self.player.radius)
    end
    
    love.graphics.setShader() -- Ensure shader is reset
    
    -- Draw particles (splashes above water)
    for _, p in ipairs(self.particles) do
        if p.type == "circle" then
            love.graphics.setColor(p.color)
            love.graphics.circle("fill", p.x, p.y, p.radius)
        end
    end
    
    love.graphics.pop()
    
    -- UI
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("Mass: " .. math.floor(self.player.mass), 10, 10)
    love.graphics.print("Radius: " .. math.floor(self.player.radius), 10, 30)
    love.graphics.print("Buildings: " .. #self.buildings, 10, 50)
    
    if self.player.surgeTimer > 0 then
        love.graphics.setColor(1, 0.5, 0)
        love.graphics.print("Surge Cooldown: " .. string.format("%.1f", self.player.surgeTimer), 10, 70)
    else
        love.graphics.setColor(0, 1, 0)
        love.graphics.print("Surge Ready (Space)", 10, 70)
    end
end

function PlayState:leave()
    if self.sfxRumble then
        self.sfxRumble:stop()
    end
end

return PlayState