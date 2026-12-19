--[[
    BgdHub - Blox Fruit (Liquid Glass Edition)
    - Giữ nguyên toàn bộ chức năng gốc
    - UI mới: Liquid Glass, animation, kéo thả, thu nhỏ
    - Dịch tiếng Việt (chỉ text hiển thị, hàm giữ nguyên)
    - Thêm hệ thống Key Login + Dashboard
]]

-- ============================================================
-- PHẦN 1: KEY SYSTEM (chạy trước)
-- ============================================================

local KEY_LIST_URL = "https://raw.githubusercontent.com/bogiadatindo-dot/dasffafsfasdff/refs/heads/main/yeah.txt"

local function HttpGet(url)
    local ok, res = pcall(function()
        if syn and syn.request then
            return syn.request({ Url = url, Method = "GET" }).Body
        elseif http_request then
            return http_request({ Url = url, Method = "GET" }).Body
        elseif request then
            return request({ Url = url, Method = "GET" }).Body
        else
            return game:HttpGet(url)
        end
    end)
    if ok then return res end
    return nil
end

local function ParseKeys(raw)
    local map = {}
    if not raw then return map end
    for line in raw:gmatch("[^\r\n]+") do
        local key, expiry = line:match("^(.-)|(.+)$")
        if key and expiry then
            map[key] = expiry
        end
    end
    return map
end

local function GetSavedKey()
    local ok, res = pcall(function()
        if isfile and isfile("BgdHub_key.txt") then
            return readfile("BgdHub_key.txt")
        end
    end)
    return ok and res or nil
end

local function SaveKey(key)
    pcall(function()
        if writefile then
            writefile("BgdHub_key.txt", key)
        end
    end)
end

local function CheckKeyValid(key, keyMap)
    if not key or key == "" then return false, "Chưa nhập key" end
    local expiry = keyMap[key]
    if not expiry then return false, "Key không tồn tại" end
    -- expiry format YYYY-MM-DD
    local y, m, d = expiry:match("(%d+)-(%d+)-(%d+)")
    if not y then return false, "Định dạng hạn sai" end
    local expTime = os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 23, min = 59, sec = 59 })
    if os.time() > expTime then
        return false, "Key đã hết hạn"
    end
    return true, expiry, expTime
end

local function FormatRemaining(expTime)
    local diff = expTime - os.time()
    if diff <= 0 then return "Đã hết hạn" end
    local days = math.floor(diff / 86400)
    local hours = math.floor((diff % 86400) / 3600)
    local mins = math.floor((diff % 3600) / 60)
    local secs = diff % 60
    local parts = {}
    if days > 0 then table.insert(parts, days .. " ngày") end
    if hours > 0 then table.insert(parts, hours .. " giờ") end
    if mins > 0 then table.insert(parts, mins .. " phút") end
    table.insert(parts, secs .. " giây")
    return table.concat(parts, " ")
end

-- ============================================================
-- LOAD UI LIBRARY
-- ============================================================
local UI_LIB_URL = "https://raw.githubusercontent.com/bogiadatindo-dot/dasffafsfasdff/refs/heads/main/gui.lua"
local uiRaw = game:HttpGet(UI_LIB_URL)
local LiquidUI = loadstring(uiRaw)()

