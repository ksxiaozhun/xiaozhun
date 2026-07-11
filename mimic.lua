-- 加载 WindUI 库
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

-- 创建主窗口
local Window = WindUI:CreateWindow({
    Title = "xiaozhun",
    Author = "xiaozhun",
    Icon = "home",
    Folder = "xiaozhun",
    Size = UDim2.new(0, 600, 0, 450),
})

-- 创建功能标签页
local Tab1 = Window:Tab({
    Title = "功能列表",
    Icon = "activity",
})

-- 获取基础服务
local player = game.Players.LocalPlayer
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

-- ================= 核心变量 =================
local flying = false
local flySpeed = 16 
local linearVelocity = nil
local attachment = nil

local noclipConnection = nil
local espEnabled = false
local followEnabled = false
local followConnection = nil
local orbitEnabled = false
local orbitConnection = nil

-- ================= 1. ESP 高亮逻辑 =================
local function applyESP(targetPlayer)
    if targetPlayer == player then return end
    if not targetPlayer.Character then return end
    if targetPlayer.Character:FindFirstChild("ESP_Highlight") then return end

    local highlight = Instance.new("Highlight")
    highlight.Name = "ESP_Highlight"
    highlight.Adornee = targetPlayer.Character
    highlight.FillColor = Color3.fromRGB(255, 0, 0)
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = 0.5
    highlight.Parent = targetPlayer.Character
end

local function removeESP(targetPlayer)
    if targetPlayer.Character then
        local highlight = targetPlayer.Character:FindFirstChild("ESP_Highlight")
        if highlight then highlight:Destroy() end
    end
end

local function toggleESP(enable)
    espEnabled = enable
    if espEnabled then
        for _, p in ipairs(Players:GetPlayers()) do applyESP(p) end
        Players.PlayerAdded:Connect(function(p)
            p.CharacterAdded:Connect(function()
                if espEnabled then wait(1) applyESP(p) end
            end)
        end)
        player.CharacterAdded:Connect(function()
            if espEnabled then
                for _, p in ipairs(Players:GetPlayers()) do applyESP(p) end
            end
        end)
    else
        for _, p in ipairs(Players:GetPlayers()) do removeESP(p) end
    end
end

-- ================= 2. 飞行逻辑 =================
local function toggleFly()
    local character = player.Character
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not humanoidRootPart then return end

    flying = not flying
    
    if flying then
        humanoid.PlatformStand = true 
        
        attachment = Instance.new("Attachment")
        attachment.Parent = humanoidRootPart
        
        linearVelocity = Instance.new("LinearVelocity")
        linearVelocity.Attachment0 = attachment
        
        linearVelocity.MaxForce = math.huge
        linearVelocity.MaxVelocity = math.huge
        
        linearVelocity.VectorVelocity = Vector3.new(0, 0, 0)
        linearVelocity.Parent = humanoidRootPart
    else
        humanoid.PlatformStand = false
        if linearVelocity then linearVelocity:Destroy() linearVelocity = nil end
        if attachment then attachment:Destroy() attachment = nil end
    end
end

local function moveHorizontal(direction)
    if flying and linearVelocity then
        local camera = workspace.CurrentCamera
        local moveVector = Vector3.new(0, 0, 0)
        
        if direction == "forward" then
            moveVector = camera.CFrame.LookVector
        elseif direction == "backward" then
            moveVector = -camera.CFrame.LookVector
        elseif direction == "left" then
            moveVector = -camera.CFrame.RightVector
        elseif direction == "right" then
            moveVector = camera.CFrame.RightVector
        end
        
        moveVector = Vector3.new(moveVector.X, 0, moveVector.Z)
        
        local currentVelocity = linearVelocity.VectorVelocity
        if moveVector.Magnitude > 0 then
            linearVelocity.VectorVelocity = Vector3.new(moveVector.X, currentVelocity.Y, moveVector.Z).Unit * flySpeed
        else
            linearVelocity.VectorVelocity = Vector3.new(0, currentVelocity.Y, 0)
        end
    end
end

local function moveVertical(speed)
    if flying and linearVelocity then
        local currentVelocity = linearVelocity.VectorVelocity
        linearVelocity.VectorVelocity = Vector3.new(currentVelocity.X, speed, currentVelocity.Z)
    end
end

