-- ========================================= --
-- 1. SETUP UI & VARIABEL GLOBAL             --
-- ========================================= --
local success, WindUI = pcall(function()
    return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
end)

if not success or not WindUI then
    warn("Gagal memuat WindUI! Pastikan koneksi internet stabil.")
    return
end

local Window = WindUI:CreateWindow({
    Title = "101 Raft Survival", 
    Icon = "box", 
    Folder = "RaftSurvivalScript",
    Size = UDim2.fromOffset(500, 350), 
    Transparent = true,
    Theme = "Dark",
    ToggleKey = Enum.KeyCode.RightControl
})

local MainTab = Window:Tab({ Title = "Auto Farm", Icon = "home" })
local PlayerTab = Window:Tab({ Title = "Player & World", Icon = "user" }) 

getgenv().AutoCollectItems = false
getgenv().AutoCollectFood = false
getgenv().AutoDrop = false
getgenv().AutoSeashells = false

getgenv().NoFog = false
getgenv().AlwaysDay = false
getgenv().NoClip = false
getgenv().Fly = false
getgenv().FlySpeed = 50

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = Workspace.CurrentCamera

local Events = ReplicatedStorage:WaitForChild("Events")
local Gameplay = Events:WaitForChild("Gameplay")
local PickUpEvent = Gameplay:WaitForChild("PickUpCarryable")
local DropEvent = Gameplay:WaitForChild("DropCarryable")

local CarryablesFolder = Workspace:FindFirstChild("_Carryables") or Workspace:FindFirstChild("Carryables")
local DebrisFolder = Workspace:FindFirstChild("_Debris")

-- ========================================= --
-- 2. SISTEM FILTER MAKANAN                  --
-- ========================================= --
local DaftarMakanan = {
    "Mushroom", "Blueberry", "Carrot", "Chicken", "Coconut",
    "Cod", "Fish", "Meat", "Ribs", "Sardine", "Steak", "Tuna",
    "Watermelon", "Cooked", "Water", "Apple"
}

local function CekApakahMakanan(namaBarang)
    local namaKecil = string.lower(namaBarang)
    for _, makanan in pairs(DaftarMakanan) do
        if string.find(namaKecil, string.lower(makanan)) then return true end
    end
    return false
end

-- ========================================= --
-- 3. ISI TAB 1: AUTO FARM                   --
-- ========================================= --
MainTab:Button({
    Title = "Teleport ke Kapal",
    Desc = "Klik untuk kembali ke _Raft secara instan",
    Callback = function()
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        local raftObject = Workspace:FindFirstChild("_Raft") or Workspace:FindFirstChild("Raft")
        
        if hrp and raftObject then
            local raftCFrame = raftObject:IsA("Model") and raftObject.PrimaryPart and raftObject.PrimaryPart.CFrame or raftObject:IsA("BasePart") and raftObject.CFrame
            if not raftCFrame then
                local part = raftObject:FindFirstChildWhichIsA("BasePart", true)
                if part then raftCFrame = part.CFrame end
            end

            if raftCFrame then
                hrp.CFrame = raftCFrame + Vector3.new(0, 4, 0)
                WindUI:Notify({Title = "Teleport", Content = "Berhasil kembali ke kapal!", Duration = 2})
            end
        else
            WindUI:Notify({Title = "Error", Content = "Objek _Raft tidak ditemukan.", Duration = 3})
        end
    end
})

MainTab:Toggle({
    Title = "Auto Collect Seashells (Touch)",
    Default = false,
    Callback = function(Value) getgenv().AutoSeashells = Value end
})

MainTab:Toggle({
    Title = "Auto Collect Materials",
    Default = false,
    Callback = function(Value) getgenv().AutoCollectItems = Value end
})

MainTab:Toggle({
    Title = "Auto Collect Food",
    Default = false,
    Callback = function(Value) getgenv().AutoCollectFood = Value end
})

MainTab:Toggle({
    Title = "Auto Drop Items",
    Default = false,
    Callback = function(Value) getgenv().AutoDrop = Value end
})

-- ========================================= --
-- 4. ISI TAB 2: PLAYER & WORLD              --
-- ========================================= --
PlayerTab:Toggle({
    Title = "No Fog (Hapus Kabut)",
    Desc = "Membuat pandangan menjadi sangat jauh dan jernih.",
    Default = false,
    Callback = function(Value) getgenv().NoFog = Value end
})

