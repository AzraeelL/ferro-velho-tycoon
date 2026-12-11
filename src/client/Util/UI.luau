--!strict
-- Kit de UI: botões "3D", painéis, rótulos com contorno. Segue docs/design/03-arte-cores.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Cores = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Cores"))
local Sfx =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("Sfx"))
local P = Cores.Paleta

local UI = {}
UI.P = P
UI.Fontes = Cores.Fontes

local screen: ScreenGui? = nil

function UI.screen(): ScreenGui
	if screen then
		return screen
	end
	local sg = Instance.new("ScreenGui")
	sg.Name = "FerroVelhoUI"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = false
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	sg.Parent = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")
	screen = sg
	return sg
end

function UI.isMobile(): boolean
	local cam = workspace.CurrentCamera
	return cam ~= nil and cam.ViewportSize.X < 900
end

function UI.corner(parent: Instance, radius: UDim?)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius or UDim.new(0, 12)
	c.Parent = parent
end

function UI.stroke(parent: Instance, color: Color3?, thickness: number?, border: boolean?)
	local s = Instance.new("UIStroke")
	s.Color = color or P.AzulNoite
	s.Thickness = thickness or 3
	s.ApplyStrokeMode = if border
		then Enum.ApplyStrokeMode.Border
		else Enum.ApplyStrokeMode.Contextual
	s.Parent = parent
	return s
end

function UI.label(
	parent: Instance,
	text: string,
	size: UDim2,
	font: Enum.Font?,
	color: Color3?
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Font = font or Cores.Fontes.Texto
	l.Text = text
	l.TextColor3 = color or P.BrancoGelo
	l.TextScaled = true
	l.RichText = true
	local c = Instance.new("UITextSizeConstraint")
	c.MinTextSize = 12
	c.MaxTextSize = 40
	c.Parent = l
	UI.stroke(l, P.AzulNoite, 2)
	l.Parent = parent
	return l
end

local function darker(c: Color3): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, s, v * 0.7)
end

export type Button = {
	frame: Frame,
	button: TextButton,
	setColor: (Color3) -> (),
	setText: (string) -> (),
}

-- Botão com sombra embaixo que "afunda" ao apertar
function UI.button(
	parent: Instance,
	text: string,
	size: UDim2,
	color: Color3,
	onClick: () -> ()
): Button
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = size
	local min = Instance.new("UISizeConstraint")
	min.MinSize = Vector2.new(56, 44)
	min.Parent = holder

	local shadow = Instance.new("Frame")
	shadow.Name = "Sombra"
	shadow.Size = UDim2.new(1, 0, 1, -4)
	shadow.Position = UDim2.fromOffset(0, 4)
	shadow.BackgroundColor3 = darker(color)
	shadow.BorderSizePixel = 0
	UI.corner(shadow, UDim.new(0.25, 0))
	shadow.Parent = holder

	local btn = Instance.new("TextButton")
	btn.Name = "Botao"
	btn.Size = UDim2.new(1, 0, 1, -4)
	btn.BackgroundColor3 = color
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Font = Cores.Fontes.Botao
	btn.Text = text
	btn.TextColor3 = P.BrancoGelo
	btn.TextScaled = true
	local tc = Instance.new("UITextSizeConstraint")
	tc.MinTextSize = 12
	tc.MaxTextSize = 30
	tc.Parent = btn
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = btn
	UI.corner(btn, UDim.new(0.25, 0))
	UI.stroke(btn, P.AzulNoite, 2)
	local border = UI.stroke(btn, darker(color), 2, true)
	btn.Parent = holder

	-- "juice": cresce um pouco no hover, afunda ao apertar, clique com som
	local hoverScale = Instance.new("UIScale")
	hoverScale.Parent = holder
	local hoverInfo = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	btn.MouseEnter:Connect(function()
		TweenService:Create(hoverScale, hoverInfo, { Scale = 1.05 }):Play()
	end)
	btn.MouseButton1Down:Connect(function()
		btn.Position = UDim2.fromOffset(0, 4)
		TweenService:Create(hoverScale, hoverInfo, { Scale = 0.96 }):Play()
	end)
	btn.MouseButton1Up:Connect(function()
		btn.Position = UDim2.fromOffset(0, 0)
	end)
	btn.MouseLeave:Connect(function()
		btn.Position = UDim2.fromOffset(0, 0)
		TweenService:Create(hoverScale, hoverInfo, { Scale = 1 }):Play()
	end)
	btn.Activated:Connect(function()
		Sfx.play("click", nil, 0.06)
		btn.Position = UDim2.fromOffset(0, 0)
		hoverScale.Scale = 0.94
		TweenService:Create(
			hoverScale,
			TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		):Play()
		onClick()
	end)
	holder.Parent = parent

	return {
		frame = holder,
		button = btn,
		setColor = function(c: Color3)
			btn.BackgroundColor3 = c
			shadow.BackgroundColor3 = darker(c)
			border.Color = darker(c)
		end,
		setText = function(t: string)
			btn.Text = t
		end,
	}
end

export type Panel = { root: Frame, body: ScrollingFrame, title: TextLabel, close: () -> () }

-- Painel central (80% da tela no celular) com título e botão X
function UI.panel(name: string, title: string, accent: Color3, onClose: () -> ()): Panel
	local root = Instance.new("Frame")
	root.Name = name
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = if UI.isMobile() then UDim2.fromScale(0.86, 0.8) else UDim2.fromScale(0.6, 0.7)
	root.BackgroundColor3 = P.AzulNoite
	root.BackgroundTransparency = 0.05
	root.Visible = false
	UI.corner(root)
	UI.stroke(root, accent, 4, true)

	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 56)
	header.BackgroundColor3 = accent
	header.BorderSizePixel = 0
	UI.corner(header)
	header.Parent = root
	local t = UI.label(header, title, UDim2.new(1, -80, 1, -10), Cores.Fontes.Titulo)
	t.Position = UDim2.fromOffset(16, 5)
	t.TextXAlignment = Enum.TextXAlignment.Left

	local closeBtn = UI.button(header, "X", UDim2.fromOffset(56, 56), P.VermelhoPerigo, onClose)
	closeBtn.frame.AnchorPoint = Vector2.new(1, 0)
	closeBtn.frame.Position = UDim2.new(1, 4, 0, -4)

	local body = Instance.new("ScrollingFrame")
	body.Name = "Corpo"
	body.Position = UDim2.fromOffset(12, 66)
	body.Size = UDim2.new(1, -24, 1, -78)
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.ScrollBarThickness = 8
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.CanvasSize = UDim2.new()
	body.Parent = root

	root.Parent = UI.screen()
	return { root = root, body = body, title = t, close = onClose }
end

function UI.grid(parent: Instance, cell: UDim2, padding: number?): UIGridLayout
	local g = Instance.new("UIGridLayout")
	g.CellSize = cell
	g.CellPadding = UDim2.fromOffset(padding or 8, padding or 8)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = parent
	return g
end

function UI.list(parent: Instance, padding: number?, horizontal: boolean?): UIListLayout
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, padding or 8)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.FillDirection = if horizontal
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	l.Parent = parent
	return l
end

function UI.card(parent: Instance, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = color or Color3.fromRGB(40, 58, 96)
	f.BorderSizePixel = 0
	UI.corner(f, UDim.new(0, 10))
	f.Parent = parent
	return f
end

function UI.pop(gui: GuiObject)
	local scale = gui:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = gui
	scale.Scale = 0.85
	TweenService:Create(
		scale,
		TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
end

function UI.clear(container: Instance)
	for _, c in container:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

return UI
