local addonName, ns = ...
local addon = ns or {}
addon[addonName] = addon

-- CONFIGuración de apariencia y colores
local CONFIG = {
    barTexture = "Interface\\TargetingFrame\\UI-StatusBar",
    width = 130,
    height = 14,
    colorHostile = { r = 0.85, g = 0.1, b = 0.1, a = 1 },
    colorNeutral = { r = 0.95, g = 0.9, b = 0.1, a = 1 },
    colorFriendly = { r = 0.1, g = 0.8, b = 0.1, a = 1 },
    colorTarget = { r = 1.0, g = 1.0, b = 0.0, a = 1 },
}

local function SetBarColor(healthBar, color)
    healthBar:SetStatusBarColor(color.r, color.g, color.b, color.a)
end

local function ApplyNamePlateStyle(healthBar)
    if healthBar.cpStyled then return end

    -- Textura y tamaño de barra plana
    healthBar:SetStatusBarTexture(CONFIG.barTexture)
    healthBar:SetSize(CONFIG.width, CONFIG.height)

    -- Fondo oscuro detrás de la barra
    local parent = healthBar:GetParent()
    if not parent.cpBackground then
        parent.cpBackground = parent:CreateTexture(nil, "BACKGROUND")
        parent.cpBackground:SetAllPoints(true)
        parent.cpBackground:SetColorTexture(0, 0, 0, 0.6)
    end

    -- Borde de 1 píxel (4 texturas OVERLAY)
    if not healthBar.cpBorderCreated then
        local borderColor = { r = 0.2, g = 0.2, b = 0.2, a = 1 }

        healthBar.cpTop = healthBar:CreateTexture(nil, "OVERLAY")
        healthBar.cpTop:SetPoint("TOPLEFT", healthBar, "TOPLEFT", -1, 1)
        healthBar.cpTop:SetPoint("TOPRIGHT", healthBar, "TOPRIGHT", 1, 1)
        healthBar.cpTop:SetHeight(1)
        healthBar.cpTop:SetColorTexture(borderColor.r, borderColor.g, borderColor.b, borderColor.a)

        healthBar.cpBottom = healthBar:CreateTexture(nil, "OVERLAY")
        healthBar.cpBottom:SetPoint("BOTTOMLEFT", healthBar, "BOTTOMLEFT", -1, -1)
        healthBar.cpBottom:SetPoint("BOTTOMRIGHT", healthBar, "BOTTOMRIGHT", 1, -1)
        healthBar.cpBottom:SetHeight(1)
        healthBar.cpBottom:SetColorTexture(borderColor.r, borderColor.g, borderColor.b, borderColor.a)

        healthBar.cpLeft = healthBar:CreateTexture(nil, "OVERLAY")
        healthBar.cpLeft:SetPoint("TOPLEFT", healthBar, "TOPLEFT", -1, -1)
        healthBar.cpLeft:SetPoint("BOTTOMLEFT", healthBar, "BOTTOMLEFT", 1, -1)
        healthBar.cpLeft:SetWidth(1)
        healthBar.cpLeft:SetColorTexture(borderColor.r, borderColor.g, borderColor.b, borderColor.a)

        healthBar.cpRight = healthBar:CreateTexture(nil, "OVERLAY")
        healthBar.cpRight:SetPoint("TOPRIGHT", healthBar, "TOPRIGHT", 1, -1)
        healthBar.cpRight:SetPoint("BOTTOMRIGHT", healthBar, "BOTTOMRIGHT", -1, -1)
        healthBar.cpRight:SetWidth(1)
        healthBar.cpRight:SetColorTexture(borderColor.r, borderColor.g, borderColor.b, borderColor.a)

        healthBar.cpBorderCreated = true
    end

    healthBar.cpStyled = true
end

local function UpdateNamePlateColor(healthBar, unitId)
    if not unitId or not healthBar.cpStyled then return end
    if not UnitExists(unitId) then return end

    local reaction = UnitReaction(unitId, "player")
    if not reaction then return end

    -- Prioridad: objetivo actual
    if UnitIsUnit(unitId, "target") then
        SetBarColor(healthBar, CONFIG.colorTarget)
        return
    end

    if reaction == 4 then -- amistoso
        SetBarColor(healthBar, CONFIG.colorFriendly)
    elseif reaction == 3 then -- neutral
        SetBarColor(healthBar, CONFIG.colorNeutral)
    else -- hostil (1-2)
        SetBarColor(healthBar, CONFIG.colorHostile)
    end
end

local cpFrame = CreateFrame("Frame")
cpFrame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
cpFrame:RegisterEvent("UNIT_HEALTH")
cpFrame:RegisterEvent("UNIT_FACTION")
cpFrame:RegisterEvent("PLAYER_TARGET_CHANGED")

cpFrame:SetScript("OnEvent", function(self, event, ...)
    local arg1 = ...
    if event == "NAME_PLATE_UNIT_ADDED" then
        local namePlate = C_NamePlate.GetNamePlateForUnit(arg1)
        if namePlate then
            local healthBar = namePlate.HealthBar or namePlate.healthBar
            if healthBar then
                ApplyNamePlateStyle(healthBar)
            end
        end
    elseif event == "UNIT_HEALTH" or event == "UNIT_FACTION" or event == "PLAYER_TARGET_CHANGED" then
        local namePlate = C_NamePlate.GetNamePlateForUnit(arg1)
        if namePlate then
            local healthBar = namePlate.HealthBar or namePlate.healthBar
            if healthBar and healthBar.cpStyled then
                UpdateNamePlateColor(healthBar, arg1)
            end
        end
    end
end)

-- Comando slash /cp
local SLASH_CLEANPLATES1 = "/cp"
rawset(_G, "SLASH_CLEANPLATES1", SLASH_CLEANPLATES1)
rawset(SlashCmdList, "CLEANPLATES", function()
    print("CleanPlates activo - " .. CONFIG.width .. "x" .. CONFIG.height)
end)
