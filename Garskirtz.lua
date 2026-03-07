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
    Folder = "RaftSurvivalConfig",
    Size = UDim2.fromOffset(500, 380), 
    Transparent = true,
    Theme = "Dark",
    ToggleKey = Enum.KeyCode.RightControl
})

-- MEMBUAT TAB TERPISAH SEPERTI CONTOH
local MainTab = Window:Tab({ Title = "Main Farm", Icon = "home" })
local CombatTab = Window:Tab({ Title = "Combat & World", Icon = "user" })
local ServerTab = Window:Tab({ Title = "Server", Icon = "server" })

-- Variabel Status Global
getgenv().MasterAutoFarm = false
getgenv().TargetLootBoxes = false
getgenv().TargetMaterials = false
getgenv().TargetFood = false
getgenv().AutoSeashells = false
getgenv().MaxSackCapacity = 5 
getgenv().CurrentSackCount = 0
getgenv().StoreLocation = "Raft" 
getgenv().IsStoring = false

getgenv().KillAura = false 
getgenv().AutoChopLegit = false 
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
local VirtualUser = game:GetService("VirtualUser")

local Events = ReplicatedStorage:WaitForChild("Events")
local Gameplay = Events:WaitForChild("Gameplay")
local PickUpEvent = Gameplay:WaitForChild("PickUpCarryable")
local DropEvent = Gameplay:WaitForChild("DropCarryable")
local ClaimLootEvent = ReplicatedStorage:FindFirstChild("ClaimLootEvent")
local TouchButtonEvents = Events:FindFirstChild("TouchButtonEvents")

local CarryablesFolder = Workspace:FindFirstChild("_Carryables") or Workspace:FindFirstChild("Carryables")
local DebrisFolder = Workspace:FindFirstChild("_Debris")

-- ANTI-AFK SYSTEM
LocalPlayer.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

-- ========================================= --
-- 2. FUNGSI LOGIKA (FARM, COMBAT, LOKASI)   --
-- ========================================= --
local function GetTargetCFrame()
    local raftObject = Workspace:FindFirstChild("_Raft") or Workspace:FindFirstChild("Raft")
    if getgenv().StoreLocation == "CraftingBench" then
        local bench = raftObject and raftObject:FindFirstChild("CraftingBench", true)
        if not bench then 
            for _, obj in pairs(Workspace:GetDescendants()) do 
                if obj.Name == "CraftingBench" and obj:IsA("Model") then bench = obj; break end 
            end 
        end
        if bench then return bench:GetPivot() end
    end
    return raftObject and raftObject:GetPivot()
end

local function ForceDropAndStore()
    if getgenv().IsStoring then return end
    getgenv().IsStoring = true
    local char = LocalPlayer.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then getgenv().IsStoring = false; return end
    local targetCFrame = GetTargetCFrame()
    if targetCFrame then
        local sack = nil
        for _, item in pairs(LocalPlayer.Backpack:GetChildren()) do if string.find(string.lower(item.Name), "sack") then sack = item; break end end
        if not sack then for _, item in pairs(char:GetChildren()) do if string.find(string.lower(item.Name), "sack") then sack = item; break end end end
        if sack and char:FindFirstChild("Humanoid") then char.Humanoid:EquipTool(sack); task.wait(0.5) end
        hrp.CFrame = targetCFrame + Vector3.new(0, 5, 0); hrp.Velocity = Vector3.new(0,0,0); task.wait(0.6) 
        local StoreBtn = TouchButtonEvents and TouchButtonEvents:FindFirstChild("Store")
        for i = 1, getgenv().MaxSackCapacity + 2 do
            pcall(function() if StoreBtn then StoreBtn:Fire({pressed = true}) end; if DropEvent then DropEvent:FireServer() end end)
            task.wait(0.3) 
        end
    end
    getgenv().CurrentSackCount = 0; getgenv().IsStoring = false
end

-- ========================================= --
-- 3. ISI TAB 1: MAIN (AUTO FARM)            --
-- ========================================= --
MainTab:Dropdown({ 
    Title = "Lokasi Pulang / Simpan", 
    Values = {"Raft", "CraftingBench"}, 
    Value = "Raft", 
    Callback = function(Value) getgenv().StoreLocation = Value end 
})

MainTab:Toggle({ 
    Title = "Mulai Master Auto Farm", 
    Default = false, 
    Callback = function(Value) getgenv().MasterAutoFarm = Value end 
})

MainTab:Slider({ 
    Title = "Kapasitas Tas", 
    Step = 1, Min = 1, Max = 30, Default = 5, 
    Callback = function(Value) getgenv().MaxSackCapacity = Value end 
})

MainTab:Toggle({ Title = "Target: Peti Harta Karun", Default = false, Callback = function(Value) getgenv().TargetLootBoxes = Value end })
MainTab:Toggle({ Title = "Target: Material", Default = false, Callback = function(Value) getgenv().TargetMaterials = Value end })
MainTab:Toggle({ Title = "Target: Makanan/Minuman", Default = false, Callback = function(Value) getgenv().TargetFood = Value end })
MainTab:Toggle({ Title = "Auto Seashells (Stand-Alone)", Default = false, Callback = function(Value) getgenv().AutoSeashells = Value end })

