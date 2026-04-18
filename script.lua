-- PROX ESP + AUTO COLETAR - MOBILE PREMIUM V4 (TP ROTATIVO)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui", player.PlayerGui)
gui.Name = "ProxESP_Mobile"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999

local espFolder = Instance.new("Folder", gui)

local enabled = false
local autoFarm = false
local instantInteract = false
local hideFiltered = false
local showOnlyFiltered = false

local running = true
local busy = false

local filters = {}
local interactedPrompts = {}
local modifiedPrompts = {}
local itemCounts = {}
local selectedItems = {}
local itemListExpanded = false
local tpHistory = {} -- NOVO: histórico de TPs (últimos 10)
local maxTpHistory = 10 -- Quantos TPs lembrar

-- CLEANUP
local function cleanupAll()
    running = false
    autoFarm = false
    enabled = false
    
    for promptId, data in pairs(modifiedPrompts) do
        local prompt = data.prompt
        if prompt and prompt.Parent then
            pcall(function()
                prompt.HoldDuration = data.originalHoldDuration
                prompt.RequiresLineOfSight = data.originalRequiresLineOfSight
                prompt.MaxActivationDistance = data.originalMaxActivationDistance
            end)
        end
    end
    modifiedPrompts = {}

    if espFolder then
        pcall(function() espFolder:ClearAllChildren() end)
    end

    if gui then
        pcall(function() gui:Destroy() end)
    end

    print("✨ PROXIMITY ESP MOBILE FECHADO - TUDO RESTAURADO!")
end

-- CORES TEMA
local theme = {
    bg = Color3.fromRGB(18, 18, 25),
    bgLight = Color3.fromRGB(25, 28, 38),
    accent = Color3.fromRGB(138, 43, 226),
    accentDark = Color3.fromRGB(98, 23, 186),
    text = Color3.fromRGB(245, 245, 250),
    textDim = Color3.fromRGB(160, 165, 180),
    success = Color3.fromRGB(16, 185, 129),
    warning = Color3.fromRGB(245, 158, 11),
    danger = Color3.fromRGB(239, 68, 68)
}

-- FRAME PRINCIPAL
local mainFrame = Instance.new("Frame", gui)
mainFrame.Size = UDim2.new(0, 280, 0, 35)
mainFrame.Position = UDim2.new(0.5, -140, 0.1, 0)
mainFrame.BackgroundColor3 = theme.bg
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.ZIndex = 100
mainFrame.ClipsDescendants = true

local mainCorner = Instance.new("UICorner", mainFrame)
mainCorner.CornerRadius = UDim.new(0, 16)

local border = Instance.new("UIStroke", mainFrame)
border.Color = theme.accent
border.Thickness = 2

-- HEADER
local header = Instance.new("Frame", mainFrame)
header.Size = UDim2.new(1, 0, 0, 35)
header.BackgroundColor3 = theme.accent
header.BorderSizePixel = 0
header.ZIndex = 101

local headerCorner = Instance.new("UICorner", header)
headerCorner.CornerRadius = UDim.new(0, 16)

local headerGradient = Instance.new("UIGradient", header)
headerGradient.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, theme.accent),
    ColorSequenceKeypoint.new(1, theme.accentDark)
}
headerGradient.Rotation = 45

local icon = Instance.new("TextLabel", header)
icon.Size = UDim2.new(0, 32, 0, 32)
icon.Position = UDim2.new(0, 10, 0.5, -16)
icon.BackgroundTransparency = 1
icon.Text = "🔮"
icon.TextSize = 22
icon.ZIndex = 103

local titleContainer = Instance.new("Frame", header)
titleContainer.Size = UDim2.new(0, 140, 1, 0)
titleContainer.Position = UDim2.new(0, 48, 0, 0)
titleContainer.BackgroundTransparency = 1
titleContainer.ZIndex = 102

local title = Instance.new("TextLabel", titleContainer)
title.Size = UDim2.new(1, 0, 0, 22)
title.Position = UDim2.new(0, 0, 0, 6)
title.BackgroundTransparency = 1
title.Text = "PROXIMITY ESP"
title.Font = Enum.Font.GothamBold
title.TextColor3 = theme.text
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 103

local subtitle = Instance.new("TextLabel", titleContainer)
subtitle.Size = UDim2.new(1, 0, 0, 14)
subtitle.Position = UDim2.new(0, 0, 0, 26)
subtitle.BackgroundTransparency = 1
subtitle.Text = "Sistema de Coleta"
subtitle.Font = Enum.Font.Gotham
subtitle.TextColor3 = theme.text
subtitle.TextSize = 8
subtitle.TextTransparency = 0.4
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.ZIndex = 103

