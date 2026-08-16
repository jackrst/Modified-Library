--[[
    Old Splix UI – FULLY FIXED
    Zero errors, zero crashes, all clicks via UserInputService
]]

-- // Check Drawing API
local hasDrawing = pcall(function() return Drawing.new("Square") end)
if not hasDrawing then
    warn("Drawing API not supported – library disabled.")
    return nil
end

-- // Variables
local ws = game:GetService("Workspace")
local uis = game:GetService("UserInputService")
local rs = game:GetService("RunService")
local hs = game:GetService("HttpService")
local plrs = game:GetService("Players")
local stats = game:GetService("Stats")

local library = {
    drawings = {},
    hidden = {},
    connections = {},
    pointers = {},
    began = {},
    ended = {},
    changed = {},
    folders = {
        main = "splix",
        assets = "splix/assets",
        configs = "splix/configs"
    },
    shared = {
        initialized = false,
        fps = 0,
        ping = 0
    }
}

for _, folder in pairs(library.folders) do
    pcall(function()
        if not isfolder(folder) then makefolder(folder) end
    end)
end

local utility = {}
local pages = {}
local sections = {}

local theme = {
    accent = Color3.fromRGB(50, 100, 255),
    light_contrast = Color3.fromRGB(30, 30, 30),
    dark_contrast = Color3.fromRGB(20, 20, 20),
    outline = Color3.fromRGB(0, 0, 0),
    inline = Color3.fromRGB(50, 50, 50),
    textcolor = Color3.fromRGB(255, 255, 255),
    textborder = Color3.fromRGB(0, 0, 0),
    cursoroutline = Color3.fromRGB(10, 10, 10),
    font = 2,
    textsize = 13
}

-- // Safe Drawing creator
local function safeDraw(type, props)
    local success, obj = pcall(function() return Drawing.new(type) end)
    if not success or not obj then return nil end
    if props then
        for k, v in pairs(props) do
            pcall(function() obj[k] = v end)
        end
    end
    return obj
end

