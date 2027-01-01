-- 基础服务定义
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer

local function GetCamera()
    return Workspace.CurrentCamera
end

-- 安全加载 UI 库
loadstring(game:HttpGet("https://raw.githubusercontent.com/deividcomsono/Obsidian/main/Library.lua"))()
local Library
do
    local ok, src = pcall(function()
        return game:HttpGet(UI_Library_URL)
    end)
    if not ok or type(src) ~= "string" or src == "" then
        warn("[力量传奇] WindUI 下载失败")
        return
    end
    local ok2, res = pcall(function()
        return loadstring(src)()
    end)
    if not ok2 or not res then
        warn("[力量传奇] WindUI 加载失败: " .. tostring(res))
        return
    end
    Library = res
end

-- 创建窗口（无背景图、无蓝边框）
local Window = Library:CreateWindow({
    ["Folder"] = "MyTestHub",
    ["Title"] = "力量传奇",
    ["Author"] = "作者：无解",
    ["Icon"] = "rbxassetid://7734068321",
    HideSearchBar = false,
    User = {
        Enabled = true,
        Anonymous = false,
        Callback = function()
            local player = game.Players.LocalPlayer
            print("用户名: " .. player.Name)
            print("显示名: " .. player.DisplayName)
            print("用户ID: " .. player.UserId)
        end
    }
})

local function FindMainContainer()
    local container = nil
    if Window and Window.UIElements then
        container = Window.UIElements.Main or Window.UIElements.MainContainer
    end
    if not container then
        local root = game:GetService("CoreGui")
        local folder = root:FindFirstChild("MyTestHub") or root
        for _, v in ipairs(folder:GetDescendants()) do
            if v:IsA("Frame") and (v.Name == "Main" or v.Name == "MainFrame" or v.Name == "Window") then
                container = v
                break
            end
        end
    end
    return container
end

local function Notify(text, duration)
    local ok = pcall(function()
        Window:Notify({
            Title = "提示",
            Content = text,
            Duration = duration or 2
        })
    end)
    if not ok then
        print("[力量传奇] " .. tostring(text))
    end
end

-------------------------------------------------------------------------
-- 左侧栏 Tab
-------------------------------------------------------------------------
local Tab_Function = Window:Tab({ ["Locked"] = false, ["Title"] = " 功能" })
local Tab_Teleport = Window:Tab({ ["Locked"] = false, ["Title"] = " 传送" })
local Tab_Collect  = Window:Tab({ ["Locked"] = false, ["Title"] = " 收集" })

