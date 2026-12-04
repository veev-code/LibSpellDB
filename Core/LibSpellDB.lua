--[[
    LibSpellDB - Core Library
    A shared spell database for WoW addons with taggable categories

    Usage:
        local LibSpellDB = LibStub("LibSpellDB-1.0")

        -- Get all interrupt spells
        local interrupts = LibSpellDB:GetSpellsByTag("INTERRUPT")

        -- Get all warrior spells
        local warriorSpells = LibSpellDB:GetSpellsByClass("WARRIOR")

        -- Check if a spell has a specific tag
        if LibSpellDB:HasTag(6552, "INTERRUPT") then ... end
]]

-- MINOR must increase on every release, or LibStub cannot prefer the newer
-- copy when both a standalone install and an embedded copy are present.
local MAJOR, MINOR = "LibSpellDB-1.0", 104
local lib, oldMinor = LibStub:NewLibrary(MAJOR, MINOR)

-- Hand-off marker for this distribution's secondary files (Core/Categories.lua,
-- Core/SpecDetection.lua, Core/Commands.lua, Data/*). They execute only when
-- THIS copy won LibStub version selection — otherwise an older copy's data
-- files would re-register over the winner's. The global is intentional.
LIBSPELLDB_REGISTRATION = lib

if not lib then return end

-------------------------------------------------------------------------------
-- Library Data Structures
-------------------------------------------------------------------------------

-- Main spell database: spellID -> spellData
lib.spells = lib.spells or {}

-- Index tables for fast lookups
lib.spellsByClass = lib.spellsByClass or {}
lib.spellsByTag = lib.spellsByTag or {}
lib.spellIDToTags = lib.spellIDToTags or {}

-- Rank mappings: any rank spellID -> canonical spellID
lib.rankToCanonical = lib.rankToCanonical or {}

-- Aura mappings: auraSpellID -> {sourceSpellID, tags, type, onTarget, ...}
lib.auraToSource = lib.auraToSource or {}

-- Trinket database: itemID -> trinketData
lib.trinkets = lib.trinkets or {}

-- Potion database: itemID -> potionData
lib.potions = lib.potions or {}

-- Consumable database: itemID -> consumableData (non-potion combat consumables)
lib.consumables = lib.consumables or {}

-- Game version detection
lib.gameVersion = lib.gameVersion or "unknown"

-- Debug mode (set to true to see invalid spell warnings)
lib.debugMode = false

-- Track invalid spells to avoid repeat warnings
lib.invalidSpellsLogged = lib.invalidSpellsLogged or {}

-- Track reused-ID name mismatches (data name vs client name) for cross-version auditing
lib.nameMismatches = lib.nameMismatches or {}

-- Upgrading over an older in-place copy: wipe all data and indexes so this
-- version's data files re-register cleanly (entries removed between versions
-- would otherwise linger in the indexes).
if oldMinor then
    wipe(lib.spells)
    wipe(lib.spellsByClass)
    wipe(lib.spellsByTag)
    wipe(lib.spellIDToTags)
    wipe(lib.rankToCanonical)
    wipe(lib.auraToSource)
    wipe(lib.trinkets)
    wipe(lib.potions)
    wipe(lib.consumables)
    wipe(lib.invalidSpellsLogged)
    wipe(lib.nameMismatches)
end

-------------------------------------------------------------------------------
-- Version Detection
-------------------------------------------------------------------------------

local function DetectGameVersion()
    -- Prefer WOW_PROJECT_ID (the ecosystem-standard flavor signal). Comparing a
    -- numeric project ID against an undefined constant is safe (yields false), so
    -- the newer constants don't need nil guards.
    local projectID = WOW_PROJECT_ID
    if projectID then
        if projectID == WOW_PROJECT_MAINLINE then
            return "retail"
        elseif projectID == WOW_PROJECT_CLASSIC then
            return "vanilla"  -- Classic Era (also any progression realm still in its vanilla phase)
        elseif projectID == WOW_PROJECT_BURNING_CRUSADE_CLASSIC then
            return "tbc"
        elseif projectID == WOW_PROJECT_WRATH_CLASSIC then
            return "wrath"
        elseif projectID == WOW_PROJECT_CATACLYSM_CLASSIC then
            return "cata"
        elseif projectID == WOW_PROJECT_MISTS_CLASSIC then
            return "mists"
        end
    end

    -- Fallback for any client predating WOW_PROJECT_ID: interface-number ranges.
    local _, _, _, tocVersion = GetBuildInfo()
    if tocVersion >= 110000 then
        return "retail"
    elseif tocVersion >= 50000 and tocVersion < 60000 then
        return "mists"
    elseif tocVersion >= 40000 and tocVersion < 50000 then
        return "cata"
    elseif tocVersion >= 30000 and tocVersion < 40000 then
        return "wrath"
    elseif tocVersion >= 20000 and tocVersion < 30000 then
        return "tbc"
    elseif tocVersion >= 11300 and tocVersion < 20000 then
        return "vanilla"  -- Classic Era (1.13 / 1.14 / 1.15)
    else
        return "unknown"
    end
end

lib.gameVersion = DetectGameVersion()

-------------------------------------------------------------------------------
-- Spell Registration
-------------------------------------------------------------------------------

--[[
    Register a spell in the database

    @param spellData (table) - Spell definition table:
        {
            spellID = 12345,                    -- Required: Primary spell ID
            class = "WARRIOR",                  -- Required: Class token
            tags = {"INTERRUPT", "CC_HARD"},    -- Required: Array of category tags
            name = "Spell Name",                -- Optional: Override name (auto-resolved if nil)
            icon = 12345,                       -- Optional: Override icon (auto-resolved if nil)
            cooldown = 10,                      -- Optional: Base cooldown in seconds
            duration = 5,                       -- Optional: Buff/effect duration
            charges = 2,                        -- Optional: Number of charges
            formType = "BEAR",                  -- Optional: Shapeshift form type (BEAR, CAT, AQUATIC, TRAVEL, MOONKIN)
            spec = {1, 2},                      -- Optional: Spec IDs that have this spell
            talent = true,                      -- Optional: Requires talent
            ranks = {100, 101, 102},            -- Optional: All rank spell IDs
            buff = 12345,                       -- Optional: Buff ID to track (if different from spellID)
            debuff = 12345,                     -- Optional: Debuff ID to track
            modifiers = {},                     -- Optional: Talent modifiers
        }
]]
function lib:RegisterSpell(spellData)
    assert(type(spellData) == "table", "LibSpellDB: RegisterSpell requires a spellData table")
    assert(spellData.spellID, "LibSpellDB: spellID is required")
    assert(spellData.tags and #spellData.tags > 0, "LibSpellDB: tags array is required")
    
    assert(spellData.class, "LibSpellDB: class is required for spell " .. spellData.spellID .. " (set per-spell or use RegisterSpells with defaultClass)")

    -- Per-version overrides: some spell IDs were reused for *different* spells between
    -- vanilla and TBC (e.g. 11958 = Ice Block on Classic Era but Cold Snap on TBC). A spell
    -- may override any of its fields per game version (spellID, ranks, cooldownResetBy, ...),
    -- or opt out of a version entirely with `false`.
    if spellData.versionOverrides then
        local ov = spellData.versionOverrides[self.gameVersion]
        if ov == false then
            return false
        elseif type(ov) == "table" then
            for k, v in pairs(ov) do
                spellData[k] = v
            end
        end
    end

    local spellID = spellData.spellID

    -- Validate the spell exists in the running client.
    local spellName = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID))
        or (GetSpellInfo and GetSpellInfo(spellID))
    local resolveID = spellID

    -- If the primary ID is absent but a listed rank exists (e.g. a spell keyed to a TBC
    -- rank while running on Classic Era), register via the lowest valid rank. The primary
    -- ID stays the canonical key, so consumer config and cross-rank lookups are unchanged
    -- on clients where it IS valid.
    if not spellName and spellData.ranks then
        for _, rankID in ipairs(spellData.ranks) do
            local rankName = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(rankID))
                or (GetSpellInfo and GetSpellInfo(rankID))
            if rankName then
                spellName = rankName
                resolveID = rankID
                break
            end
        end
    end

    if not spellName then
        -- Doesn't exist in this client (and no valid rank); log and skip.
        if not self.invalidSpellsLogged[spellID] then
            self.invalidSpellsLogged[spellID] = (spellData.name or "?") .. " (" .. (spellData.class or "?") .. ")"
            if self.debugMode then
                print("|cffff9900LibSpellDB:|r Invalid spell ID " .. spellID .. " (" .. (spellData.class or "unknown") .. ") - does not exist in this game version")
            end
        end
        return false
    end

    -- Reused-ID guard: if the data names a spell but the client's actual name for this ID is
    -- wholly different (no shared substring), the ID likely maps to a *different* spell on this
    -- version (e.g. 11958 = Ice Block on Era / Cold Snap on TBC). Record for auditing.
    if spellData.name and spellName then
        local a, b = spellData.name:lower(), spellName:lower()
        if not a:find(b, 1, true) and not b:find(a, 1, true) then
            self.nameMismatches[spellID] = spellData.name .. " (data) != " .. spellName .. " (client) [" .. (spellData.class or "?") .. "]"
        end
    end

    -- Same reused-ID guard for rank IDs: a rank that exists in this client but
    -- resolves to a wholly different name maps to a different spell here.
    -- (Ranks that don't exist are expected — cross-version pruning handles them.)
    if spellData.ranks and spellName then
        for _, rankID in ipairs(spellData.ranks) do
            local rankName = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(rankID))
                or (GetSpellInfo and GetSpellInfo(rankID))
            if rankName then
                local a, b = rankName:lower(), spellName:lower()
                if not a:find(b, 1, true) and not b:find(a, 1, true) then
                    self.nameMismatches[rankID] = spellName .. " rank (data) != " .. rankName .. " (client) [" .. (spellData.class or "?") .. "]"
                end
            end
        end
    end

    -- Validate auraTarget is present when duration > 0
    -- Always warn (not debug-only) so developers notice during testing
    if spellData.duration and spellData.duration > 0 and not spellData.auraTarget then
        print("|cffff6600LibSpellDB WARNING:|r Spell " .. spellID .. " (" .. (spellData.name or spellData.class or "unknown") .. ") has duration but no auraTarget field")
    end

    -- Auto-resolve name if not provided
    if not spellData.name then
        spellData.name = spellName
    end

    -- Auto-resolve icon if not provided
    if not spellData.icon then
        if C_Spell and C_Spell.GetSpellTexture then
            spellData.icon = select(2, C_Spell.GetSpellTexture(resolveID)) or C_Spell.GetSpellTexture(resolveID)
        elseif GetSpellInfo then
            spellData.icon = select(3, GetSpellInfo(resolveID))
        end
    end

    -- Re-registration: clean up the previous registration's index entries so
    -- stale tags/ranks/auras don't linger. Cross-class duplicate entries (e.g.
    -- Mace Stun registered for both WARRIOR and ROGUE) are a sanctioned
    -- pattern: the previous class's index entry is re-pointed at the new data
    -- table so both classes keep the spell, referencing one live table.
    local previous = self.spells[spellID]
    if previous and previous ~= spellData then
        local prevClass = previous.class
        if prevClass and prevClass ~= spellData.class and self.spellsByClass[prevClass] then
            self.spellsByClass[prevClass][spellID] = spellData
        end
        local prevTags = self.spellIDToTags[spellID]
        if prevTags then
            for tag in pairs(prevTags) do
                if self.spellsByTag[tag] then
                    self.spellsByTag[tag][spellID] = nil
                end
            end
        end
        if previous.ranks then
            for _, rankID in ipairs(previous.ranks) do
                if self.rankToCanonical[rankID] == spellID then
                    self.rankToCanonical[rankID] = nil
                end
            end
        end
        if previous.variants then
            for _, variantID in ipairs(previous.variants) do
                if self.rankToCanonical[variantID] == spellID then
                    self.rankToCanonical[variantID] = nil
                end
            end
        end
        if previous.triggersAuras then
            for _, auraInfo in ipairs(previous.triggersAuras) do
                local entry = auraInfo.spellID and self.auraToSource[auraInfo.spellID]
                if entry and entry.sourceSpellID == spellID then
                    self.auraToSource[auraInfo.spellID] = nil
                end
            end
        end
    end

    -- Store in main database
    self.spells[spellID] = spellData

    -- Index by class
    local class = spellData.class
    self.spellsByClass[class] = self.spellsByClass[class] or {}
    self.spellsByClass[class][spellID] = spellData

    -- Index by tags
    self.spellIDToTags[spellID] = {}
    for _, tag in ipairs(spellData.tags) do
        self.spellsByTag[tag] = self.spellsByTag[tag] or {}
        self.spellsByTag[tag][spellID] = spellData
        self.spellIDToTags[spellID][tag] = true
    end

    -- Handle spell ranks
    if spellData.ranks then
        for _, rankID in ipairs(spellData.ranks) do
            self.rankToCanonical[rankID] = spellID
        end
    end
    self.rankToCanonical[spellID] = spellID

    -- Variant spell IDs (same spell, different flavor — e.g. Polymorph: Pig).
    -- Mapped for cast/rank resolution like ranks, but kept OUT of `ranks` so
    -- they never win GetHighestKnownRank over the true top rank.
    if spellData.variants then
        for _, variantID in ipairs(spellData.variants) do
            self.rankToCanonical[variantID] = spellID
        end
    end

    -- Handle triggered auras - build reverse index
    if spellData.triggersAuras then
        for _, auraInfo in ipairs(spellData.triggersAuras) do
            if auraInfo.spellID then
                self.auraToSource[auraInfo.spellID] = {
                    sourceSpellID = spellID,
                    tags = auraInfo.tags or {},
                    type = auraInfo.type or "DEBUFF",
                    onTarget = auraInfo.onTarget,
                    duration = auraInfo.duration,
                }
            end
        end
    end

    return true
end

--[[
    Register multiple spells at once

    @param spellList (table) - Array of spell data tables
    @param defaultClass (string) - Optional default class for all spells
]]
function lib:RegisterSpells(spellList, defaultClass)
    local registered = 0
    for _, spellData in ipairs(spellList) do
        if defaultClass and not spellData.class then
            spellData.class = defaultClass
        end
        if self:RegisterSpell(spellData) then
            registered = registered + 1
        end
    end
    return registered
end

-------------------------------------------------------------------------------
-- Query API
-------------------------------------------------------------------------------

--[[
    Get spell data by ID

    @param spellID (number) - Spell ID (any rank)
    @return (table or nil) - Spell data or nil if not found
]]
function lib:GetSpellInfo(spellID)
    -- First try direct lookup
    local spell = self.spells[spellID]
    if spell then return spell end

    -- Try canonical lookup for spell ranks
    local canonicalID = self.rankToCanonical[spellID]
    if canonicalID then
        return self.spells[canonicalID]
    end

    return nil
end

--[[
    Alias for GetSpellInfo. Prefer this name in new code — it avoids confusion
    with the WoW global GetSpellInfo, which returns a tuple rather than a table.
]]
function lib:GetSpellData(spellID)
    return self:GetSpellInfo(spellID)
end

--[[
    Get the display icon for a spell.
    Returns the icon override if set, or the auto-resolved icon from GetSpellInfo.

    @param spellIDOrData (number|table) - Spell ID or spell data table
    @return (number or nil) - Icon texture ID
]]
function lib:GetSpellIcon(spellIDOrData)
    local spellData
    if type(spellIDOrData) == "table" then
        spellData = spellIDOrData
    else
        spellData = self:GetSpellInfo(spellIDOrData)
    end
    if not spellData then return nil end
    return spellData.icon
end

--[[
    Get a vibrant representative color for a spell, extracted offline from its
    icon (see Data/SpellColors.lua, generated by Tools/generate_icon_colors.py).
    Intended as a sensible default fill color for status-bar-style aura displays.

    Falls back to the canonical (base rank) spell's color, so any rank resolves.

    @param spellID (number) - Spell ID (any rank)
    @return (number, number, number) - r, g, b in 0-1, or nil if unknown
]]
function lib:GetSpellColor(spellID)
    local colors = self.spellColors
    if not colors or not spellID then return nil end
    local c = colors[spellID]
    if not c then
        local canonical = self:GetCanonicalSpellID(spellID)
        if canonical then c = colors[canonical] end
    end
    if c then return c[1], c[2], c[3] end
    return nil
end

--[[
    Get all spells for a class

    @param class (string) - Class token (e.g., "WARRIOR")
    @return (table) - Dictionary of spellID -> spellData
    @note Returns an internal index table — treat as read-only; copy before modifying.
]]
function lib:GetSpellsByClass(class)
    return self.spellsByClass[class] or {}
end

--[[
    Get all spells with a specific tag

    @param tag (string) - Category tag (e.g., "INTERRUPT")
    @return (table) - Dictionary of spellID -> spellData
    @note Returns an internal index table — treat as read-only; copy before modifying.
]]
function lib:GetSpellsByTag(tag)
    return self.spellsByTag[tag] or {}
end

--[[
    Get all spells matching ANY of the provided tags (union)

    @param tags (table) - Array of tags
    @return (table) - Dictionary of spellID -> spellData
    @note Allocates a new table per call — cache the result rather than calling per-frame.
]]
function lib:GetSpellsByTags(tags)
    local result = {}
    for _, tag in ipairs(tags) do
        local spells = self.spellsByTag[tag]
        if spells then
            for spellID, spellData in pairs(spells) do
                result[spellID] = spellData
            end
        end
    end
    return result
end

--[[
    Get all spells matching ALL of the provided tags (intersection)

    @param tags (table) - Array of tags
    @return (table) - Dictionary of spellID -> spellData
    @note Allocates a new table per call — cache the result rather than calling per-frame.
]]
function lib:GetSpellsByAllTags(tags)
    if #tags == 0 then return {} end

    local result = {}

    -- Start with first tag's spells
    local firstTagSpells = self.spellsByTag[tags[1]]
    if not firstTagSpells then return {} end

    for spellID, spellData in pairs(firstTagSpells) do
        local hasAllTags = true
        local spellTags = self.spellIDToTags[spellID]
        if spellTags then
            for i = 2, #tags do
                if not spellTags[tags[i]] then
                    hasAllTags = false
                    break
                end
            end
        else
            hasAllTags = false
        end
        if hasAllTags then
            result[spellID] = spellData
        end
    end

    return result
end

--[[
    Get spells by class AND tag

    @param class (string) - Class token
    @param tag (string) - Category tag
    @return (table) - Dictionary of spellID -> spellData
    @note Allocates a new table per call — cache the result rather than calling per-frame.
]]
function lib:GetSpellsByClassAndTag(class, tag)
    local result = {}
    local classSpells = self.spellsByClass[class]
    if not classSpells then return result end

    for spellID, spellData in pairs(classSpells) do
        if self.spellIDToTags[spellID] and self.spellIDToTags[spellID][tag] then
            result[spellID] = spellData
        end
    end

    return result
end

--[[
    Check if a spell has a specific tag

    @param spellID (number) - Spell ID
    @param tag (string) - Category tag
    @return (boolean)
]]
function lib:HasTag(spellID, tag)
    if type(spellID) == "table" then spellID = spellID.spellID end
    local canonicalID = self.rankToCanonical[spellID] or spellID
    local tags = self.spellIDToTags[canonicalID]
    return tags and tags[tag] or false
end

--[[
    Get all tags for a spell

    @param spellID (number) - Spell ID
    @return (table) - Dictionary of tag -> true
]]
-- Note: returns an internal table on hit — treat as read-only.
function lib:GetTagsForSpell(spellID)
    if type(spellID) == "table" then spellID = spellID.spellID end
    local canonicalID = self.rankToCanonical[spellID] or spellID
    return self.spellIDToTags[canonicalID] or {}
end

--[[
    Determine if a spell can only target self (vs. targeting other friendly players)

    Used for buff tracking to determine whether to check self or the current friendly target.
    Returns true if auraTarget is "self", "none", or nil (no aura to track).

    @param spellID (number) - Spell ID (or spell data table)
    @return (boolean) - true if spell can ONLY target self, false if it can target others
]]
function lib:IsSelfOnly(spellID)
    local auraTarget = self:GetAuraTarget(spellID)
    -- nil means no data (treat as self-only: no aura to track on other units)
    -- "self" and "none" are self-only (buff on caster, or no unit to track)
    -- "ally", "enemy", and "pet" all target other units
    if auraTarget == nil then return true end
    return auraTarget == "self" or auraTarget == "none"
end

--[[
    Get the aura target type for a spell.

    Returns where the buff/effect appears for tracking purposes:
    - "self": Buff appears on caster only (Barkskin, Evasion, Ice Block)
    - "ally": Can target other friendly players (Renew, BoP, PWS)
    - "enemy": Debuff applied to enemy target (Corruption, Curse of Agony, Sunder Armor)
    - "pet": Targets pet (Mend Pet)
    - "none": No unit to track - AoE around caster, totems, placed objects

    Returns nil if the spell has no data in the database (unknown spell ID).
    All registered spells with duration > 0 are required to have an explicit auraTarget field.

    @param spellID (number) - Spell ID (or spell data table)
    @return (string or nil) - "self", "ally", "enemy", "pet", "none", or nil if no data
]]
function lib:GetAuraTarget(spellID)
    -- Accept either spell ID or spell data table
    local spellData
    if type(spellID) == "table" then
        spellData = spellID
    else
        spellData = self:GetSpellInfo(spellID)
    end

    if not spellData then return nil end  -- No data: return nil, callers handle this

    return spellData.auraTarget
end

--[[
    Get the aura type (BUFF or DEBUFF) for a spell.
    Derived from auraTarget: SELF/ALLY/PET → "BUFF", ENEMY → "DEBUFF", NONE/nil → nil.

    @param spellID (number or table) - Spell ID or spell data table
    @return (string or nil) - "BUFF", "DEBUFF", or nil
]]
function lib:GetAuraType(spellID)
    local auraTarget = self:GetAuraTarget(spellID)
    if not auraTarget then return nil end
    if auraTarget == "enemy" then return "DEBUFF" end
    if auraTarget == "none" then return nil end
    return "BUFF"  -- self, ally, pet
end

--[[
    Check if a spell is helpful (targets self or allies, not enemies).
    Derived from auraTarget: SELF/ALLY/PET/NONE → true, ENEMY → false.

    @param spellID (number or table) - Spell ID or spell data table
    @return (boolean) - true if helpful, false if harmful
]]
function lib:IsHelpfulSpell(spellID)
    local auraTarget = self:GetAuraTarget(spellID)
    if not auraTarget then return true end  -- No aura target = assume helpful (buffs/self)
    return auraTarget ~= "enemy"
end

--[[
    Get the dispel type for a spell's buff effect.
    Returns "Magic", "Curse", "Disease", "Poison", or nil (physical / not dispellable).
    This determines whether the buff can be removed by enemy dispel/purge abilities.
]]
function lib:GetDispelType(spellID)
    local spellData
    if type(spellID) == "table" then
        spellData = spellID
    else
        spellData = self:GetSpellInfo(spellID)
    end
    if not spellData then return nil end
    return spellData.dispelType
end

--[[
    Check if a spell is rotational (core rotation, used frequently)

    Used by consumers to determine buff tracking behavior:
    - ROTATIONAL spells follow target context (check ally if targeting ally)
    - Non-ROTATIONAL spells always track the buff regardless of current target
    
    @param spellID (number) - Spell ID (or spell data table)
    @return (boolean) - true if spell has ROTATIONAL tag
]]
function lib:IsRotational(spellID)
    -- Accept either spell ID or spell data table
    local id
    if type(spellID) == "table" then
        id = spellID.spellID
    else
        id = self.rankToCanonical[spellID] or spellID
    end
    if not id then return false end
    local tags = self.spellIDToTags[id]
    return tags and tags["ROTATIONAL"] or false
end

--[[
    Check if a spell is a timed effect (cast-and-forget with a fixed duration but no trackable buff).

    Timed effect spells (Flamestrike ground fire, Distract, Consecration) create an effect
    for a fixed duration that cannot be tracked via UnitBuff/UnitDebuff. Consumers use this
    to start a cast-triggered countdown timer using the spell's duration field.

    @param spellID (number|table) - Spell ID or spell data table
    @return (boolean) - true if the spell is a timed effect
]]
function lib:IsTimedEffect(spellID)
    local id
    if type(spellID) == "table" then
        id = spellID.spellID
    else
        id = self.rankToCanonical[spellID] or spellID
    end
    if not id then return false end
    local tags = self.spellIDToTags[id]
    return tags and tags["TIMED_EFFECT"] or false
end

--[[
    Check if a spell can only be active on one target at a time

    Covers spells with explicit single-target limitations (e.g. "Only one target can
    be polymorphed at a time") and spells whose effect is implicitly exclusive to one
    target (e.g. duration < cooldown).

    @param spellID (number) - Spell ID (or spell data table)
    @return (boolean) - true if only one instance can be active at a time
]]
function lib:IsSingleTarget(spellID)
    local spellData
    if type(spellID) == "table" then
        spellData = spellID
    else
        spellData = self:GetSpellInfo(spellID)
    end

    if not spellData then return false end

    return spellData.singleTarget == true
end

--[[
    Check if a spell's aura is shared across all players (only one instance per target,
    any player can apply/refresh it). Examples: Thunder Clap, Sunder Armor, Faerie Fire.

    @param spellID (number|table) - Spell ID or spell data table
    @return (boolean) - true if the aura is shared regardless of source
]]
function lib:IsSharedAura(spellID)
    local spellData
    if type(spellID) == "table" then
        spellData = spellID
    else
        spellData = self:GetSpellInfo(spellID)
    end

    if not spellData then return false end

    return spellData.sharedAura == true
end

--[[
    Get the spell ID that can reset this spell's cooldown.

    Used for lockout display logic: when a spell has both a targetLockoutDebuff and
    a cooldownResetBy spell, the lockout should display when the debuff duration exceeds
    the effective time-to-availability (min of own CD, reset spell's CD).

    Example: Ice Block (cooldownResetBy = Cold Snap). Hypothermia lockout should display
    when its remaining duration exceeds Cold Snap's remaining cooldown.

    @param spellID (number|table) - Spell ID or spell data table
    @return (number or nil) - Spell ID of the reset spell, or nil
]]
function lib:GetCooldownResetBy(spellID)
    local spellData
    if type(spellID) == "table" then
        spellData = spellID
    else
        spellData = self:GetSpellInfo(spellID)
    end

    if not spellData then return nil end

    return spellData.cooldownResetBy
end

--[[
    Get the shapeshift form type for a spell (e.g., "BEAR", "CAT", "MOONKIN").

    @param spellID (number|table) - Spell ID or spell data table
    @return (string or nil) - Form type string, or nil if not a shapeshift form
]]
function lib:GetFormType(spellID)
    local spellData
    if type(spellID) == "table" then
        spellData = spellID
    else
        spellData = self:GetSpellInfo(spellID)
    end

    return spellData and spellData.formType or nil
end

--[[
    Check if a spell has charges (e.g., Lightning Shield, Water Shield, Inner Fire).

    @param spellID (number|table) - Spell ID or spell data table
    @return (boolean) - true if the spell has charges
]]
function lib:HasCharges(spellID)
    local spellData
    if type(spellID) == "table" then
        spellData = spellID
    else
        spellData = self:GetSpellInfo(spellID)
    end

    return spellData and spellData.charges and spellData.charges > 0 or false
end

--[[
    Get item IDs associated with a spell's cooldown.
    For spells that create usable items (e.g., Soulstone), the cooldown
    is tracked on the item rather than the spell itself.

    @param spellID (number|table) - Spell ID or spell data table
    @return (table or nil) - Array of item IDs, or nil if none
]]
function lib:GetCooldownItemIDs(spellID)
    local spellData
    if type(spellID) == "table" then
        spellData = spellID
    else
        spellData = self:GetSpellInfo(spellID)
    end

    if not spellData then return nil end

    return spellData.cooldownItemIDs
end

--[[
    Sum the player's bag count of all items created by a CREATES_CONSUMABLE spell.
    For Conjure Mana Ruby this returns the number of Mana Rubies in bags; for
    Create Healthstone it returns the total Healthstone count across all ranks.

    @param spellID (number|table) - Spell ID or spell data table
    @return count (number or nil) - Total bag count, or nil if spell has no created items
]]
function lib:GetCreatedItemCount(spellID)
    local itemIDs = self:GetCooldownItemIDs(spellID)
    if not itemIDs then return nil end

    local GetItemCount = _G.GetItemCount or (C_Item and C_Item.GetItemCount)
    if not GetItemCount then return nil end

    local total = 0
    for _, itemID in ipairs(itemIDs) do
        total = total + (GetItemCount(itemID) or 0)
    end
    return total
end

--[[
    Get required equipped item IDs for a spell.
    Some spells (e.g., weapon procs) are only relevant when specific items are equipped.

    @param spellIDOrData (number|table) - Spell ID or spell data table
    @return (table or nil) - Array of item IDs, or nil if no requirement
]]
function lib:GetRequiredItemIDs(spellIDOrData)
    local spellData
    if type(spellIDOrData) == "table" then
        spellData = spellIDOrData
    else
        spellData = self:GetSpellInfo(spellIDOrData)
    end

    if not spellData then return nil end

    return spellData.requiredItemIDs
end

--[[
    Get the reagent item ID required to cast a spell (e.g., Soul Shard for warlock spells).

    @param spellID (number|table) - Spell ID or spell data table
    @return itemID (number or nil) - The required reagent item ID
]]
function lib:GetReagentItemID(spellIDOrData)
    local spellData
    if type(spellIDOrData) == "table" then
        spellData = spellIDOrData
    else
        spellData = self:GetSpellInfo(spellIDOrData)
    end

    if not spellData then return nil end

    -- Single reagent (same for all ranks)
    if spellData.reagentItemID then
        return spellData.reagentItemID
    end

    -- Per-rank reagent: check if the queried ID is a specific rank
    if spellData.rankReagents and type(spellIDOrData) == "number" then
        return spellData.rankReagents[spellIDOrData]
    end

    return nil
end

--[[
    Get all unique reagent item IDs for a spell across all of its ranks.
    Returns a deduplicated array, or nil if no reagents.

    For single-reagent spells (reagentItemID), returns {itemID}.
    For per-rank spells (rankReagents), returns all unique item IDs.

    @param spellIDOrData (number|table) - Spell ID or spell data table
    @return itemIDs (table or nil) - Array of unique reagent item IDs
]]
function lib:GetAllReagentItemIDs(spellIDOrData)
    local spellData
    if type(spellIDOrData) == "table" then
        spellData = spellIDOrData
    else
        spellData = self:GetSpellInfo(spellIDOrData)
    end

    if not spellData then return nil end

    -- Single reagent (same for all ranks)
    if spellData.reagentItemID then
        return {spellData.reagentItemID}
    end

    -- Per-rank reagents: collect unique item IDs
    if spellData.rankReagents then
        local seen = {}
        local result = {}
        for _, itemID in pairs(spellData.rankReagents) do
            if not seen[itemID] then
                seen[itemID] = true
                result[#result + 1] = itemID
            end
        end
        if #result > 0 then return result end
    end

    return nil
end

--[[
    Get the active item cooldown for a spell that tracks cooldowns via items.
    Iterates through the spell's cooldownItemIDs and returns the first active cooldown.

    @param spellID (number|table) - Spell ID or spell data table
    @return remaining (number or nil), duration (number), startTime (number)
]]
function lib:GetItemCooldown(spellID)
    local itemIDs = self:GetCooldownItemIDs(spellID)
    if not itemIDs then return nil end

    -- The bare global was removed with the C_Container migration on modern
    -- Classic clients; fall back to C_Container.GetItemCooldown.
    local GetItemCooldown = _G.GetItemCooldown or (C_Container and C_Container.GetItemCooldown)
    if not GetItemCooldown then return nil end

    local now = GetTime()
    for _, itemID in ipairs(itemIDs) do
        local start, dur, enable = GetItemCooldown(itemID)
        if start and start > 0 and dur > 0 then
            local remaining = (start + dur) - now
            if remaining > 0 then
                return remaining, dur, start
            end
        end
    end

    return nil
end

--[[
    Get all registered spells

    @return (table) - Dictionary of spellID -> spellData
    @note Returns the live internal database — treat as read-only; copy before modifying.
]]
function lib:GetAllSpells()
    return self.spells
end

--[[
    Get the canonical spell ID for any rank

    @param spellID (number) - Any rank's spell ID
    @return (number or nil) - Canonical spell ID
]]
function lib:GetCanonicalSpellID(spellID)
    return self.rankToCanonical[spellID]
end

-------------------------------------------------------------------------------
-- Aura Query API
-------------------------------------------------------------------------------

--[[
    Get aura info for a triggered aura spell ID
    
    This is used when a spell applies an aura with a different spell ID.
    For example, Charge (100) triggers Charge Stun (7922).
    
    @param auraSpellID (number) - The aura/buff/debuff spell ID
    @return (table or nil) - Aura info: {sourceSpellID, tags, type, onTarget, duration}
]]
function lib:GetAuraInfo(auraSpellID)
    return self.auraToSource[auraSpellID]
end

--[[
    Get the source spell ID for a triggered aura
    
    @param auraSpellID (number) - The aura/buff/debuff spell ID
    @return (number or nil) - The spell ID that triggers this aura
]]
function lib:GetAuraSourceSpellID(auraSpellID)
    local auraInfo = self.auraToSource[auraSpellID]
    return auraInfo and auraInfo.sourceSpellID
end

--[[
    Get tags for a triggered aura
    
    @param auraSpellID (number) - The aura/buff/debuff spell ID
    @return (table) - Array of tags, or empty table if not found
    @note Returns an internal table on hit — treat as read-only.
]]
function lib:GetAuraTags(auraSpellID)
    local auraInfo = self.auraToSource[auraSpellID]
    return auraInfo and auraInfo.tags or {}
end

--[[
    Check if an aura has a specific tag
    
    @param auraSpellID (number) - The aura/buff/debuff spell ID
    @param tag (string) - The tag to check for
    @return (boolean) - True if aura has the tag
]]
function lib:AuraHasTag(auraSpellID, tag)
    local auraInfo = self.auraToSource[auraSpellID]
    if auraInfo and auraInfo.tags then
        for _, t in ipairs(auraInfo.tags) do
            if t == tag then
                return true
            end
        end
    end
    return false
end

-------------------------------------------------------------------------------
-- Iteration Helpers
-------------------------------------------------------------------------------

--[[
    Iterate over spells with a filter function

    @param filterFn (function) - function(spellID, spellData) returns boolean
    @return (function) - Iterator function
]]
function lib:IterateSpells(filterFn)
    local spells = self.spells
    local spellID, spellData

    return function()
        repeat
            spellID, spellData = next(spells, spellID)
            if spellID and (not filterFn or filterFn(spellID, spellData)) then
                return spellID, spellData
            end
        until not spellID
    end
end

--[[
    Get a sorted array of spells by priority

    @param spells (table) - Dictionary of spellID -> spellData
    @param priorityFn (function) - Optional custom priority function(spellData) returns number
    @return (table) - Array of spellData sorted by priority (highest first)
]]
function lib:GetSortedSpells(spells, priorityFn)
    local sorted = {}
    -- Pre-compute priority for each spell to avoid O(n^2) tag iteration in comparator
    local priorityCache = {}
    for spellID, spellData in pairs(spells) do
        table.insert(sorted, spellData)
        if priorityFn then
            priorityCache[spellID] = priorityFn(spellData)
        else
            local maxPriority = 0
            for tag in pairs(self.spellIDToTags[spellID] or {}) do
                local tagPriority = self:GetCategoryPriority(tag)
                if tagPriority > maxPriority then maxPriority = tagPriority end
            end
            priorityCache[spellID] = maxPriority
        end
    end

    table.sort(sorted, function(a, b)
        return (priorityCache[a.spellID] or 0) > (priorityCache[b.spellID] or 0)
    end)

    return sorted
end

-------------------------------------------------------------------------------
-- Utility
-------------------------------------------------------------------------------

function lib:GetGameVersion()
    return self.gameVersion
end

function lib:GetSpellCount()
    local count = 0
    for _ in pairs(self.spells) do
        count = count + 1
    end
    return count
end

function lib:GetClassSpellCount(class)
    local classSpells = self.spellsByClass[class]
    if not classSpells then return 0 end

    local count = 0
    for _ in pairs(classSpells) do
        count = count + 1
    end
    return count
end

-------------------------------------------------------------------------------
-- Debug
-------------------------------------------------------------------------------

function lib:DumpSpellsByClass(class)
    local spells = self:GetSpellsByClass(class)
    print(("LibSpellDB: %s spells (%d total)"):format(class, self:GetClassSpellCount(class)))
    for spellID, data in pairs(spells) do
        local tags = table.concat(data.tags, ", ")
        print(("  [%d] %s - %s"):format(spellID, data.name or "Unknown", tags))
    end
end

function lib:DumpSpellsByTag(tag)
    local spells = self:GetSpellsByTag(tag)
    local count = 0
    for _ in pairs(spells) do count = count + 1 end

    print(("LibSpellDB: %s spells (%d total)"):format(tag, count))
    for spellID, data in pairs(spells) do
        print(("  [%d] %s (%s)"):format(spellID, data.name or "Unknown", data.class))
    end
end

function lib:SetDebugMode(enabled)
    self.debugMode = enabled
    print("|cff00ff00LibSpellDB:|r Debug mode " .. (enabled and "enabled" or "disabled"))
end

function lib:GetInvalidSpellCount()
    local count = 0
    for _ in pairs(self.invalidSpellsLogged) do
        count = count + 1
    end
    return count
end

-- Returns the map of spells skipped because their primary spellID does not exist
-- in the running client (spellID -> "Name (CLASS)" label).
function lib:GetInvalidSpells()
    return self.invalidSpellsLogged
end

-- Returns the map of reused-ID name mismatches (spellID -> "data != client" label) detected
-- at registration: the spell registered, but the client's name for that ID differs wholly from
-- the data's — a sign the ID maps to a different spell on this version.
function lib:GetNameMismatches()
    return self.nameMismatches
end

function lib:DumpInvalidSpells()
    local count = self:GetInvalidSpellCount()
    if count == 0 then
        print("|cff00ff00LibSpellDB:|r No invalid spells detected")
        return
    end

    print("|cffff9900LibSpellDB:|r " .. count .. " invalid spell IDs detected:")
    for spellID, label in pairs(self.invalidSpellsLogged) do
        print(("  [%d] %s"):format(spellID, type(label) == "string" and label or ""))
    end
end

-------------------------------------------------------------------------------
-- Proc API
-------------------------------------------------------------------------------

--[[
    Get all proc buffs for a class

    @param class (string) - Class token (e.g., "WARRIOR")
    @return (table) - Array of proc spell data
    @note Allocates a new array per call — cache the result rather than calling per-frame.
]]
function lib:GetProcs(class)
    local procs = {}
    local classSpells = self:GetSpellsByClassAndTag(class, "PROC")

    for spellID, spellData in pairs(classSpells) do
        table.insert(procs, spellData)
    end

    -- Include shared/equipment procs (weapon procs like Deep Thunder / Stormherald)
    local sharedSpells = self:GetSpellsByClassAndTag("SHARED", "PROC")
    if sharedSpells then
        for spellID, spellData in pairs(sharedSpells) do
            table.insert(procs, spellData)
        end
    end

    return procs
end

--[[
    Get proc info for a specific spell

    @param spellID (number) - Spell/buff ID
    @return (table or nil) - Proc info or nil if not a proc
]]
function lib:GetProcInfo(spellID)
    local spellData = self:GetSpellInfo(spellID)
    if spellData and spellData.procInfo then
        return spellData.procInfo
    end
    return nil
end

--[[
    Get the spell that supersedes this one within its BuffGroup.
    A superseded spell is an obsolete low-level version that stays in the
    spellbook after its upgrade is learned (Demon Skin -> Demon Armor,
    Frost Armor -> Ice Armor). Consumers that suggest a spell to cast should
    skip it once the superseding spell is known.
    @param spellID number|table - Spell ID or spellData table
    @return number|nil - Base spellID of the superseding spell
]]
function lib:GetSupersededBy(spellID)
    local spellData
    if type(spellID) == "table" then
        spellData = spellID
    else
        spellData = self:GetSpellInfo(spellID)
    end
    if not spellData then return nil end
    return spellData.supersededBy
end

--[[
    Get the reactive window duration for a spell.

    Reactive window spells (e.g., Victory Rush) become usable for a limited
    time when a condition is met (e.g., killing an enemy). This returns the
    duration of that usability window, or nil if the spell has no reactive window.

    @param spellID (number or table) - Spell ID or spell data table
    @return (number or nil) - Window duration in seconds, or nil
]]
function lib:GetReactiveWindow(spellID)
    local spellData
    if type(spellID) == "table" then
        spellData = spellID
    else
        spellData = self:GetSpellInfo(spellID)
    end
    if not spellData then return nil end
    return spellData.reactiveWindow
end

--[[
    Get dodge-reactive window duration for a spell

    For spells like Overpower that become usable when the target dodges,
    this returns the duration (in seconds) of the dodge window.
    Used by consumers to show ready-glow even when stance prevents IsUsableSpell.

    @param spellIDOrData (number or table) - Spell ID or spell data table
    @return (number or nil) - Dodge-reactive window duration in seconds, or nil
]]
function lib:GetDodgeReactive(spellIDOrData)
    local spellData
    if type(spellIDOrData) == "table" then
        spellData = spellIDOrData
    else
        spellData = self:GetSpellInfo(spellIDOrData)
    end
    if not spellData then return nil end
    return spellData.dodgeReactive
end

-------------------------------------------------------------------------------
-- Duration API
-------------------------------------------------------------------------------

--[[
    Get the duration for a specific spell rank.

    If the spell defines rankDurations (a map of spellID -> duration), returns the
    rank-specific duration. Otherwise falls back to the base duration field.

    @param spellID (number) - Spell ID (any rank)
    @return (number or nil) - Duration in seconds, or nil if no duration
]]
function lib:GetSpellDuration(spellID)
    if type(spellID) == "table" then spellID = spellID.spellID end
    local canonicalID = self.rankToCanonical[spellID] or spellID
    local spellData = self.spells[canonicalID]
    if not spellData then return nil end

    -- Check for rank-specific duration (map: spellID -> duration)
    if spellData.rankDurations then
        local rankDuration = spellData.rankDurations[spellID]
        if rankDuration then return rankDuration end
    end

    -- Fall back to base duration
    return spellData.duration
end

-------------------------------------------------------------------------------
-- Spell Rank Utilities
-------------------------------------------------------------------------------

--[[
    Get all spell IDs for a spell (base + all ranks)

    @param spellID (number) - Base spell ID or any rank ID
    @return (table) - Set of spell IDs (keys are IDs, values are true)
]]
function lib:GetAllRankIDs(spellID)
    if type(spellID) == "table" then spellID = spellID.spellID end
    local canonicalID = self.rankToCanonical[spellID] or spellID
    local spellData = self.spells[canonicalID]
    
    local rankSet = {[canonicalID] = true}
    
    if spellData and spellData.ranks then
        for _, rankID in ipairs(spellData.ranks) do
            rankSet[rankID] = true
        end
    end
    
    return rankSet
end

--[[
    Get the highest known rank of a spell
    
    Note: This is a stateless query that calls IsSpellKnown for each rank.
    Consider caching results at the application level if called frequently.

    @param spellID (number) - Base spell ID or any rank ID
    @return (number) - Spell ID of highest known rank, or input ID if none found
]]
-- IsSpellKnown can return false for talent-learned spells in Anniversary Edition;
-- IsPlayerSpell is a reliable fallback.
function lib:PlayerKnowsSpell(spellID)
    return (IsSpellKnown and IsSpellKnown(spellID)) or (IsPlayerSpell and IsPlayerSpell(spellID)) or false
end

function lib:GetHighestKnownRank(spellID)
    if type(spellID) == "table" then spellID = spellID.spellID end
    local canonicalID = self.rankToCanonical[spellID] or spellID
    local spellData = self.spells[canonicalID]

    if not spellData or not spellData.ranks then
        if self:PlayerKnowsSpell(canonicalID) then
            return canonicalID
        end
        return spellID
    end

    -- Check ranks from highest to lowest (ranks array is ordered low to high)
    local highestKnown = nil
    for i = #spellData.ranks, 1, -1 do
        local rankID = spellData.ranks[i]
        if self:PlayerKnowsSpell(rankID) then
            highestKnown = rankID
            break
        end
    end

    if not highestKnown then
        if self:PlayerKnowsSpell(canonicalID) then
            highestKnown = canonicalID
        end
    end

    return highestKnown or spellID
end

-------------------------------------------------------------------------------
-- Trinket Database
-- Separate from spells: trinkets are keyed by itemID, not spellID.
-- Only proc trinkets need entries; on-use trinkets are auto-detected by consumers.
--
-- Schema:
--   itemID       (number, required) - Item ID
--   name         (string, optional) - Display name (consumers resolve via GetItemInfo)
--   procBuffID   (number, optional) - Buff spell ID applied by the proc
--   icd          (number, optional) - Internal cooldown in seconds
--   onUseBuffID  (number, optional) - Override: on-use buff ID if different from GetItemSpell name
-------------------------------------------------------------------------------

--- Register a single trinket.
-- @param trinketData table with itemID (required) and optional proc/icd fields
-- @return boolean success
function lib:RegisterTrinket(trinketData)
    if not trinketData or not trinketData.itemID then
        if self.debugMode then
            print("|cffff6600LibSpellDB:|r RegisterTrinket: missing itemID")
        end
        return false
    end
    self.trinkets[trinketData.itemID] = trinketData
    return true
end

--- Register multiple trinkets.
-- @param trinketList array of trinketData tables
-- @return number count of successfully registered trinkets
function lib:RegisterTrinkets(trinketList)
    if not trinketList then return 0 end
    local count = 0
    for _, trinketData in ipairs(trinketList) do
        if self:RegisterTrinket(trinketData) then
            count = count + 1
        end
    end
    return count
end

--- Get trinket data by item ID.
-- @param itemID number
-- @return trinketData table or nil
function lib:GetTrinketInfo(itemID)
    if not itemID then return nil end
    return self.trinkets[itemID]
end

-------------------------------------------------------------------------------
-- Potion API
-------------------------------------------------------------------------------

--- Register a single potion.
-- @param potionData table with itemID (required) and optional buffSpellID
-- @return boolean success
function lib:RegisterPotion(potionData)
    if not potionData or not potionData.itemID then
        if self.debugMode then
            print("|cffff6600LibSpellDB:|r RegisterPotion: missing itemID")
        end
        return false
    end
    self.potions[potionData.itemID] = potionData
    return true
end

--- Register multiple potions.
-- @param potionList array of potionData tables
-- @return number count of successfully registered potions
function lib:RegisterPotions(potionList)
    if not potionList then return 0 end
    local count = 0
    for _, potionData in ipairs(potionList) do
        if self:RegisterPotion(potionData) then
            count = count + 1
        end
    end
    return count
end

--- Get potion data by item ID.
-- @param itemID number
-- @return potionData table or nil
function lib:GetPotionInfo(itemID)
    if not itemID then return nil end
    return self.potions[itemID]
end

--- Get all registered potions.
-- @return table itemID -> potionData (internal table — treat as read-only)
function lib:GetAllPotions()
    return self.potions
end

-------------------------------------------------------------------------------
-- Consumable API (non-potion combat consumables: runes, sappers, etc.)
-------------------------------------------------------------------------------

--- Register a single consumable.
-- @param consumableData table with itemID (required) and optional buffSpellID
-- @return boolean success
function lib:RegisterConsumable(consumableData)
    if not consumableData or not consumableData.itemID then
        if self.debugMode then
            print("|cffff6600LibSpellDB:|r RegisterConsumable: missing itemID")
        end
        return false
    end
    self.consumables[consumableData.itemID] = consumableData
    return true
end

--- Register multiple consumables.
-- @param consumableList array of consumableData tables
-- @return number count of successfully registered consumables
function lib:RegisterConsumables(consumableList)
    if not consumableList then return 0 end
    local count = 0
    for _, data in ipairs(consumableList) do
        if self:RegisterConsumable(data) then
            count = count + 1
        end
    end
    return count
end

--- Get consumable data by item ID.
-- @param itemID number
-- @return consumableData table or nil
function lib:GetConsumableInfo(itemID)
    if not itemID then return nil end
    return self.consumables[itemID]
end

--- Get all registered consumables.
-- @return table itemID -> consumableData (internal table — treat as read-only)
function lib:GetAllConsumables()
    return self.consumables
end
