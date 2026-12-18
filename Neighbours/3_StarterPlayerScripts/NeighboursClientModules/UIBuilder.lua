--!strict
-- NEIGHBOURS // UIBuilder
-- ModuleScript inside the "NeighboursClient" LocalScript (StarterPlayerScripts)
-- Dark urban theme + widget factory used by every menu, plus the notification system.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Config = require(Shared:WaitForChild("Config"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))

local UIBuilder = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local root: ScreenGui? = nil

-- ================================================================ low-level helpers

function UIBuilder.create(className: string, props: {[string]: any}, parent: Instance?): Instance
	local inst = Instance.new(className)
	for key, value in pairs(props) do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	if parent then
		inst.Parent = parent
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function UIBuilder.corner(parent: Instance, radius: number?)
	return UIBuilder.create("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, parent)
end

function UIBuilder.stroke(parent: Instance, color: Color3?, thickness: number?)
	return UIBuilder.create("UIStroke", {
		Color = color or Color3.fromRGB(60, 60, 70),
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

function UIBuilder.label(props: {[string]: any}, parent: Instance?): TextLabel
	local defaults: {[string]: any} = {
		BackgroundTransparency = 1,
		Font = Config.Theme.FontLight,
		TextColor3 = Config.Theme.Text,
		TextSize = 15,
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in pairs(props) do
		defaults[key] = value
	end
	return UIBuilder.create("TextLabel", defaults, parent) :: TextLabel
end

function UIBuilder.button(props: {[string]: any}, parent: Instance?): TextButton
	local defaults: {[string]: any} = {
		BackgroundColor3 = Config.Theme.PanelLight,
		Font = Config.Theme.Font,
		TextColor3 = Config.Theme.Text,
		TextSize = 14,
		Text = "Button",
		AutoButtonColor = true,
		BorderSizePixel = 0,
	}
	for key, value in pairs(props) do
		defaults[key] = value
	end
	local button = UIBuilder.create("TextButton", defaults, parent) :: TextButton
	UIBuilder.corner(button, 6)
	return button
end

function UIBuilder.panel(props: {[string]: any}, parent: Instance?): Frame
	local defaults: {[string]: any} = {
		BackgroundColor3 = Config.Theme.Panel,
		BorderSizePixel = 0,
	}
	for key, value in pairs(props) do
		defaults[key] = value
	end
	local frame = UIBuilder.create("Frame", defaults, parent) :: Frame
	UIBuilder.corner(frame, 10)
	return frame
end

function UIBuilder.scrollingFrame(props: {[string]: any}, parent: Instance?): ScrollingFrame
	local defaults: {[string]: any} = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Config.Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}
	for key, value in pairs(props) do
		defaults[key] = value
	end
	local frame = UIBuilder.create("ScrollingFrame", defaults, parent) :: ScrollingFrame
	UIBuilder.create("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, frame)
	return frame
end

function UIBuilder.getRoot(): ScreenGui
	if root and root.Parent then
		return root
	end
	root = UIBuilder.create("ScreenGui", {
		Name = "NeighboursUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
	}, playerGui) :: ScreenGui
	return root
end

-- ================================================================ feedback

function UIBuilder.playSound(soundName: string)
	local id = (SoundIds :: any)[soundName]
	if not id then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = 0.5
	sound.Parent = SoundService
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	task.delay(4, function()
		sound:Destroy()
	end)
end

local function notifyInternal(message: string, kind: string)
	UIBuilder.playSound(kind == "error" and "Error" or "Notify")
	local gui = UIBuilder.getRoot()
	local container = gui:FindFirstChild("Notifications")
	if not container then
		container = UIBuilder.create("Frame", {
			Name = "Notifications",
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 360, 0, 400),
			Position = UDim2.new(0.5, -180, 0, 60),
			Parent = gui,
		})
		UIBuilder.create("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		}, container)
	end

	local color = Config.Theme.Accent
	if kind == "error" then
		color = Config.Theme.Danger
	elseif kind == "success" then
		color = Config.Theme.Success
	end

	local toast = UIBuilder.panel({
		Name = "Toast",
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = Config.Theme.Panel,
		BackgroundTransparency = 0.1,
	}, container)
	local bar = UIBuilder.create("Frame", {
		Name = "Bar",
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 4, 1, 0),
		Parent = toast,
	})
	UIBuilder.corner(bar, 2)
	UIBuilder.label({
		Size = UDim2.new(1, -20, 1, 0),
		Position = UDim2.new(0, 14, 0, 0),
		Text = message,
		TextSize = 14,
		Font = Config.Theme.Font,
		TextWrapped = true,
	}, toast)

	task.delay(3.2, function()
		if toast.Parent then
			TweenService:Create(toast, TweenInfo.new(0.3), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			task.wait(0.35)
			toast:Destroy()
		end
	end)
end

function UIBuilder.notify(message: string, kind: string?)
	task.spawn(notifyInternal, message, kind or "info")
end

return UIBuilder
