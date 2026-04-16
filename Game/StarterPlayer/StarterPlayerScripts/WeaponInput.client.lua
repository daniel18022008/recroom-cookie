--!strict
-- ScriptType: LocalScript

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("GameRemotes")
local fireWeapon = remotes:WaitForChild("FireWeapon") :: RemoteEvent

local equippedTool: Tool? = nil

local function getMuzzleWorldPosition(tool: Tool): Vector3
	local handle = tool:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		return (player.Character and player.Character:GetPivot().Position) or Vector3.zero
	end
	local muzzle = handle:FindFirstChild("Muzzle")
	if muzzle and muzzle:IsA("Attachment") then
		return muzzle.WorldPosition
	end
	return handle.Position
end

local function fireTowardMouse(tool: Tool)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local mousePos = UserInputService:GetMouseLocation()
	local unitRay = camera:ViewportPointToRay(mousePos.X, mousePos.Y)
	local origin = getMuzzleWorldPosition(tool)
	local dir = (unitRay.Origin + unitRay.Direction * 500 - origin)
	fireWeapon:FireServer(origin, dir)
end

local function hookTool(tool: Tool)
	tool.Equipped:Connect(function()
		equippedTool = tool
	end)
	tool.Unequipped:Connect(function()
		if equippedTool == tool then
			equippedTool = nil
		end
	end)
	tool.Activated:Connect(function()
		if equippedTool ~= tool then
			return
		end
		fireTowardMouse(tool)
	end)
end

local function monitorCharacter(character: Model)
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Tool") then
			hookTool(child)
		end
	end
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			hookTool(child)
		end
	end)
end

if player.Character then
	monitorCharacter(player.Character)
end
player.CharacterAdded:Connect(monitorCharacter)