-- // ALWAYS USE UIS – NO Drawing events
local function onDrawingClick(drawing, callback)
    if not drawing then return end
    local conn = uis.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            local mouse = uis:GetMouseLocation()
            if mouse.x >= drawing.Position.x and mouse.x <= drawing.Position.x + drawing.Size.x and
               mouse.y >= drawing.Position.y and mouse.y <= drawing.Position.y + drawing.Size.y then
                callback()
            end
        end
    end)
    library.connections[#library.connections + 1] = conn
end

-- // Utility
do
    function utility:Size(xScale, xOffset, yScale, yOffset, instance)
        if not instance then
            local ok, vx, vy = pcall(function()
                return ws.CurrentCamera.ViewportSize.x, ws.CurrentCamera.ViewportSize.y
            end)
            if not ok then return Vector2.new(xScale*800+xOffset, yScale*600+yOffset) end
            return Vector2.new(xScale * vx + xOffset, yScale * vy + yOffset)
        else
            if not instance.Size then return Vector2.new(0,0) end
            return Vector2.new(xScale * instance.Size.x + xOffset, yScale * instance.Size.y + yOffset)
        end
    end

    function utility:Position(xScale, xOffset, yScale, yOffset, instance)
        if not instance then
            local ok, vx, vy = pcall(function()
                return ws.CurrentCamera.ViewportSize.x, ws.CurrentCamera.ViewportSize.y
            end)
            if not ok then return Vector2.new(xScale*800+xOffset, yScale*600+yOffset) end
            return Vector2.new(xScale * vx + xOffset, yScale * vy + yOffset)
        else
            if not instance.Position or not instance.Size then return Vector2.new(0,0) end
            return Vector2.new(instance.Position.x + xScale * instance.Size.x + xOffset,
                               instance.Position.y + yScale * instance.Size.y + yOffset)
        end
    end

    function utility:Create(instanceType, instanceOffset, instanceProperties, instanceParent)
        instanceType = instanceType or "Frame"
        local instance = nil
        if instanceType == "Frame" or instanceType == "frame" then
            instance = safeDraw("Square", {
                Visible = true, Filled = true, Thickness = 0,
                Color = Color3.fromRGB(255,255,255),
                Size = Vector2.new(100,100),
                Position = Vector2.new(0,0),
                ZIndex = 50,
                Transparency = library.shared.initialized and 1 or 0
            })
        elseif instanceType == "TextLabel" or instanceType == "textlabel" then
            instance = safeDraw("Text", {
                Font = 3, Visible = true, Outline = true, Center = false,
                Color = Color3.fromRGB(255,255,255),
                ZIndex = 50,
                Transparency = library.shared.initialized and 1 or 0
            })
        elseif instanceType == "Triangle" or instanceType == "triangle" then
            instance = safeDraw("Triangle", {
                Visible = true, Filled = true, Thickness = 0,
                Color = Color3.fromRGB(255,255,255),
                ZIndex = 50,
                Transparency = library.shared.initialized and 1 or 0
            })
        elseif instanceType == "Image" or instanceType == "image" then
            instance = safeDraw("Text", {
                Font = 3, Visible = true, Outline = true, Center = true,
                Color = Color3.fromRGB(255,255,255),
                ZIndex = 55,
                Transparency = library.shared.initialized and 1 or 0,
                Text = "▼"
            })
        elseif instanceType == "Circle" or instanceType == "circle" then
            instance = safeDraw("Circle", {
                Visible = false, Color = Color3.fromRGB(255,0,0),
                Thickness = 1, NumSides = 30, Filled = false,
                Transparency = 1, ZIndex = 50, Radius = 50,
                Transparency = library.shared.initialized and 1 or 0
            })
        elseif instanceType == "Quad" or instanceType == "quad" then
            instance = safeDraw("Quad", {
                Visible = false, Color = Color3.fromRGB(255,255,255),
                Thickness = 1.5, Transparency = 1, ZIndex = 50, Filled = false,
                Transparency = library.shared.initialized and 1 or 0
            })
        elseif instanceType == "Line" or instanceType == "line" then
            instance = safeDraw("Line", {
                Visible = false, Color = Color3.fromRGB(255,255,255),
                Thickness = 1.5, Transparency = 1, ZIndex = 50,
                Transparency = library.shared.initialized and 1 or 0
            })
        end
        if not instance then return nil end

        local instanceProperties = instanceProperties or {}
        local instanceHidden = false
        for i, v in pairs(instanceProperties) do
            if i == "Hidden" or i == "hidden" then instanceHidden = true
            else
                if library.shared.initialized then
                    pcall(function() instance[i] = v end)
                else
                    if i ~= "Transparency" then pcall(function() instance[i] = v end) end
                end
            end
        end

        if not instanceHidden then
            library.drawings[#library.drawings + 1] = { instance, instanceOffset, instanceProperties["Transparency"] or 1 }
        else
            library.hidden[#library.hidden + 1] = { instance }
        end

        if instanceParent then instanceParent[#instanceParent + 1] = instance end
        return instance
    end

    function utility:UpdateOffset(instance, instanceOffset)
        for i, v in pairs(library.drawings) do
            if v[1] == instance then v[2] = instanceOffset end
        end
    end

    function utility:UpdateTransparency(instance, instanceTransparency)
        for i, v in pairs(library.drawings) do
            if v[1] == instance then v[3] = instanceTransparency end
        end
    end

    function utility:Remove(instance, hidden)
        local ind = 0
        for i, v in pairs(hidden and library.hidden or library.drawings) do
            if v[1] == instance then
                ind = i
                if hidden then v[1] = nil else v[2] = nil; v[1] = nil end
            end
        end
        table.remove(hidden and library.hidden or library.drawings, ind)
        pcall(function() instance:Remove() end)
    end

    function utility:GetSubPrefix(str) end

    -- // FIXED – Safe Connection
    function utility:Connection(connectionType, connectionCallback)
        if not connectionType or not connectionType.Connect then
            return { Disconnect = function() end, Connected = false }
        end
        local ok, conn = pcall(function() return connectionType:Connect(connectionCallback) end)
        if ok and conn then
            library.connections[#library.connections + 1] = conn
            return conn
        end
        return { Disconnect = function() end, Connected = false }
    end

    function utility:Disconnect(connection)
        for i, v in pairs(library.connections) do
            if v == connection then
                library.connections[i] = nil
                pcall(function() v:Disconnect() end)
            end
        end
    end

    function utility:MouseLocation()
        return uis:GetMouseLocation()
    end

    function utility:MouseOverDrawing(values, valuesAdd)
        local valuesAdd = valuesAdd or {}
        local values = {
            (values[1] or 0) + (valuesAdd[1] or 0),
            (values[2] or 0) + (valuesAdd[2] or 0),
            (values[3] or 0) + (valuesAdd[3] or 0),
            (values[4] or 0) + (valuesAdd[4] or 0)
        }
        local mouse = utility:MouseLocation()
        return (mouse.x >= values[1] and mouse.x <= values[3]) and
               (mouse.y >= values[2] and mouse.y <= values[4])
    end

    function utility:GetTextBounds(text, textSize, font)
        local textlabel = utility:Create("TextLabel", { Vector2.new(0,0) }, {
            Text = text, Size = textSize, Font = font, Hidden = true
        })
        if not textlabel then return Vector2.new(0,0) end
        local bounds = textlabel.TextBounds or Vector2.new(0,0)
        utility:Remove(textlabel, true)
        return bounds
    end

    function utility:GetScreenSize()
        local ok, vx, vy = pcall(function()
            return ws.CurrentCamera.ViewportSize.x, ws.CurrentCamera.ViewportSize.y
        end)
        if ok then return Vector2.new(vx, vy) else return Vector2.new(800,600) end
    end

    function utility:LoadImage(instance, imageName, imageLink) end

    function utility:Lerp(instance, instanceTo, instanceTime)
        local currentTime = 0
        local currentIndex = {}
        local connection
        for i, v in pairs(instanceTo) do currentIndex[i] = instance[i] end
        local function lerp()
            for i, v in pairs(instanceTo) do
                instance[i] = ((v - currentIndex[i]) * currentTime / instanceTime) + currentIndex[i]
            end
        end
        connection = rs.RenderStepped:Connect(function(delta)
            if currentTime < instanceTime then
                currentTime = currentTime + delta
                lerp()
            else
                connection:Disconnect()
            end
        end)
    end

    function utility:Combine(table1, table2)
        local table3 = {}
        for i, v in pairs(table1) do table3[i] = v end
        local t = #table3
        for z, x in pairs(table2) do table3[z + t] = x end
        return table3
    end

    function utility:CreateFOVCircle(info)
        local info = info or {}
        local radius = info.Radius or 100
        local color = info.Color or Color3.fromRGB(255,0,0)
        local transparency = info.Transparency or 0.5
        local thickness = info.Thickness or 1.5
        local filled = info.Filled or false
        local position = info.Position or utility:GetScreenSize() / 2
        local visible = info.Visible or false
        local zIndex = info.ZIndex or 60

        local circle = safeDraw("Circle", {
            Radius = radius,
            Color = color,
            Transparency = transparency,
            Thickness = thickness,
            Filled = filled,
            Visible = visible,
            Position = position,
            ZIndex = zIndex
        })
        if not circle then return nil end
        library.drawings[#library.drawings + 1] = { circle, { Vector2.new(0,0) }, transparency }
        return circle
    end
end

-- // Library Main – all events use onDrawingClick (UIS)
do
    library.__index = library
    pages.__index = pages
    sections.__index = sections

    function library:New(info)
        local info = info or {}
        local name = info.name or info.Name or info.title or info.Title or "UI Title"
        local size = info.size or info.Size or Vector2.new(504, 604)
        local accent = info.accent or info.Accent or info.color or info.Color or theme.accent
        theme.accent = accent

        local window = {
            pages = {},
            isVisible = false,
            uibind = Enum.KeyCode.Z,
            currentPage = nil,
            fading = false,
            dragging = false,
            drag = Vector2.new(0,0),
            currentContent = {
                frame = nil,
                dropdown = nil,
                multibox = nil,
                colorpicker = nil,
                keybind = nil
            }
        }

        local main_frame = utility:Create("Frame", { Vector2.new(0,0) }, {
            Size = utility:Size(0, size.X, 0, size.Y),
            Position = utility:Position(0.5, -(size.X/2), 0.5, -(size.Y/2)),
            Color = theme.outline
        })
        if not main_frame then warn("Failed to create main frame"); return nil end
        window.main_frame = main_frame

        local frame_inline = utility:Create("Frame", { Vector2.new(1,1), main_frame }, {
            Size = utility:Size(1, -2, 1, -2, main_frame),
            Position = utility:Position(0, 1, 0, 1, main_frame),
            Color = theme.accent
        })
        local inner_frame = utility:Create("Frame", { Vector2.new(1,1), frame_inline }, {
            Size = utility:Size(1, -2, 1, -2, frame_inline),
            Position = utility:Position(0, 1, 0, 1, frame_inline),
            Color = theme.light_contrast
        })
        local title = utility:Create("TextLabel", { Vector2.new(4,2), inner_frame }, {
            Text = name, Size = theme.textsize, Font = theme.font,
            Color = theme.textcolor, OutlineColor = theme.textborder,
            Position = utility:Position(0, 4, 0, 2, inner_frame)
        })
        local inner_frame_inline = utility:Create("Frame", { Vector2.new(4,18), inner_frame }, {
            Size = utility:Size(1, -8, 1, -22, inner_frame),
            Position = utility:Position(0, 4, 0, 18, inner_frame),
            Color = theme.inline
        })
        local inner_frame_inline2 = utility:Create("Frame", { Vector2.new(1,1), inner_frame_inline }, {
            Size = utility:Size(1, -2, 1, -2, inner_frame_inline),
            Position = utility:Position(0, 1, 0, 1, inner_frame_inline),
            Color = theme.outline
        })
        local back_frame = utility:Create("Frame", { Vector2.new(1,1), inner_frame_inline2 }, {
            Size = utility:Size(1, -2, 1, -2, inner_frame_inline2),
            Position = utility:Position(0, 1, 0, 1, inner_frame_inline2),
            Color = theme.dark_contrast
        })
        window.back_frame = back_frame

        -- ===== Page method =====
        function window:Page(info)
            local info = info or {}
            local name = info.name or info.Name or "Page"
            local page = {
                name = name,
                sections = { left = {}, right = {} },
                drawings = {},
                window = window,
                active = false,
                tab = nil
            }
            local tab_size = utility:GetTextBounds(name, theme.textsize, theme.font)
            local tab = utility:Create("Frame", { Vector2.new(0,0), back_frame }, {
                Size = utility:Size(0, tab_size.X + 14, 0, 18),
                Position = utility:Position(0, 4 + (#window.pages * (tab_size.X + 14 + 4)), 0, 1, back_frame),
                Color = theme.outline,
                ZIndex = 51
            })
            if not tab then warn("Failed to create tab for page: "..name); return nil end
            local tab_inline = utility:Create("Frame", { Vector2.new(1,1), tab }, {
                Size = utility:Size(1, -2, 1, -2, tab),
                Position = utility:Position(0, 1, 0, 1, tab),
                Color = theme.light_contrast,
                ZIndex = 51
            })
            local tab_text = utility:Create("TextLabel", { Vector2.new(7,3), tab }, {
                Text = name, Size = theme.textsize, Font = theme.font,
                Color = theme.textcolor, OutlineColor = theme.textborder,
                Position = utility:Position(0, 7, 0, 3, tab),
                ZIndex = 52
            })
            page.tab = { outline = tab, inline = tab_inline, text = tab_text }

            -- Tab click via UIS
            local function isMouseOverTab()
                local mouse = uis:GetMouseLocation()
                return mouse.x >= tab.Position.x and mouse.x <= tab.Position.x + tab.Size.x
                   and mouse.y >= tab.Position.y and mouse.y <= tab.Position.y + tab.Size.y
            end

            local function selectPage()
                if window.currentPage then
                    for i, v in pairs(window.currentPage.sections) do
                        for z, x in pairs(v) do
                            for _, d in pairs(x.drawings) do
                                pcall(function() d.Visible = false end)
                            end
                        end
                    end
                    if window.currentPage.tab and window.currentPage.tab.inline then
                        window.currentPage.tab.inline.Color = theme.light_contrast
                    end
                end
                window.currentPage = page
                if page.tab and page.tab.inline then
                    page.tab.inline.Color = theme.accent
                end
                for i, v in pairs(page.sections) do
                    for z, x in pairs(v) do
                        for _, d in pairs(x.drawings) do
                            pcall(function() d.Visible = true end)
                        end
                    end
                end
            end

            local clickConn = uis.InputBegan:Connect(function(input, processed)
                if processed then return end
                if input.UserInputType == Enum.UserInputType.MouseButton1 then
                    if isMouseOverTab() and window.currentPage ~= page then
                        selectPage()
                    end
                end
            end)
            library.connections[#library.connections + 1] = clickConn

            if #window.pages == 0 then selectPage() end
            window.pages[#window.pages + 1] = page

            -- ===== Section method =====
            function page:Section(info)
                local info = info or {}
                local name = info.name or info.Name or "Section"
                local side = info.side or info.Side or "Left"
                local size = info.size or info.Size or 220
                local section = {
                    name = name, side = side, size = size,
                    drawings = {}, buttons = {}, pointers = {},
                    window = window, page = page,
                    yOffset = 18
                }

                local frame_outline = utility:Create("Frame", { Vector2.new(0,0), back_frame }, {
                    Size = utility:Size(0, size, 0, 0),
                    Position = utility:Position(side == "Left" and 0 or 1, side == "Left" and 4 or -(size+4), 0, 22, back_frame),
                    Color = theme.outline,
                    ZIndex = 51,
                    Visible = false
                })
                if not frame_outline then warn("Failed to create section: "..name); return nil end
                local frame_inline = utility:Create("Frame", { Vector2.new(1,1), frame_outline }, {
                    Size = utility:Size(1, -2, 1, -2, frame_outline),
                    Position = utility:Position(0, 1, 0, 1, frame_outline),
                    Color = theme.inline, ZIndex = 51, Visible = false
                })
                local frame_inner = utility:Create("Frame", { Vector2.new(1,1), frame_inline }, {
                    Size = utility:Size(1, -2, 1, -2, frame_inline),
                    Position = utility:Position(0, 1, 0, 1, frame_inline),
                    Color = theme.dark_contrast, ZIndex = 51, Visible = false
                })
                local section_title = utility:Create("TextLabel", { Vector2.new(4,2), frame_outline }, {
                    Text = name, Size = theme.textsize, Font = theme.font,
                    Color = theme.textcolor, OutlineColor = theme.textborder,
                    Position = utility:Position(0, 4, 0, 2, frame_outline),
                    ZIndex = 52, Visible = false
                })
                section.frame = frame_outline
                section.drawings = { frame_outline, frame_inline, frame_inner, section_title }

                local sideKey = side:lower() == "left" and "left" or "right"
                page.sections[sideKey][#page.sections[sideKey] + 1] = section

                -- ===== Element creator =====
                function section:AddElement(elementType, elementInfo, elementCallback)
                    local elementInfo = elementInfo or {}
                    local frame = section.frame
                    local y = section.yOffset
                    local elem = nil

                    if elementType == "Toggle" then
                        local default = elementInfo.Default or false
                        local name = elementInfo.Name or "Toggle"
                        local pointer = elementInfo.Pointer

                        local toggle_outline = utility:Create("Frame", { Vector2.new(4, y), frame }, {
                            Size = utility:Size(1, -8, 0, 18, frame),
                            Position = utility:Position(0, 4, 0, y, frame),
                            Color = theme.outline, ZIndex = 52, Visible = true
                        })
                        if not toggle_outline then return nil end
                        local toggle_inline = utility:Create("Frame", { Vector2.new(1,1), toggle_outline }, {
                            Size = utility:Size(1, -2, 1, -2, toggle_outline),
                            Position = utility:Position(0, 1, 0, 1, toggle_outline),
                            Color = theme.inline, ZIndex = 52, Visible = true
                        })
                        local toggle_frame = utility:Create("Frame", { Vector2.new(1,1), toggle_inline }, {
                            Size = utility:Size(1, -2, 1, -2, toggle_inline),
                            Position = utility:Position(0, 1, 0, 1, toggle_inline),
                            Color = theme.dark_contrast, ZIndex = 52, Visible = true
                        })
                        local toggle_text = utility:Create("TextLabel", { Vector2.new(4,3), toggle_outline }, {
                            Text = name, Size = theme.textsize, Font = theme.font,
                            Color = theme.textcolor, OutlineColor = theme.textborder,
                            Position = utility:Position(0, 4, 0, 3, toggle_outline),
                            ZIndex = 53, Visible = true
                        })
                        local toggle_indicator = utility:Create("Frame", { Vector2.new(1,0), toggle_outline }, {
                            Size = utility:Size(0, 10, 0, 10),
                            Position = utility:Position(1, -14, 0.5, -5, toggle_outline),
                            Color = default and theme.accent or theme.outline,
                            ZIndex = 53, Visible = true
                        })
                        local toggle_value = default

                        local function toggle()
                            toggle_value = not toggle_value
                            toggle_indicator.Color = toggle_value and theme.accent or theme.outline
                            if elementCallback then elementCallback(toggle_value) end
                            if pointer then
                                library.pointers[pointer] = {
                                    Get = function() return toggle_value end,
                                    Set = function(v) toggle_value = v; toggle_indicator.Color = v and theme.accent or theme.outline end
                                }
                            end
                        end

                        onDrawingClick(toggle_outline, toggle)

                        elem = {
                            Get = function() return toggle_value end,
                            Set = function(v) toggle_value = v; toggle_indicator.Color = v and theme.accent or theme.outline end,
                            Toggle = toggle,
                            Keybind = function(info) return section:AddElement("Keybind", info) end,
                            Colorpicker = function(info) return section:AddElement("Colorpicker", info) end
                        }
                        section.drawings = utility:Combine(section.drawings, { toggle_outline, toggle_inline, toggle_frame, toggle_text, toggle_indicator })
                        section.yOffset = y + 22

                    elseif elementType == "Slider" then
                        local min = elementInfo.Minimum or 0
                        local max = elementInfo.Maximum or 100
                        local default = elementInfo.Default or 50
                        local decimals = elementInfo.Decimals or 0
                        local name = elementInfo.Name or "Slider"
                        local pointer = elementInfo.Pointer

                        local slider_outline = utility:Create("Frame", { Vector2.new(4, y), frame }, {
                            Size = utility:Size(1, -8, 0, 32, frame),
                            Position = utility:Position(0, 4, 0, y, frame),
                            Color = theme.outline, ZIndex = 52, Visible = true
                        })
                        if not slider_outline then return nil end
                        local slider_inline = utility:Create("Frame", { Vector2.new(1,1), slider_outline }, {
                            Size = utility:Size(1, -2, 1, -2, slider_outline),
                            Position = utility:Position(0, 1, 0, 1, slider_outline),
                            Color = theme.inline, ZIndex = 52, Visible = true
                        })
                        local slider_frame = utility:Create("Frame", { Vector2.new(1,1), slider_inline }, {
                            Size = utility:Size(1, -2, 1, -2, slider_inline),
                            Position = utility:Position(0, 1, 0, 1, slider_inline),
                            Color = theme.dark_contrast, ZIndex = 52, Visible = true
                        })
                        local slider_text = utility:Create("TextLabel", { Vector2.new(4,2), slider_outline }, {
                            Text = name .. ": " .. tostring(default),
                            Size = theme.textsize, Font = theme.font,
                            Color = theme.textcolor, OutlineColor = theme.textborder,
                            Position = utility:Position(0, 4, 0, 2, slider_outline),
                            ZIndex = 53, Visible = true
                        })
                        local slider_bar = utility:Create("Frame", { Vector2.new(4,18), slider_outline }, {
                            Size = utility:Size(1, -8, 0, 2, slider_outline),
                            Position = utility:Position(0, 4, 0, 18, slider_outline),
                            Color = theme.inline, ZIndex = 53, Visible = true
                        })
                        local slider_fill = utility:Create("Frame", { Vector2.new(4,18), slider_outline }, {
                            Size = utility:Size(((default - min) / (max - min)), -8, 0, 2, slider_outline),
                            Position = utility:Position(0, 4, 0, 18, slider_outline),
                            Color = theme.accent, ZIndex = 54, Visible = true
                        })
                        local slider_value = default

                        local function updateSlider(mouseX)
                            local barX = slider_bar.Position.x
                            local barW = slider_bar.Size.x
                            local percent = math.clamp((mouseX - barX) / barW, 0, 1)
                            local val = min + (max - min) * percent
                            local rounded = tonumber(string.format("%." .. tostring(decimals) .. "f", val))
                            slider_value = math.clamp(rounded, min, max)
                            slider_fill.Size = utility:Size(((slider_value - min) / (max - min)), -8, 0, 2, slider_outline)
                            slider_text.Text = name .. ": " .. tostring(slider_value)
                            if elementCallback then elementCallback(slider_value) end
                            if pointer then
                                library.pointers[pointer] = {
                                    Get = function() return slider_value end,
                                    Set = function(v) slider_value = math.clamp(v, min, max); slider_fill.Size = utility:Size(((slider_value - min) / (max - min)), -8, 0, 2, slider_outline); slider_text.Text = name .. ": " .. tostring(slider_value) end
                                }
                            end
                        end

                        local dragging = false
                        onDrawingClick(slider_bar, function() dragging = true end)
                        uis.InputEnded:Connect(function(input)
                            if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
                        end)
                        rs.RenderStepped:Connect(function()
                            if dragging then
                                local mouse = uis:GetMouseLocation()
                                updateSlider(mouse.x)
                            end
                        end)

                        elem = {
                            Get = function() return slider_value end,
                            Set = function(v) slider_value = math.clamp(v, min, max); slider_fill.Size = utility:Size(((slider_value - min) / (max - min)), -8, 0, 2, slider_outline); slider_text.Text = name .. ": " .. tostring(slider_value) end
                        }
                        section.drawings = utility:Combine(section.drawings, { slider_outline, slider_inline, slider_frame, slider_text, slider_bar, slider_fill })
                        section.yOffset = y + 36

                    elseif elementType == "Dropdown" then
                        local options = elementInfo.Options or {}
                        local default = elementInfo.Default or options[1] or ""
                        local name = elementInfo.Name or "Dropdown"
                        local pointer = elementInfo.Pointer

                        local dropdown_outline = utility:Create("Frame", { Vector2.new(4, y), frame }, {
                            Size = utility:Size(1, -8, 0, 18, frame),
                            Position = utility:Position(0, 4, 0, y, frame),
                            Color = theme.outline, ZIndex = 52, Visible = true
                        })
                        if not dropdown_outline then return nil end
                        local dropdown_inline = utility:Create("Frame", { Vector2.new(1,1), dropdown_outline }, {
                            Size = utility:Size(1, -2, 1, -2, dropdown_outline),
                            Position = utility:Position(0, 1, 0, 1, dropdown_outline),
                            Color = theme.inline, ZIndex = 52, Visible = true
                        })
                        local dropdown_frame = utility:Create("Frame", { Vector2.new(1,1), dropdown_inline }, {
                            Size = utility:Size(1, -2, 1, -2, dropdown_inline),
                            Position = utility:Position(0, 1, 0, 1, dropdown_inline),
                            Color = theme.dark_contrast, ZIndex = 52, Visible = true
                        })
                        local dropdown_text = utility:Create("TextLabel", { Vector2.new(4,3), dropdown_outline }, {
                            Text = name .. ": " .. tostring(default),
                            Size = theme.textsize, Font = theme.font,
                            Color = theme.textcolor, OutlineColor = theme.textborder,
                            Position = utility:Position(0, 4, 0, 3, dropdown_outline),
                            ZIndex = 53, Visible = true
                        })
                        local dropdown_arrow = utility:Create("Image", { Vector2.new(1,0), dropdown_outline }, {
                            Position = utility:Position(1, -18, 0.5, -8, dropdown_outline),
                            Size = utility:Size(0, 12, 0, 16),
                            ZIndex = 53, Visible = true
                        })
                        dropdown_arrow.Text = "▼"

                        local open = false
                        local holder = { drawings = {}, buttons = {} }

                        local function closeDropdown()
                            open = false
                            dropdown_arrow.Text = "▼"
                            for _, d in pairs(holder.drawings) do utility:Remove(d) end
                            holder.drawings = {}
                            holder.buttons = {}
                            holder.inline = nil
                            if window.currentContent.dropdown then
                                window.currentContent.frame = nil
                                window.currentContent.dropdown = nil
                            end
                        end

                        local function openDropdown()
                            if window.currentContent.dropdown and window.currentContent.dropdown ~= holder then
                                window:CloseContent()
                            end
                            open = true
                            dropdown_arrow.Text = "▲"
                            window.currentContent.frame = dropdown_outline
                            window.currentContent.dropdown = holder

                            local yOff = 0
                            for _, opt in pairs(options) do
                                local opt_outline = utility:Create("Frame", { Vector2.new(4, 18 + yOff), dropdown_outline }, {
                                    Size = utility:Size(1, -8, 0, 18, dropdown_outline),
                                    Position = utility:Position(0, 4, 0, 18 + yOff, dropdown_outline),
                                    Color = theme.outline, ZIndex = 53, Visible = true
                                })
                                local opt_inline = utility:Create("Frame", { Vector2.new(1,1), opt_outline }, {
                                    Size = utility:Size(1, -2, 1, -2, opt_outline),
                                    Position = utility:Position(0, 1, 0, 1, opt_outline),
                                    Color = theme.inline, ZIndex = 53, Visible = true
                                })
                                local opt_frame = utility:Create("Frame", { Vector2.new(1,1), opt_inline }, {
                                    Size = utility:Size(1, -2, 1, -2, opt_inline),
                                    Position = utility:Position(0, 1, 0, 1, opt_inline),
                                    Color = theme.dark_contrast, ZIndex = 53, Visible = true
                                })
                                local opt_text = utility:Create("TextLabel", { Vector2.new(4,3), opt_outline }, {
                                    Text = opt, Size = theme.textsize, Font = theme.font,
                                    Color = theme.textcolor, OutlineColor = theme.textborder,
                                    Position = utility:Position(0, 4, 0, 3, opt_outline),
                                    ZIndex = 54, Visible = true
                                })
                                table.insert(holder.drawings, opt_outline)
                                table.insert(holder.drawings, opt_inline)
                                table.insert(holder.drawings, opt_frame)
                                table.insert(holder.drawings, opt_text)
                                table.insert(holder.buttons, opt_outline)

                                onDrawingClick(opt_outline, function()
                                    dropdown_text.Text = name .. ": " .. tostring(opt)
                                    if pointer then
                                        library.pointers[pointer] = {
                                            Get = function() return opt end,
                                            Set = function(v) for _, o in pairs(options) do if o == v then dropdown_text.Text = name .. ": " .. tostring(v) end end end
                                        }
                                    end
                                    if elementCallback then elementCallback(opt) end
                                    closeDropdown()
                                end)
                                yOff = yOff + 18
                            end
                            holder.inline = dropdown_inline
                        end

                        onDrawingClick(dropdown_outline, function()
                            if open then closeDropdown() else openDropdown() end
                        end)

                        elem = {
                            Get = function() return string.match(dropdown_text.Text, ": (.+)") or default end,
                            Set = function(v) for _, o in pairs(options) do if o == v then dropdown_text.Text = name .. ": " .. tostring(v) end end end
                        }
                        section.drawings = utility:Combine(section.drawings, { dropdown_outline, dropdown_inline, dropdown_frame, dropdown_text, dropdown_arrow })
                        section.yOffset = y + 22

                    elseif elementType == "Multibox" then
                        local options = elementInfo.Options or {}
                        local default = elementInfo.Default or {}
                        local min = elementInfo.Minimum or 1
                        local name = elementInfo.Name or "Multibox"
                        local pointer = elementInfo.Pointer

                        local mb_outline = utility:Create("Frame", { Vector2.new(4, y), frame }, {
                            Size = utility:Size(1, -8, 0, 18, frame),
                            Position = utility:Position(0, 4, 0, y, frame),
                            Color = theme.outline, ZIndex = 52, Visible = true
                        })
                        if not mb_outline then return nil end
                        local mb_inline = utility:Create("Frame", { Vector2.new(1,1), mb_outline }, {
                            Size = utility:Size(1, -2, 1, -2, mb_outline),
                            Position = utility:Position(0, 1, 0, 1, mb_outline),
                            Color = theme.inline, ZIndex = 52, Visible = true
                        })
                        local mb_frame = utility:Create("Frame", { Vector2.new(1,1), mb_inline }, {
                            Size = utility:Size(1, -2, 1, -2, mb_inline),
                            Position = utility:Position(0, 1, 0, 1, mb_inline),
                            Color = theme.dark_contrast, ZIndex = 52, Visible = true
                        })
                        local mb_text = utility:Create("TextLabel", { Vector2.new(4,3), mb_outline }, {
                            Text = name .. ": " .. table.concat(default, ", "),
                            Size = theme.textsize, Font = theme.font,
                            Color = theme.textcolor, OutlineColor = theme.textborder,
                            Position = utility:Position(0, 4, 0, 3, mb_outline),
                            ZIndex = 53, Visible = true
                        })
                        local mb_arrow = utility:Create("Image", { Vector2.new(1,0), mb_outline }, {
                            Position = utility:Position(1, -18, 0.5, -8, mb_outline),
                            Size = utility:Size(0, 12, 0, 16),
                            ZIndex = 53, Visible = true
                        })
                        mb_arrow.Text = "▼"

                        local open = false
                        local holder = { drawings = {}, buttons = {} }
                        local selected = {}
                        for _, v in pairs(default) do table.insert(selected, v) end

                        local function closeMultibox()
                            open = false
                            mb_arrow.Text = "▼"
                            for _, d in pairs(holder.drawings) do utility:Remove(d) end
                            holder.drawings = {}
                            holder.buttons = {}
                            holder.inline = nil
                            if window.currentContent.multibox then
                                window.currentContent.frame = nil
                                window.currentContent.multibox = nil
                            end
                        end

                        local function openMultibox()
                            if window.currentContent.multibox and window.currentContent.multibox ~= holder then
                                window:CloseContent()
                            end
                            open = true
                            mb_arrow.Text = "▲"
                            window.currentContent.frame = mb_outline
                            window.currentContent.multibox = holder

                            local yOff = 0
                            for _, opt in pairs(options) do
                                local opt_outline = utility:Create("Frame", { Vector2.new(4, 18 + yOff), mb_outline }, {
                                    Size = utility:Size(1, -8, 0, 18, mb_outline),
                                    Position = utility:Position(0, 4, 0, 18 + yOff, mb_outline),
                                    Color = theme.outline, ZIndex = 53, Visible = true
                                })
                                local opt_inline = utility:Create("Frame", { Vector2.new(1,1), opt_outline }, {
                                    Size = utility:Size(1, -2, 1, -2, opt_outline),
                                    Position = utility:Position(0, 1, 0, 1, opt_outline),
                                    Color = theme.inline, ZIndex = 53, Visible = true
                                })
                                local opt_frame = utility:Create("Frame", { Vector2.new(1,1), opt_inline }, {
                                    Size = utility:Size(1, -2, 1, -2, opt_inline),
                                    Position = utility:Position(0, 1, 0, 1, opt_inline),
                                    Color = theme.dark_contrast, ZIndex = 53, Visible = true
                                })
                                local opt_text = utility:Create("TextLabel", { Vector2.new(4,3), opt_outline }, {
                                    Text = opt, Size = theme.textsize, Font = theme.font,
                                    Color = theme.textcolor, OutlineColor = theme.textborder,
                                    Position = utility:Position(0, 4, 0, 3, opt_outline),
                                    ZIndex = 54, Visible = true
                                })
                                local check = utility:Create("Frame", { Vector2.new(1,0), opt_outline }, {
                                    Size = utility:Size(0, 10, 0, 10),
                                    Position = utility:Position(1, -14, 0.5, -5, opt_outline),
                                    Color = table.find(selected, opt) and theme.accent or theme.outline,
                                    ZIndex = 54, Visible = true
                                })
                                table.insert(holder.drawings, opt_outline)
                                table.insert(holder.drawings, opt_inline)
                                table.insert(holder.drawings, opt_frame)
                                table.insert(holder.drawings, opt_text)
                                table.insert(holder.drawings, check)
                                table.insert(holder.buttons, opt_outline)

                                onDrawingClick(opt_outline, function()
                                    if table.find(selected, opt) then
                                        if #selected > min then
                                            for i, v in pairs(selected) do if v == opt then table.remove(selected, i) break end end
                                            check.Color = theme.outline
                                        end
                                    else
                                        table.insert(selected, opt)
                                        check.Color = theme.accent
                                    end
                                    mb_text.Text = name .. ": " .. table.concat(selected, ", ")
                                    if pointer then
                                        library.pointers[pointer] = {
                                            Get = function() return selected end,
                                            Set = function(v) selected = v; mb_text.Text = name .. ": " .. table.concat(selected, ", ") end
                                        }
                                    end
                                    if elementCallback then elementCallback(selected) end
                                end)
                                yOff = yOff + 18
                            end
                            holder.inline = mb_inline
                        end

                        onDrawingClick(mb_outline, function()
                            if open then closeMultibox() else openMultibox() end
                        end)

                        elem = {
                            Get = function() return selected end,
                            Set = function(v) selected = v; mb_text.Text = name .. ": " .. table.concat(selected, ", ") end
                        }
                        section.drawings = utility:Combine(section.drawings, { mb_outline, mb_inline, mb_frame, mb_text, mb_arrow })
                        section.yOffset = y + 22

                    elseif elementType == "Colorpicker" then
                        local name = elementInfo.Name or "Color"
                        local info = elementInfo.Info or "Pick a color"
                        local default = elementInfo.Default or Color3.fromRGB(255,0,0)
                        local alpha = elementInfo.Alpha or 1
                        local pointer = elementInfo.Pointer

                        local cp_outline = utility:Create("Frame", { Vector2.new(4, y), frame }, {
                            Size = utility:Size(1, -8, 0, 18, frame),
                            Position = utility:Position(0, 4, 0, y, frame),
                            Color = theme.outline, ZIndex = 52, Visible = true
                        })
                        if not cp_outline then return nil end
                        local cp_inline = utility:Create("Frame", { Vector2.new(1,1), cp_outline }, {
                            Size = utility:Size(1, -2, 1, -2, cp_outline),
                            Position = utility:Position(0, 1, 0, 1, cp_outline),
                            Color = theme.inline, ZIndex = 52, Visible = true
                        })
                        local cp_frame = utility:Create("Frame", { Vector2.new(1,1), cp_inline }, {
                            Size = utility:Size(1, -2, 1, -2, cp_inline),
                            Position = utility:Position(0, 1, 0, 1, cp_inline),
                            Color = theme.dark_contrast, ZIndex = 52, Visible = true
                        })
                        local cp_text = utility:Create("TextLabel", { Vector2.new(4,3), cp_outline }, {
                            Text = name, Size = theme.textsize, Font = theme.font,
                            Color = theme.textcolor, OutlineColor = theme.textborder,
                            Position = utility:Position(0, 4, 0, 3, cp_outline),
                            ZIndex = 53, Visible = true
                        })
                        local cp_preview = utility:Create("Frame", { Vector2.new(1,0), cp_outline }, {
                            Size = utility:Size(0, 18, 0, 12),
                            Position = utility:Position(1, -22, 0.5, -6, cp_outline),
                            Color = default, ZIndex = 53, Visible = true
                        })
                        local cp_arrow = utility:Create("Image", { Vector2.new(1,0), cp_outline }, {
                            Position = utility:Position(1, -4, 0.5, -8, cp_outline),
                            Size = utility:Size(0, 12, 0, 16),
                            ZIndex = 53, Visible = true
                        })
                        cp_arrow.Text = "▼"

                        local open = false
                        local holder = { drawings = {} }
                        local presets = {
                            Color3.fromRGB(255,0,0), Color3.fromRGB(0,255,0), Color3.fromRGB(0,0,255),
                            Color3.fromRGB(255,255,0), Color3.fromRGB(255,0,255), Color3.fromRGB(0,255,255),
                            Color3.fromRGB(255,255,255), Color3.fromRGB(0,0,0)
                        }

                        local function closeColorpicker()
                            open = false
                            cp_arrow.Text = "▼"
                            for _, d in pairs(holder.drawings) do utility:Remove(d) end
                            holder.drawings = {}
                            if window.currentContent.colorpicker then
                                window.currentContent.frame = nil
                                window.currentContent.colorpicker = nil
                            end
                        end

                        local function openColorpicker()
                            if window.currentContent.colorpicker and window.currentContent.colorpicker ~= holder then
                                window:CloseContent()
                            end
                            open = true
                            cp_arrow.Text = "▲"
                            window.currentContent.frame = cp_outline
                            window.currentContent.colorpicker = holder

                            local yOff = 0
                            for i = 1, #presets, 4 do
                                for j = 0, 3 do
                                    local idx = i + j
                                    if idx <= #presets then
                                        local col = presets[idx]
                                        local swatch = utility:Create("Frame", { Vector2.new(4 + j*22, 18 + yOff), cp_outline }, {
                                            Size = utility:Size(0, 18, 0, 18),
                                            Position = utility:Position(0, 4 + j*22, 0, 18 + yOff, cp_outline),
                                            Color = col, ZIndex = 53, Visible = true
                                        })
                                        table.insert(holder.drawings, swatch)
                                        onDrawingClick(swatch, function()
                                            cp_preview.Color = col
                                            if pointer then
                                                library.pointers[pointer] = {
                                                    Get = function() return { Color = col, Transparency = alpha } end,
                                                    Set = function(v) cp_preview.Color = v.Color end
                                                }
                                            end
                                            if elementCallback then elementCallback({ Color = col, Transparency = alpha }) end
                                            closeColorpicker()
                                        end)
                                    end
                                end
                                yOff = yOff + 22
                            end
                        end

                        onDrawingClick(cp_outline, function()
                            if open then closeColorpicker() else openColorpicker() end
                        end)

                        elem = {
                            Get = function() return { Color = cp_preview.Color, Transparency = alpha } end,
                            Set = function(v) cp_preview.Color = v.Color end
                        }
                        section.drawings = utility:Combine(section.drawings, { cp_outline, cp_inline, cp_frame, cp_text, cp_preview, cp_arrow })
                        section.yOffset = y + 22

                    elseif elementType == "Keybind" then
                        local name = elementInfo.Name or "Keybind"
                        local default = elementInfo.Default or Enum.KeyCode.None
                        local mode = elementInfo.Mode or "Toggle"
                        local keybindName = elementInfo.KeybindName or name
                        local pointer = elementInfo.Pointer

                        local kb_outline = utility:Create("Frame", { Vector2.new(4, y), frame }, {
                            Size = utility:Size(1, -8, 0, 18, frame),
                            Position = utility:Position(0, 4, 0, y, frame),
                            Color = theme.outline, ZIndex = 52, Visible = true
                        })
                        if not kb_outline then return nil end
                        local kb_inline = utility:Create("Frame", { Vector2.new(1,1), kb_outline }, {
                            Size = utility:Size(1, -2, 1, -2, kb_outline),
                            Position = utility:Position(0, 1, 0, 1, kb_outline),
                            Color = theme.inline, ZIndex = 52, Visible = true
                        })
                        local kb_frame = utility:Create("Frame", { Vector2.new(1,1), kb_inline }, {
                            Size = utility:Size(1, -2, 1, -2, kb_inline),
                            Position = utility:Position(0, 1, 0, 1, kb_inline),
                            Color = theme.dark_contrast, ZIndex = 52, Visible = true
                        })
                        local kb_text = utility:Create("TextLabel", { Vector2.new(4,3), kb_outline }, {
                            Text = name, Size = theme.textsize, Font = theme.font,
                            Color = theme.textcolor, OutlineColor = theme.textborder,
                            Position = utility:Position(0, 4, 0, 3, kb_outline),
                            ZIndex = 53, Visible = true
                        })
                        local kb_value = utility:Create("TextLabel", { Vector2.new(1,0), kb_outline }, {
                            Text = tostring(default.Name),
                            Size = theme.textsize, Font = theme.font,
                            Color = theme.textcolor, OutlineColor = theme.textborder,
                            Position = utility:Position(1, -4 - utility:GetTextBounds(tostring(default.Name), theme.textsize, theme.font).X, 0, 3, kb_outline),
                            ZIndex = 53, Visible = true
                        })
                        local currentKey = default
                        local listening = false
                        local modemenu = { drawings = {}, buttons = {} }

                        local function updateKeybindDisplay()
                            kb_value.Text = tostring(currentKey.Name)
                            kb_value.Position = utility:Position(1, -4 - kb_value.TextBounds.X, 0, 3, kb_outline)
                        end

                        local function closeKeybindMenu()
                            listening = false
                            for _, d in pairs(modemenu.drawings) do utility:Remove(d) end
                            modemenu.drawings = {}
                            modemenu.buttons = {}
                            modemenu.frame = nil
                            if window.currentContent.keybind then
                                window.currentContent.frame = nil
                                window.currentContent.keybind = nil
                            end
                        end

                        local function openKeybindMenu()
                            if window.currentContent.keybind and window.currentContent.keybind ~= modemenu then
                                window:CloseContent()
                            end
                            listening = true
                            window.currentContent.frame = kb_outline
                            window.currentContent.keybind = modemenu

                            local yOff = 0
                            local modes = { "Toggle", "Hold" }
                            for _, m in pairs(modes) do
                                local m_outline = utility:Create("Frame", { Vector2.new(4, 18 + yOff), kb_outline }, {
                                    Size = utility:Size(1, -8, 0, 18, kb_outline),
                                    Position = utility:Position(0, 4, 0, 18 + yOff, kb_outline),
                                    Color = theme.outline, ZIndex = 53, Visible = true
                                })
                                local m_inline = utility:Create("Frame", { Vector2.new(1,1), m_outline }, {
                                    Size = utility:Size(1, -2, 1, -2, m_outline),
                                    Position = utility:Position(0, 1, 0, 1, m_outline),
                                    Color = theme.inline, ZIndex = 53, Visible = true
                                })
                                local m_frame = utility:Create("Frame", { Vector2.new(1,1), m_inline }, {
                                    Size = utility:Size(1, -2, 1, -2, m_inline),
                                    Position = utility:Position(0, 1, 0, 1, m_inline),
                                    Color = theme.dark_contrast, ZIndex = 53, Visible = true
                                })
                                local m_text = utility:Create("TextLabel", { Vector2.new(4,3), m_outline }, {
                                    Text = m, Size = theme.textsize, Font = theme.font,
                                    Color = theme.textcolor, OutlineColor = theme.textborder,
                                    Position = utility:Position(0, 4, 0, 3, m_outline),
                                    ZIndex = 54, Visible = true
                                })
                                if m == mode then
                                    local indicator = utility:Create("Frame", { Vector2.new(1,0), m_outline }, {
                                        Size = utility:Size(0, 10, 0, 10),
                                        Position = utility:Position(1, -14, 0.5, -5, m_outline),
                                        Color = theme.accent, ZIndex = 54, Visible = true
                                    })
                                    table.insert(modemenu.drawings, indicator)
                                end
                                table.insert(modemenu.drawings, m_outline)
                                table.insert(modemenu.drawings, m_inline)
                                table.insert(modemenu.drawings, m_frame)
                                table.insert(modemenu.drawings, m_text)
                                table.insert(modemenu.buttons, m_outline)

                                onDrawingClick(m_outline, function()
                                    mode = m
                                    closeKeybindMenu()
                                    if pointer then
                                        library.pointers[pointer] = {
                                            Get = function() return { Key = currentKey, Mode = mode } end,
                                            Set = function(v) currentKey = v.Key; mode = v.Mode; updateKeybindDisplay() end
                                        }
                                    end
                                    if elementCallback then elementCallback({ Key = currentKey, Mode = mode }) end
                                end)
                                yOff = yOff + 18
                            end
                            -- instruction
                            local inst = utility:Create("TextLabel", { Vector2.new(4, 18 + yOff), kb_outline }, {
                                Text = "Press any key...",
                                Size = theme.textsize, Font = theme.font,
                                Color = theme.textcolor, OutlineColor = theme.textborder,
                                Position = utility:Position(0, 4, 0, 18 + yOff, kb_outline),
                                ZIndex = 53, Visible = true
                            })
                            table.insert(modemenu.drawings, inst)
                            modemenu.frame = kb_outline
                        end

                        onDrawingClick(kb_outline, function()
                            if listening then closeKeybindMenu() else openKeybindMenu() end
                        end)

                        local keyConn = uis.InputBegan:Connect(function(input, processed)
                            if listening and not processed then
                                if input.KeyCode ~= Enum.KeyCode.Unknown then
                                    currentKey = input.KeyCode
                                    updateKeybindDisplay()
                                    closeKeybindMenu()
                                    if pointer then
                                        library.pointers[pointer] = {
                                            Get = function() return { Key = currentKey, Mode = mode } end,
                                            Set = function(v) currentKey = v.Key; mode = v.Mode; updateKeybindDisplay() end
                                        }
                                    end
                                    if elementCallback then elementCallback({ Key = currentKey, Mode = mode }) end
                                end
                            end
                        end)
                        library.connections[#library.connections + 1] = keyConn

                        elem = {
                            Get = function() return { Key = currentKey, Mode = mode } end,
                            Set = function(v) currentKey = v.Key; mode = v.Mode; updateKeybindDisplay() end
                        }
                        section.drawings = utility:Combine(section.drawings, { kb_outline, kb_inline, kb_frame, kb_text, kb_value })
                        section.yOffset = y + 22

                    elseif elementType == "Button" then
                        local name = elementInfo.Name or "Button"
                        local callback = elementInfo.Callback or function() end

                        local btn_outline = utility:Create("Frame", { Vector2.new(4, y), frame }, {
                            Size = utility:Size(1, -8, 0, 18, frame),
                            Position = utility:Position(0, 4, 0, y, frame),
                            Color = theme.outline, ZIndex = 52, Visible = true
                        })
                        if not btn_outline then return nil end
                        local btn_inline = utility:Create("Frame", { Vector2.new(1,1), btn_outline }, {
                            Size = utility:Size(1, -2, 1, -2, btn_outline),
                            Position = utility:Position(0, 1, 0, 1, btn_outline),
                            Color = theme.inline, ZIndex = 52, Visible = true
                        })
                        local btn_frame = utility:Create("Frame", { Vector2.new(1,1), btn_inline }, {
                            Size = utility:Size(1, -2, 1, -2, btn_inline),
                            Position = utility:Position(0, 1, 0, 1, btn_inline),
                            Color = theme.dark_contrast, ZIndex = 52, Visible = true
                        })
                        local btn_text = utility:Create("TextLabel", { Vector2.new(4,3), btn_outline }, {
                            Text = name, Size = theme.textsize, Font = theme.font,
                            Color = theme.textcolor, OutlineColor = theme.textborder,
                            Position = utility:Position(0, 4, 0, 3, btn_outline),
                            ZIndex = 53, Visible = true
                        })
                        onDrawingClick(btn_outline, callback)

                        elem = { Click = callback }
                        section.drawings = utility:Combine(section.drawings, { btn_outline, btn_inline, btn_frame, btn_text })
                        section.yOffset = y + 22

                    elseif elementType == "Label" then
                        local text = elementInfo.Name or ""
                        local middle = elementInfo.Middle or false

                        local lbl = utility:Create("TextLabel", { Vector2.new(4, y), frame }, {
                            Text = text, Size = theme.textsize, Font = theme.font,
                            Color = theme.textcolor, OutlineColor = theme.textborder,
                            Position = utility:Position(middle and 0.5 or 0, middle and 0 or 4, 0, y + (middle and 0 or 2), frame),
                            Center = middle or false, ZIndex = 52, Visible = true
                        })
                        section.drawings = utility:Combine(section.drawings, { lbl })
                        section.yOffset = y + (middle and 18 or 20)

                    elseif elementType == "ConfigBox" then
                        local cb = utility:Create("TextLabel", { Vector2.new(4, y), frame }, {
                            Text = "Config system placeholder",
                            Size = theme.textsize, Font = theme.font,
                            Color = theme.textcolor, OutlineColor = theme.textborder,
                            Position = utility:Position(0, 4, 0, y, frame),
                            ZIndex = 52, Visible = true
                        })
                        section.drawings = utility:Combine(section.drawings, { cb })
                        section.yOffset = y + 20

                    elseif elementType == "ButtonHolder" then
                        local buttons = elementInfo.Buttons or {}
                        local holder_outline = utility:Create("Frame", { Vector2.new(4, y), frame }, {
                            Size = utility:Size(1, -8, 0, 22, frame),
                            Position = utility:Position(0, 4, 0, y, frame),
                            Color = theme.outline, ZIndex = 52, Visible = true
                        })
                        if not holder_outline then return nil end
                        local holder_inline = utility:Create("Frame", { Vector2.new(1,1), holder_outline }, {
                            Size = utility:Size(1, -2, 1, -2, holder_outline),
                            Position = utility:Position(0, 1, 0, 1, holder_outline),
                            Color = theme.inline, ZIndex = 52, Visible = true
                        })
                        local holder_frame = utility:Create("Frame", { Vector2.new(1,1), holder_inline }, {
                            Size = utility:Size(1, -2, 1, -2, holder_inline),
                            Position = utility:Position(0, 1, 0, 1, holder_inline),
                            Color = theme.dark_contrast, ZIndex = 52, Visible = true
                        })
                        section.drawings = utility:Combine(section.drawings, { holder_outline, holder_inline, holder_frame })

                        local spacing = (holder_outline.Size.x - 8) / #buttons
                        for i, btn in pairs(buttons) do
                            local b_out = utility:Create("Frame", { Vector2.new(4 + (i-1)*spacing, 2), holder_outline }, {
                                Size = utility:Size(0, spacing - 2, 0, 18, holder_outline),
                                Position = utility:Position(0, 4 + (i-1)*spacing, 0, 2, holder_outline),
                                Color = theme.accent, ZIndex = 53, Visible = true
                            })
                            local b_text = utility:Create("TextLabel", { Vector2.new(0,0), b_out }, {
                                Text = btn[1], Size = theme.textsize, Font = theme.font,
                                Color = theme.textcolor, OutlineColor = theme.textborder,
                                Center = true,
                                Position = utility:Position(0.5, 0, 0.5, 0, b_out),
                                ZIndex = 54, Visible = true
                            })
                            onDrawingClick(b_out, btn[2])
                            section.drawings = utility:Combine(section.drawings, { b_out, b_text })
                        end
                        section.yOffset = y + 26

                    elseif elementType == "Circle" then
                        local radius = elementInfo.Radius or 100
                        local color = elementInfo.Color or Color3.fromRGB(255,0,0)
                        local transparency = elementInfo.Transparency or 0.5
                        local thickness = elementInfo.Thickness or 1.5
                        local filled = elementInfo.Filled or false
                        local position = elementInfo.Position or utility:GetScreenSize() / 2
                        local visible = elementInfo.Visible or false
                        local pointer = elementInfo.Pointer

                        local circle = safeDraw("Circle", {
                            Radius = radius,
                            Color = color,
                            Transparency = transparency,
                            Thickness = thickness,
                            Filled = filled,
                            Visible = visible,
                            Position = position,
                            ZIndex = 60
                        })
                        if not circle then return nil end
                        library.drawings[#library.drawings + 1] = { circle, { Vector2.new(0,0) }, transparency }

                        elem = {
                            Get = function() return circle end,
                            Set = function(props)
                                for k, v in pairs(props) do
                                    pcall(function() circle[k] = v end)
                                end
                            end,
                            Remove = function() utility:Remove(circle) end
                        }
                        if pointer then
                            library.pointers[pointer] = {
                                Get = function() return circle end,
                                Set = function(props)
                                    for k, v in pairs(props) do pcall(function() circle[k] = v end) end
                                end
                            }
                        end
                    end

                    return elem
                end

                -- Wrappers
                function section:Toggle(info) return self:AddElement("Toggle", info) end
                function section:Slider(info) return self:AddElement("Slider", info) end
                function section:Dropdown(info) return self:AddElement("Dropdown", info) end
                function section:Multibox(info) return self:AddElement("Multibox", info) end
                function section:Colorpicker(info) return self:AddElement("Colorpicker", info) end
                function section:Keybind(info) return self:AddElement("Keybind", info) end
                function section:Button(info) return self:AddElement("Button", info) end
                function section:Label(info) return self:AddElement("Label", info) end
                function section:ConfigBox(info) return self:AddElement("ConfigBox", info) end
                function section:ButtonHolder(info) return self:AddElement("ButtonHolder", info) end
                function section:Circle(info) return self:AddElement("Circle", info) end

                return section
            end

            return page
        end

        -- MultiSection
        function window:MultiSection(info)
            local info = info or {}
            local sections = info.Sections or {}
            local side = info.Side or "Left"
            local size = info.Size or 200
            local page = window.currentPage
            local results = {}
            for _, name in pairs(sections) do
                local s = page:Section({ Name = name, Side = side, Size = size })
                table.insert(results, s)
            end
            return unpack(results)
        end

        -- Watermark / KeybindsList (placeholders)
        function window:Watermark(info) end
        function window:KeybindsList(info) end

        -- CloseContent
        function window:CloseContent()
            if window.currentContent.dropdown and window.currentContent.dropdown.open then
                local dropdown = window.currentContent.dropdown
                dropdown.open = not dropdown.open
                if dropdown.dropdown_text then
                    dropdown.dropdown_text.Text = dropdown.open and "▲" or "▼"
                end
                for i, v in pairs(dropdown.holder.drawings) do
                    utility:Remove(v)
                end
                dropdown.holder.drawings = {}
                dropdown.holder.buttons = {}
                dropdown.holder.inline = nil
                window.currentContent.frame = nil
                window.currentContent.dropdown = nil
            elseif window.currentContent.multibox and window.currentContent.multibox.open then
                local multibox = window.currentContent.multibox
                multibox.open = not multibox.open
                if multibox.multibox_text then
                    multibox.multibox_text.Text = multibox.open and "▲" or "▼"
                end
                for i, v in pairs(multibox.holder.drawings) do
                    utility:Remove(v)
                end
                multibox.holder.drawings = {}
                multibox.holder.buttons = {}
                multibox.holder.inline = nil
                window.currentContent.frame = nil
                window.currentContent.multibox = nil
            elseif window.currentContent.colorpicker and window.currentContent.colorpicker.open then
                local colorpicker = window.currentContent.colorpicker
                colorpicker.open = not colorpicker.open
                for i, v in pairs(colorpicker.holder.drawings) do
                    utility:Remove(v)
                end
                colorpicker.holder.drawings = {}
                window.currentContent.frame = nil
                window.currentContent.colorpicker = nil
            elseif window.currentContent.keybind and window.currentContent.keybind.open then
                local modemenu = window.currentContent.keybind.modemenu
                window.currentContent.keybind.open = not window.currentContent.keybind.open
                for i, v in pairs(modemenu.drawings) do
                    utility:Remove(v)
                end
                modemenu.drawings = {}
                modemenu.buttons = {}
                modemenu.frame = nil
                window.currentContent.frame = nil
                window.currentContent.keybind = nil
            end
        end

        -- Initialize / Toggle
        function window:Initialize()
            library.shared.initialized = true
            for i, v in pairs(library.drawings) do
                pcall(function() v[1].Transparency = v[3] or 0 end)
            end
            for i, v in pairs(library.hidden) do
                pcall(function() v[1].Transparency = 1 end)
            end
            window.isVisible = true
        end

        function window:Toggle()
            window.isVisible = not window.isVisible
            for i, v in pairs(library.drawings) do
                pcall(function() v[1].Visible = window.isVisible end)
            end
            for i, v in pairs(library.hidden) do
                pcall(function() v[1].Visible = false end)
            end
            if window.watermark and window.watermark.outline then
                pcall(function()
                    window.watermark.outline.Visible = window.isVisible and window.watermark.visible
                end)
            end
            if window.keybindslist and window.keybindslist.outline then
                pcall(function()
                    window.keybindslist.outline.Visible = window.isVisible and window.keybindslist.visible
                end)
            end
        end

        function window:CreateFOVCircle(info)
            return utility:CreateFOVCircle(info)
        end

        return window
    end
end

return library