-- ================= 3. 自动跟随逻辑 =================
local function toggleFollow(enable)
    followEnabled = enable
    if followEnabled then
        if not flying then toggleFly() end
        
        followConnection = RunService.RenderStepped:Connect(function()
            if not flying or not linearVelocity then return end
            
            local myCharacter = player.Character
            if not myCharacter then return end
            local myRoot = myCharacter:FindFirstChild("HumanoidRootPart")
            if not myRoot then return end

            local closestPlayer = nil
            local closestDistance = math.huge

            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= player and p.Character then
                    local targetRoot = p.Character:FindFirstChild("HumanoidRootPart")
                    if targetRoot then
                        local distance = (targetRoot.Position - myRoot.Position).Magnitude
                        if distance < closestDistance then
                            closestDistance = distance
                            closestPlayer = p
                        end
                    end
                end
            end

            if closestPlayer and closestPlayer.Character then
                local targetRoot = closestPlayer.Character:FindFirstChild("HumanoidRootPart")
                if targetRoot then
                    local direction = (targetRoot.Position - myRoot.Position).Unit
                    linearVelocity.VectorVelocity = direction * flySpeed
                end
            end
        end)
    else
        if followConnection then
            followConnection:Disconnect()
            followConnection = nil
        end
        if linearVelocity then
            linearVelocity.VectorVelocity = Vector3.new(0, 0, 0)
        end
    end
end

-- ================= 4. 自动绕圈逻辑 =================
local function toggleOrbit(enable)
    orbitEnabled = enable
    if orbitEnabled then
        if not flying then toggleFly() end
        
        orbitConnection = RunService.RenderStepped:Connect(function()
            if not flying or not linearVelocity then return end
            
            local myCharacter = player.Character
            if not myCharacter then return end
            local myRoot = myCharacter:FindFirstChild("HumanoidRootPart")
            if not myRoot then return end

            local closestPlayer = nil
            local closestDistance = math.huge

            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= player and p.Character then
                    local targetRoot = p.Character:FindFirstChild("HumanoidRootPart")
                    if targetRoot then
                        local distance = (targetRoot.Position - myRoot.Position).Magnitude
                        if distance < closestDistance then
                            closestDistance = distance
                            closestPlayer = p
                        end
                    end
                end
            end

            if closestPlayer and closestPlayer.Character then
                local targetRoot = closestPlayer.Character:FindFirstChild("HumanoidRootPart")
                if targetRoot then
                    local toTarget = targetRoot.Position - myRoot.Position
                    local rightVector = toTarget:Cross(Vector3.new(0, 1, 0)).Unit
                    linearVelocity.VectorVelocity = rightVector * flySpeed
                end
            end
        end)
    else
        if orbitConnection then
            orbitConnection:Disconnect()
            orbitConnection = nil
        end
        if linearVelocity then
            linearVelocity.VectorVelocity = Vector3.new(0, 0, 0)
        end
    end
end

-- ================= 5. 穿墙逻辑 =================
local function toggleNoclip(enable)
    if enable then
        noclipConnection = RunService.Stepped:Connect(function()
            local character = player.Character
            if character then
                for _, part in ipairs(character:GetDescendants()) do
                    if part:IsA("BasePart") then part.CanCollide = false end
                end
            end
        end)
    else
        if noclipConnection then
            noclipConnection:Disconnect()
            noclipConnection = nil
        end
        local character = player.Character
        if character then
            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                    part.CanCollide = true
                end
            end
        end
    end
end

-- ================= UI 按钮与开关 =================
Tab1:Toggle("玩家透视", function(state)
    toggleESP(state)
end)

Tab1:Toggle("自动跟随玩家", function(state)
    if state and orbitEnabled then toggleOrbit(false) end
    toggleFollow(state)
end)

Tab1:Toggle("自动绕圈", function(state)
    if state and followEnabled then toggleFollow(false) end
    toggleOrbit(state)
end)

Tab1:Toggle("飞行模式", function()
    toggleFly()
end)

Tab1:Toggle("穿墙模式", function(state)
    toggleNoclip(state)
end)

