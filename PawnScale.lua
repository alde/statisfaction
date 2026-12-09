local _, ns = ...
local Statisfaction = ns.addon

-- Live Pawn scale: secondary stat weights derived from the stat priority,
-- scaled down by the diminishing returns on your current ratings. Shows up in
-- Pawn as a read-only "Statisfaction" scale for your spec and updates when
-- your gear, spec, hero tree or priority changes (out of combat).

-- Calibrated against the Ask Mr. Robot scales Pawn ships (2.14): each rank
-- step down is worth about 0.85 of the stat above (their bottom secondary
-- sits near 0.6 of the top, three ranks down), and the primary stat about
-- 1.05 of the top secondary.
local RANK_STEP_WEIGHT = 0.85
local PRIMARY_WEIGHT = 1.05
local ROUNDING = 100 -- weights to two decimals

local PROVIDER = "Statisfaction"
local PAWN_STAT = { CRIT = "CritRating", HASTE = "HasteRating", MASTERY = "MasteryRating", VERS = "Versatility" }

local pawnReady = false -- Pawn has initialised its scale providers
local lastSignature

local function Round(value)
    return math.floor(value * ROUNDING + 0.5) / ROUNDING
end

--- Weight per secondary stat: 1 for the top rank, RANK_STEP_WEIGHT per rank
--- below it, times the share of each rating point DR still lets through.
--- Stats missing from `ranks` sit one rank below the lowest listed.
function ns.WeightsFromRanks(ranks, statData)
    local top, bottom = math.huge, -math.huge
    for _, rank in pairs(ranks) do
        top, bottom = math.min(top, rank), math.max(bottom, rank)
    end
    local weights = {}
    for _, key in ipairs(ns.STAT_ORDER) do
        local rank = ranks[key] or (bottom + 1)
        local penalty = statData and statData[key] and statData[key].penalty or 0
        weights[key] = Round(RANK_STEP_WEIGHT ^ (rank - top) * (1 - penalty / 100))
    end
    return weights
end

--- Pawn stat values for the current spec, plus class ID and spec index
--- (Pawn's spec IDs are the spec's index within the class).
local function CurrentPawnValues()
    local specIndex = GetSpecialization()
    local _, _, classId = UnitClass("player")
    local template = specIndex and PawnFindScaleTemplate(classId, specIndex)
    if not template then return nil end
    local weights = ns.WeightsFromRanks(Statisfaction:GetRecommendedPriority(), ns.CollectStats())
    local values = { [template.PrimaryStat] = PRIMARY_WEIGHT }
    for key, weight in pairs(weights) do values[PAWN_STAT[key]] = weight end
    return values, classId, specIndex, template.PrimaryStat
end

local function Signature(values, classId, specIndex)
    local parts = { classId, specIndex }
    for _, key in ipairs(ns.STAT_ORDER) do parts[#parts + 1] = values[PAWN_STAT[key]] end
    return table.concat(parts, ":")
end

--- Push the current weights into Pawn. Skipped in combat (ratings can be
--- secret there); leaving combat refreshes, which catches up.
function Statisfaction:UpdatePawnScale()
    if not pawnReady or InCombatLockdown() then return end
    local values, classId, specIndex = CurrentPawnValues()
    if not values then return end
    local signature = Signature(values, classId, specIndex)
    if signature == lastSignature then return end
    lastSignature = signature

    local scale = PawnAddPluginScaleFromTemplate(PROVIDER, classId, specIndex, values)
    if not scale then return end
    local options = scale.PerCharacterOptions[PawnPlayerFullName]
    if options.Visible == nil then options.Visible = true end -- shown once; hiding it in Pawn sticks
    local _, classFile = UnitClass("player")
    local scaleName = PawnGetProviderScaleName(PROVIDER, classFile .. specIndex)
    PawnRecalculateScaleTotal(scaleName)
    PawnInvalidateBestItemsForScale(scaleName)
    PawnResetTooltips()
    PawnResetBags()
end

--- Pawn import tag for the current weights, for an editable copy or sharing.
local function ScaleTag(values, classId, specIndex, primaryStat)
    local _, specName = GetSpecializationInfo(specIndex)
    local parts = { "Class=" .. classId, "Spec=" .. specIndex, primaryStat .. "=" .. values[primaryStat] }
    for _, key in ipairs(ns.STAT_ORDER) do
        parts[#parts + 1] = PAWN_STAT[key] .. "=" .. values[PAWN_STAT[key]]
    end
    return string.format('( Pawn: v1: "Statisfaction %s": %s )', specName or "", table.concat(parts, ", "))
end

StaticPopupDialogs.STATISFACTION_PAWN_TAG = {
    text = "Pawn scale for your current gear. Copy it, then use Import in Pawn:",
    button1 = CLOSE,
    hasEditBox = true,
    editBoxWidth = 350,
    OnShow = function(self)
        local editBox = self.GetEditBox and self:GetEditBox() or self.editBox
        editBox:SetText(self.data)
        editBox:HighlightText()
        editBox:SetFocus()
    end,
    EditBoxOnEscapePressed = function(editBox) editBox:GetParent():Hide() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

--- /statis pawn
function Statisfaction:ShowPawnTag()
    if not pawnReady then
        self:Print("Pawn isn't loaded.")
        return
    end
    local values, classId, specIndex, primaryStat = CurrentPawnValues()
    if not values then
        self:Print("No spec selected yet.")
        return
    end
    StaticPopup_Show("STATISFACTION_PAWN_TAG", nil, nil, ScaleTag(values, classId, specIndex, primaryStat))
end

if not (_G.PawnAddPluginScaleProvider and _G.PawnAddPluginScaleFromTemplate) then return end

PawnAddPluginScaleProvider(PROVIDER, "Statisfaction", function()
    pawnReady = true
    Statisfaction:UpdatePawnScale()
end)
