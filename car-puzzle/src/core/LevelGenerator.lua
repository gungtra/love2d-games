local LevelGenerator = {}

-- BFS to find shortest path
local function solve(grid, startX, startY, barricades)
    local queue = {{x=startX, y=startY, moves=0, mask=0, path={}}}
    local visited = {}
    visited[startX .. "," .. startY .. ",0"] = true
    
    local head = 1
    while head <= #queue do
        local curr = queue[head]
        head = head + 1
        
        local dirs = {{0, -1, 3}, {0, 1, 1}, {-1, 0, 2}, {1, 0, 0}}
        for _, d in ipairs(dirs) do
            local cx, cy = curr.x, curr.y
            local hitGoal = false
            local newMask = curr.mask
            
            while true do
                local nx, ny = cx + d[1], cy + d[2]
                if nx < 1 or nx > #grid[1] or ny < 1 or ny > #grid then break end
                local tile = grid[ny][nx]
                
                if tile == 1 or tile == 3 or tile == 4 then break end
                
                if tile == 5 then
                    -- Check if this barricade is already broken in our current state
                    local bId = barricades[ny .. "," .. nx]
                    local isBroken = (math.floor(newMask / (2^bId)) % 2) == 1
                    
                    if not isBroken then
                        -- We hit an unbroken barricade. We stop here, and the barricade breaks.
                        newMask = newMask + (2^bId)
                        break
                    end
                    -- If it is broken, we just slide through it (treat as 0)
                end
                
                -- Treat repair kits (6) and wrenches (7) as empty space for pathfinding
                if tile == 6 or tile == 7 then
                    -- Just slide through
                end
                
                cx, cy = nx, ny
                if tile == 2 then hitGoal = true break end
            end
            
            if hitGoal then
                local finalPath = {}
                for _, p in ipairs(curr.path) do table.insert(finalPath, p) end
                table.insert(finalPath, {dx=d[1], dy=d[2], facing=d[3]})
                return curr.moves + 1, finalPath
            end
            
            if cx ~= curr.x or cy ~= curr.y or newMask ~= curr.mask then
                local key = cx .. "," .. cy .. "," .. newMask
                if not visited[key] then
                    visited[key] = true
                    local newPath = {}
                    for _, p in ipairs(curr.path) do table.insert(newPath, p) end
                    table.insert(newPath, {dx=d[1], dy=d[2], facing=d[3]})
                    table.insert(queue, {x=cx, y=cy, moves=curr.moves+1, mask=newMask, path=newPath})
                end
            end
        end
    end
    return -1, nil -- Unsolvable
end

function LevelGenerator.generate(levelId)
    local width, height = 12, 7
    local minMoves = math.min(3 + math.floor(levelId / 2), 8) -- Gets harder
    
    while true do
        local grid = {}
        local barricades = {}
        local bCount = 0
        
        for y = 1, height do
            grid[y] = {}
            for x = 1, width do
                if y == 1 or y == height or x == 1 or x == width then
                    grid[y][x] = 1 -- Edges are trees
                else
                    -- 25% chance of obstacle
                    if math.random() < 0.25 then
                        -- Randomly choose tree(1), island(3), parked car(4), or barricade(5)
                        local obs = {1, 3, 4, 5}
                        local choice = obs[math.random(1, 4)]
                        
                        -- Cap barricades to 5 to keep BFS fast
                        if choice == 5 then
                            if bCount < 5 then
                                grid[y][x] = 5
                                barricades[y .. "," .. x] = bCount
                                bCount = bCount + 1
                            else
                                grid[y][x] = 1 -- Fallback to tree
                            end
                        else
                            grid[y][x] = choice
                        end
                    else
                        grid[y][x] = 0
                    end
                end
            end
        end
        
        -- Place Start
        local startX, startY
        repeat
            startX = math.random(2, width - 1)
            startY = math.random(2, height - 1)
        until grid[startY][startX] == 0
        
        -- Place Goal
        local goalX, goalY
        repeat
            goalX = math.random(2, width - 1)
            goalY = math.random(2, height - 1)
        until grid[goalY][goalX] == 0 and (goalX ~= startX or goalY ~= startY)
        
        grid[goalY][goalX] = 2
        
        -- Place Repair Kit (50% chance)
        if math.random() < 0.5 then
            local rx, ry
            local attempts = 0
            repeat
                rx = math.random(2, width - 1)
                ry = math.random(2, height - 1)
                attempts = attempts + 1
            until (grid[ry][rx] == 0 and (rx ~= startX or ry ~= startY)) or attempts > 50
            if attempts <= 50 then
                grid[ry][rx] = 6
            end
        end
        
        -- Test if solvable
        local moves, solutionPath = solve(grid, startX, startY, barricades)
        
        if moves >= minMoves then
            return {
                id = levelId,
                name = "Procedural Zone " .. levelId,
                parMoves = moves,
                playerStart = { x = startX, y = startY, facing = 0 },
                grid = grid,
                solution = solutionPath
            }
        end
    end
end

return LevelGenerator