local btnContainer = Instance.new("Frame", header)
btnContainer.Size = UDim2.new(0, 70, 0, 30)
btnContainer.Position = UDim2.new(1, -78, 0.5, -15)
btnContainer.BackgroundTransparency = 1
btnContainer.ZIndex = 102

local minimize = Instance.new("TextButton", btnContainer)
minimize.Size = UDim2.new(0, 30, 0, 30)
minimize.Position = UDim2.new(0, 0, 0, 0)
minimize.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
minimize.BackgroundTransparency = 0.9
minimize.Text = ""
minimize.BorderSizePixel = 0
minimize.ZIndex = 103

local minCorner = Instance.new("UICorner", minimize)
minCorner.CornerRadius = UDim.new(1, 0)

local minIcon = Instance.new("Frame", minimize)
minIcon.Size = UDim2.new(0, 14, 0, 2)
minIcon.Position = UDim2.new(0.5, -7, 0.3, 0)
minIcon.BackgroundColor3 = theme.text
minIcon.BorderSizePixel = 0
minIcon.ZIndex = 104

local minIcon2 = minIcon:Clone()
minIcon2.Position = UDim2.new(0.5, -7, 0.5, -1)
minIcon2.Parent = minimize

local minIcon3 = minIcon:Clone()
minIcon3.Position = UDim2.new(0.5, -7, 0.7, -2)
minIcon3.Parent = minimize

local close = Instance.new("TextButton", btnContainer)
close.Size = UDim2.new(0, 30, 0, 30)
close.Position = UDim2.new(0, 40, 0, 0)
close.BackgroundColor3 = theme.danger
close.Text = "X"
close.TextColor3 = theme.text
close.Font = Enum.Font.GothamBold
close.TextSize = 14
close.BorderSizePixel = 0
close.ZIndex = 103

local closeCorner = Instance.new("UICorner", close)
closeCorner.CornerRadius = UDim.new(1, 0)

-- CONTAINER DE CONTEÚDO
local content = Instance.new("Frame", mainFrame)
content.Position = UDim2.new(0, 0, 0, 35)
content.Size = UDim2.new(1, 0, 0, 266)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ZIndex = 101
content.Visible = false

local scroll = Instance.new("ScrollingFrame", content)
scroll.Size = UDim2.new(1, -8, 1, -8)
scroll.Position = UDim2.new(0, 4, 0, 4)
scroll.CanvasSize = UDim2.new(0, 0, 0, 550)
scroll.ScrollBarThickness = 3
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ZIndex = 102
scroll.ScrollBarImageColor3 = theme.accent

local layout = Instance.new("UIListLayout", scroll)
layout.Padding = UDim.new(0, 6)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center

