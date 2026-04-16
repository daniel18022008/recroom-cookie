-- Script (Workspace/CookieSpin)

local arena = workspace:WaitForChild("GameArena")
local cookie = arena:WaitForChild("CookieClicker")

while true do
	cookie.CFrame *= CFrame.Angles(0, math.rad(0.8), 0)
	task.wait(0.02)
end
