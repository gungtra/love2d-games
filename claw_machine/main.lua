-- main.lua
local gfx = require("graphics")
local sfx = require("audio")

-- Screen and layout constants
local SCREEN_WIDTH = 800
local SCREEN_HEIGHT = 600
local CLAW_SPEED = 350
local CLAW_DROP_SPEED = 450
local CLAW_TOP_Y = 80
local CLAW_FLOOR_Y = 520
local CHUTE_X = 100
local PLAY_AREA_MIN_X = 200
local PLAY_AREA_MAX_X = 750

-- Game state variables
local gameState = "PLAYING" -- "PLAYING" or "GAMEOVER"
local coins = 10
local inventory = {}
local toys = {}
local obstacles = {}
local floatingTexts = {}
local particles = {}

-- Claw state machine
local claw = {
    x = 400,
    y = CLAW_TOP_Y,
    state = "IDLE", -- IDLE, DROP, GRAB, RETURN, DELIVER
    timer = 0,
    grabbedToy = nil
}

-- Toy definitions
local toyDefs = {
    common = { rarity = "common", value = 1, prob = 0.75 },
    uncommon = { rarity = "uncommon", value = 3, prob = 0.40 },
    rare = { rarity = "rare", value = 10, prob = 0.15 },
    mystery = { rarity = "mystery", value = -1, prob = 0.25 } -- -1 means random value
}

-- Helper to spawn toys
local function spawnToys(def, count)
    for i = 1, count do
        table.insert(toys, {
            x = love.math.random(PLAY_AREA_MIN_X, PLAY_AREA_MAX_X),
            y = love.math.random(CLAW_FLOOR_Y - 60, CLAW_FLOOR_Y),
            rarity = def.rarity,
            value = def.value,
            prob = def.prob
        })
    end
end

-- Resets the game to initial state
local function resetGame()
    coins = 10
    inventory = {}
    toys = {}
    gameState = "PLAYING"
    
    claw.x = 400
    claw.y = CLAW_TOP_Y
    claw.state = "IDLE"
    claw.grabbedToy = nil
    claw.bonked = false

    floatingTexts = {}
    particles = {}

    -- Two naval mines patrol the tank: hit one on the way down and the claw
    -- bounces back empty; hit one on the way up and you drop your prize.
    obstacles = {
        { x = 300, y = 230, vx = 70, radius = 16 },
        { x = 620, y = 350, vx = -110, radius = 16 },
    }

    -- Spawn the initial pile of toys
    spawnToys(toyDefs.common, 20)
    spawnToys(toyDefs.uncommon, 8)
    spawnToys(toyDefs.rare, 2)
    spawnToys(toyDefs.mystery, 4)
end

local font16
local font32

function love.load()
    love.math.setRandomSeed(os.time())
    -- Set a default font for UI
    font16 = love.graphics.newFont(16)
    font32 = love.graphics.newFont(32)
    love.graphics.setFont(font16)
    resetGame()
end

