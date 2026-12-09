local root = ...

local frame
CreateFrame = function()
    frame = { events = {}, scripts = {} }
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:RegisterUnitEvent(event) self.events[event] = true end
    function frame:SetScript(kind, callback) self.scripts[kind] = callback end
    return frame
end

GetBuildInfo = function() return "1.60.1", "70938", nil, 16001 end
time = function() return 123456 end
local guid = "Player-1-00000001"
UnitGUID = function(unit) if unit == "player" then return guid end end
local ready, changing, linked, npcCrafting = true, false, false, false
local learned = { [9001] = true, [9002] = false }
C_TradeSkillUI = {
    GetAllRecipeIDs = function() return { 9001 } end,
    GetFilteredRecipeIDs = function() return { 9001, 9002, 9003 } end,
    IsTradeSkillReady = function() return ready end,
    IsDataSourceChanging = function() return changing end,
    IsTradeSkillLinked = function() return linked end,
    IsNPCCrafting = function() return npcCrafting end,
    GetRecipeInfo = function(recipeID) return { learned = learned[recipeID] } end,
    GetRecipeOutputItemData = function(recipeID)
        assert(recipeID == 9001)
        return { itemID = 300, quantity = 2 }
    end,
    GetRecipeSchematic = function(recipeID)
        assert(recipeID == 9001)
        return {
            reagentSlotSchematics = {
                { reagents = { { itemID = 100, quantityRequired = 3 } } },
                { reagents = { { itemID = 101, quantityRequired = 1 } } },
            },
        }
    end,
    GetTradeSkillLineForRecipe = function(recipeID)
        assert(recipeID == 9001)
        return 2939, nil, 185
    end,
}

local function load(module, namespace)
    assert(loadfile(root .. "/Foreverpedia/" .. module .. ".lua"))("Foreverpedia", namespace)
end
local namespace = { RecipeData = { professions = { [185] = "Cooking" }, requirements = {} } }
for _, module in ipairs({ "Config", "Util", "Localization", "Storage", "Provider", "ObservationCollector" }) do
    load(module, namespace)
end

assert(frame.events.TRADE_SKILL_LIST_UPDATE)
assert(namespace.ObservationCollector:ScanRecipes() == 1)
local recipe = namespace.Storage:GetObservedRecipe(9001)
assert(recipe.professionID == 185)
assert(recipe.outputItemID == 300)
assert(recipe.outputQuantity == 2)
assert(recipe.ingredients[1][1] == 100)
assert(recipe.ingredients[1][2] == 3)
assert(recipe.clientBuild == "70938")
assert(recipe.observedAt == 123456)

local refreshes = 0
namespace.UI = {
    frame = { IsShown = function() return true end },
    Render = function() refreshes = refreshes + 1 end,
}
local pending
C_Timer = { After = function(_, callback) pending = callback end }
local function fire(event, ...)
    assert(frame.events[event], event .. " must be registered")
    frame.scripts.OnEvent(frame, event, ...)
end
local function flushScan()
    assert(pending, "expected a deferred scan")
    local callback = pending
    pending = nil
    callback()
end
local provider = namespace.DataProvider
assert(provider:GetRecipeLearnedStatus(9001) == "unknown")
fire("TRADE_SKILL_SHOW")
assert(provider:GetRecipeLearnedStatus(9001) == "learned" and refreshes == 1)
assert(provider:GetRecipeLearnedStatus(9002) == "unknown", "prefer unfiltered enumeration when available")
flushScan()

fire("TRADE_SKILL_CLOSE")
C_TradeSkillUI.GetAllRecipeIDs = nil
learned[9001] = false
fire("TRADE_SKILL_SHOW")
assert(provider:GetRecipeLearnedStatus(9001) == "unlearned", "reopening replaces a stale learned status")
assert(provider:GetRecipeLearnedStatus(9002) == "unlearned", "filtered enumeration works on Forever")
assert(provider:GetRecipeLearnedStatus(9003) == "unknown", "missing status is not unlearned")
flushScan()

fire("TRADE_SKILL_CLOSE")
ready, changing, learned[9001] = false, true, true
fire("TRADE_SKILL_SHOW")
flushScan()
assert(provider:GetRecipeLearnedStatus(9001) == "unlearned", "ignore loading data")
ready, changing = true, false
fire("TRADE_SKILL_DATA_SOURCE_CHANGED")
flushScan()
assert(provider:GetRecipeLearnedStatus(9001) == "learned", "refresh once the profession data arrives")