Tab1:Button("⬆️ 向前飞", function() moveHorizontal("forward") end)
Tab1:Button("⬇️ 向后飞", function() moveHorizontal("backward") end)
Tab1:Button("⬅️ 向左飞", function() moveHorizontal("left") end)
Tab1:Button("➡️ 向右飞", function() moveHorizontal("right") end)
Tab1:Button("🔼 -- 加载 WindUI 库
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

-- 创建主窗口
local Window = WindUI:CreateWindow({
    Title = "xiaozhun",
    Author = "xiaozhun",
    Icon = "home",
    Folder = "xiaozhun",
    Size = UDim2.new(0, 600, 0, 450),
})

-- 创建功能标签页
local Tab1 = Window:Tab({
    Title = "功能列表",
    Icon = "activity",
})

-- 获取基础服务
local player = game.Players.LocalPlayer
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

-- ================= 核心变量 =================
local flying = false
local flySpeed = 16 
local linearVelocity = nil
local attachment = nil

local noclipConnection = nil
local espEnabled = false
local followEnabled = false
local followConnection = nil
local orbitEnabled = false
local orbitConnection = nil

-- ================= 1. ESP 高亮逻辑 =================
local function applyESP(targetPlayer)
    if targetPlayer == player then return end
    if not targetPlayer.Character then return end
    if targetPlayer.Character:FindFirstChild("ESP_Highlight") then return end

    local highlight = Instance.new("Highlight")
    highlight.Name = "ESP_Highlight"
    highlight.Adornee = targetPlayer.Character
    highlight.FillColor = Color3.fromRGB(255, 0, 0)
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = 0.5
    highlight.Parent = targetPlayer.Character
end

local function removeESP(targetPlayer)
    if targetPlayer.Character then
        local highlight = targetPlayer.Character:FindFirstChild("ESP_Highlight")
        if highlight then highlight:Destroy() end
    end
end

local function toggleESP(enable)
    espEnabled = enable
    if espEnabled then
        for _, p in ipairs(Players:GetPlayers()) do applyESP(p) end
        Players.PlayerAdded:Connect(function(p)
            p.CharacterAdded:Connect(function()
                if espEnabled then wait(1) applyESP(p) end
            end)
        end)
        player.CharacterAdded:Connect(function()
            if espEnabled then
                for _, p in ipairs(Players:GetPlayers()) do applyESP(p) end
            end
        end)
    else
        for _, p in ipairs(Players:GetPlayers()) do removeESP(p) end
    end
end

-- ================= 2. 飞行逻辑 =================
local function toggleFly()
    local character = player.Character
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not humanoidRootPart then return end

    flying = not flying
    
    if flying then
        humanoid.PlatformStand = true 
        
        attachment = Instance.new("Attachment")
        attachment.Parent = humanoidRootPart
        
        linearVelocity = Instance.new("LinearVelocity")
        linearVelocity.Attachment0 = attachment
        
        linearVelocity.MaxForce = math.huge
        linearVelocity.MaxVelocity = math.huge
        
        linearVelocity.VectorVelocity = Vector3.new(0, 0, 0)
        linearVelocity.Parent = humanoidRootPart
    else
        humanoid.PlatformStand = false
        if linearVelocity then linearVelocity:Destroy() linearVelocity = nil end
        if attachment then attachment:Destroy() attachment = nil end
    end
end

local function moveHorizontal(direction)
    if flying and linearVelocity then
        local camera = workspace.CurrentCamera
        local moveVector = Vector3.new(0, 0, 0)
        
        if direction == "forward" then
            moveVector = camera.CFrame.LookVector
        elseif direction == "backward" then
            moveVector = -camera.CFrame.LookVector
        elseif direction == "left" then
            moveVector = -camera.CFrame.RightVector
        elseif direction == "right" then
            moveVector = camera.CFrame.RightVector
        end
        
        moveVector = Vector3.new(moveVector.X, 0, moveVector.Z)
        
        local currentVelocity = linearVelocity.VectorVelocity
        if moveVector.Magnitude > 0 then
            linearVelocity.VectorVelocity = Vector3.new(moveVector.X, currentVelocity.Y, moveVector.Z).Unit * flySpeed
        else
            linearVelocity.VectorVelocity = Vector3.new(0, currentVelocity.Y, 0)
        end
    end
end

local function moveVertical(speed)
    if flying and linearVelocity then
        local currentVelocity = linearVelocity.VectorVelocity
        linearVelocity.VectorVelocity = Vector3.new(currentVelocity.X, speed, currentVelocity.Z)
    end
end

-- ================= 3. 自动跟随逻辑 =================
local function toggleFollow(enable)
    followEnabled = enable
    if followEnabled then
        if not flying then toggleFly() end
        
        followConnection = RunService.RenderStepped:Connect(function()
            if not flying or not linearVelocity then return end
            
            local myCharacter = player.Character
            if not myCharacter then return end
            local myRoot = myCharacter:FindFirstChild("HumanoidRootPart")
            if not myRoot then return end

            local closestPlayer = nil
            local closestDistance = math.huge

            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= player and p.Character then
                    local targetRoot = p.Character:FindFirstChild("HumanoidRootPart")
                    if targetRoot then
                        local distance = (targetRoot.Position - myRoot.Position).Magnitude
                        if distance < closestDistance then
                            closestDistance = distance
                            closestPlayer = p
                        end
                    end
                end
            end

            if closestPlayer and closestPlayer.Character then
                local targetRoot = closestPlayer.Character:FindFirstChild("HumanoidRootPart")
                if targetRoot then
                    local direction = (targetRoot.Position - myRoot.Position).Unit
                    linearVelocity.VectorVelocity = direction * flySpeed
                end
            end
        end)
    else
        if followConnection then
            followConnection:Disconnect()
            followConnection = nil
        end
        if linearVelocity then
            linearVelocity.VectorVelocity = Vector3.new(0, 0, 0)
        end
    end
end

-- ================= 4. 自动绕圈逻辑 =================
local function toggleOrbit(enable)
    orbitEnabled = enable
    if orbitEnabled then
        if not flying then toggleFly() end
        
        orbitConnection = RunService.RenderStepped:Connect(function()
            if not flying or not linearVelocity then return end
            
            local myCharacter = player.Character
            if not myCharacter then return end
            local myRoot = myCharacter:FindFirstChild("HumanoidRootPart")
            if not myRoot then return end

            local closestPlayer = nil
            local closestDistance = math.huge

            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= player and p.Character then
                    local targetRoot = p.Character:FindFirstChild("HumanoidRootPart")
                    if targetRoot then
                        local distance = (targetRoot.Position - myRoot.Position).Magnitude
                        if distance < closestDistance then
                            closestDistance = distance
                            closestPlayer = p
                        end
                    end
                end
            end

            if closestPlayer and closestPlayer.Character then
                local targetRoot = closestPlayer.Character:FindFirstChild("HumanoidRootPart")
                if targetRoot then
                    local toTarget = targetRoot.Position - myRoot.Position
                    local rightVector = toTarget:Cross(Vector3.new(0, 1, 0)).Unit
                    linearVelocity.VectorVelocity = rightVector * flySpeed
                end
            end
        end)
    else
        if orbitConnection then
            orbitConnection:Disconnect()
            orbitConnection = nil
        end
        if linearVelocity then
            linearVelocity.VectorVelocity = Vector3.new(0, 0, 0)
        end
    end
end

-- ================= 5. 穿墙逻辑 =================
local function toggleNoclip(enable)
    if enable then
        noclipConnection = RunService.Stepped:Connect(function()
            local character = player.Character
            if character then
                for _, part in ipairs(character:GetDescendants()) do
                    if part:IsA("BasePart") then part.CanCollide = false end
                end
            end
        end)
    else
        if noclipConnection then
            noclipConnection:Disconnect()
            noclipConnection = nil
        end
        local character = player.Character
        if character then
            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                    part.CanCollide = true
                end
            end
        end
    end
end

-- ================= UI 按钮与开关 =================
Tab1:Toggle("玩家透视", function(state)
    toggleESP(state)
end)

Tab1:Toggle("自动跟随玩家", function(state)
    if state and orbitEnabled then toggleOrbit(false) end
    toggleFollow(state)
end)

Tab1:Toggle("自动绕圈", function(state)
    if state and followEnabled then toggleFollow(false) end
    toggleOrbit(state)
end)

Tab1:Toggle("飞行模式", function()
    toggleFly()
end)

Tab1:Toggle("穿墙模式", function(state)
    toggleNoclip(state)
end)

Tab1:Button("⬆️ 向前飞", function() moveHorizontal("forward") end)
Tab1:Button("⬇️ 向后飞", function() moveHorizontal("backward") end)
Tab1:Button("⬅️ 向左飞", function() moveHorizontal("left") end)
Tab1:Button("➡️ 向右飞", function() moveHorizontal("right") end)
Tab1:Button("🔼 