function love.update(dt)
    if gameState == "GAMEOVER" then return end

    -- Check Game Over condition
    if coins <= 0 and claw.state == "IDLE" and #inventory == 0 then
        gameState = "GAMEOVER"
        return
    end

    -- Respawn toys if empty
    if #toys == 0 then
        spawnToys(toyDefs.common, 20)
        spawnToys(toyDefs.uncommon, 8)
        spawnToys(toyDefs.rare, 2)
        spawnToys(toyDefs.mystery, 4)
    end

    -- Update obstacles
    for _, obs in ipairs(obstacles) do
        obs.x = obs.x + obs.vx * dt
        if obs.x < PLAY_AREA_MIN_X or obs.x > PLAY_AREA_MAX_X then
            obs.vx = -obs.vx
            obs.x = math.max(PLAY_AREA_MIN_X, math.min(PLAY_AREA_MAX_X, obs.x))
        end
    end

    -- Update particles
    for i = #particles, 1, -1 do
        local p = particles[i]
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        p.vy = p.vy + 500 * dt -- gravity
        p.life = p.life - dt
        if p.life <= 0 then table.remove(particles, i) end
    end

    -- Update floating texts
    for i = #floatingTexts, 1, -1 do
        local ft = floatingTexts[i]
        ft.y = ft.y - 50 * dt
        ft.life = ft.life - dt
        if ft.life <= 0 then table.remove(floatingTexts, i) end
    end

    -- Claw State Machine
    if claw.state == "IDLE" then
        -- Movement controls
        if love.keyboard.isDown("left", "a") then
            claw.x = math.max(PLAY_AREA_MIN_X, claw.x - CLAW_SPEED * dt)
        elseif love.keyboard.isDown("right", "d") then
            claw.x = math.min(PLAY_AREA_MAX_X, claw.x + CLAW_SPEED * dt)
        end

    elseif claw.state == "DROP" then
        claw.y = claw.y + CLAW_DROP_SPEED * dt
        
        -- Check collision with floor or toys
        local hit = false
        if claw.y >= CLAW_FLOOR_Y then
            claw.y = CLAW_FLOOR_Y
            hit = true
        else
            -- Simple distance check for hitting a toy on the way down
            for _, toy in ipairs(toys) do
                local dist = math.sqrt((claw.x - toy.x)^2 + (claw.y - toy.y)^2)
                if dist < 30 then
                    hit = true
                    break
                end
            end
        end

        if hit then
            claw.state = "GRAB"
            claw.timer = 0.5 -- Pause for 0.5s
            sfx.playClawGrab()
        end
        
        -- Check collision with obstacles
        for _, obs in ipairs(obstacles) do
            if not claw.bonked and math.sqrt((claw.x - obs.x)^2 + (claw.y - obs.y)^2) < obs.radius + 15 then
                claw.bonked = true -- one bonk per drop, so the sound doesn't stutter
                claw.state = "RETURN"
                sfx.playBonk()
                table.insert(floatingTexts, {x = claw.x, y = claw.y, text = "BONK!", life = 1})
                break
            end
        end

    elseif claw.state == "GRAB" then
        claw.timer = claw.timer - dt
        if claw.timer <= 0 then
            -- Find the closest toy to grab
            local closestToy = nil
            local closestDist = 40 -- Maximum grab radius
            local closestIdx = -1

            for i, toy in ipairs(toys) do
                local dist = math.sqrt((claw.x - toy.x)^2 + (claw.y - toy.y)^2)
                if dist < closestDist then
                    closestDist = dist
                    closestToy = toy
                    closestIdx = i
                end
            end

            -- Roll probability if a toy is within range
            if closestToy then
                if love.math.random() <= closestToy.prob then
                    claw.grabbedToy = closestToy
                    table.remove(toys, closestIdx)
                    sfx.playWin()
                else
                    sfx.playLose() -- Slipped out of the claw
                end
            else
                sfx.playLose() -- Grabbed nothing
            end

            claw.state = "RETURN"
            sfx.playClawMove()
        end

    elseif claw.state == "RETURN" then
        claw.y = claw.y - CLAW_DROP_SPEED * dt
        
        -- Check collision with obstacles on the way up
        for _, obs in ipairs(obstacles) do
            if not claw.bonked and math.sqrt((claw.x - obs.x)^2 + (claw.y - obs.y)^2) < obs.radius + 15 then
                claw.bonked = true
                if claw.grabbedToy then
                    -- Drop the toy back into the pile
                    claw.grabbedToy.x = claw.x
                    claw.grabbedToy.y = CLAW_FLOOR_Y - love.math.random(0, 40)
                    table.insert(toys, claw.grabbedToy)
                    claw.grabbedToy = nil
                    table.insert(floatingTexts, {x = claw.x, y = claw.y, text = "DROPPED!", life = 1})
                end
                sfx.playBonk()
                break
            end
        end
        
        if claw.y <= CLAW_TOP_Y then
            claw.y = CLAW_TOP_Y
            claw.state = "DELIVER"
            sfx.playClawMove()
        end

    elseif claw.state == "DELIVER" then
        claw.x = claw.x - CLAW_SPEED * dt
        if claw.x <= CHUTE_X then
            claw.x = CHUTE_X
            -- Drop toy into inventory
            if claw.grabbedToy then
                table.insert(inventory, claw.grabbedToy)
                table.insert(floatingTexts, {x = CHUTE_X, y = CLAW_FLOOR_Y - 50, text = "Got it!", life = 1.5})
                claw.grabbedToy = nil
            end
            claw.state = "RESET"
        end

    elseif claw.state == "RESET" then
        claw.x = claw.x + CLAW_SPEED * dt
        if claw.x >= PLAY_AREA_MIN_X then
            claw.x = PLAY_AREA_MIN_X
            claw.state = "IDLE"
        end
    end
end

