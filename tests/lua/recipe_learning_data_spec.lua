local root, oldDataRoot, generatedRecipeFile = ...
local dataRoot = oldDataRoot or root
local data, namespace = {}, {}

GetLocale = function() return "ruRU" end
GetBuildInfo = function() return "1.60.1", "71139" end
UnitGUID = function(unit) if unit == "player" then return "Player-1-00000001" end end
local names = { [4508] = "Малое бесцветное лечебное зелье",
    [1244645] = "Малое бесцветное лечебное зелье" }
C_Spell = { GetSpellInfo = function(id) return { name = names[id] or "Spell " .. id } end }

for _, module in ipairs({ "Bootstrap", "Search", "Recipes", "Sources", "QuestieSnapshot" }) do
    local file = module == "Recipes" and generatedRecipeFile or dataRoot .. "/Foreverpedia_Data/" .. module .. ".lua"
    assert(loadfile(file))("Foreverpedia_Data", data)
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
    if not data.RecipeData.automaticLearning then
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

local unknownIDs = { 1244645 }
if data.RecipeData.trainerObservations then
    for id, rank in pairs({ [1230564] = 20, [1249631] = 120, [1249630] = 40, [1249633] = 40, [2329] = 15 }) do
        local recipe = assert(recipes[id])
        assert(recipe.learningKind == "trainer" and recipe.acquisitionTypes.trainer)
        assert(recipe.requiredSkillRank == rank and recipe.requiredProfessionID == 171
            and recipe.requirementSource == 5 and not recipe.requirementHistorical)
    end
    local trainers = {}
    for _, source in ipairs(provider:GetCatalogRecipeLearningSources(1249630)) do
        assert(source.kind == "trainer" and not source.historical)
        assert(source.requiredSkillRank == 40 and source.provenance:find("EG Link", 1, true))
        trainers[source.npcID] = source
    end
    assert(trainers[2132].observedBuild == "1.60.1.71346")
    assert(trainers[3347].observedBuild == "1.60.1.71139")
    catalog.hideUnknownSource, catalog.acquisitionFilter = true, "trainer"
    catalog.minSkillText, catalog.maxSkillText = "40", "40"
    assert(catalog:ValidateSkillRange() and catalog:RecipePassesFilters(recipes[1249630]))
    catalog.hideUnknownSource, catalog.acquisitionFilter = false, "all"
    catalog.minSkillText, catalog.maxSkillText = "", ""
    catalog:ValidateSkillRange()
else
    for _, id in ipairs({ 1230564, 1249631, 1249630, 1249633, 2329 }) do
        unknownIDs[#unknownIDs + 1] = id
    end
end
for _, id in ipairs(unknownIDs) do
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
local historical = provider:GetCatalogRecipeLearningSources(3276)
local hasHistorical
for _, source in ipairs(historical) do
    if source.kind == "trainer" and source.historical then hasHistorical = true end
end
assert(hasHistorical)
assert(recipes[3276].requiredSkillRank == 40)
assert(data.RecipeData.trainerObservations or recipes[3276].requirementHistorical)
print("Pinned recipe learning data: OK")