-- CRIAR TOGGLE
local function createToggle(text, icon)
    local btn = Instance.new("TextButton", scroll)
    btn.Size = UDim2.new(0, 264, 0, 42)
    btn.BackgroundColor3 = theme.bgLight
    btn.BorderSizePixel = 0
    btn.Text = ""
    btn.ZIndex = 103
    btn.AutoButtonColor = false
    
    local corner = Instance.new("UICorner", btn)
    corner.CornerRadius = UDim.new(0, 10)
    
    local stroke = Instance.new("UIStroke", btn)
    stroke.Color = theme.accent
    stroke.Thickness = 1
    stroke.Transparency = 0.8
    
    local iconLabel = Instance.new("TextLabel", btn)
    iconLabel.Size = UDim2.new(0, 28, 0, 28)
    iconLabel.Position = UDim2.new(0, 7, 0.5, -14)
    iconLabel.BackgroundColor3 = theme.accent
    iconLabel.BackgroundTransparency = 0.8
    iconLabel.Text = icon
    iconLabel.TextSize = 14
    iconLabel.ZIndex = 104
    
    local iconCorner = Instance.new("UICorner", iconLabel)
    iconCorner.CornerRadius = UDim.new(0, 6)
    
    local label = Instance.new("TextLabel", btn)
    label.Size = UDim2.new(1, -90, 1, 0)
    label.Position = UDim2.new(0, 42, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = theme.text
    label.Font = Enum.Font.GothamSemibold
    label.TextSize = 11
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.ZIndex = 104
    
    local status = Instance.new("TextLabel", btn)
    status.Size = UDim2.new(0, 44, 0, 20)
    status.Position = UDim2.new(1, -50, 0.5, -10)
    status.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
    status.Text = "OFF"
    status.TextColor3 = theme.textDim
    status.Font = Enum.Font.GothamBold
    status.TextSize = 9
    status.ZIndex = 104
    
    local statusCorner = Instance.new("UICorner", status)
    statusCorner.CornerRadius = UDim.new(0, 5)
    
    return btn, status, stroke, iconLabel
end

local espBtn, espStatus, espStroke, espIcon = createToggle("Visualização ESP", "👁")
local instantBtn, instantStatus, instantStroke, instantIcon = createToggle("Interação Instantânea", "⚡")
local farmBtn, farmStatus, farmStroke, farmIcon = createToggle("Coletar Automaticamente", "🎯")
local tpBtn, tpStatus, tpStroke, tpIcon = createToggle("Teleportar para Item", "📍")
local hideBtn, hideStatus, hideStroke, hideIcon = createToggle("Esconder Filtrados", "🚫")
local showBtn, showStatus, showStroke, showIcon = createToggle("Mostrar Só Filtrados", "🔍")

-- SEÇÃO DE FILTROS
local filterSection = Instance.new("Frame", scroll)
filterSection.Size = UDim2.new(0, 264, 0, 138)
filterSection.BackgroundColor3 = theme.bgLight
filterSection.BorderSizePixel = 0
filterSection.ZIndex = 103

local filterCorner = Instance.new("UICorner", filterSection)
filterCorner.CornerRadius = UDim.new(0, 10)

local filterStroke = Instance.new("UIStroke", filterSection)
filterStroke.Color = theme.accent
filterStroke.Thickness = 1
filterStroke.Transparency = 0.8

local filterTitle = Instance.new("TextLabel", filterSection)
filterTitle.Size = UDim2.new(1, -16, 0, 24)
filterTitle.Position = UDim2.new(0, 8, 0, 6)
filterTitle.BackgroundTransparency = 1
filterTitle.Text = "🏷 Itens Selecionados"
filterTitle.TextColor3 = theme.text
filterTitle.Font = Enum.Font.GothamBold
filterTitle.TextSize = 11
filterTitle.TextXAlignment = Enum.TextXAlignment.Left
filterTitle.ZIndex = 104

local inputContainer = Instance.new("Frame", filterSection)
inputContainer.Size = UDim2.new(1, -16, 0, 32)
inputContainer.Position = UDim2.new(0, 8, 0, 34)
inputContainer.BackgroundTransparency = 1
inputContainer.ZIndex = 104

local box = Instance.new("TextBox", inputContainer)
box.Size = UDim2.new(1, -74, 1, 0)
box.BackgroundColor3 = theme.bg
box.PlaceholderText = "Digite o nome... (ex: egg)"
box.PlaceholderColor3 = theme.textDim
box.Text = ""
box.TextColor3 = theme.text
box.Font = Enum.Font.Gotham
box.TextSize = 10
box.BorderSizePixel = 0
box.ZIndex = 105
box.ClearTextOnFocus = false

local boxCorner = Instance.new("UICorner", box)
boxCorner.CornerRadius = UDim.new(0, 6)

local boxStroke = Instance.new("UIStroke", box)
boxStroke.Color = theme.accent
boxStroke.Thickness = 1
boxStroke.Transparency = 0.9

local addBtn = Instance.new("TextButton", inputContainer)
addBtn.Size = UDim2.new(0, 66, 1, 0)
addBtn.Position = UDim2.new(1, -66, 0, 0)
addBtn.BackgroundColor3 = theme.success
addBtn.Text = "+ ADD"
addBtn.TextColor3 = theme.text
addBtn.Font = Enum.Font.GothamBold
addBtn.TextSize = 10
addBtn.BorderSizePixel = 0
addBtn.ZIndex = 105

local addCorner = Instance.new("UICorner", addBtn)
addCorner.CornerRadius = UDim.new(0, 6)

local clearBtn = Instance.new("TextButton", filterSection)
clearBtn.Size = UDim2.new(1, -16, 0, 26)
clearBtn.Position = UDim2.new(0, 8, 0, 72)
clearBtn.BackgroundColor3 = theme.danger
clearBtn.Text = "LIMPAR SELECIONADOS"
clearBtn.TextColor3 = theme.text
clearBtn.Font = Enum.Font.GothamBold
clearBtn.TextSize = 9
clearBtn.BorderSizePixel = 0
clearBtn.ZIndex = 105

local clearCorner = Instance.new("UICorner", clearBtn)
clearCorner.CornerRadius = UDim.new(0, 6)

local list = Instance.new("TextLabel", filterSection)
list.Size = UDim2.new(1, -16, 0, 30)
list.Position = UDim2.new(0, 8, 0, 104)
list.BackgroundColor3 = theme.bg
list.Text = "Nenhum item selecionado"
list.TextColor3 = theme.textDim
list.Font = Enum.Font.Gotham
list.TextSize = 8
list.TextWrapped = true
list.BorderSizePixel = 0
list.ZIndex = 104

local listCorner = Instance.new("UICorner", list)
listCorner.CornerRadius = UDim.new(0, 5)

-- LISTA DE ITENS DETECTADOS
local itemListSection = Instance.new("Frame", scroll)
itemListSection.Size = UDim2.new(0, 264, 0, 50)
itemListSection.BackgroundColor3 = theme.bgLight
itemListSection.BorderSizePixel = 0
itemListSection.ZIndex = 103

local itemListCorner = Instance.new("UICorner", itemListSection)
itemListCorner.CornerRadius = UDim.new(0, 10)

local itemListStroke = Instance.new("UIStroke", itemListSection)
itemListStroke.Color = theme.accent
itemListStroke.Thickness = 1
itemListStroke.Transparency = 0.8

local itemListHeader = Instance.new("TextButton", itemListSection)
itemListHeader.Size = UDim2.new(1, 0, 0, 36)
itemListHeader.BackgroundTransparency = 1
itemListHeader.Text = ""
itemListHeader.ZIndex = 104

local itemListTitle = Instance.new("TextLabel", itemListHeader)
itemListTitle.Size = UDim2.new(1, -40, 1, 0)
itemListTitle.Position = UDim2.new(0, 8, 0, 0)
itemListTitle.BackgroundTransparency = 1
itemListTitle.Text = "📦 Itens Detectados (0)"
itemListTitle.TextColor3 = theme.text
itemListTitle.Font = Enum.Font.GothamBold
itemListTitle.TextSize = 11
itemListTitle.TextXAlignment = Enum.TextXAlignment.Left
itemListTitle.ZIndex = 105

local expandArrow = Instance.new("TextLabel", itemListHeader)
expandArrow.Size = UDim2.new(0, 30, 0, 30)
expandArrow.Position = UDim2.new(1, -35, 0.5, -15)
expandArrow.BackgroundTransparency = 1
expandArrow.Text = "▼"
expandArrow.TextColor3 = theme.accent
expandArrow.Font = Enum.Font.GothamBold
expandArrow.TextSize = 14
expandArrow.ZIndex = 105

local itemListContent = Instance.new("Frame", itemListSection)
itemListContent.Size = UDim2.new(1, 0, 0, 250)
itemListContent.Position = UDim2.new(0, 0, 0, 42)
itemListContent.BackgroundTransparency = 1
itemListContent.Visible = false
itemListContent.ZIndex = 104

local searchBox = Instance.new("TextBox", itemListContent)
searchBox.Size = UDim2.new(1, -16, 0, 30)
searchBox.Position = UDim2.new(0, 8, 0, 6)
searchBox.BackgroundColor3 = theme.bg
searchBox.PlaceholderText = "🔍 Buscar item..."
searchBox.PlaceholderColor3 = theme.textDim
searchBox.Text = ""
searchBox.TextColor3 = theme.text
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 10
searchBox.BorderSizePixel = 0
searchBox.ZIndex = 105
searchBox.ClearTextOnFocus = false

local searchCorner = Instance.new("UICorner", searchBox)
searchCorner.CornerRadius = UDim.new(0, 6)

local searchStroke = Instance.new("UIStroke", searchBox)
searchStroke.Color = theme.accent
searchStroke.Thickness = 1
searchStroke.Transparency = 0.9

local itemScroll = Instance.new("ScrollingFrame", itemListContent)
itemScroll.Size = UDim2.new(1, -16, 0, 200)
itemScroll.Position = UDim2.new(0, 8, 0, 42)
itemScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
itemScroll.ScrollBarThickness = 2
itemScroll.BackgroundColor3 = theme.bg
itemScroll.BorderSizePixel = 0
itemScroll.ZIndex = 105
itemScroll.ScrollBarImageColor3 = theme.accent

local itemScrollCorner = Instance.new("UICorner", itemScroll)
itemScrollCorner.CornerRadius = UDim.new(0, 6)

local itemLayout = Instance.new("UIListLayout", itemScroll)
itemLayout.Padding = UDim.new(0, 2)
itemLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

local itemButtons = {}

-- ATUALIZAR LISTA DE SELECIONADOS
local function updateSelectedList()
    if #selectedItems == 0 then
        list.Text = "Nenhum item selecionado"
        list.TextColor3 = theme.textDim
    else
        list.Text = table.concat(selectedItems, " • ")
        list.TextColor3 = theme.success
    end
end

-- CRIAR BOTÃO DE ITEM
local function createItemButton(itemName, count)
    local btn = Instance.new("TextButton", itemScroll)
    btn.Name = itemName
    btn.Size = UDim2.new(1, -8, 0, 32)
    btn.BackgroundColor3 = theme.bgLight
    btn.BorderSizePixel = 0
    btn.Text = ""
    btn.ZIndex = 106
    btn.AutoButtonColor = false
    
    local corner = Instance.new("UICorner", btn)
    corner.CornerRadius = UDim.new(0, 5)
    
    local nameLabel = Instance.new("TextLabel", btn)
    nameLabel.Size = UDim2.new(1, -55, 1, 0)
    nameLabel.Position = UDim2.new(0, 8, 0, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = itemName
    nameLabel.TextColor3 = theme.text
    nameLabel.Font = Enum.Font.Gotham
    nameLabel.TextSize = 9
    nameLabel.TextXAlignment = Enum.TextXAlignment.Left
    nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
    nameLabel.ZIndex = 107
    
    local countLabel = Instance.new("TextLabel", btn)
    countLabel.Size = UDim2.new(0, 45, 0, 18)
    countLabel.Position = UDim2.new(1, -50, 0.5, -9)
    countLabel.BackgroundColor3 = theme.accent
    countLabel.BackgroundTransparency = 0.5
    countLabel.Text = tostring(count)
    countLabel.TextColor3 = theme.text
    countLabel.Font = Enum.Font.GothamBold
    countLabel.TextSize = 9
    countLabel.ZIndex = 107
    
    local countCorner = Instance.new("UICorner", countLabel)
    countCorner.CornerRadius = UDim.new(0, 4)
    
    itemButtons[itemName] = {
        button = btn,
        nameLabel = nameLabel,
        countLabel = countLabel
    }
    
    local isSelected = false
    for _, selected in ipairs(selectedItems) do
        if selected == itemName then
            isSelected = true
            break
        end
    end
    
    if isSelected then
        btn.BackgroundColor3 = theme.success
        nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    end
    
    local lastClick = 0
    btn.MouseButton1Click:Connect(function()
        local now = tick()
        if now - lastClick < 0.3 then return end
        lastClick = now
        
        local found = false
        local foundIndex = 0
        
        for i, selected in ipairs(selectedItems) do
            if selected == itemName then
                found = true
                foundIndex = i
                break
            end
        end
        
        if found then
            table.remove(selectedItems, foundIndex)
            btn.BackgroundColor3 = theme.bgLight
            nameLabel.TextColor3 = theme.text
            print("❌ Desselecionado:", itemName)
        else
            table.insert(selectedItems, itemName)
            btn.BackgroundColor3 = theme.success
            nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            print("✅ Selecionado:", itemName)
        end
        
        updateSelectedList()
    end)
    
    return btn
end

-- ATUALIZAR LISTA DE ITENS
local function updateItemList(searchTerm)
    for _, child in pairs(itemScroll:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end
    itemButtons = {}
    
    local sortedItems = {}
    for name, count in pairs(itemCounts) do
        table.insert(sortedItems, {name = name, count = count})
    end
    table.sort(sortedItems, function(a, b)
        return a.name < b.name
    end)
    
    local filteredItems = {}
    for _, item in ipairs(sortedItems) do
        if not searchTerm or searchTerm == "" then
            table.insert(filteredItems, item)
        else
            local lowerName = string.lower(item.name)
            local lowerSearch = string.lower(searchTerm)
            
            if string.find(lowerName, "^" .. lowerSearch) or string.find(lowerName, lowerSearch, 1, true) then
                table.insert(filteredItems, item)
            end
        end
    end
    
    for _, item in ipairs(filteredItems) do
        createItemButton(item.name, item.count)
    end
    
    itemScroll.CanvasSize = UDim2.new(0, 0, 0, #filteredItems * 34)
    itemListTitle.Text = string.format("📦 Itens Detectados (%d)", #sortedItems)
end

-- EXPANDIR/RECOLHER
itemListHeader.MouseButton1Click:Connect(function()
    itemListExpanded = not itemListExpanded
    
    if itemListExpanded then
        itemListContent.Visible = true
        itemListSection.Size = UDim2.new(0, 264, 0, 300)
        expandArrow.Text = "▲"
        scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 10)
    else
        itemListContent.Visible = false
        itemListSection.Size = UDim2.new(0, 264, 0, 50)
        expandArrow.Text = "▼"
        scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 10)
    end
end)

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
    updateItemList(searchBox.Text)
end)

-- ANIMAÇÃO ÍCONE
spawn(function()
    while running do
        for i = 1, 20 do
            icon.Rotation = icon.Rotation + 2
            task.wait(0.03)
        end
        task.wait(2)
    end
end)

-- ARRASTAR
local dragging = false
local dragInput, dragStart, startPos

local function update(input)
    if not dragging then return end
    local delta = input.Position - dragStart
    mainFrame.Position = UDim2.new(
        startPos.X.Scale,
        startPos.X.Offset + delta.X,
        startPos.Y.Scale,
        startPos.Y.Offset + delta.Y
    )
end

header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = mainFrame.Position
        
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

game:GetService("UserInputService").InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        update(input)
    end
end)

-- MINIMIZAR
local isOpen = false

minimize.MouseButton1Click:Connect(function()
    isOpen = not isOpen
    
    local targetSize = isOpen and UDim2.new(0, 280, 0, 301) or UDim2.new(0, 280, 0, 35)
    
    content.Visible = isOpen
    
    TweenService:Create(mainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quart), {Size = targetSize}):Play()
    
    if isOpen then
        minIcon.Visible = false
        minIcon2.Visible = false
        minIcon3.Visible = false
        
        local line1 = Instance.new("Frame", minimize)
        line1.Size = UDim2.new(0, 14, 0, 2)
        line1.Position = UDim2.new(0.5, -7, 0.5, -1)
        line1.BackgroundColor3 = theme.text
        line1.BorderSizePixel = 0
        line1.Rotation = 45
        line1.ZIndex = 104
        line1.Name = "XLine1"
        
        local line2 = line1:Clone()
        line2.Rotation = -45
        line2.Name = "XLine2"
        line2.Parent = minimize
    else
        minIcon.Visible = true
        minIcon2.Visible = true
        minIcon3.Visible = true
        
        if minimize:FindFirstChild("XLine1") then minimize.XLine1:Destroy() end
        if minimize:FindFirstChild("XLine2") then minimize.XLine2:Destroy() end
    end
end)