function love.keypressed(key)
    if gameState == "GAMEOVER" then
        if key == "r" then
            resetGame()
        end
        return
    end

    if gameState == "PLAYING" then
        -- Drop Claw
        if key == "space" and claw.state == "IDLE" and coins >= 1 then
            coins = coins - 1
            claw.state = "DROP"
            claw.bonked = false
            sfx.playCoinInsert()
            sfx.playClawMove()
        
        -- Convert Inventory to Coins
        elseif key == "c" then
            if #inventory > 0 then
                local totalGained = 0
                for _, toy in ipairs(inventory) do
                    local val = toy.value
                    if val == -1 then val = love.math.random(2, 15) end
                    totalGained = totalGained + val
                end
                coins = coins + totalGained
                inventory = {}
                sfx.playCoinInsert() -- Play sound to indicate cash-in
                
                -- Spawn floating text
                table.insert(floatingTexts, {x = SCREEN_WIDTH - 180, y = 230, text = "+" .. totalGained .. " Coins!", life = 2})
                
                -- Spawn confetti
                for i=1, 60 do
                    table.insert(particles, {
                        x = SCREEN_WIDTH - 110, y = 80,
                        vx = love.math.random(-250, 250),
                        vy = love.math.random(-400, -50),
                        life = love.math.random() * 1.5 + 1,
                        r = love.math.random(), g = love.math.random(), b = love.math.random()
                    })
                end
            end
        end
    end
end

function love.draw()
    -- 1. Background
    gfx.drawBackground(SCREEN_WIDTH, SCREEN_HEIGHT)

    -- 2. Chute Area (Visual indicator for delivery)
    love.graphics.setColor(0.2, 0.2, 0.2, 0.6)
    love.graphics.rectangle("fill", CHUTE_X - 40, CLAW_FLOOR_Y - 20, 80, 40)
    love.graphics.setColor(1, 1, 1, 1)

    -- 3. Toys on the floor
    for _, toy in ipairs(toys) do
        gfx.drawToy(toy.x, toy.y, toy.rarity)
    end
    
    -- 3.5 Obstacles
    for _, obs in ipairs(obstacles) do
        gfx.drawObstacle(obs.x, obs.y, obs.radius)
    end

    -- 4. Claw and Grabbed Toy
    local isOpen = (claw.state == "IDLE" or claw.state == "DROP")
    gfx.drawClaw(claw.x, claw.y, isOpen)
    
    if claw.grabbedToy then
        -- Draw the toy slightly below the claw center
        gfx.drawToy(claw.x, claw.y + 25, claw.grabbedToy.rarity)
    end

    -- 5. UI Elements
    -- Coins
    gfx.drawCoin(30, 30, 15)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.print("x " .. coins, 55, 22)

    -- Inventory Panel
    gfx.drawPanel(SCREEN_WIDTH - 220, 20, 200, 110, "Inventory")
    love.graphics.print("Toys Won: " .. #inventory, SCREEN_WIDTH - 210, 50)
    
    local invValue = 0
    local hasMystery = false
    for _, t in ipairs(inventory) do
        if t.value == -1 then
            hasMystery = true
        else
            invValue = invValue + t.value
        end
    end
    if hasMystery then invValue = invValue .. "+?" end
    love.graphics.print("Total Value: " .. invValue, SCREEN_WIDTH - 210, 75)
    love.graphics.print("[C] Cash In Toys", SCREEN_WIDTH - 210, 100)

    -- Controls Footer
    love.graphics.print("Left/Right: Move Claw  |  Space: Drop Claw (1 Coin)", 20, SCREEN_HEIGHT - 30)

    -- Particles
    for _, p in ipairs(particles) do
        love.graphics.setColor(p.r, p.g, p.b, p.life)
        love.graphics.rectangle("fill", p.x, p.y, 6, 6)
    end
    
    -- Floating Texts
    for _, ft in ipairs(floatingTexts) do
        love.graphics.setColor(1, 0.9, 0.2, math.min(1, ft.life))
        love.graphics.print(ft.text, ft.x, ft.y)
    end
    love.graphics.setColor(1, 1, 1, 1)

    -- 6. Game Over Screen
    if gameState == "GAMEOVER" then
        love.graphics.setColor(0, 0, 0, 0.8)
        love.graphics.rectangle("fill", 0, 0, SCREEN_WIDTH, SCREEN_HEIGHT)
        love.graphics.setColor(1, 1, 1, 1)
        
        love.graphics.setFont(font32)
        love.graphics.printf("GAME OVER", 0, SCREEN_HEIGHT / 2 - 40, SCREEN_WIDTH, "center")
        
        love.graphics.setFont(font16)
        love.graphics.printf("Out of coins and toys!", 0, SCREEN_HEIGHT / 2 + 10, SCREEN_WIDTH, "center")
        love.graphics.printf("Press 'R' to Restart", 0, SCREEN_HEIGHT / 2 + 40, SCREEN_WIDTH, "center")
    end
end