PlayerTab:Toggle({
    Title = "Bright Mode (Selalu Terang)",
    Desc = "Meniru perintah 'bright' dari Infinite Yield.",
    Default = false,
    Callback = function(Value) getgenv().AlwaysDay = Value end
})

PlayerTab:Toggle({
    Title = "No Clip (Nembus Tembok)",
    Default = false,
    Callback = function(Value) getgenv().NoClip = Value end
})

PlayerTab:Toggle({
    Title = "Fly (Terbang)",
    Desc = "Kontrol: W,A,S,D | Naik: Spasi | Turun: Left Shift",
    Default = false,
    Callback = function(Value) 
        getgenv().Fly = Value 
        if Value then startFly() else stopFly() end
    end
})

PlayerTab:Slider({
    Title = "Kecepatan Terbang",
    Step = 5,
    Min = 20,
    Max = 200,
    Default = 50,
    Callback = function(Value) getgenv().FlySpeed = Value end
})

-- ========================================= --
-- 5. LOGIKA PLAYER & WORLD (BACKGROUND)     --
-- ========================================= --

-- Loop untuk No Fog & Bright Mode (MENIRU INFINITE YIELD)
task.spawn(function()
    while task.wait(0.5) do
        if getgenv().NoFog then
            Lighting.FogEnd = 1000000
            Lighting.FogStart = 0
            
            for _, obj in pairs(Lighting:GetDescendants()) do
                if obj:IsA("Atmosphere") then
                    obj.Density = 0
                    obj.Haze = 0
                    obj.Glare = 0
                end
            end
        end
        
        if getgenv().AlwaysDay then
            Lighting.Brightness = 2
            Lighting.ClockTime = 14
            Lighting.GlobalShadows = false
            Lighting.Ambient = Color3.fromRGB(255, 255, 255)
            Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
        end
    end
end)

-- Loop untuk No Clip 
RunService.Stepped:Connect(function()
    if getgenv().NoClip then
        local char = LocalPlayer.Character
        if char then
            for _, part in pairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then
                    part.CanCollide = false
                end
            end
        end
    end
end)

-- Sistem Terbang (Fly)
local bodyGyro, bodyVelocity, flyLoop

function startFly()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
    bodyGyro = Instance.new("BodyGyro")
    bodyGyro.P = 9e4
    bodyGyro.maxTorque = Vector3.new(9e9, 9e9, 9e9)
    bodyGyro.cframe = hrp.CFrame
    bodyGyro.Parent = hrp
    
    bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.velocity = Vector3.new(0, 0, 0)
    bodyVelocity.maxForce = Vector3.new(9e9, 9e9, 9e9)
    bodyVelocity.Parent = hrp
    
    flyLoop = RunService.RenderStepped:Connect(function()
        if not getgenv().Fly or not char or not hrp then return end
        
        local moveDir = Vector3.new(0,0,0)
        
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + Camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - Camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - Camera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + Camera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir = moveDir + Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then moveDir = moveDir - Vector3.new(0, 1, 0) end
        
        bodyGyro.cframe = Camera.CFrame
        bodyVelocity.velocity = moveDir * getgenv().FlySpeed
    end)
end

function stopFly()
    if bodyGyro then bodyGyro:Destroy() end
    if bodyVelocity then bodyVelocity:Destroy() end
    if flyLoop then flyLoop:Disconnect() end
end

LocalPlayer.CharacterAdded:Connect(function()
    if getgenv().Fly then
        task.wait(1) 
        startFly()
    end
end)