-- ============================================================
-- 力量传奇核心逻辑
-- ============================================================
do
    local rEvents = ReplicatedStorage:FindFirstChild("rEvents")
    local function getRemote(name)
        if not rEvents or not rEvents.Parent then
            rEvents = ReplicatedStorage:FindFirstChild("rEvents")
        end
        if not rEvents then return nil end
        return rEvents:FindFirstChild(name)
    end

    local function getCharacter()
        local char = LocalPlayer.Character
        return char,
            char and char:FindFirstChild("HumanoidRootPart"),
            char and char:FindFirstChildOfClass("Humanoid")
    end

    local function getMuscleEvent()
        local ev = LocalPlayer:FindFirstChild("muscleEvent")
        if not ev then
            local ok, res = pcall(function()
                return LocalPlayer:WaitForChild("muscleEvent", 5)
            end)
            if ok then ev = res end
        end
        return ev
    end

    local function fireMuscleRep()
        local ev = getMuscleEvent()
        if ev then
            pcall(function() ev:FireServer("rep") end)
        end
    end

    -- 共享高空训练平台，避免每次开关都新建一堆 Part
    local trainPlatform = nil
    local function getTrainPlatform()
        if trainPlatform and trainPlatform.Parent then
            return trainPlatform
        end
        local existing = Workspace:FindFirstChild("MuscleTrainPlatform")
        if existing and existing:IsA("BasePart") then
            trainPlatform = existing
            return existing
        end
        local part = Instance.new("Part")
        part.Name = "MuscleTrainPlatform"
        part.Size = Vector3.new(500, 20, 530.1)
        part.Position = Vector3.new(0, 100000, 133.15)
        part.CanCollide = true
        part.Anchored = true
        part.Parent = Workspace
        trainPlatform = part
        return part
    end

    -- 通用训练循环（举哑铃 / 俯卧撑 / 仰卧起坐 / 倒立）
    local function startTraining(toggleKey, toolName)
        getgenv()[toggleKey] = true
        task.spawn(function()
            while getgenv()[toggleKey] do
                local char, root, hum = getCharacter()
                if char and root and hum then
                    local platform = getTrainPlatform()
                    root.CFrame = platform.CFrame + Vector3.new(0, 50, 0)

                    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
                    if backpack then
                        for _, v in ipairs(backpack:GetChildren()) do
                            if v:IsA("Tool") and v.Name == toolName then
                                pcall(function() hum:EquipTool(v) end)
                                break
                            end
                        end
                    end

                    -- 角色里已有的同名工具也确保装备
                    for _, h in ipairs(char:GetChildren()) do
                        if h:IsA("Tool") and h.Name == toolName then
                            break
                        end
                    end

                    fireMuscleRep()
                end
                task.wait()
            end
        end)
    end

    -- 自动比赛
    Tab_Function:Toggle({
        ["Title"] = "自动比赛开关",
        ["Callback"] = function(Enabled)
            getgenv().AutoBrawl = Enabled
            if not Enabled then return end

            task.spawn(function()
                while getgenv().AutoBrawl do
                    local brawlEvent = getRemote("brawlEvent")
                    if brawlEvent then
                        pcall(function()
                            brawlEvent:FireServer("joinBrawl")
                        end)
                    end
                    task.wait(2)
                end
            end)
        end
    })

    -- 自动举哑铃
    Tab_Function:Toggle({
        ["Title"] = "自动举哑铃",
        ["Callback"] = function(Enabled)
            if Enabled then
                startTraining("AutoWeight", "Weight")
            else
                getgenv().AutoWeight = false
            end
        end
    })

    -- 自动俯卧撑
    Tab_Function:Toggle({
        ["Title"] = "自动俯卧撑",
        ["Callback"] = function(Enabled)
            if Enabled then
                startTraining("AutoPushups", "Pushups")
            else
                getgenv().AutoPushups = false
            end
        end
    })

    -- 自动仰卧起坐
    Tab_Function:Toggle({
        ["Title"] = "自动仰卧起坐",
        ["Callback"] = function(Enabled)
            if Enabled then
                startTraining("AutoSitups", "Situps")
            else
                getgenv().AutoSitups = false
            end
        end
    })

    -- 自动倒立身体
    Tab_Function:Toggle({
        ["Title"] = "自动倒立身体",
        ["Callback"] = function(Enabled)
            if Enabled then
                startTraining("AutoHandstands", "Handstands")
            else
                getgenv().AutoHandstands = false
            end
        end
    })

    -- 自动锻炼（循环切换四种训练工具，NumberValue 归零 + rep）
    local TRAIN_TOOLS = {
        ["Handstands"] = true,
        ["Situps"] = true,
        ["Pushups"] = true,
        ["Weight"] = true
    }

    Tab_Function:Toggle({
        ["Title"] = "自动锻炼",
        ["Callback"] = function(Enabled)
            getgenv().AutoExercise = Enabled
            if not Enabled then return end

            task.spawn(function()
                while getgenv().AutoExercise do
                    local char, root, hum = getCharacter()
                    if char and root and hum then
                        local platform = getTrainPlatform()
                        root.CFrame = platform.CFrame + Vector3.new(0, 50, 0)

                        local chosen = nil
                        local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")

                        if backpack then
                            for _, v in ipairs(backpack:GetChildren()) do
                                if v:IsA("Tool") and TRAIN_TOOLS[v.Name] then
                                    local nv = v:FindFirstChildOfClass("NumberValue")
                                    if nv then pcall(function() nv.Value = 0 end) end
                                    if not chosen then chosen = v end
                                end
                            end
                        end

                        for _, h in ipairs(char:GetChildren()) do
                            if h:IsA("Tool") and TRAIN_TOOLS[h.Name] then
                                local nv = h:FindFirstChildOfClass("NumberValue")
                                if nv then pcall(function() nv.Value = 0 end) end
                                if not chosen then chosen = h end
                            end
                        end

                        if chosen and chosen.Parent ~= char then
                            pcall(function() hum:EquipTool(chosen) end)
                        end

                        fireMuscleRep()
                    end
                    task.wait()
                end
            end)
        end
    })

    -- ============================================================
    -- 石头开关（Punch 刷 Durability）
    -- ============================================================
    local ROCK_CFRAMES = {
        RK0 = CFrame.new(7.60643005, 4.02632904, 2104.54004, -0.23040159, -8.53662385e-08, -0.973095655, -4.68743764e-08, 1, -7.66279342e-08, 0.973095655, 2.79580536e-08, -0.23040159),
        RK10 = CFrame.new(-157.680908, 3.72453046, 434.871185, 0.923298299, -1.81774684e-09, -0.384083599, 3.45247031e-09, 1, 3.56670582e-09, 0.384083599, -4.61917082e-09, 0.923298299),
        RK100 = CFrame.new(162.233673, 3.66615629, -164.686783, -0.921312928, -1.80826774e-07, -0.38882193, -9.13036544e-08, 1, -2.48719346e-07, 0.38882193, -1.93647494e-07, -0.921312928),
        RK5000 = CFrame.new(329.831482, 3.66450214, -618.48407, -0.806075394, -8.67358096e-08, 0.591812849, -1.05715522e-07, 1, 2.57029176e-09, -0.591812849, -6.04919563e-08, -0.806075394),
        RK150000 = CFrame.new(-2566.78076, 3.97019577, -277.503235, -0.923934579, -4.11600105e-08, -0.382550538, -3.38838042e-08, 1, -2.57576183e-08, 0.382550538, -1.08360858e-08, -0.923934579),
        RK400000 = CFrame.new(2155.61743, 3.79830337, 1227.06482, -0.551303148, -9.16796949e-09, -0.834304988, -5.61318245e-08, 1, 2.61027839e-08, 0.834304988, 6.12216127e-08, -0.551303148),
        RK750000 = CFrame.new(-7285.6499, 3.66624784, -1228.27417, 0.857643783, -1.58175091e-08, -0.514244199, -1.22581563e-08, 1, -5.12025977e-08, 0.514244199, 5.02172774e-08, 0.857643783),
        RK1M = CFrame.new(4160.87109, 987.829102, -4136.64502, -0.893115997, 1.25481356e-05, 0.44982639, 5.02490684e-06, 1, -1.79187136e-05, -0.44982639, -1.37431543e-05, -0.893115997),
        RK5M = CFrame.new(-8957.54395, 5.53625107, -6126.90186, -0.803919137, 6.6065212e-08, 0.594738603, -8.93136143e-09, 1, -1.23155459e-07, -0.594738603, -1.04318865e-07, -0.803919137)
    }

    local function startRock(key, requiredDurability)
        local cf = ROCK_CFRAMES[key]
        if not cf then return end
        if not getgenv()[key] then return end

        task.spawn(function()
            if requiredDurability > 0 then
                local durability = LocalPlayer:FindFirstChild("Durability")
                if not durability or not durability:IsA("ValueBase") or durability.Value < requiredDurability then
                    getgenv()[key] = false
                    Notify("Durability 不足，需要 " .. tostring(requiredDurability), 3)
                    return
                end
            end

            while getgenv()[key] do
                local char, root, hum = getCharacter()
                if char and root and hum then
                    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
                    if backpack then
                        for _, v in ipairs(backpack:GetChildren()) do
                            if v:IsA("Tool") and v.Name == "Punch" then
                                pcall(function() hum:EquipTool(v) end)
                                break
                            end
                        end
                    end

                    for _, h in ipairs(char:GetChildren()) do
                        if h:IsA("Tool") and h.Name == "Punch" then
                            pcall(function() h:Activate() end)
                        end
                    end

                    root.CFrame = cf
                end
                task.wait()
            end

            if not getgenv()[key] then
                local _, _, hum = getCharacter()
                if hum then
                    pcall(function() hum:UnequipTools() end)
                end
            end
        end)
    end

    local ROCK_TOGGLES = {
        { title = "石头0", key = "RK0", req = 0 },
        { title = "石头10", key = "RK10", req = 10 },
        { title = "石头100", key = "RK100", req = 100 },
        { title = "石头5000", key = "RK5000", req = 5000 },
        { title = "石头150000", key = "RK150000", req = 150000 },
        { title = "石头400000", key = "RK400000", req = 400000 },
        { title = "石头750000", key = "RK750000", req = 750000 },
        { title = "石头100万", key = "RK1M", req = 1000000 },
        { title = "石头500万", key = "RK5M", req = 5000000 }
    }

    for _, rock in ipairs(ROCK_TOGGLES) do
        local key = rock.key
        local req = rock.req
        Tab_Function:Toggle({
            ["Title"] = rock.title,
            ["Callback"] = function(Enabled)
                getgenv()[key] = Enabled
                if Enabled then
                    startRock(key, req)
                end
            end
        })
    end

    -- ============================================================
    -- 传送
    -- ============================================================
    local function teleportTo(x, y, z, label)
        local _, root = getCharacter()
        if not root then
            Notify("角色未就绪", 2)
            return
        end
        root.CFrame = CFrame.new(x, y, z)
        if label then Notify("已传送到" .. label, 2) end
    end

    Tab_Teleport:Button({
        ["Title"] = "传送到出生点",
        ["Callback"] = function()
            teleportTo(7, 3, 108, "出生点")
        end
    })

    Tab_Teleport:Button({
        ["Title"] = "传送到安全岛",
        ["Callback"] = function()
            teleportTo(-39, 10, 1838, "安全岛")
        end
    })

    Tab_Teleport:Button({
        ["Title"] = "传送到幸运抽奖区域😏😏😏",
        ["Callback"] = function()
            teleportTo(-2606, -2, 5753, "幸运抽奖区域")
        end
    })

    Tab_Teleport:Button({
        ["Title"] = "传送到肌肉之王健身房",
        ["Callback"] = function()
            teleportTo(-8554, 22, -5642, "肌肉之王健身房")
        end
    })

    Tab_Teleport:Button({
        ["Title"] = "传送到传说健身房",
        ["Callback"] = function()
            teleportTo(4676, 997, -3915, "传说健身房")
        end
    })

    Tab_Teleport:Button({
        ["Title"] = "传送到永恒健身房",
        ["Callback"] = function()
            teleportTo(-6686, 13, -1284, "永恒健身房")
        end
    })

    Tab_Teleport:Button({
        ["Title"] = "传送到神话健身房",
        ["Callback"] = function()
            teleportTo(2177, 13, 1070, "神话健身房")
        end
    })

    Tab_Teleport:Button({
        ["Title"] = "传送到冰霜健身房",
        ["Callback"] = function()
            teleportTo(-2543, 13, -410, "冰霜健身房")
        end
    })

    -- ============================================================
    -- 收集宝石
    -- ============================================================
    Tab_Collect:Button({
        ["Title"] = "收集宝石",
        ["Callback"] = function()
            local chestRewards = ReplicatedStorage:FindFirstChild("chestRewards")
            local checkChestRemote = getRemote("checkChestRemote")

            if not chestRewards or not checkChestRemote then
                Notify("未找到 chestRewards 或 checkChestRemote", 3)
                return
            end

            local jk = {}
            for _, v in ipairs(chestRewards:GetDescendants()) do
                if v.Name ~= "Light Karma Chest" or v.Name ~= "Evil Karma Chest" then
                    table.insert(jk, v.Name)
                end
            end

            task.spawn(function()
                for i = 1, #jk do
                    if not checkChestRemote.Parent then break end
                    pcall(function()
                        checkChestRemote:InvokeServer(jk[i])
                    end)
                    task.wait(2)
                end
                Notify("宝石收集完成", 2)
            end)
        end
    })
end