learned[9001] = false
for _, context in ipairs({ "linked", "npc" }) do
    linked, npcCrafting = context == "linked", context == "npc"
    fire("TRADE_SKILL_SHOW")
    flushScan()
    assert(provider:GetRecipeLearnedStatus(9001) == "learned", "ignore " .. context .. " data")
end
linked, npcCrafting = false, false
fire("TRADE_SKILL_LIST_UPDATE")
fire("TRADE_SKILL_CLOSE")
flushScan()
assert(provider:GetRecipeLearnedStatus(9001) == "learned", "closing skips an outstanding status scan")
learned[9001] = nil
fire("TRADE_SKILL_SHOW")
flushScan()
assert(provider:GetRecipeLearnedStatus(9001) == "learned", "missing information preserves saved status")
fire("NEW_RECIPE_LEARNED", 9003)
assert(provider:GetRecipeLearnedStatus(9003) == "learned", "the learn event works without the recipe list")

-- Reload the modules over the same SavedVariables, like an addon update.
local upgraded = {}
for _, module in ipairs({ "Config", "Util", "Localization", "Storage", "Provider" }) do load(module, upgraded) end
upgraded.Storage:Initialize()
assert(upgraded.DataProvider:GetRecipeLearnedStatus(9001) == "learned")
assert(upgraded.DataProvider:GetRecipeLearnedStatus(9002) == "unlearned")
assert(upgraded.DataProvider:GetRecipeLearnedStatus(9003) == "learned")
guid = "Player-1-00000002"
assert(upgraded.DataProvider:GetRecipeLearnedStatus(9001) == "unknown")
assert(upgraded.DataProvider:ObserveRecipeLearnedStatus(9001, false))
guid = "Player-1-00000001"
assert(upgraded.DataProvider:GetRecipeLearnedStatus(9001) == "learned", "another character cannot overwrite it")

namespace.RecipeData.ingredients = { [4508] = {}, [1244645] = {}, [7183] = {} }
ForeverpediaDB.recipeTrainers[1244645] = { [77] = { name = "Old name match", requiredSkillRank = 50 } }
assert(not namespace.Storage:GetRecipeTrainers(1244645), "legacy name-only evidence is ignored")
UnitGUID = function(unit)
    if unit == "npc" then return "Creature-0-0-0-0-77-0000000000" end
    if unit == "player" then return guid end
end
strsplit = function(_, value)
    local parts = {}
    for part in value:gmatch("[^-]+") do parts[#parts + 1] = part end
    return unpack(parts)
end
UnitName = function() return "Fixture trainer" end
GetNumTrainerServices = function() return 5 end
GetTrainerServiceInfo = function() error("service names must not be used to identify a spell") end
GetTrainerServiceCost = function() return 100 end
GetTrainerServiceSkillReq = function(index)
    if index == 1 then return "Alchemy", 35, false end
end
Enum = { TooltipDataType = { Spell = 1, Item = 0 } }
local trainerTooltips = {
    { type = 1, id = 4508 },
    { type = 0, id = 1244645 },
    { type = 1 },
    { type = 1, id = 7183 },
    { type = 1, id = 9999 },
}
C_TooltipInfo = { GetTrainerService = function(index) return trainerTooltips[index] end }
fire("TRAINER_SHOW")
local actualTrainer = namespace.Storage:GetRecipeTrainers(4508)[77]
assert(actualTrainer.recipeID == 4508 and actualTrainer.name == "Fixture trainer"
    and actualTrainer.requiredSkillRank == 35 and actualTrainer.requiredProfessionName == "Alchemy"
    and actualTrainer.clientBuild == "70938")
assert(namespace.Storage:GetRecipeTrainers(7183)[77].requiredSkillRank == nil)
assert(not namespace.Storage:GetRecipeTrainers(1244645),
    "neither an item tooltip nor an old name match confirms the same-name variant")
assert(not namespace.Storage:GetRecipeTrainers(9999), "an unrelated spell cannot add a recipe source")
assert(namespace.ObservationCollector:ScanTrainer() == 0, "an unchanged visit does not refresh the UI")

print("Recipe observation runtime spec: OK")