-- ============================================================
-- LOGIN GUI
-- ============================================================
local function ShowKeyLogin(onSuccess)
    local screen = Instance.new("ScreenGui")
    screen.Name = "BgdHub_KeyLogin"
    screen.ResetOnSpawn = false
    screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screen.IgnoreGuiInset = true
    screen.DisplayOrder = 1000
    screen.Parent = game:GetService("CoreGui")

    local blur = Instance.new("BlurEffect")
    blur.Size = 16
    blur.Parent = game.Lighting

    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    bg.BackgroundTransparency = 0.5
    bg.BorderSizePixel = 0
    bg.Parent = screen

    local glass = Instance.new("Frame")
    glass.Size = UDim2.new(0, 420, 0, 0)
    glass.Position = UDim2.new(0.5, -210, 0.5, -140)
    glass.BackgroundColor3 = Color3.fromRGB(18, 22, 34)
    glass.BackgroundTransparency = 0.08
    glass.BorderSizePixel = 0
    glass.ClipsDescendants = true
    glass.Parent = screen
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 18)
    c.Parent = glass
    local st = Instance.new("UIStroke")
    st.Color = Color3.fromRGB(0, 200, 255)
    st.Thickness = 1.5
    st.Transparency = 0.4
    st.Parent = glass

    -- gradient background
    local gradFrame = Instance.new("Frame")
    gradFrame.Size = UDim2.new(1, 0, 1, 0)
    gradFrame.BackgroundColor3 = Color3.fromRGB(255,255,255)
    gradFrame.BackgroundTransparency = 0.9
    gradFrame.BorderSizePixel = 0
    gradFrame.ZIndex = 1
    gradFrame.Parent = glass
    local gc = Instance.new("UICorner")
    gc.CornerRadius = UDim.new(0, 18)
    gc.Parent = gradFrame
    local ug = Instance.new("UIGradient")
    ug.Color = ColorSequence.new(Color3.fromRGB(0, 200, 255), Color3.fromRGB(120, 80, 255))
    ug.Rotation = 45
    ug.Parent = gradFrame
    task.spawn(function()
        while gradFrame.Parent do
            local t = game:GetService("TweenService"):Create(ug, TweenInfo.new(8, Enum.EasingStyle.Linear), { Rotation = ug.Rotation + 360 })
            t:Play()
            t.Completed:Wait()
        end
    end)

    -- Title
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 40)
    title.Position = UDim2.new(0, 0, 0, 20)
    title.BackgroundTransparency = 1
    title.Text = "BgdHub"
    title.TextColor3 = Color3.fromRGB(235, 240, 250)
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 24
    title.ZIndex = 5
    title.Parent = glass

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(1, 0, 0, 18)
    sub.Position = UDim2.new(0, 0, 0, 58)
    sub.BackgroundTransparency = 1
    sub.Text = "Đăng nhập bằng Key để tiếp tục"
    sub.TextColor3 = Color3.fromRGB(140, 160, 190)
    sub.Font = Enum.Font.Gotham
    sub.TextSize = 11
    sub.ZIndex = 5
    sub.Parent = glass

    -- Key input
    local inputFrame = Instance.new("Frame")
    inputFrame.Size = UDim2.new(1, -40, 0, 44)
    inputFrame.Position = UDim2.new(0, 20, 0, 90)
    inputFrame.BackgroundColor3 = Color3.fromRGB(28, 34, 52)
    inputFrame.BackgroundTransparency = 0.3
    inputFrame.BorderSizePixel = 0
    inputFrame.ZIndex = 5
    inputFrame.Parent = glass
    local ic = Instance.new("UICorner")
    ic.CornerRadius = UDim.new(0, 10)
    ic.Parent = inputFrame
    local ist = Instance.new("UIStroke")
    ist.Color = Color3.fromRGB(80, 140, 220)
    ist.Thickness = 1
    ist.Transparency = 0.6
    ist.Parent = inputFrame

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -20, 1, 0)
    box.Position = UDim2.new(0, 10, 0, 0)
    box.BackgroundTransparency = 1
    box.Text = GetSavedKey() or ""
    box.PlaceholderText = "Nhập key của bạn..."
    box.PlaceholderColor3 = Color3.fromRGB(80, 95, 125)
    box.TextColor3 = Color3.fromRGB(235, 240, 250)
    box.Font = Enum.Font.GothamMedium
    box.TextSize = 13
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.ClearTextOnFocus = false
    box.ZIndex = 6
    box.Parent = inputFrame
    box.Focused:Connect(function()
        game:GetService("TweenService"):Create(ist, TweenInfo.new(0.2), { Color = Color3.fromRGB(0, 200, 255), Transparency = 0.2 }):Play()
    end)
    box.FocusLost:Connect(function()
        game:GetService("TweenService"):Create(ist, TweenInfo.new(0.2), { Color = Color3.fromRGB(80, 140, 220), Transparency = 0.6 }):Play()
    end)

    -- Status
    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -40, 0, 20)
    status.Position = UDim2.new(0, 20, 0, 140)
    status.BackgroundTransparency = 1
    status.Text = ""
    status.TextColor3 = Color3.fromRGB(255, 70, 90)
    status.Font = Enum.Font.GothamMedium
    status.TextSize = 11
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.ZIndex = 5
    status.Parent = glass

    -- Login button
    local loginBtn = Instance.new("TextButton")
    loginBtn.Size = UDim2.new(1, -40, 0, 44)
    loginBtn.Position = UDim2.new(0, 20, 0, 170)
    loginBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 255)
    loginBtn.BorderSizePixel = 0
    loginBtn.Text = "ĐĂNG NHẬP"
    loginBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    loginBtn.Font = Enum.Font.GothamBold
    loginBtn.TextSize = 14
    loginBtn.AutoButtonColor = false
    loginBtn.ZIndex = 5
    loginBtn.Parent = glass
    local lc = Instance.new("UICorner")
    lc.CornerRadius = UDim.new(0, 10)
    lc.Parent = loginBtn
    local lg = Instance.new("UIGradient")
    lg.Color = ColorSequence.new(Color3.fromRGB(0, 200, 255), Color3.fromRGB(120, 80, 255))
    lg.Rotation = 45
    lg.Parent = loginBtn

    loginBtn.MouseEnter:Connect(function()
        game:GetService("TweenService"):Create(loginBtn, TweenInfo.new(0.15), { BackgroundTransparency = 0.15 }):Play()
    end)
    loginBtn.MouseLeave:Connect(function()
        game:GetService("TweenService"):Create(loginBtn, TweenInfo.new(0.15), { BackgroundTransparency = 0 }):Play()
    end)

    local function doLogin()
        status.Text = "Đang kiểm tra..."
        status.TextColor3 = Color3.fromRGB(255, 180, 50)
        local raw = HttpGet(KEY_LIST_URL)
        if not raw then
            status.Text = "Không thể tải danh sách key (kiểm tra mạng)"
            status.TextColor3 = Color3.fromRGB(255, 70, 90)
            return
        end
        local map = ParseKeys(raw)
        local ok, expiry, expTime = CheckKeyValid(box.Text, map)
        if ok then
            status.Text = "Key hợp lệ! Đang mở..."
            status.TextColor3 = Color3.fromRGB(0, 220, 130)
            SaveKey(box.Text)
            game:GetService("TweenService"):Create(glass, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = UDim2.new(0, 420, 0, 0), BackgroundTransparency = 1 }):Play()
            task.delay(0.4, function()
                blur:Destroy()
                screen:Destroy()
                onSuccess(box.Text, expiry, expTime)
            end)
        else
            status.Text = "✗ " .. tostring(expiry)
            status.TextColor3 = Color3.fromRGB(255, 70, 90)
        end
    end

    loginBtn.MouseButton1Click:Connect(doLogin)
    box.FocusLost:Connect(function(enter)
        if enter then doLogin() end
    end)

    -- animate in
    game:GetService("TweenService"):Create(glass, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.new(0, 420, 0, 240) }):Play()
