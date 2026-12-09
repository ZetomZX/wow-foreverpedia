local root, oldDataRoot = ...
local dataRoot = oldDataRoot or root
local data, namespace = {}, {}

GetLocale = function() return "ruRU" end
GetBuildInfo = function() return "1.60.1", "71139" end
UnitGUID = function(unit) if unit == "player" then return "Player-1-00000001" end end
local names = { [4508] = "Малое бесцветное лечебное зелье",
    [1244645] = "Малое бесцветное лечебное зелье" }
C_Spell = { GetSpellInfo = function(id) return { name = names[id] or "Spell " .. id } end }

for _, module in ipairs({ "Bootstrap", "Search", "Recipes", "Sources", "QuestieSnapshot" }) do
    assert(loadfile(dataRoot .. "/Foreverpedia_Data/" .. module .. ".lua"))("Foreverpedia_Data", data)
end
for _, module in ipairs({ "DataBridge", "Config", "Util", "Localization", "Theme", "Storage",
        "Search", "Provider", "ProfessionCatalog" }) do
    assert(loadfile(root .. "/Foreverpedia/" .. module .. ".lua"))("Foreverpedia", namespace)
end
local provider, catalog = namespace.DataProvider, namespace.ProfessionCatalog
assert(provider:Initialize())
local recipes = {}
for _, profession in ipairs(provider:GetProfessionCatalog()) do
    for _, recipe in ipairs(profession.recipes) do recipes[recipe.recipeID] = recipe end
end

local automaticIDs = { 1245246, 1245250, 7183 }
for _, id in ipairs(automaticIDs) do
    local recipe = assert(recipes[id])
    local sources = provider:GetCatalogRecipeLearningSources(id)
    if oldDataRoot then
        assert(not recipe.learningKind and not recipe.requiredSkillRank and #sources == 0,
            "old data has no explicit automatic flags and its generic ranks are ignored")
    else
        assert(recipe.learningKind == "automatic" and recipe.acquisitionTypes.automatic)
        assert(recipe.requiredSkillRank == 1 and recipe.requiredProfessionID == 171)
        assert(#sources == 1 and sources[1].kind == "automatic")
        catalog.hideUnknownSource = true
        catalog.acquisitionFilter = "automatic"
        assert(catalog:RecipePassesFilters(recipe))
        catalog.acquisitionFilter = "trainer"
        assert(not catalog:RecipePassesFilters(recipe))
        catalog.hideUnknownSource, catalog.acquisitionFilter = false, "all"
    end
end

for _, id in ipairs({ 1230564, 1249631, 1249630, 1249633, 2329, 1244645 }) do
    local recipe = assert(recipes[id])
    assert(not recipe.learningKind and not recipe.requiredSkillRank and recipe.professionID == 171)
    assert(#provider:GetCatalogRecipeLearningSources(id) == 0, "source must be unknown for " .. id)
    assert(provider:ObserveRecipeLearnedStatus(id, true))
    assert(catalog:GetRecipeFrameState(recipe) == "learned", "learned status is independent")
    catalog.hideUnknownSource = true
    assert(not catalog:RecipePassesFilters(recipe))
    catalog.hideUnknownSource = false
    catalog.minSkillText = "1"
    assert(catalog:ValidateSkillRange() and not catalog:RecipePassesFilters(recipe))
    catalog.minSkillText = ""
    catalog:ValidateSkillRange()
end

assert(recipes[4508].name == recipes[1244645].name)
assert(recipes[4508].requiredSkillRank == 50 and recipes[4508].requirementSource == 1)
assert(catalog.RecipeBefore(recipes[4508], recipes[1244645]))
local quests = {}
for _, source in ipairs(provider:GetCatalogRecipeLearningSources(4508)) do
    assert(source.recipeItemID == 4597, "the teaching item belongs to recipe 4508")
    if source.kind == "recipe_quest" then quests[source.questID] = true end
end
assert(quests[429] and quests[91920] and quests[92110])
assert(recipes[3276].requiredSkillRank == 40 and recipes[3276].requirementHistorical)
local historical = provider:GetCatalogRecipeLearningSources(3276)
assert(#historical > 0 and historical[1].kind == "trainer" and historical[1].historical)
print(oldDataRoot and "Recipe learning legacy-data compatibility: OK" or "Pinned recipe learning data: OK")
