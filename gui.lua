--[[
    Liquid Glass UI Library for TeddyHub
    - Animation chuyển tab (slide + fade)
    - Kéo thả cửa sổ
    - Thu nhỏ / đóng mở
    - Hiệu ứng Liquid Glass (blur, gradient, shine)
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local LiquidUI = {}
LiquidUI.__index = LiquidUI

-- ==================== THEME ====================
local Theme = {
    -- Liquid Glass colors
    GlassBg        = Color3.fromRGB(18, 22, 34),
    GlassBg2       = Color3.fromRGB(28, 34, 52),
    GlassBorder    = Color3.fromRGB(80, 140, 220),
    GlassHighlight = Color3.fromRGB(140, 200, 255),
    GlassShadow    = Color3.fromRGB(0, 0, 0),
    Accent         = Color3.fromRGB(0, 200, 255),
    Accent2        = Color3.fromRGB(120, 80, 255),
    Success        = Color3.fromRGB(0, 220, 130),
    Danger         = Color3.fromRGB(255, 70, 90),
    Warning        = Color3.fromRGB(255, 180, 50),
    TextPrimary    = Color3.fromRGB(235, 240, 250),
    TextSecondary  = Color3.fromRGB(140, 160, 190),
    TextDim        = Color3.fromRGB(80, 95, 125),
}

-- ==================== HELPERS ====================
local function Create(className, props, parent)
    local inst = Instance.new(className)
    for k, v in pairs(props or {}) do
        inst[k] = v
    end
    if parent then inst.Parent = parent end
    return inst
end

local function Corner(parent, radius)
    return Create("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, parent)
end

local function Stroke(parent, color, thickness, transparency)
    return Create("UIStroke", {
        Color = color or Theme.GlassBorder,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function Gradient(parent, c1, c2, rot)
    return Create("UIGradient", {
        Color = ColorSequence.new(c1, c2),
        Rotation = rot or 0,
    }, parent)
end

local function Tween(inst, props, time, style, dir)
    local info = TweenInfo.new(
        time or 0.25,
        style or Enum.EasingStyle.Quint,
        dir or Enum.EasingDirection.Out
    )
    local t = TweenService:Create(inst, info, props)
    t:Play()
    return t
end

-- ==================== MAIN WINDOW ====================
function LiquidUI.CreateMain(opts)
    opts = opts or {}
    local self = setmetatable({}, LiquidUI)
    self.Title = opts.Title or "TeddyHub"
    self.Desc = opts.Desc or ""
    self.Pages = {}
    self.CurrentPage = nil
    self.Minimized = false
    self.Dragging = false
    self.DragStart = nil
    self.StartPos = nil
    self.Size = UDim2.new(0, 760, 0, 560)
    self.Position = UDim2.new(0.5, -380, 0.5, -280)

    -- ScreenGui
    local screen = Create("ScreenGui", {
        Name = "TeddyHub_LiquidUI",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        IgnoreGuiInset = true,
        DisplayOrder = 999,
    }, CoreGui)
    self.Screen = screen

    -- Blur background
    local blur = Create("BlurEffect", {
        Size = 12,
        Enabled = false,
    }, game.Lighting)
    self.Blur = blur

    -- Main frame (glass)
    local main = Create("Frame", {
        Name = "Main",
        Size = self.Size,
        Position = self.Position,
        BackgroundColor3 = Theme.GlassBg,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, screen)
    self.Main = main
    Corner(main, 16)
    self.MainStroke = Stroke(main, Theme.GlassBorder, 1.5, 0.4)

    -- Liquid shine overlay
    local shine = Create("Frame", {
        Name = "Shine",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 2,
    }, main)
    Corner(shine, 16)
    Gradient(shine, Color3.fromRGB(255,255,255), Color3.fromRGB(255,255,255), 135).Transparency =
        NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.92),
            NumberSequenceKeypoint.new(0.5, 0.98),
            NumberSequenceKeypoint.new(1, 0.92),
        })
    self.Shine = shine

    -- Animated liquid gradient background
    local bgGrad = Create("Frame", {
        Name = "BgGrad",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.88,
        BorderSizePixel = 0,
        ZIndex = 1,
    }, main)
    Corner(bgGrad, 16)
    local grad = Gradient(bgGrad, Theme.Accent, Theme.Accent2, 45)
    -- animate rotation
    task.spawn(function()
        while bgGrad.Parent do
            Tween(grad, { Rotation = grad.Rotation + 360 }, 8, Enum.EasingStyle.Linear)
            task.wait(8)
        end
    end)

    -- ========== HEADER ==========
    local header = Create("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 52),
        Position = UDim2.new(0, 0, 0, 0),
        BackgroundColor3 = Theme.GlassBg2,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        ZIndex = 5,
    }, main)
    Corner(header, 16)
    -- square off bottom corners of header
    local headerFix = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 16),
        Position = UDim2.new(0, 0, 1, -16),
        BackgroundColor3 = Theme.GlassBg2,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        ZIndex = 5,
    }, header)

    -- Logo orb
    local logo = Create("Frame", {
        Name = "Logo",
        Size = UDim2.new(0, 32, 0, 32),
        Position = UDim2.new(0, 14, 0.5, -16),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 6,
    }, header)
    Corner(logo, 99)
    Gradient(logo, Theme.Accent, Theme.Accent2, 45)
    local logoGlow = Stroke(logo, Theme.Accent, 2, 0.3)

    -- pulse logo
    task.spawn(function()
        while logo.Parent do
            Tween(logoGlow, { Transparency = 0.8 }, 1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            task.wait(1.2)
            Tween(logoGlow, { Transparency = 0.3 }, 1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            task.wait(1.2)
        end
    end)

    -- Title
    local title = Create("TextLabel", {
        Size = UDim2.new(0, 300, 0, 20),
        Position = UDim2.new(0, 56, 0, 8),
        BackgroundTransparency = 1,
        Text = self.Title,
        TextColor3 = Theme.TextPrimary,
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 6,
    }, header)

    local desc = Create("TextLabel", {
        Size = UDim2.new(0, 300, 0, 14),
        Position = UDim2.new(0, 56, 0, 28),
        BackgroundTransparency = 1,
        Text = self.Desc,
        TextColor3 = Theme.TextSecondary,
        Font = Enum.Font.Gotham,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 6,
    }, header)

    -- Control buttons (minimize, close)
    local function MakeCtrlBtn(posX, symbol, color, cb)
        local btn = Create("TextButton", {
            Size = UDim2.new(0, 28, 0, 28),
            Position = UDim2.new(1, posX, 0.5, -14),
            BackgroundColor3 = Color3.fromRGB(30, 36, 52),
            BackgroundTransparency = 0.2,
            BorderSizePixel = 0,
            Text = symbol,
            TextColor3 = color,
            Font = Enum.Font.GothamBold,
            TextSize = 14,
            ZIndex = 7,
            AutoButtonColor = false,
        }, header)
        Corner(btn, 8)
        local s = Stroke(btn, color, 1, 0.7)
        btn.MouseEnter:Connect(function()
            Tween(btn, { BackgroundColor3 = color, BackgroundTransparency = 0.7 }, 0.15)
            Tween(s, { Transparency = 0.2 }, 0.15)
        end)
        btn.MouseLeave:Connect(function()
            Tween(btn, { BackgroundColor3 = Color3.fromRGB(30,36,52), BackgroundTransparency = 0.2 }, 0.15)
            Tween(s, { Transparency = 0.7 }, 0.15)
        end)
        btn.MouseButton1Click:Connect(cb)
        return btn
    end

    local minBtn = MakeCtrlBtn(-76, "—", Theme.Warning, function()
        self:ToggleMinimize()
    end)
    local closeBtn = MakeCtrlBtn(-42, "✕", Theme.Danger, function()
        self:Destroy()
    end)

    -- ========== TAB BAR ==========
    local tabBar = Create("Frame", {
        Name = "TabBar",
        Size = UDim2.new(0, 170, 1, -52),
        Position = UDim2.new(0, 0, 0, 52),
        BackgroundColor3 = Theme.GlassBg2,
        BackgroundTransparency = 0.55,
        BorderSizePixel = 0,
        ZIndex = 4,
    }, main)
    local tabBarFix = Create("Frame", {
        Size = UDim2.new(0, 12, 1, 0),
        Position = UDim2.new(1, -12, 0, 0),
        BackgroundColor3 = Theme.GlassBg2,
        BackgroundTransparency = 0.55,
        BorderSizePixel = 0,
        ZIndex = 4,
    }, tabBar)
    -- right border divider
    local tabDivider = Create("Frame", {
        Size = UDim2.new(0, 1, 1, 0),
        Position = UDim2.new(1, -1, 0, 0),
        BackgroundColor3 = Theme.GlassBorder,
        BackgroundTransparency = 0.7,
        BorderSizePixel = 0,
        ZIndex = 5,
    }, tabBar)

    local tabList = Create("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = Theme.Accent,
        ScrollBarImageTransparency = 0.5,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        ZIndex = 5,
    }, tabBar)
    local tabLayout = Create("UIListLayout", {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, tabList)
    Create("UIPadding", {
        PaddingTop = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 10),
        PaddingRight = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 10),
    }, tabList)

    self.TabList = tabList
    self.TabLayout = tabLayout
    self.TabBar = tabBar

    -- Content container
    local content = Create("Frame", {
        Name = "Content",
        Size = UDim2.new(1, -170, 1, -52),
        Position = UDim2.new(0, 170, 0, 52),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 4,
    }, main)
    self.Content = content

    -- Minimized bar (hidden by default)
    local minBar = Create("Frame", {
        Name = "MinBar",
        Size = UDim2.new(0, 240, 0, 44),
        Position = UDim2.new(0, 20, 0, 20),
        BackgroundColor3 = Theme.GlassBg2,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 20,
    }, screen)
    Corner(minBar, 12)
    Stroke(minBar, Theme.Accent, 1.5, 0.4)
    local minBarTitle = Create("TextLabel", {
        Size = UDim2.new(1, -50, 1, 0),
        Position = UDim2.new(0, 14, 0, 0),
        BackgroundTransparency = 1,
        Text = self.Title,
        TextColor3 = Theme.TextPrimary,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 21,
    }, minBar)
    local restoreBtn = Create("TextButton", {
        Size = UDim2.new(0, 28, 0, 28),
        Position = UDim2.new(1, -36, 0.5, -14),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Text = "▲",
        TextColor3 = Color3.fromRGB(255,255,255),
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        ZIndex = 22,
        AutoButtonColor = false,
    }, minBar)
    Corner(restoreBtn, 8)
    restoreBtn.MouseButton1Click:Connect(function()
        self:ToggleMinimize()
    end)
    self.MinBar = minBar

    -- ========== DRAG ==========
    local function startDrag(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            self.Dragging = true
            self.DragStart = input.Position
            self.StartPos = main.Position
        end
    end
    local function endDrag()
        self.Dragging = false
    end
    local function updateDrag(input)
        if self.Dragging then
            local delta = input.Position - self.DragStart
            main.Position = UDim2.new(
                self.StartPos.X.Scale, self.StartPos.X.Offset + delta.X,
                self.StartPos.Y.Scale, self.StartPos.Y.Offset + delta.Y
            )
        end
    end
    header.InputBegan:Connect(startDrag)
    header.InputEnded:Connect(endDrag)
    UserInputService.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            updateDrag(input)
        end
    end)

    -- ========== OPEN ANIMATION ==========
    main.Size = UDim2.new(0, 760, 0, 0)
    main.BackgroundTransparency = 1
    Tween(main, { Size = self.Size, BackgroundTransparency = 0.08 }, 0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

    -- ========== METHODS ==========
    function self:CreatePage(p)
        local page = {
            Name = p.Page_Name or "Page",
            Title = p.Page_Title or p.Page_Name or "Page",
            Sections = {},
            Parent = self,
            _index = #self.Pages + 1,
        }
        table.insert(self.Pages, page)

        -- Tab button
        local tab = Create("TextButton", {
            Size = UDim2.new(1, 0, 0, 40),
            BackgroundColor3 = Theme.GlassBg,
            BackgroundTransparency = 0.5,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = page._index,
            ZIndex = 6,
        }, tabList)
        Corner(tab, 10)
        local tabStroke = Stroke(tab, Theme.GlassBorder, 1, 0.85)
        local tabIcon = Create("Frame", {
            Size = UDim2.new(0, 4, 0, 18),
            Position = UDim2.new(0, 6, 0.5, -9),
            BackgroundColor3 = Theme.Accent,
            BorderSizePixel = 0,
            ZIndex = 7,
        }, tab)
        Corner(tabIcon, 2)
        tabIcon.BackgroundTransparency = 1
        local tabLabel = Create("TextLabel", {
            Size = UDim2.new(1, -28, 1, 0),
            Position = UDim2.new(0, 18, 0, 0),
            BackgroundTransparency = 1,
            Text = page.Title,
            TextColor3 = Theme.TextSecondary,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 7,
        }, tab)
        page._tab = tab
        page._tabStroke = tabStroke
        page._tabIcon = tabIcon
        page._tabLabel = tabLabel

        -- Page frame
        local pageFrame = Create("Frame", {
            Name = page.Name,
            Size = UDim2.new(1, 0, 1, 0),
            Position = UDim2.new(0, 0, 0, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Visible = false,
            ZIndex = 5,
        }, content)
        local pageScroll = Create("ScrollingFrame", {
            Size = UDim2.new(1, -20, 1, -20),
            Position = UDim2.new(0, 10, 0, 10),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Theme.Accent,
            ScrollBarImageTransparency = 0.4,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            ZIndex = 6,
        }, pageFrame)
        local pageLayout = Create("UIListLayout", {
            Padding = UDim.new(0, 10),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, pageScroll)
        Create("UIPadding", {
            PaddingTop = UDim.new(0, 4),
            PaddingBottom = UDim.new(0, 4),
            PaddingLeft = UDim.new(0, 4),
            PaddingRight = UDim.new(0, 4),
        }, pageScroll)
        page._frame = pageFrame
        page._scroll = pageScroll
        page._layout = pageLayout

        -- Tab hover/click
        tab.MouseEnter:Connect(function()
            if self.CurrentPage ~= page then
                Tween(tab, { BackgroundTransparency = 0.35 }, 0.15)
                Tween(tabStroke, { Transparency = 0.5 }, 0.15)
            end
        end)
        tab.MouseLeave:Connect(function()
            if self.CurrentPage ~= page then
                Tween(tab, { BackgroundTransparency = 0.5 }, 0.15)
                Tween(tabStroke, { Transparency = 0.85 }, 0.15)
            end
        end)
        tab.MouseButton1Click:Connect(function()
            self:SelectPage(page)
        end)

        -- auto select first
        if #self.Pages == 1 then
            task.defer(function() self:SelectPage(page) end)
        end

        -- page methods
        function page.CreateSection(sectionTitle)
            return self:CreateSection(page, sectionTitle)
        end

        return page
    end

    function self:SelectPage(page)
        if self.CurrentPage == page then return end

        local oldPage = self.CurrentPage
        self.CurrentPage = page

        -- Animate old tab off
        if oldPage then
            Tween(oldPage._tab, { BackgroundTransparency = 0.5 }, 0.2)
            Tween(oldPage._tabStroke, { Transparency = 0.85 }, 0.2)
            Tween(oldPage._tabIcon, { BackgroundTransparency = 1, Size = UDim2.new(0, 4, 0, 10) }, 0.2)
            Tween(oldPage._tabLabel, { TextColor3 = Theme.TextSecondary }, 0.2)
            -- slide old frame out
            local oldFrame = oldPage._frame
            Tween(oldFrame, { Position = UDim2.new(0, 40, 0, 0), BackgroundTransparency = 1 }, 0.18)
            task.delay(0.18, function()
                if self.CurrentPage ~= oldPage then
                    oldFrame.Visible = false
                end
            end)
        end

        -- Animate new tab on
        Tween(page._tab, { BackgroundTransparency = 0.15 }, 0.25)
        Tween(page._tabStroke, { Transparency = 0.2, Color = Theme.Accent }, 0.25)
        Tween(page._tabIcon, { BackgroundTransparency = 0, Size = UDim2.new(0, 4, 0, 24) }, 0.3)
        Tween(page._tabLabel, { TextColor3 = Theme.TextPrimary }, 0.25)

        -- slide new frame in (from right)
        local frame = page._frame
        frame.Visible = true
        frame.Position = UDim2.new(0, 60, 0, 0)
        frame.BackgroundTransparency = 1
        Tween(frame, { Position = UDim2.new(0, 0, 0, 0) }, 0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    end

    function self:CreateSection(page, sectionTitle)
        local section = {
            Title = sectionTitle or "Section",
            Page = page,
            _index = #page.Sections + 1,
        }
        table.insert(page.Sections, section)

        -- header
        local secHeader = Create("Frame", {
            Size = UDim2.new(1, 0, 0, 32),
            BackgroundColor3 = Theme.GlassBg2,
            BackgroundTransparency = 0.4,
            BorderSizePixel = 0,
            LayoutOrder = section._index * 100,
            ZIndex = 6,
        }, page._scroll)
        Corner(secHeader, 10)
        Stroke(secHeader, Theme.GlassBorder, 1, 0.75)
        local secIcon = Create("Frame", {
            Size = UDim2.new(0, 4, 0, 16),
            Position = UDim2.new(0, 8, 0.5, -8),
            BackgroundColor3 = Theme.Accent,
            BorderSizePixel = 0,
            ZIndex = 7,
        }, secHeader)
        Corner(secIcon, 2)
        Gradient(secIcon, Theme.Accent, Theme.Accent2, 90)
        Create("TextLabel", {
            Size = UDim2.new(1, -24, 1, 0),
            Position = UDim2.new(0, 20, 0, 0),
            BackgroundTransparency = 1,
            Text = section.Title,
            TextColor3 = Theme.TextPrimary,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 7,
        }, secHeader)

        -- container for elements
        local secBody = Create("Frame", {
            Size = UDim2.new(1, 0, 0, 10),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            LayoutOrder = section._index * 100 + 50,
            ZIndex = 6,
            AutomaticSize = Enum.AutomaticSize.Y,
        }, page._scroll)
        local bodyLayout = Create("UIListLayout", {
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, secBody)

        section._header = secHeader
        section._body = secBody
        section._bodyLayout = bodyLayout
        section._page = page

        -- update canvas
        task.spawn(function()
            while secBody.Parent do
                page._scroll.CanvasSize = UDim2.new(0, 0, 0, page._layout.AbsoluteContentSize.Y + 20)
                task.wait(0.2)
            end
        end)

        -- element factories
        function section.CreateButton(props, callback)
            return self:MakeButton(secBody, props, callback)
        end
        function section.CreateToggle(props, callback)
            return self:MakeToggle(secBody, props, callback)
        end
        function section.CreateBox(props, callback)
            return self:MakeBox(secBody, props, callback)
        end
        function section.CreateLabel(props)
            return self:MakeLabel(secBody, props)
        end
        function section.CreateDropdown(props, callback)
            return self:MakeDropdown(secBody, props, callback)
        end

        return section
    end

    function self:MakeButton(parent, props, callback)
        props = props or {}
        local btn = Create("TextButton", {
            Size = UDim2.new(1, 0, 0, 38),
            BackgroundColor3 = Theme.GlassBg2,
            BackgroundTransparency = 0.35,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 7,
        }, parent)
        Corner(btn, 10)
        local s = Stroke(btn, Theme.GlassBorder, 1, 0.7)
        local g = Gradient(btn, Theme.GlassBg2, Theme.GlassBg, 90)
        g.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.35),
            NumberSequenceKeypoint.new(1, 0.55),
        })

        local label = Create("TextLabel", {
            Size = UDim2.new(1, -24, 1, 0),
            Position = UDim2.new(0, 14, 0, 0),
            BackgroundTransparency = 1,
            Text = props.Title or "Button",
            TextColor3 = Theme.TextPrimary,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 8,
        }, btn)

        local arrow = Create("TextLabel", {
            Size = UDim2.new(0, 20, 1, 0),
            Position = UDim2.new(1, -28, 0, 0),
            BackgroundTransparency = 1,
            Text = "›",
            TextColor3 = Theme.Accent,
            Font = Enum.Font.GothamBold,
            TextSize = 18,
            ZIndex = 8,
        }, btn)

        btn.MouseEnter:Connect(function()
            Tween(btn, { BackgroundTransparency = 0.15 }, 0.15)
            Tween(s, { Transparency = 0.2, Color = Theme.Accent }, 0.15)
        end)
        btn.MouseLeave:Connect(function()
            Tween(btn, { BackgroundTransparency = 0.35 }, 0.15)
            Tween(s, { Transparency = 0.7, Color = Theme.GlassBorder }, 0.15)
        end)
        btn.MouseButton1Click:Connect(function()
            -- ripple animation
            local ripple = Create("Frame", {
                Size = UDim2.new(0, 0, 0, 0),
                Position = UDim2.new(0, 0, 0.5, 0),
                BackgroundColor3 = Theme.Accent,
                BackgroundTransparency = 0.7,
                BorderSizePixel = 0,
                ZIndex = 9,
            }, btn)
            Corner(ripple, 99)
            Tween(ripple, { Size = UDim2.new(1, 0, 0, 60), BackgroundTransparency = 1 }, 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            task.delay(0.5, function() ripple:Destroy() end)
            if callback then
                pcall(callback)
            end
        end)
        return btn
    end

    function self:MakeToggle(parent, props, callback)
        props = props or {}
        local state = props.Default or false
        local wrapper = Create("Frame", {
            Size = UDim2.new(1, 0, 0, 40),
            BackgroundColor3 = Theme.GlassBg2,
            BackgroundTransparency = 0.35,
            BorderSizePixel = 0,
            ZIndex = 7,
        }, parent)
        Corner(wrapper, 10)
        local s = Stroke(wrapper, Theme.GlassBorder, 1, 0.7)

        local label = Create("TextLabel", {
            Size = UDim2.new(1, -80, 0, 20),
            Position = UDim2.new(0, 14, 0, 4),
            BackgroundTransparency = 1,
            Text = props.Title or "Toggle",
            TextColor3 = Theme.TextPrimary,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 8,
        }, wrapper)

        local descLbl = Create("TextLabel", {
            Size = UDim2.new(1, -80, 0, 14),
            Position = UDim2.new(0, 14, 0, 22),
            BackgroundTransparency = 1,
            Text = props.Desc or "",
            TextColor3 = Theme.TextDim,
            Font = Enum.Font.Gotham,
            TextSize = 9,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 8,
        }, wrapper)

        -- Switch
        local switch = Create("Frame", {
            Size = UDim2.new(0, 44, 0, 24),
            Position = UDim2.new(1, -56, 0.5, -12),
            BackgroundColor3 = Theme.TextDim,
            BorderSizePixel = 0,
            ZIndex = 8,
        }, wrapper)
        Corner(switch, 99)
        local switchKnob = Create("Frame", {
            Size = UDim2.new(0, 18, 0, 18),
            Position = UDim2.new(0, 3, 0.5, -9),
            BackgroundColor3 = Color3.fromRGB(255,255,255),
            BorderSizePixel = 0,
            ZIndex = 9,
        }, switch)
        Corner(switchKnob, 99)

        local btn = Create("TextButton", {
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text = "",
            ZIndex = 10,
        }, wrapper)

        local function updateVisual()
            if state then
                Tween(switch, { BackgroundColor3 = Theme.Accent }, 0.2)
                Tween(switchKnob, { Position = UDim2.new(1, -21, 0.5, -9) }, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
                Tween(s, { Color = Theme.Accent, Transparency = 0.4 }, 0.2)
                Tween(label, { TextColor3 = Theme.Accent }, 0.2)
            else
                Tween(switch, { BackgroundColor3 = Theme.TextDim }, 0.2)
                Tween(switchKnob, { Position = UDim2.new(0, 3, 0.5, -9) }, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
                Tween(s, { Color = Theme.GlassBorder, Transparency = 0.7 }, 0.2)
                Tween(label, { TextColor3 = Theme.TextPrimary }, 0.2)
            end
        end
        updateVisual()

        btn.MouseButton1Click:Connect(function()
            state = not state
            updateVisual()
            if callback then pcall(callback, state) end
        end)
        return wrapper
    end

    function self:MakeBox(parent, props, callback)
        props = props or {}
        local wrapper = Create("Frame", {
            Size = UDim2.new(1, 0, 0, 52),
            BackgroundColor3 = Theme.GlassBg2,
            BackgroundTransparency = 0.35,
            BorderSizePixel = 0,
            ZIndex = 7,
        }, parent)
        Corner(wrapper, 10)
        local s = Stroke(wrapper, Theme.GlassBorder, 1, 0.7)

        Create("TextLabel", {
            Size = UDim2.new(1, -20, 0, 14),
            Position = UDim2.new(0, 12, 0, 4),
            BackgroundTransparency = 1,
            Text = props.Title or "Input",
            TextColor3 = Theme.TextSecondary,
            Font = Enum.Font.GothamMedium,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 8,
        }, wrapper)

        local box = Create("TextBox", {
            Size = UDim2.new(1, -24, 0, 24),
            Position = UDim2.new(0, 12, 0, 22),
            BackgroundColor3 = Theme.GlassBg,
            BackgroundTransparency = 0.2,
            BorderSizePixel = 0,
            Text = props.Default or "",
            PlaceholderText = props.Placeholder or "Nhập...",
            PlaceholderColor3 = Theme.TextDim,
            TextColor3 = Theme.TextPrimary,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false,
            ZIndex = 8,
        }, wrapper)
        Corner(box, 6)
        local bs = Stroke(box, Theme.GlassBorder, 1, 0.6)
        Create("UIPadding", {
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
        }, box)

        box.FocusLost:Connect(function()
            if callback then pcall(callback, box.Text) end
        end)
        box.Focused:Connect(function()
            Tween(bs, { Color = Theme.Accent, Transparency = 0.2 }, 0.15)
        end)
        box.FocusLost:Connect(function()
            Tween(bs, { Color = Theme.GlassBorder, Transparency = 0.6 }, 0.15)
        end)
        return wrapper
    end

    function self:MakeLabel(parent, props)
        props = props or {}
        local lbl = Create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 28),
            BackgroundColor3 = Theme.GlassBg2,
            BackgroundTransparency = 0.55,
            BorderSizePixel = 0,
            Text = (props.Title or "Label") .. ": --",
            TextColor3 = Theme.TextSecondary,
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 7,
        }, parent)
        Corner(lbl, 8)
        Create("UIPadding", { PaddingLeft = UDim.new(0, 12) }, lbl)
        return lbl
    end

    -- ========== MINIMIZE ==========
    function self:ToggleMinimize()
        self.Minimized = not self.Minimized
        if self.Minimized then
            self.Main.Visible = false
            self.MinBar.Visible = true
            self.MinBar.Position = UDim2.new(0, self.Main.Position.X.Offset + 20, 0, self.Main.Position.Y.Offset + 20)
            self.MinBar.Size = UDim2.new(0, 240, 0, 0)
            Tween(self.MinBar, { Size = UDim2.new(0, 240, 0, 44) }, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            self.Blur.Enabled = false
        else
            self.MinBar.Visible = false
            self.Main.Visible = true
            self.Main.Size = UDim2.new(0, 760, 0, 0)
            Tween(self.Main, { Size = self.Size }, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            self.Blur.Enabled = false
        end
    end

    -- ========== DESTROY ==========
    function self:Destroy()
        Tween(self.Main, { Size = UDim2.new(0, 760, 0, 0), BackgroundTransparency = 1 }, 0.3)
        task.delay(0.3, function()
            if self.Screen then self.Screen:Destroy() end
            if self.Blur then self.Blur:Destroy() end
        end)
    end

    return self
end

return LiquidUI
