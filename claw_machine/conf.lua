-- conf.lua
function love.conf(t)
    t.window.width = 800
    t.window.height = 600
    t.window.title = "2D Claw Machine"
    t.window.vsync = 1
    t.console = true -- Useful for debugging
end