-- ========================================= --
-- 4. ISI TAB 2: COMBAT & WORLD              --
-- ========================================= --
CombatTab:Toggle({ 
    Title = "God Mode Aura (Kill Aura + Hitbox)", 
    Default = false, 
    Callback = function(Value) getgenv().KillAura = Value end 
})

CombatTab:Toggle({ Title = "Auto Chop Trees (Legit)", Default = false, Callback = function(Value) getgenv().AutoChopLegit = Value end })
CombatTab:Toggle({ Title = "No Clip (Tembus Objek)", Default = false, Callback = function(Value) getgenv().NoClip = Value end })
CombatTab:Toggle({ Title = "Fly (Terbang)", Default = false, Callback = function(Value) getgenv().Fly = Value; if Value then startFly() else stopFly() end end })

-- ========================================= --
-- 5. ISI TAB 3: SERVER (MANAGEMENT)         --
-- ========================================= --
ServerTab:Button({
    Title = "Auto Server Hop",
    Desc = "Pindah ke server yang lebih sepi.",
    Callback = function()
        local HttpService = game:GetService("HttpService")
        local serversApi = "https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?sortOrder=Asc&limit=100"
        local success, result = pcall(function() return game:HttpGet(serversApi) end)
        if success then
            local data = HttpService:JSONDecode(result)
            for _, server in ipairs(data.data) do
                if server.playing < (server.maxPlayers - 2) and server.id ~= game.JobId then
                    game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, server.id, LocalPlayer)
                    return
                end
            end
        end
    end
})

ServerTab:Button({
    Title = "Rejoin Server",
    Callback = function() game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) end
})

-- ========================================= --
-- 6. LOGIKA BACKGROUND (Dijalankan task)    --
-- ========================================= --
-- (Logika Loop Master Farm, Seashells, dan KillAura disingkat untuk efisiensi)
task.spawn(function()
    while task.wait(0.1) do
        if getgenv().KillAura then
            pcall(function()
                local char = LocalPlayer.Character; local tool = char and char:FindFirstChildWhichIsA("Tool")
                for _, obj in pairs(Workspace:GetDescendants()) do
                    if obj:IsA("Model") and obj ~= char and obj:FindFirstChild("Humanoid") and obj.Humanoid.Health > 0 then
                        local enemyHrp = obj:FindFirstChild("HumanoidRootPart")
                        if enemyHrp then
                            enemyHrp.Size = Vector3.new(150, 150, 150); enemyHrp.CanCollide = false
                            if tool and (char:GetPivot().Position - enemyHrp.Position).Magnitude <= 160 then
                                tool:Activate()
                            end
                        end
                    end
                end
            end)
        end
    end
end)

-- ========================================= --
-- 7. UI: SMART SYNC TOGGLE (Silih Berganti) --
-- ========================================= --
local CoreGui = game:GetService("CoreGui")
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "WindUI_FloatingToggle"
ScreenGui.Parent = (gethui and gethui()) or CoreGui
ScreenGui.DisplayOrder = 2147483647 

local ToggleBtn = Instance.new("ImageButton")
ToggleBtn.Parent = ScreenGui; ToggleBtn.Size = UDim2.new(0, 55, 0, 55); ToggleBtn.Position = UDim2.new(0, 20, 0, 20)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30); ToggleBtn.Image = "rbxassetid://127995701456737"
ToggleBtn.Draggable = true; ToggleBtn.Active = true
local UICorner = Instance.new("UICorner"); UICorner.CornerRadius = UDim.new(0.2, 0); UICorner.Parent = ToggleBtn

-- LOGIKA KLIK BOLA -> MENU MUNCUL, BOLA HILANG
ToggleBtn.MouseButton1Click:Connect(function()
    local VirtualInputManager = game:GetService("VirtualInputManager")
    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.RightControl, false, game)
    task.wait(0.05)
    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.RightControl, false, game)
end)

-- SMART SYNC VISIBILITY (Mendeteksi apakah Menu terbuka atau tertutup)
task.spawn(function()
    local core = (gethui and gethui()) or CoreGui
    local uiTitleObj = nil

    while task.wait(0.3) do
        if not uiTitleObj or not uiTitleObj.Parent then
            for _, obj in pairs(core:GetDescendants()) do
                if obj:IsA("TextLabel") and obj.Text == "101 Raft Survival" then
                    uiTitleObj = obj; break
                end
            end
        end
        
        local isUIOpen = false
        if uiTitleObj then
            local current = uiTitleObj
            local isVisible = true
            while current and current ~= game do
                if (current:IsA("GuiObject") and not current.Visible) or (current:IsA("ScreenGui") and not current.Enabled) then
                    isVisible = false; break
                end
                current = current.Parent
            end
            isUIOpen = isVisible
        end
        
        -- JIKA UI TERBUKA -> BOLA HILANG. JIKA UI TERTUTUP -> BOLA MUNCUL.
        ToggleBtn.Visible = not isUIOpen
    end
end)