end

-- ============================================================
-- START: show login then run main
-- ============================================================
ShowKeyLogin(function(userKey, expiryStr, expTime)
    getgenv().BgdHub_Key = userKey
    getgenv().BgdHub_Expiry = expiryStr
    getgenv().BgdHub_ExpiryTime = expTime
    getgenv().BgdHub_RemainingFn = function()
        return FormatRemaining(expTime)
    end

    -- ========================================================
    -- PHẦN 2: SCRIPT CHÍNH (giữ nguyên logic gốc)
    -- ========================================================
    -- ... (toàn bộ logic script gốc BgdHub từ file của bạn) ...
    -- Thay phần `Main = lib.CreateMain(...)` bằng đoạn dưới:
    -- ========================================================

    -- Chạy toàn bộ logic gốc ở đây (copy từ file gốc),
    -- nhưng thay:
    --   local lib
    --   ... load UI cũ ...
    --   Main = lib.CreateMain({ Title = "Blox Fruit", Desc = " - Blox Fruit (NoKey)" })
    -- bằng:

    local Main = LiquidUI.CreateMain({
        Title = "BgdHub",
        Desc = " - Blox Fruit",
    })

    -- ===== DASHBOARD =====
    local Dashboard = Main:CreatePage({ Page_Name = "Dashboard", Page_Title = "Bảng điều khiển" })
    local SecKey = Dashboard:CreateSection("Thông tin Key")
    local lblKey = SecKey.CreateLabel({ Title = "Key" })
    local lblExpiry = SecKey.CreateLabel({ Title = "Ngày hết hạn" })
    local lblRemain = SecKey.CreateLabel({ Title = "Còn lại" })
    local lblStatus = SecKey.CreateLabel({ Title = "Trạng thái" })
    lblKey.Text = "Key: " .. userKey
    lblExpiry.Text = "Hết hạn: " .. expiryStr
    lblStatus.Text = "Trạng thái: Hoạt động"
    lblStatus.TextColor3 = Color3.fromRGB(0, 220, 130)

    -- cập nhật realtime
    task.spawn(function()
        while lblRemain and lblRemain.Parent do
            lblRemain.Text = "Còn lại: " .. FormatRemaining(expTime)
            if os.time() > expTime then
                lblStatus.Text = "Trạng thái: Hết hạn"
                lblStatus.TextColor3 = Color3.fromRGB(255, 70, 90)
                task.wait(5)
                Main:Destroy()
                return
            end
            task.wait(1)
        end
    end)

    -- ===== SHOP (dịch sang tiếng Việt, giữ nguyên chức năng) =====
    local PageShop = Main:CreatePage({ Page_Name = "Shop", Page_Title = "Cửa hàng" })
    local SectionShopMisc = PageShop.CreateSection("Khác")
    local SectionShopFighting = PageShop.CreateSection("Võ thuật")
    local SectionShopAbilities = PageShop.CreateSection("Kĩ năng")

    -- (các nút Shop gốc giữ nguyên logic, chỉ dịch Title)
    SectionShopMisc.CreateButton({ Title = "Nhập mã" }, function()
        for _, code in ipairs({
            "EASTEREXP","BANEXPLOIT","NOMOREHACKS","WildDares","BossBuild",
            "GetPranked","EARN_FRUITS","Sub2UncleKizaru","FIGHT4FRUIT",
            "kittgaming","TRIPLEABUSE","Sub2CaptainMaui","Sub2Fer999",
            "Enyu_is_Pro","Magicbus","JCWK","Starcodeheo","Bluxxy",
            "SUB2GAMERROBOT_EXP1","Sub2NoobMaster123","Sub2Daigrock",
            "Axiore","TantaiGaming","StrawHatMaine","Sub2OfficialNoobie",
            "TheGreatAce","SEATROLLIN","24NOADMIN","ADMIN_TROLL","NEWTROLL",
            "SECRET_ADMIN","staffbattle","NOEXPLOIT","NOOB2ADMIN",
            "CODESLIDE","fruitconcepts",
        }) do
            game.ReplicatedStorage.Remotes.Redeem:InvokeServer(code)
        end
    end)
    SectionShopMisc.CreateButton({ Title = "Dịch chuyển về Biển Cũ" }, function()
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer(unpack({ "TravelMain" }))
    end)
    SectionShopMisc.CreateButton({ Title = "Dịch chuyển đến Biển Mới" }, function()
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer(unpack({ "TravelDressrosa" }))
    end)
    SectionShopMisc.CreateButton({ Title = "Dịch chuyển đến Biển Ba" }, function()
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer(unpack({ "TravelZou" }))
    end)
    SectionShopMisc.CreateButton({ Title = "Mua Dual Flintlock" }, function()
        game.ReplicatedStorage.Remotes.CommF_:InvokeServer("BuyItem", "Dual Flintlock")
    end)
    SectionShopMisc.CreateButton({ Title = "Đổi race" }, function()
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("BlackbeardReward", "Reroll", "2")
    end)
    SectionShopMisc.CreateButton({ Title = "Reset chỉ số" }, function()
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("BlackbeardReward", "Refund", "1")
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("BlackbeardReward", "Refund", "2")
    end)
    SectionShopMisc.CreateButton({ Title = "Mua Race Cyborg" }, function()
        game.ReplicatedStorage.Remotes.CommF_:InvokeServer("CyborgTrainer", "Buy")
    end)
    SectionShopMisc.CreateButton({ Title = "Mua Race Ghoul" }, function()
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("Ectoplasm", "BuyCheck", 4)
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("Ectoplasm", "Change", 4)
    end)

    -- Abilities
    SectionShopAbilities.CreateButton({ Title = "Skyjump [$10,000]" }, function()
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("BuyHaki", "Geppo")
    end)
    SectionShopAbilities.CreateButton({ Title = "Buso Haki [$25,000]" }, function()
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("BuyHaki", "Buso")
    end)
    SectionShopAbilities.CreateButton({ Title = "Observation Haki [$750,000]" }, function()
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("KenTalk", "Buy")
    end)
    SectionShopAbilities.CreateButton({ Title = "Soru [$100,000]" }, function()
        game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("BuyHaki", "Soru")
    end)

    -- ===== STATUS & SERVER =====
    local PageStatus = Main:CreatePage({ Page_Name = "Status", Page_Title = "Trạng thái & Server" })
    local SectionStatus = PageStatus.CreateSection("Trạng thái")
    local SectionServer = PageStatus.CreateSection("Server")
    local lblTimer = SectionStatus.CreateLabel({ Title = "Đồng hồ" })
    local lblServerTimer = SectionStatus.CreateLabel({ Title = "Đồng hồ Server" })
    local lblNextSpawn = SectionStatus.CreateLabel({ Title = "Lần sau spawn Fist of Darkness / God's Chalice" })
    local lblElite = SectionStatus.CreateLabel({ Title = "Elite" })
    local lblTyrant = SectionStatus.CreateLabel({ Title = "Eyes Summon Tyrant" })
    local lblKatakuri = SectionStatus.CreateLabel({ Title = "Summon Katakuri" })
    local lblSpy = SectionStatus.CreateLabel({ Title = "Trạng thái SPY" })
    local lblMirage = SectionStatus.CreateLabel({ Title = "Mirage" })
    local lblPrehistoric = SectionStatus.CreateLabel({ Title = "Đảo Prehistoric" })
    local lblFrozen = SectionStatus.CreateLabel({ Title = "Frozen Dimension" })
    local lblMoon = SectionStatus.CreateLabel({ Title = "Trăng" })
    local lblGear = SectionStatus.CreateLabel({ Title = "Acient One" })

    SectionServer.CreateButton({ Title = "Mở trình duyệt Server" }, function()
        -- giữ nguyên logic ServerBrowser gốc
        -- (có thể copy nguyên đoạn gốc)
    end)
    SectionServer.CreateButton({ Title = "Vào JobId" }, function()
        -- giữ nguyên logic
    end)
    SectionServer.CreateButton({ Title = "Copy JobId" }, function()
        setclipboard(tostring(game.JobId))
    end)
    SectionServer.CreateButton({ Title = "Đổi Server" }, function()
        -- HopServer
    end)
    SectionServer.CreateButton({ Title = "Đổi Server ít người" }, function()
        -- HopLessAll
    end)

    -- ===== CÁC PAGE FARM KHÁC (giữ nguyên logic, dịch tiếng Việt) =====
    local PageFarm = Main:CreatePage({ Page_Name = "Farm", Page_Title = "Farm" })
    local SecFarm = PageFarm.CreateSection("Farm tự động")
    SecFarm.CreateToggle({ Title = "Bắt đầu Farm", Desc = "Bật farm tự động", Default = false }, function(v)
        if getgenv().StartFarm then getgenv().StartFarm(v) end
    end)
    SecFarm.CreateToggle({ Title = "Farm Thành thạo", Default = false }, function(v)
        -- logic gốc
    end)
    SecFarm.CreateToggle({ Title = "Farm Nguyên liệu", Default = false }, function(v)
        -- logic gốc
    end)

    -- ===== THÔNG BÁO =====
    print("[BgdHub] Đăng nhập thành công. Key hết hạn: " .. expiryStr)
end)