-- FUNÇÕES
local function findPart(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then return obj end
    for _, v in pairs(obj:GetDescendants()) do
        if v:IsA("BasePart") then return v end
    end
    return nil
end

local function validPrompt(p)
    if not p.Enabled then return false end
    local part = findPart(p.Parent)
    if not part then return false end
    if not part:IsDescendantOf(workspace) then return false end
    return part
end

local function getOriginalName(p)
    if p.ObjectText and p.ObjectText ~= "" then
        return p.ObjectText
    elseif p.ActionText and p.ActionText ~= "" then
        return p.ActionText
    elseif p.Parent then
        return p.Parent.Name
    else
        return "ProximityPrompt"
    end
end

local function getAllText(p)
    local texts = {}
    if p.ObjectText and p.ObjectText ~= "" then table.insert(texts, p.ObjectText) end
    if p.ActionText and p.ActionText ~= "" then table.insert(texts, p.ActionText) end
    table.insert(texts, p.Name)
    if p.Parent then table.insert(texts, p.Parent.Name) end
    return string.lower(table.concat(texts, "|"))
end

local function match(p)
    if #selectedItems == 0 then return false end
    
    local itemName = getOriginalName(p)
    local lowerItemName = string.lower(itemName)
    
    for _, selected in ipairs(selectedItems) do
        local lowerSelected = string.lower(selected)
        
        if lowerItemName == lowerSelected then
            return true
        end
    end
    
    return false
end

local function instant(p)
    local promptId = tostring(p:GetDebugId())

    if not modifiedPrompts[promptId] then
        modifiedPrompts[promptId] = {
            prompt = p,
            originalHoldDuration = p.HoldDuration,
            originalRequiresLineOfSight = p.RequiresLineOfSight,
            originalMaxActivationDistance = p.MaxActivationDistance
        }
    end

    p.HoldDuration = 0
    p.RequiresLineOfSight = false
    p.MaxActivationDistance = 999999
end

local function tp(part)
    local char = player.Character
    if not char then return false end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    hrp.CFrame = part.CFrame * CFrame.new(0, 5, 0)
    return true
end

local function getDistance(part)
    local char = player.Character
    if not char then return math.huge end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return math.huge end
    return (hrp.Position - part.Position).Magnitude
end

local function toggleButton(btn, status, stroke, icon, state)
    if state then
        btn.BackgroundColor3 = theme.accent
        status.BackgroundColor3 = theme.success
        status.Text = "ON"
        status.TextColor3 = theme.text
        stroke.Transparency = 0
        icon.BackgroundTransparency = 0.2
    else
        btn.BackgroundColor3 = theme.bgLight
        status.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
        status.Text = "OFF"
        status.TextColor3 = theme.textDim
        stroke.Transparency = 0.8
        icon.BackgroundTransparency = 0.8
    end
end

-- VERIFICAR SE ID ESTÁ NO HISTÓRICO
local function inHistory(id)
    for _, historyId in ipairs(tpHistory) do
        if historyId == id then
            return true
        end
    end
    return false
end

-- ADICIONAR AO HISTÓRICO
local function addToHistory(id)
    table.insert(tpHistory, 1, id) -- Adiciona no começo
    
    -- Manter só os últimos 10
    if #tpHistory > maxTpHistory then
        table.remove(tpHistory, #tpHistory) -- Remove o mais antigo
    end
end

-- EVENTOS
close.MouseButton1Click:Connect(function()
    cleanupAll()
end)

espBtn.MouseButton1Click:Connect(function()
    enabled = not enabled
    toggleButton(espBtn, espStatus, espStroke, espIcon, enabled)
end)

instantBtn.MouseButton1Click:Connect(function()
    instantInteract = not instantInteract
    toggleButton(instantBtn, instantStatus, instantStroke, instantIcon, instantInteract)
    
    if instantInteract then
        for _, p in pairs(workspace:GetDescendants()) do
            if p:IsA("ProximityPrompt") then
                instant(p)
            end
        end
    else
        for promptId, data in pairs(modifiedPrompts) do
            local p = data.prompt
            if p and p.Parent then
                pcall(function()
                    p.HoldDuration = data.originalHoldDuration
                    p.RequiresLineOfSight = data.originalRequiresLineOfSight
                    p.MaxActivationDistance = data.originalMaxActivationDistance
                end)
            end
        end
        modifiedPrompts = {}
        print("✅ Interação instantânea desativada - valores restaurados")
    end
end)

farmBtn.MouseButton1Click:Connect(function()
    autoFarm = not autoFarm
    toggleButton(farmBtn, farmStatus, farmStroke, farmIcon, autoFarm)
    if autoFarm then interactedPrompts = {} end
end)

-- TP ROTATIVO (EVITA ÚLTIMOS 10)
tpBtn.MouseButton1Click:Connect(function()
    if #selectedItems == 0 then
        print("❌ Nenhum item selecionado para teleporte!")
        return
    end
    
    local validTargets = {}
    
    -- Coletar TODOS os alvos (sem filtrar por histórico ainda)
    for _, p in pairs(workspace:GetDescendants()) do
        if p:IsA("ProximityPrompt") then
            local part = validPrompt(p)
            
            if part and match(p) then
                local partId = tostring(part:GetDebugId())
                
                table.insert(validTargets, {
                    part = part,
                    distance = getDistance(part),
                    id = partId
                })
            end
        end
    end
    
    if #validTargets == 0 then
        print("❌ Nenhum item selecionado encontrado no mapa")
        return
    end
    
    -- Ordenar por distância
    table.sort(validTargets, function(a, b)
        return a.distance < b.distance
    end)
    
    -- Procurar o primeiro que NÃO está no histórico
    local target = nil
    
    for _, t in ipairs(validTargets) do
        if not inHistory(t.id) then
            target = t
            break
        end
    end
    
    -- Se TODOS estão no histórico, limpar e pegar o mais próximo
    if not target then
        print("🔄 Todos visitados - resetando histórico...")
        tpHistory = {}
        target = validTargets[1]
    end
    
    -- Teleportar
    if tp(target.part) then
        addToHistory(target.id)
        print(string.format("📍 Teleportado! (Histórico: %d/%d)", #tpHistory, maxTpHistory))
    else
        print("❌ Erro ao teleportar")
    end
end)

hideBtn.MouseButton1Click:Connect(function()
    hideFiltered = not hideFiltered
    toggleButton(hideBtn, hideStatus, hideStroke, hideIcon, hideFiltered)
end)

showBtn.MouseButton1Click:Connect(function()
    showOnlyFiltered = not showOnlyFiltered
    toggleButton(showBtn, showStatus, showStroke, showIcon, showOnlyFiltered)
end)

addBtn.MouseButton1Click:Connect(function()
    local t = box.Text:gsub("^%s*(.-)%s*$", "%1")
    if t ~= "" then
        local alreadySelected = false
        for _, selected in ipairs(selectedItems) do
            if selected == t then
                alreadySelected = true
                break
            end
        end
        
        if not alreadySelected then
            table.insert(selectedItems, t)
            print("✅ Item adicionado manualmente:", t)
        end
        
        updateSelectedList()
        box.Text = ""
        
        if itemButtons[t] then
            itemButtons[t].button.BackgroundColor3 = theme.success
            itemButtons[t].nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        end
    end
end)

clearBtn.MouseButton1Click:Connect(function()
    selectedItems = {}
    tpHistory = {} -- LIMPAR HISTÓRICO TAMBÉM
    updateSelectedList()
    
    for _, itemData in pairs(itemButtons) do
        itemData.button.BackgroundColor3 = theme.bgLight
        itemData.nameLabel.TextColor3 = theme.text
    end
    
    print("🗑️ Itens e histórico limpos")
end)

-- LOOP ESP + CONTADOR
task.spawn(function()
    while running do
        task.wait(2)
        
        espFolder:ClearAllChildren()
        
        itemCounts = {}
        
        for _, p in pairs(workspace:GetDescendants()) do
            if p:IsA("ProximityPrompt") then
                local part = validPrompt(p)
                if part then
                    if instantInteract then
                        instant(p)
                    end
                    
                    local itemName = getOriginalName(p)
                    itemCounts[itemName] = (itemCounts[itemName] or 0) + 1
                    
                    local m = match(p)
                    local show = true
                    
                    if hideFiltered and m then show = false end
                    if showOnlyFiltered and not m then show = false end
                    
                    if enabled and show then
                        local b = Instance.new("BillboardGui", espFolder)
                        b.Adornee = part
                        b.Size = UDim2.new(0, 120, 0, 30)
                        b.AlwaysOnTop = true
                        b.StudsOffset = Vector3.new(0, 2, 0)
                        
                        local txt = Instance.new("TextLabel", b)
                        txt.Size = UDim2.new(1, 0, 1, 0)
                        txt.BackgroundTransparency = 1
                        txt.TextScaled = true
                        txt.Font = Enum.Font.GothamBold
                        txt.TextStrokeTransparency = 0
                        txt.Text = itemName
                        txt.TextColor3 = m and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(0, 255, 150)
                    end
                end
            end
        end
        
        updateItemList(searchBox.Text)
    end
end)

-- AUTO FARM
task.spawn(function()
    while running do
        task.wait(0.1)
        
        if autoFarm and not busy then
            local validTargets = {}
            
            for _, p in pairs(workspace:GetDescendants()) do
                if p:IsA("ProximityPrompt") then
                    local part = validPrompt(p)
                    
                    if part and match(p) then
                        local promptId = tostring(p:GetDebugId())
                        
                        if not interactedPrompts[promptId] then
                            table.insert(validTargets, {
                                prompt = p,
                                part = part,
                                distance = getDistance(part),
                                id = promptId
                            })
                        end
                    end
                end
            end
            
            table.sort(validTargets, function(a, b)
                return a.distance < b.distance
            end)
            
            if #validTargets > 0 then
                local target = validTargets[1]
                busy = true
                
                local tpSuccess = tp(target.part)
                
                if tpSuccess then
                    task.wait(0.5)
                    pcall(function()
                        fireproximityprompt(target.prompt)
                    end)
                    interactedPrompts[target.id] = true
                    task.wait(1)
                end
                
                busy = false
            end
        end
    end
end)

-- LIMPEZA
task.spawn(function()
    while running do
        task.wait(30)
        
        if autoFarm then
            local validIds = {}
            
            for _, p in pairs(workspace:GetDescendants()) do
                if p:IsA("ProximityPrompt") then
                    validIds[tostring(p:GetDebugId())] = true
                end
            end
            
            for id, _ in pairs(interactedPrompts) do
                if not validIds[id] then
                    interactedPrompts[id] = nil
                end
            end
        end
    end
end)

layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 10)
end)

print("✨ PROXIMITY ESP MOBILE V4 CARREGADO!")
print("🔄 TP rotativo - lembra últimos 10")
print("📍 Sempre teleporta pra um diferente!")
