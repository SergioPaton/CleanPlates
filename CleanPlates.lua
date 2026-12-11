local addonName, ns = ...
local addon = ns or {}
addon[addonName] = addon

-- CONFIGuración de apariencia y colores
local CONFIG = {
    barTexture = "Interface\\TargetingFrame\\UI-StatusBar",
    width = 130,
    height = 14,
    colorHostile = { r = 0.15, g = 0.45, b = 0.95, a = 1 },
    colorNeutral = { r = 0.95, g = 0.9, b = 0.1, a = 1 },
    colorFriendly = { r = 0.1, g = 0.8, b = 0.1, a = 1 },
    colorTarget = { r = 1.0, g = 1.0, b = 0.0, a = 1 },
}

-- Registro de placas visibles: unitId -> namePlate
local visibleNamePlates = {}

local function SetBarColor(healthBar, color)
    healthBar.cpColor = color
    healthBar.cpApplyingColor = true
    healthBar:SetStatusBarColor(color.r, color.g, color.b, color.a)
    healthBar.cpApplyingColor = nil
end

local function EnsureBackground(healthBar)
    if healthBar.cpBackground then return end
    local bg = healthBar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(true)
    bg:SetColorTexture(0, 0, 0, 0.6)
    healthBar.cpBackground = bg
end

local function ApplyNamePlateStyle(healthBar)
    if healthBar.cpStyled then return end

    -- Textura y tamaño de barra plana
    healthBar:SetStatusBarTexture(CONFIG.barTexture)
    healthBar:SetSize(CONFIG.width, CONFIG.height)

    -- Fondo oscuro detrás de la barra (anclado a la barra)
    EnsureBackground(healthBar)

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
        healthBar.cpBottom:SetPoint("BOTTOMRIGHT", healthBar, "BOTTOMRIGHT", -1, -1)
        healthBar.cpBottom:SetHeight(1)
        healthBar.cpBottom:SetColorTexture(borderColor.r, borderColor.g, borderColor.b, borderColor.a)

        healthBar.cpLeft = healthBar:CreateTexture(nil, "OVERLAY")
        healthBar.cpLeft:SetPoint("TOPLEFT", healthBar, "TOPLEFT", -1, -1)
        healthBar.cpLeft:SetPoint("BOTTOMLEFT", healthBar, "BOTTOMLEFT", -1, -1)
        healthBar.cpLeft:SetWidth(1)
        healthBar.cpLeft:SetColorTexture(borderColor.r, borderColor.g, borderColor.b, borderColor.a)

        healthBar.cpRight = healthBar:CreateTexture(nil, "OVERLAY")
        healthBar.cpRight:SetPoint("TOPRIGHT", healthBar, "TOPRIGHT", 1, 1)
        healthBar.cpRight:SetPoint("BOTTOMRIGHT", healthBar, "BOTTOMRIGHT", -1, -1)
        healthBar.cpRight:SetWidth(1)
        healthBar.cpRight:SetColorTexture(borderColor.r, borderColor.g, borderColor.b, borderColor.a)

        healthBar.cpBorderCreated = true
    end

    -- Hook de seguridad sobre SetStatusBarColor
    if not healthBar.cpColorHooked then
        hooksecurefunc(healthBar, "SetStatusBarColor", function(self)
            if self.cpApplyingColor then return end
            local color = self.cpColor
            if color then
                SetBarColor(self, color)
            end
        end)
        healthBar.cpColorHooked = true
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

    if reaction >= 5 then
        SetBarColor(healthBar, CONFIG.colorFriendly)
    elseif reaction == 4 then
        SetBarColor(healthBar, CONFIG.colorNeutral)
    else
        SetBarColor(healthBar, CONFIG.colorHostile)
    end
end

local function GetHealthBar(namePlate)
    if not namePlate then return nil end
    if namePlate.UnitFrame then
        return namePlate.UnitFrame.healthBar or namePlate.UnitFrame.HealthBar
    end
    return namePlate.healthBar or namePlate.HealthBar
end

local function RefreshPlate(plate, unitId)
    local healthBar = GetHealthBar(plate)
    if healthBar then
        ApplyNamePlateStyle(healthBar)
        UpdateNamePlateColor(healthBar, unitId)
    end
end

local cpFrame = CreateFrame("Frame")
cpFrame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
cpFrame:RegisterEvent("UNIT_HEALTH")
cpFrame:RegisterEvent("UNIT_FACTION")
cpFrame:RegisterEvent("PLAYER_TARGET_CHANGED")

cpFrame:SetScript("OnEvent", function(_, event, ...)
    local arg1 = ...
    if event == "NAME_PLATE_UNIT_ADDED" then
        local unitId = arg1
        local namePlate = C_NamePlate.GetNamePlateForUnit(unitId)
        if namePlate then
            visibleNamePlates[unitId] = namePlate
            local healthBar = GetHealthBar(namePlate)
            if healthBar then
                ApplyNamePlateStyle(healthBar)
                UpdateNamePlateColor(healthBar, unitId)
            end
        end
    elseif event == "UNIT_HEALTH" or event == "UNIT_FACTION" then
        local unitId = arg1
        local namePlate = C_NamePlate.GetNamePlateForUnit(unitId)
        if namePlate then
            local healthBar = GetHealthBar(namePlate)
            if healthBar and healthBar.cpStyled then
                UpdateNamePlateColor(healthBar, unitId)
            end
        end
    elseif event == "PLAYER_TARGET_CHANGED" then
        local targetUnit = "target"
        local targetPlate = C_NamePlate.GetNamePlateForUnit(targetUnit)
        if targetPlate then
            RefreshPlate(targetPlate, targetUnit)
        end
        for plateUnit, plate in pairs(visibleNamePlates) do
            RefreshPlate(plate, plateUnit)
        end
    end
end)

-- Comando slash /cp
local SLASH_CLEANPLATES1 = "/cp"
rawset(_G, "SLASH_CLEANPLATES1", SLASH_CLEANPLATES1)
rawset(SlashCmdList, "CLEANPLATES", function()
    print("CleanPlates activo - " .. CONFIG.width .. "x" .. CONFIG.height)
end)
