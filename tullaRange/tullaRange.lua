--------------------------------------------------------------------------------
-- The main driver of the application
--------------------------------------------------------------------------------

local AddonName, Addon = ...

Addon.Name = AddonName

--------------------------------------------------------------------------------
-- Event Handlers
--------------------------------------------------------------------------------

EventUtil.ContinueOnAddOnLoaded(AddonName, GenerateClosure(function(self, addonName)
    -- add a handler for loading the settings panel + callback registration
    self.frame = CreateFrame("Frame", nil, SettingsPanel)
    self.frame.owner = self

    self.frame:SetScript("OnShow", function(frame)
        C_AddOns.LoadAddOn(addonName .. "_Config")
        frame:SetScript("OnShow", nil)
    end)

    -- provide a way for the updaters to register events
    self.frame:SetScript('OnEvent', function(_, event, ...)
        self[event](self, event, ...)
    end)

    -- initialize the db
    self.sets = self:GetOrCreateSettings()

    -- cleanup the db upon logout
    EventUtil.RegisterOnceFrameEventAndCallback("PLAYER_LOGOUT", function()
        self:TrimSettings()
    end)

    -- add a launcher for the addons tray
    local function showOptions()
        if C_AddOns.LoadAddOn(addonName .. '_Config') then
            self:OpenOptionsMenu()
        end
    end

    if AddonCompartmentFrame then
        AddonCompartmentFrame:RegisterAddon {
            text = C_AddOns.GetAddOnMetadata(addonName, "Title"),
            icon = C_AddOns.GetAddOnMetadata(addonName, "IconTexture"),
            func = showOptions,
        }
    end

    SlashCmdList[addonName:upper()] = showOptions
    _G['SLASH_' .. addonName:upper() .. '1'] = '/' .. addonName:lower()

    -- enable the addon, this is defined in classic/modern
    if type(self.Enable) == "function" then
        self:Enable()
        self.Enable = nil
    else
        print(addonName, " - Unable to enable for World of Warcraft version", (GetBuildInfo()))
    end
end, Addon))

--------------------------------------------------------------------------------
-- Settings management
--------------------------------------------------------------------------------

-- the name of our SavedVariablesentry in the addon toc
local DB_KEY = "TULLARANGE_COLORS"

local function copyDefaults(tbl, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            tbl[k] = copyDefaults(tbl[k] or {}, v)
        elseif tbl[k] == nil then
            tbl[k] = v
        end
    end

    return tbl
end

local function wipeDefaults(tbl, defaults)
    for k, v in pairs(defaults) do
        if type(tbl[k]) == "table" and type(v) == "table" then
            wipeDefaults(tbl[k], v)
            if next(tbl[k]) == nil then
                tbl[k] = nil
            end
        elseif tbl[k] == v then
            tbl[k] = nil
        end
    end

    return tbl
end

-- gets or creates the addon settings database
-- populates it with defaults
function Addon:GetOrCreateSettings()
    local sets = _G[DB_KEY]

    if not sets then
        sets = {}

        _G[DB_KEY] = sets
    end

    return copyDefaults(sets, self:GetDefaultSettings())
end

-- removes any entries from the settings database that equate to default settings
function Addon:TrimSettings()
    local db = _G[DB_KEY]
    if db then
        wipeDefaults(db, self:GetDefaultSettings())
    end
end

function Addon:GetDefaultSettings()
    return {
        -- how frequently we want to update, in seconds
        updateDelay = TOOLTIP_UPDATE_TIME,

        -- enable range coloring on pet actions
        petActions = true,

        -- enable flash animations
        flashAnimations = true,
        flashDuration = ATTACK_BUTTON_FLASH_TIME * 2,

        -- default colors (r, g, b, a, desaturate)
        normal = { 1, 1, 1, 1, desaturate = false },
        oor = { 1, 0.3, 0.1, 1, desaturate = true },
        oom = { 0.1, 0.3, 1, 1, desaturate = true },
        unusable = { 0.4, 0.4, 0.4, 1, desaturate = false }
    }
end

--------------------------------------------------------------------------------
-- Settings queries
--------------------------------------------------------------------------------

function Addon:GetUpdateDelay()
    return self.sets.updateDelay
end

function Addon:GetFlashDuration()
    return self.sets.flashDuration
end

function Addon:HandlePetActions()
    return self.sets.petActions
end

function Addon:HandleAttackAnimations()
    return self.sets.flashAnimations
end

function Addon:GetColor(state)
    local color = self.sets[state]
    if color then
        return color[1], color[2], color[3], color[4], color.desaturate
    end
end
