-- Sektora Mobile UI
-- Mobile interface for Delta

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local Screen = Instance.new("ScreenGui")
Screen.Name = "SektoraMobile"
Screen.ResetOnSpawn = false
Screen.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Size = UDim2.fromOffset(310, 370)
Main.Position = UDim2.new(0.5, -155, 0.5, -185)
Main.BackgroundColor3 = Color3.fromRGB(20, 23, 31)
Main.BorderSizePixel = 0
Main.Active = true
Main.Parent = Screen

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 12)
Corner.Parent = Main

local Header = Instance.new("TextButton")
Header.Size = UDim2.new(1, 0, 0, 45)
Header.BackgroundColor3 = Color3.fromRGB(32, 75, 135)
Header.Text = "SEKTORA  |  MOBILE"
Header.TextColor3 = Color3.new(1, 1, 1)
Header.TextSize = 16
Header.Font = Enum.Font.GothamBold
Header.Parent = Main

local HeaderCorner = Instance.new("UICorner")
HeaderCorner.CornerRadius = UDim.new(0, 12)
HeaderCorner.Parent = Header

local Minimize = Instance.new("TextButton")
Minimize.Size = UDim2.fromOffset(35, 30)
Minimize.Position = UDim2.new(1, -40, 0, 7)
Minimize.BackgroundColor3 = Color3.fromRGB(20, 40, 70)
Minimize.Text = "—"
Minimize.TextColor3 = Color3.new(1, 1, 1)
Minimize.Parent = Header

local Tabs = {"Фарм", "Сундуки", "Биомы", "Игрок", "Настройки"}

local Content = Instance.new("Frame")
Content.Position = UDim2.fromOffset(10, 55)
Content.Size = UDim2.new(1, -20, 1, -65)
Content.BackgroundTransparency = 1
Content.Parent = Main

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0, 8)
Layout.Parent = Content

local function createButton(name, callback)
    local Button = Instance.new("TextButton")
    Button.Size = UDim2.new(1, 0, 0, 42)
    Button.BackgroundColor3 = Color3.fromRGB(37, 43, 56)
    Button.TextColor3 = Color3.new(1, 1, 1)
    Button.TextSize = 15
    Button.Font = Enum.Font.GothamMedium
    Button.Text = name
    Button.Parent = Content

    local C = Instance.new("UICorner")
    C.CornerRadius = UDim.new(0, 8)
    C.Parent = Button

    Button.MouseButton1Click:Connect(callback)
    return Button
end

local function showTab(tab)
    for _, child in ipairs(Content:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    createButton("← Назад к разделам", function()
        showHome()
    end)

    if tab == "Фарм" then
        createButton("Автофарм: ВЫКЛ", function() end)
        createButton("Сбор камней: ВЫКЛ", function() end)
        createButton("Сбор меди: ВЫКЛ", function() end)

    elseif tab == "Сундуки" then
        createButton("Поиск сундуков: ВЫКЛ", function() end)
        createButton("Уведомления: ВЫКЛ", function() end)

    elseif tab == "Биомы" then
        createButton("Обычный биом", function() end)
        createButton("Снежный биом", function() end)
        createButton("Пустынный биом", function() end)

    elseif tab == "Игрок" then
        createButton("Информация об игроке", function() end)
        createButton("Обновить интерфейс", function()
            Main.Visible = true
        end)

    elseif tab == "Настройки" then
        createButton("Размер: стандартный", function() end)
        createButton("Закрыть меню", function()
            Screen:Destroy()
        end)
    end
end

function showHome()
    for _, child in ipairs(Content:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    for _, tab in ipairs(Tabs) do
        createButton(tab, function()
            showTab(tab)
        end)
    end
end

local minimized = false

Minimize.MouseButton1Click:Connect(function()
    minimized = not minimized
    Content.Visible = not minimized
    Main.Size = minimized
        and UDim2.fromOffset(310, 45)
        or UDim2.fromOffset(310, 370)
    Minimize.Text = minimized and "+" or "—"
end)

-- Touch dragging
local dragging = false
local dragStart
local startPosition

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPosition = Main.Position
    end
end)

UIS.InputChanged:Connect(function(input)
    if dragging and (
        input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseMovement
    ) then
        local delta = input.Position - dragStart
        Main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

showHome()

print("Sektora Mobile UI loaded!")