-- ========================================= --
-- 6. LOGIKA AUTO FARM (BACKGROUND)          --
-- ========================================= --
task.spawn(function()
    while task.wait(0.2) do
        if getgenv().AutoSeashells and DebrisFolder then
            pcall(function()
                local character = LocalPlayer.Character
                local hrp = character and character:FindFirstChild("HumanoidRootPart")
                local islandsFolder = DebrisFolder:FindFirstChild("Islands")
                
                if hrp and islandsFolder then
                    for _, island in pairs(islandsFolder:GetChildren()) do
                        if not getgenv().AutoSeashells then break end
                        local objectsFolder = island:FindFirstChild("Objects")
                        local seashellsFolder = objectsFolder and objectsFolder:FindFirstChild("Seashells")
                        if seashellsFolder then
                            for _, shell in pairs(seashellsFolder:GetChildren()) do
                                if not getgenv().AutoSeashells then break end
                                local shellCFrame = shell:IsA("Model") and shell.PrimaryPart and shell.PrimaryPart.CFrame or shell:IsA("BasePart") and shell.CFrame or shell:FindFirstChildWhichIsA("BasePart", true) and shell:FindFirstChildWhichIsA("BasePart", true).CFrame
                                if shellCFrame and shell.Parent then
                                    hrp.CFrame = shellCFrame
                                    task.wait(0.2) 
                                end
                            end
                        end
                    end
                end
            end)
        end
    end
end)

task.spawn(function()
    while task.wait(0.1) do
        if (getgenv().AutoCollectItems or getgenv().AutoCollectFood) and CarryablesFolder then
            pcall(function()
                local character = LocalPlayer.Character
                local hrp = character and character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    for _, item in pairs(CarryablesFolder:GetChildren()) do
                        if not getgenv().AutoCollectItems and not getgenv().AutoCollectFood then break end 
                        if item then
                            local apakahMakanan = CekApakahMakanan(item.Name)
                            local harusDiambil = false
                            if getgenv().AutoCollectFood and apakahMakanan then harusDiambil = true
                            elseif getgenv().AutoCollectItems and not apakahMakanan then harusDiambil = true end
                            
                            if harusDiambil then
                                local targetCFrame = item:IsA("Model") and item.PrimaryPart and item.PrimaryPart.CFrame or item:IsA("BasePart") and item.CFrame or item:FindFirstChildWhichIsA("BasePart") and item:FindFirstChildWhichIsA("BasePart").CFrame
                                if targetCFrame then
                                    hrp.CFrame = targetCFrame + Vector3.new(0, 2, 0)
                                    task.wait(0.1) 
                                    PickUpEvent:FireServer(item)
                                    task.wait(0.15) 
                                end
                            end
                        end
                    end
                end
            end)
        end
    end
end)

task.spawn(function()
    while task.wait(0.5) do
        if getgenv().AutoDrop then pcall(function() DropEvent:FireServer() end) end
    end
end)

-- ========================================= --
-- 7. UI: FLOATING BUTTON (MOBILE/HP)        --
-- ========================================= --
local CoreGui = game:GetService("CoreGui")
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "WindUI_FloatingToggle"
ScreenGui.Parent = (gethui and gethui()) or CoreGui

local ToggleBtn = Instance.new("ImageButton")
ToggleBtn.Parent = ScreenGui
ToggleBtn.Size = UDim2.new(0, 55, 0, 55)
ToggleBtn.Position = UDim2.new(0, 20, 0, 20)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
ToggleBtn.Image = "rbxassetid://127995701456737" 
ToggleBtn.Draggable = true
ToggleBtn.Active = true

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0.2, 0) 
UICorner.Parent = ToggleBtn

ToggleBtn.MouseButton1Click:Connect(function()
    local VirtualInputManager = game:GetService("VirtualInputManager")
    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.RightControl, false, game)
    task.wait(0.05)
    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.RightControl, false, game)
end)

task.spawn(function()
    local core = (gethui and gethui()) or CoreGui
    local uiTitleObj = nil
    while task.wait(0.2) do
        if not uiTitleObj or not uiTitleObj.Parent then
            for _, obj in pairs(core:GetDescendants()) do
                if obj:IsA("TextLabel") and obj.Text == "101 Raft Survival" then 
                    uiTitleObj = obj
                    break
                end
            end
        end
        local isUIOpen = false
        if uiTitleObj then
            local current = uiTitleObj
            local isVisible = true
            while current and current ~= game do
                if (current:IsA("GuiObject") and not current.Visible) or (current:IsA("ScreenGui") and not current.Enabled) then
                    isVisible = false
                    break
                end
                current = current.Parent
            end
            isUIOpen = isVisible
        end
        ToggleBtn.Visible = not isUIOpen
    end
end)
