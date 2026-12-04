--[[
    LibSpellDB - Mage Spells (Anniversary Edition / Classic)
    
    All spells must have explicit specs field listing which specs the ability is relevant for.
    Class-wide abilities should list all specs: {S.ARCANE, S.FIRE, S.FROST}
]]

local MAJOR = "LibSpellDB-1.0"
local lib = LIBSPELLDB_REGISTRATION  -- set by Core/LibSpellDB.lua only when this copy won LibStub version selection
if not lib then return end

local C = lib.Categories
local S = lib.Specs
local AT = lib.AuraTarget

lib:RegisterSpells({
    -------------------------------------------------------------------------------
    -- Interrupts
    -------------------------------------------------------------------------------
    {
        spellID = 2139,  -- Counterspell
        name = "Counterspell",
        description = "Counters the enemy's spellcast, preventing any spell from that school of magic from being cast for 8 sec. Generates a high amount of threat.",
        tags = {C.INTERRUPT},
        cooldown = 24,
        duration = 10,  -- Lockout duration
        auraTarget = AT.ENEMY,
        specs = {S.ARCANE, S.FIRE, S.FROST},
    },

    -------------------------------------------------------------------------------
    -- Crowd Control
    -------------------------------------------------------------------------------
    {
        spellID = 118,  -- Polymorph
        name = "Polymorph",
        description = "Transforms the enemy into a sheep, forcing it to wander around for up to 20 sec. While wandering, the sheep cannot attack or cast spells but will regenerate very quickly. Any damage will transform the target back into its normal form. Only one target can be polymorphed at a time. Only works on Beasts, Humanoids and Critters.",
        tags = {C.CC_HARD, C.DISORIENT, C.FILLER},  -- Spammable CC
        cooldown = 0,
        duration = 50,
        auraTarget = AT.ENEMY,
        singleTarget = true,
        ranks = {118, 12824, 12825, 12826},
        variants = {28271, 28272},  -- Pig/Turtle variants: cast detection only, never "highest rank"
        specs = {S.ARCANE, S.FIRE, S.FROST},
    },
    {
        spellID = 122,  -- Frost Nova
        name = "Frost Nova",
        description = "Blasts enemies near the caster for 21 to 24 Frost damage and freezes them in place for up to 8 sec. Damage caused may interrupt the effect.",
        tags = {C.ROOT, C.CC_SOFT},
        cooldown = 25,
        duration = 8,
        auraTarget = AT.ENEMY,
        ranks = {122, 865, 6131, 10230, 27088},
        specs = {S.ARCANE, S.FIRE, S.FROST},
    },

    -------------------------------------------------------------------------------
    -- Personal Defensives / Immunities (Utility row)
    -------------------------------------------------------------------------------
    {
        spellID = 45438,  -- Ice Block (Frost talent: Ice Training)
        name = "Ice Block",
        description = "You become encased in a block of ice, protecting you from all physical attacks and spells for 10 sec, but during that time you cannot attack, move or cast spells. Also causes Hypothermia, preventing you from recasting Ice Block for 30 sec.",
        tags = {C.DEFENSIVE, C.MAJOR, C.IMMUNITY, C.HAS_BUFF},
        cooldown = 300,
        duration = 10,
        talent = true,
        auraTarget = AT.SELF,
        specs = {S.FROST},
        versionOverrides = { vanilla = { spellID = 11958, cooldownResetBy = 12472 } },  -- Era: Ice Block = 11958 (Cold Snap on TBC), Cold Snap = 12472
        -- Hypothermia debuff prevents recasting for 30 sec
        targetLockoutDebuff = 41425,
        cooldownResetBy = 11958,  -- Cold Snap resets Frost spell cooldowns
    },
    {
        spellID = 11426,  -- Ice Barrier
        name = "Ice Barrier",
        description = "Instantly shields you, absorbing 455 damage. Lasts 1 min. While the shield holds, spells will not be interrupted.",
        tags = {C.DEFENSIVE, C.MINOR, C.HAS_BUFF},
        cooldown = 30,
        duration = 60,
        talent = true,
        ranks = {11426, 13031, 13032, 13033, 27134, 33405},
        auraTarget = AT.SELF,
        specs = {S.FROST},
    },
    {
        spellID = 543,  -- Fire Ward
        name = "Fire Ward",
        description = "Absorbs 165 Fire damage. Lasts 30 sec.",
        tags = {C.DEFENSIVE, C.MINOR, C.HAS_BUFF},
        cooldown = 30,
        duration = 30,
        ranks = {543, 8457, 8458, 10223, 10225, 27128},
        auraTarget = AT.SELF,
        specs = {},
    },
    {
        spellID = 6143,  -- Frost Ward
        name = "Frost Ward",
        description = "Absorbs 165 Frost damage. Lasts 30 sec.",
        tags = {C.DEFENSIVE, C.MINOR, C.HAS_BUFF},
        cooldown = 30,
        duration = 30,
        ranks = {6143, 8461, 8462, 10177, 28609, 32796},
        auraTarget = AT.SELF,
        specs = {},
    },
    {
        spellID = 1463,  -- Mana Shield
        name = "Mana Shield",
        description = "Absorbs 120 damage, draining mana instead. Drains 2 mana per damage absorbed. Lasts 1 min.",
        tags = {C.DEFENSIVE, C.MINOR, C.HAS_BUFF},
        cooldown = 0,
        duration = 60,
        ranks = {1463, 8494, 8495, 10191, 10192, 10193, 27131},
        auraTarget = AT.SELF,
        specs = {},
    },

    -------------------------------------------------------------------------------
    -- Offensive Cooldowns (Secondary Row - throughput)
    -------------------------------------------------------------------------------
    {
        spellID = 12042,  -- Arcane Power
        name = "Arcane Power",
        description = "When activated, your spells deal 30% more damage while costing 30% more mana to cast. This effect lasts 15 sec.",
        tags = {C.DPS, C.MAJOR, C.HAS_BUFF, C.PVE},
        cooldown = 180,
        duration = 15,
        talent = true,
        auraTarget = AT.SELF,
        specs = {S.ARCANE},
    },
    {
        spellID = 12043,  -- Presence of Mind
        name = "Presence of Mind",
        description = "When activated, your next Mage spell with a casting time less than 10 sec becomes an instant cast spell.",
        tags = {C.DPS, C.MAJOR, C.HAS_BUFF, C.PVE_PVP},
        cooldown = 180,
        talent = true,
        auraTarget = AT.SELF,
        specs = {S.ARCANE},
    },
    {
        spellID = 11129,  -- Combustion
        name = "Combustion",
        description = "When activated, this spell causes each of your Fire damage spell hits to increase your critical strike chance with Fire damage spells by 10%. This effect lasts until you have caused 3 critical strikes with Fire spells.",
        tags = {C.DPS, C.MAJOR, C.HAS_BUFF, C.PVE},
        cooldown = 180,
        talent = true,
        auraTarget = AT.SELF,
        specs = {S.FIRE},
    },
    {
        spellID = 12472,  -- Icy Veins (TBC only; 12472 = Cold Snap on Classic Era, so must not register there)
        versionOverrides = { vanilla = false },  -- exclude on Classic Era (Icy Veins is TBC+; 12472 = Cold Snap there)
        name = "Icy Veins",
        description = "Hastens your spellcasting, increasing spell casting speed by 20% and gives you 100% chance to avoid interruption caused by damage while casting. Lasts 20 sec.",
        tags = {C.DPS, C.MAJOR, C.HAS_BUFF, C.PVE},
        cooldown = 180,
        duration = 20,
        talent = true,
        auraTarget = AT.SELF,
        specs = {S.FROST, S.ARCANE, S.FIRE},  -- Used by all specs in TBC
    },
    {
        spellID = 11958,  -- Cold Snap (resets CDs - utility, not pure throughput)
        versionOverrides = { vanilla = { spellID = 12472 } },  -- TBC Cold Snap = 11958; Era reuses 12472 (Icy Veins on TBC)
        name = "Cold Snap",
        description = "When activated, this spell finishes the cooldown on all Frost spells you recently cast.",
        tags = {C.DPS, C.MAJOR, C.UTILITY, C.PVE_PVP},
        cooldown = 480,
        talent = true,
        specs = {S.FROST},
    },

    -------------------------------------------------------------------------------
    -- Pet Summons
    -------------------------------------------------------------------------------
    {
        spellID = 31687,  -- Summon Water Elemental
        name = "Summon Water Elemental",
        description = "Summon a Water Elemental to fight for the caster for 45 sec.",
        tags = {C.DPS, C.MAJOR, C.PET_SUMMON, C.PET_SUMMON_TEMP, C.PVE},
        cooldown = 180,
        duration = 45,
        auraTarget = AT.NONE,
        talent = true,
        specs = {S.FROST},
    },

    -------------------------------------------------------------------------------
    -- Core Rotation - Fire (Priority: Scorch debuff → Fireball → Fire Blast)
    -------------------------------------------------------------------------------
    {
        spellID = 2948,  -- Scorch (maintain Improved Scorch debuff first)
        name = "Scorch",
        description = "Scorch the enemy for 56 to 69 Fire damage.",
        tags = {C.DPS, C.MAINTENANCE, C.DEBUFF, C.HAS_DEBUFF, C.PVE},
        cooldown = 0,
        priority = 1,
        ranks = {2948, 8444, 8445, 8446, 10205, 10206, 10207, 27073, 27074},
        specs = {S.FIRE},
        -- Improved Scorch talent applies Fire Vulnerability debuff (stacks to 5, +3% fire dmg each)
        triggersAuras = {
            { spellID = 22959, tags = {C.DEBUFF, C.DPS}, type = "DEBUFF", onTarget = true, duration = 30 },
        },
    },
    {
        spellID = 133,  -- Fireball (main nuke - filler, not tracked)
        name = "Fireball",
        description = "Hurls a fiery ball that causes 16 to 25 Fire damage and an additional 2 Fire damage over 4 sec.",
        tags = {C.DPS, C.FILLER, C.PVE},
        cooldown = 0,
        priority = 2,
        ranks = {133, 143, 145, 3140, 8400, 8401, 8402, 10148, 10149, 10150, 10151, 25306, 27070, 38692},
        specs = {S.FIRE},
    },
    {
        spellID = 2136,  -- Fire Blast (instant, use while moving)
        name = "Fire Blast",
        description = "Blasts the enemy for 27 to 35 Fire damage.",
        tags = {C.DPS, C.ROTATIONAL, C.PVE_PVP},
        cooldown = 8,
        priority = 3,
        ranks = {2136, 2137, 2138, 8412, 8413, 10197, 10199, 27078, 27079},
        specs = {S.FIRE},
    },

    -------------------------------------------------------------------------------
    -- Core Rotation - Arcane (Priority: Arcane Blast → Frostbolt/Missiles filler)
    -------------------------------------------------------------------------------
    {
        spellID = 30451,  -- Arcane Blast (main nuke, build stacks)
        versionOverrides = { vanilla = false },  -- TBC+ ability; on Era/SoD it exists only as a rune
        name = "Arcane Blast",
        description = "Blasts the target with energy, dealing 668 to 772 Arcane damage. Each time you cast Arcane Blast, the casting time is reduced while mana cost is increased. Effect stacks up to 3 times and lasts 8 sec.",
        tags = {C.DPS, C.ROTATIONAL, C.PVE},
        cooldown = 0,
        priority = 1,
        specs = {S.ARCANE},
        -- Self-debuff that stacks up to 3, increasing damage and mana cost
        triggersAuras = {
            { spellID = 36032, type = "DEBUFF", onTarget = false, duration = 8 },
        },
    },
    {
        spellID = 116,  -- Frostbolt (filler/mana conservation - main for Frost)
        name = "Frostbolt",
        description = "Launches a bolt of frost at the enemy, causing 20 to 22 Frost damage and slowing movement speed by 40% for 5 sec.",
        tags = {C.DPS, C.FILLER, C.PVE_PVP},
        cooldown = 0,
        priority = 2,
        ranks = {116, 205, 837, 7322, 8406, 8407, 8408, 10179, 10180, 10181, 25304, 27071, 27072, 38697},
        specs = {S.FROST, S.ARCANE},
    },
    {
        spellID = 5143,  -- Arcane Missiles (Clearcasting proc / filler)
        name = "Arcane Missiles",
        description = "Launches Arcane Missiles at the enemy, causing 26 Arcane damage every 1 sec for 3 sec.",
        tags = {C.DPS, C.ROTATIONAL, C.FILLER, C.PVE},
        cooldown = 0,
        priority = 3,
        ranks = {5143, 5144, 5145, 8416, 8417, 10211, 10212, 25345, 27075, 38699, 38704},
        specs = {S.ARCANE},
    },

    -------------------------------------------------------------------------------
    -- Movement
    -------------------------------------------------------------------------------
    {
        spellID = 1953,  -- Blink
        name = "Blink",
        description = "Teleports the caster 20 yards forward, unless something is in the way. Also frees the caster from stuns and bonds.",
        tags = {C.MOVEMENT, C.MOVEMENT_ESCAPE},
        cooldown = 15,
        specs = {S.ARCANE, S.FIRE, S.FROST},
    },

    -------------------------------------------------------------------------------
    -- Resource
    -------------------------------------------------------------------------------
    {
        spellID = 12051,  -- Evocation
        name = "Evocation",
        description = "While channeling this spell, you gain 60% of your total mana over 8 sec.",
        tags = {C.RESOURCE, C.UTILITY},
        cooldown = 480,
        duration = 8,
        auraTarget = AT.SELF,
        specs = {S.ARCANE, S.FIRE, S.FROST},
    },

    -------------------------------------------------------------------------------
    -- AoE / Soft CC
    -------------------------------------------------------------------------------
    {
        spellID = 120,  -- Cone of Cold
        name = "Cone of Cold",
        description = "Targets in a cone in front of the caster take 102 to 112 Frost damage and are slowed by 50% for 8 sec.",
        tags = {C.DPS, C.AOE, C.CC_SOFT},
        cooldown = 10,
        duration = 8,
        auraTarget = AT.ENEMY,
        ranks = {120, 8492, 10159, 10160, 10161, 27087},
        specs = {S.ARCANE, S.FIRE, S.FROST},
    },
    {
        spellID = 31661,  -- Dragon's Breath
        name = "Dragon's Breath",
        description = "Targets in a cone in front of the caster take 382 to 442 Fire damage and are Disoriented for 3 sec. Any direct damaging attack will revive targets. Turns off your attack when used.",
        tags = {C.DPS, C.AOE, C.CC_HARD, C.DISORIENT},
        cooldown = 20,
        duration = 3,
        auraTarget = AT.ENEMY,
        talent = true,
        ranks = {31661, 33041, 33042, 33043},
        specs = {S.FIRE},
    },
    {
        spellID = 2120,  -- Flamestrike
        name = "Flamestrike",
        description = "Calls down a pillar of fire, burning all enemies within the area for 55 to 71 Fire damage and an additional 48 Fire damage over 8 sec.",
        tags = {C.DPS, C.AOE, C.TIMED_EFFECT, C.PVE},
        cooldown = 0,
        duration = 8,
        ranks = {2120, 2121, 8422, 8423, 10215, 10216, 27086},
        specs = {S.FIRE},
        auraTarget = AT.NONE,
    },
    {
        spellID = 10,  -- Blizzard
        name = "Blizzard",
        description = "Ice shards pelt the target area doing (26 * 8) Frost damage over 8 sec.",
        tags = {C.DPS, C.AOE, C.PVE},
        cooldown = 0,
        duration = 8,
        auraTarget = AT.NONE,
        ranks = {10, 6141, 8427, 10185, 10186, 10187, 27085},
        specs = {S.FROST},
    },

    -------------------------------------------------------------------------------
    -- Utility
    -------------------------------------------------------------------------------
    {
        spellID = 130,  -- Slow Fall
        name = "Slow Fall",
        description = "Slows falling speed for 30 sec.",
        tags = {C.UTILITY, C.MOVEMENT, C.OUT_OF_COMBAT},
        cooldown = 0,
        duration = 30,
        reagentItemID = 17056,  -- Light Feather
        auraTarget = AT.ALLY,
        specs = {S.ARCANE, S.FIRE, S.FROST},
    },
    {
        spellID = 31589,  -- Slow
        name = "Slow",
        description = "Reduces target's movement speed by 50%, increases the time between ranged attacks by 50% and increases casting time by 50%. Lasts 15 sec. Slow can only affect one target at a time.",
        tags = {C.CC_SOFT, C.UTILITY},
        cooldown = 0,
        duration = 15,
        auraTarget = AT.ENEMY,
        singleTarget = true,
        talent = true,
        specs = {S.ARCANE},
    },
    {
        spellID = 11113,  -- Blast Wave (AoE, situational)
        name = "Blast Wave",
        description = "A wave of flame radiates outward from the caster, damaging all enemies caught within the blast for 160 to 192 Fire damage, and Dazing them for 6 sec.",
        tags = {C.DPS, C.AOE, C.CC_SOFT, C.KNOCKBACK},
        cooldown = 30,
        duration = 6,
        auraTarget = AT.ENEMY,
        talent = true,
        ranks = {11113, 13018, 13019, 13020, 13021, 27133, 33933},
        specs = {S.FIRE},
    },

    -------------------------------------------------------------------------------
    -- Long-Duration Buffs (Buff Reminders)
    -------------------------------------------------------------------------------
    {
        spellID = 1459,  -- Arcane Intellect (single ally intellect buff)
        name = "Arcane Intellect",
        description = "Increases the target's Intellect by 2 for 30 min.",
        tags = {C.BUFF, C.UTILITY, C.LONG_BUFF},
        cooldown = 0,
        duration = 1800,
        dispelType = "Magic",
        ranks = {1459, 1460, 1461, 10156, 10157, 27126},
        auraTarget = AT.ALLY,
        specs = {S.ARCANE, S.FIRE, S.FROST},
        buffGroup = "MAGE_INTELLECT",
    },
    {
        spellID = 23028,  -- Arcane Brilliance (raid intellect buff)
        name = "Arcane Brilliance",
        description = "Infuses the target's party with brilliance, increasing their Intellect by 31 for 1 hour.",
        tags = {C.BUFF, C.UTILITY, C.LONG_BUFF},
        cooldown = 0,
        duration = 3600,
        dispelType = "Magic",
        ranks = {23028, 27127},
        reagentItemID = 17020,  -- Arcane Powder
        auraTarget = AT.NONE,  -- Raid-wide, no single target
        specs = {S.ARCANE, S.FIRE, S.FROST},
        buffGroup = "MAGE_INTELLECT",
    },
    {
        spellID = 6117,  -- Mage Armor (magic resistance + mana regen, cannot be dispelled)
        name = "Mage Armor",
        description = "Increases your resistance to all magic by 5 and allows 30% of your mana regeneration to continue while casting. Only one type of Armor spell can be active on the Mage at any time. Lasts 30 min.",
        tags = {C.BUFF, C.DEFENSIVE, C.LONG_BUFF},
        cooldown = 0,
        duration = 1800,
        dispelType = nil,  -- Mage Armor specifically cannot be dispelled
        ranks = {6117, 22782, 22783, 27125},
        auraTarget = AT.SELF,
        specs = {S.ARCANE, S.FIRE, S.FROST},
        buffGroup = "MAGE_ARMOR",
    },
    {
        spellID = 7302,  -- Ice Armor (frost resistance + melee slow)
        name = "Ice Armor",
        description = "Increases Armor by 290 and frost resistance by 6. If an enemy strikes the caster, they may have their movement slowed by 30% and the time between their attacks increased by 25% for 5 sec. Only one type of Armor spell can be active on the Mage at any time. Lasts 30 min.",
        tags = {C.BUFF, C.DEFENSIVE, C.LONG_BUFF},
        cooldown = 0,
        duration = 1800,
        dispelType = "Magic",
        ranks = {7302, 7320, 10219, 10220, 27124},
        auraTarget = AT.SELF,
        specs = {S.ARCANE, S.FIRE, S.FROST},
        buffGroup = "MAGE_ARMOR",
    },
    {
        spellID = 30482,  -- Molten Armor (crit + fire damage on hit, TBC)
        versionOverrides = { vanilla = false },  -- TBC+ ability; on Era/SoD it exists only as a rune
        name = "Molten Armor",
        description = "Causes 75 Fire damage when hit, increases your chance to critically hit with spells by 3%, and reduces the chance you are critically hit by 5%. Only one type of Armor spell can be active on the Mage at any time. Lasts 30 min.",
        tags = {C.BUFF, C.DPS, C.LONG_BUFF},
        cooldown = 0,
        duration = 1800,
        dispelType = "Magic",
        ranks = {30482},
        auraTarget = AT.SELF,
        specs = {S.ARCANE, S.FIRE, S.FROST},
        buffGroup = "MAGE_ARMOR",
    },
    {
        spellID = 168,  -- Frost Armor (pre-Ice Armor, low level)
        name = "Frost Armor",
        description = "Increases Armor by 30. If an enemy strikes the caster, they may have their movement slowed by 30% and the time between their attacks increased by 25% for 5 sec. Only one type of Armor spell can be active on the Mage at any time. Lasts 30 min.",
        tags = {C.BUFF, C.DEFENSIVE, C.LONG_BUFF},
        cooldown = 0,
        duration = 1800,
        dispelType = "Magic",
        ranks = {168, 7300, 7301},
        auraTarget = AT.SELF,
        specs = {S.ARCANE, S.FIRE, S.FROST},
        buffGroup = "MAGE_ARMOR",
        supersededBy = 7302,  -- Ice Armor (Lv 30) is the upgrade; Frost Armor stays in the spellbook
    },
    {
        spellID = 1008,  -- Amplify Magic (increase healing/magic damage taken)
        name = "Amplify Magic",
        description = "Amplifies magic used against the targeted party member, increasing damage taken from spells by up to 15 and healing spells by up to 30. Lasts 10 min.",
        tags = {C.BUFF, C.UTILITY, C.LONG_BUFF, C.SITUATIONAL},
        cooldown = 0,
        duration = 600,
        dispelType = "Magic",
        ranks = {1008, 8455, 10169, 10170, 27130, 33946},
        auraTarget = AT.ALLY,
        specs = {S.ARCANE, S.FIRE, S.FROST},
        buffGroup = "MAGE_MAGIC_MODIFIER",
    },
    {
        spellID = 604,  -- Dampen Magic (reduce healing/magic damage taken)
        name = "Dampen Magic",
        description = "Dampens magic used against the targeted party member, decreasing damage taken from spells by up to 10 and healing spells by up to 20. Lasts 10 min.",
        tags = {C.BUFF, C.UTILITY, C.LONG_BUFF, C.SITUATIONAL},
        cooldown = 0,
        duration = 600,
        dispelType = "Magic",
        ranks = {604, 8450, 8451, 10173, 10174, 33944},
        auraTarget = AT.ALLY,
        specs = {S.ARCANE, S.FIRE, S.FROST},
        buffGroup = "MAGE_MAGIC_MODIFIER",
    },

    -------------------------------------------------------------------------------
    -- Conjured Mana Gems
    -- Each rank is a separate entry: in TBC mages can carry one of every rank
    -- simultaneously (all share a 2-min cooldown), so each gem produces its own
    -- restock reminder when missing from bags.
    -------------------------------------------------------------------------------
    {
        spellID = 759,  -- Conjure Mana Agate
        name = "Conjure Mana Agate",
        description = "Conjures a Mana Agate which can be used to instantly restore mana.",
        tags = {C.UTILITY, C.OUT_OF_COMBAT, C.CREATES_CONSUMABLE},
        cooldown = 0,
        cooldownItemIDs = {5514},  -- Mana Agate
        requiredLevel = 28,
        specs = {S.ARCANE, S.FIRE, S.FROST},
    },
    {
        spellID = 3552,  -- Conjure Mana Jade
        name = "Conjure Mana Jade",
        description = "Conjures a Mana Jade which can be used to instantly restore mana.",
        tags = {C.UTILITY, C.OUT_OF_COMBAT, C.CREATES_CONSUMABLE},
        cooldown = 0,
        cooldownItemIDs = {5513},  -- Mana Jade
        requiredLevel = 38,
        specs = {S.ARCANE, S.FIRE, S.FROST},
    },
    {
        spellID = 10053,  -- Conjure Mana Citrine
        name = "Conjure Mana Citrine",
        description = "Conjures a Mana Citrine which can be used to instantly restore mana.",
        tags = {C.UTILITY, C.OUT_OF_COMBAT, C.CREATES_CONSUMABLE},
        cooldown = 0,
        cooldownItemIDs = {8007},  -- Mana Citrine
        requiredLevel = 48,
        specs = {S.ARCANE, S.FIRE, S.FROST},
    },
    {
        spellID = 10054,  -- Conjure Mana Ruby
        name = "Conjure Mana Ruby",
        description = "Conjures a Mana Ruby which can be used to instantly restore mana.",
        tags = {C.UTILITY, C.OUT_OF_COMBAT, C.CREATES_CONSUMABLE},
        cooldown = 0,
        cooldownItemIDs = {8008},  -- Mana Ruby
        requiredLevel = 58,
        specs = {S.ARCANE, S.FIRE, S.FROST},
    },
    {
        spellID = 27101,  -- Conjure Mana Emerald (TBC)
        name = "Conjure Mana Emerald",
        description = "Conjures a Mana Emerald which can be used to instantly restore mana. Has 3 charges.",
        tags = {C.UTILITY, C.OUT_OF_COMBAT, C.CREATES_CONSUMABLE},
        cooldown = 0,
        cooldownItemIDs = {22044},  -- Mana Emerald
        requiredLevel = 68,
        specs = {S.ARCANE, S.FIRE, S.FROST},
    },

}, "MAGE")

-------------------------------------------------------------------------------
-- Season of Discovery Runes (Classic Era client only)
--
-- These abilities are granted by the SoD rune-engraving system and use SoD-only
-- spell IDs (400xxx+). On the TBC/Anniversary client these IDs do not resolve, so
-- RegisterSpell self-prunes them automatically — no version guard needed (the IDs
-- are SoD-reserved and never collide with a real TBC spell). Detection of whether
-- a rune is active is handled consumer-side via C_Engraving.
-------------------------------------------------------------------------------
lib:RegisterSpells({
    -------------------------------------------------------------------------------
    -- Damage abilities
    -------------------------------------------------------------------------------
    {
        spellID = 400574,  -- Arcane Blast (Gloves rune)
        name = "Arcane Blast",
        description = "Blasts the target with energy, dealing Arcane damage. Each cast increases Arcane damage dealt by 15% and mana cost by 175% for 6 sec, stacking up to 4 times.",
        tags = {C.DPS, C.ROTATIONAL, C.PVE_PVP},
        cooldown = 0,
        specs = {S.ARCANE},
    },
    {
        spellID = 400610,  -- Arcane Barrage (Cloak rune)
        name = "Arcane Barrage",
        description = "Launches several missiles at the enemy target, causing Arcane damage.",
        tags = {C.DPS, C.ROTATIONAL, C.PVE_PVP},
        cooldown = 3,
        specs = {S.ARCANE},
    },
    {
        spellID = 425124,  -- Arcane Surge (Pants rune)
        name = "Arcane Surge",
        description = "Unleash all of your remaining mana in a surge of energy focused at the target, dealing damage based on the amount of mana consumed. For the next 8 sec your mana regeneration is increased and damage done is increased.",
        tags = {C.DPS, C.MAJOR, C.OFFENSIVE_CD, C.HAS_BUFF, C.PVE_PVP},
        cooldown = 120,
        duration = 8,
        auraTarget = AT.SELF,
        specs = {S.ARCANE},
    },
    {
        spellID = 428878,  -- Balefire Bolt (Bracers rune)
        name = "Balefire Bolt",
        description = "Unleash a reality-distorting burst of raw magic at your enemy, dealing damage. Each cast increases the damage of subsequent Balefire Bolts by 10% but also deals increasing damage to you, stacking up to 10 times.",
        tags = {C.DPS, C.ROTATIONAL, C.PVE_PVP},
        cooldown = 0,
        specs = {S.ARCANE, S.FIRE},
    },
    {
        spellID = 401502,  -- Frostfire Bolt (Belt rune)
        name = "Frostfire Bolt",
        description = "Launches a bolt of frostfire at the enemy, causing Frostfire damage, slowing the target's movement, and causing additional damage over time.",
        tags = {C.DPS, C.ROTATIONAL, C.HAS_DOT, C.PVE_PVP},
        cooldown = 0,
        specs = {S.FIRE, S.FROST},
    },
    {
        spellID = 412532,  -- Spellfrost Bolt (Belt rune)
        name = "Spellfrost Bolt",
        description = "Launches a bolt of spellfrost at the enemy, causing Spellfrost damage and slowing the target's movement speed.",
        tags = {C.DPS, C.ROTATIONAL, C.PVE_PVP},
        cooldown = 0,
        specs = {S.ARCANE, S.FROST},
    },
    {
        spellID = 400640,  -- Ice Lance (Gloves rune)
        name = "Ice Lance",
        description = "Quickly deals Frost damage. Causes triple damage against Frozen targets.",
        tags = {C.DPS, C.ROTATIONAL, C.PVE_PVP},
        cooldown = 0,
        specs = {S.FROST},
    },
    {
        spellID = 400613,  -- Living Bomb (Gloves rune)
        name = "Living Bomb",
        description = "The target becomes a Living Bomb, taking Fire damage over 12 sec. After 12 sec or when dispelled, the target explodes dealing Fire damage to all enemies within 10 yards.",
        tags = {C.DPS, C.AOE, C.ROTATIONAL, C.HAS_DOT, C.PVE_PVP},
        cooldown = 0,
        duration = 12,
        auraTarget = AT.ENEMY,
        specs = {S.FIRE},
    },
    {
        spellID = 401556,  -- Living Flame (Pants rune)
        name = "Living Flame",
        description = "Summons a spellfire flame that moves toward the target, leaving a trail of spellfire that deals Fire damage to enemies who stand in it and healing allies who pass through it.",
        tags = {C.DPS, C.MINOR, C.PVE_PVP},
        cooldown = 30,
        specs = {S.ARCANE, S.FIRE, S.FROST},
    },
    {
        spellID = 440802,  -- Frozen Orb (Cloak rune)
        name = "Frozen Orb",
        description = "Launches an orb of swirling ice which rapidly moves forward, dealing Frost damage and chilling enemies it passes through over 15 sec.",
        tags = {C.DPS, C.AOE, C.MAJOR, C.OFFENSIVE_CD, C.PVE_PVP},
        cooldown = 60,
        duration = 15,
        auraTarget = AT.NONE,  -- Travelling ground AoE
        specs = {S.FROST},
    },
    {
        spellID = 428885,  -- Temporal Anomaly (Helm rune)
        name = "Temporal Anomaly",
        description = "Launches an orb of temporal energy which slowly moves forward and every 2 sec grants all nearby party or raid members a shield absorbing damage.",
        tags = {C.UTILITY, C.AOE, C.MINOR, C.PVE},
        cooldown = 30,
        duration = 10,
        auraTarget = AT.NONE,  -- Travelling ground AoE shield
        specs = {S.ARCANE},
    },

    -------------------------------------------------------------------------------
    -- Cooldowns
    -------------------------------------------------------------------------------
    {
        spellID = 425121,  -- Icy Veins (Pants rune)
        name = "Icy Veins",
        description = "Hastens your spellcasting, increasing spell casting speed by 20% and reducing the pushback suffered from damaging attacks while casting. Lasts 20 sec.",
        tags = {C.DPS, C.MAJOR, C.OFFENSIVE_CD, C.HAS_BUFF, C.PVE_PVP},
        cooldown = 180,
        duration = 20,
        auraTarget = AT.SELF,
        specs = {S.FROST},
    },

    -------------------------------------------------------------------------------
    -- Crowd control
    -------------------------------------------------------------------------------
    {
        spellID = 428739,  -- Deep Freeze (Helm rune)
        name = "Deep Freeze",
        description = "Stuns the target for 5 sec. Only usable on Frozen targets. Deals a high amount of damage to targets permanently immune to stuns.",
        tags = {C.CC_HARD, C.MINOR, C.PVE_PVP},
        cooldown = 30,
        duration = 5,
        auraTarget = AT.ENEMY,
        specs = {S.FROST},
    },

    -------------------------------------------------------------------------------
    -- Movement
    -------------------------------------------------------------------------------
    {
        spellID = 428861,  -- Displacement (Bracers rune)
        name = "Displacement",
        description = "Teleports back to where you last cast Blink from and resets the cooldown on Blink. Only usable within 8 sec of casting Blink.",
        tags = {C.MOVEMENT, C.MOVEMENT_ESCAPE, C.MINOR, C.PVE_PVP},
        cooldown = 30,
        specs = {S.ARCANE, S.FIRE, S.FROST},
    },

    -------------------------------------------------------------------------------
    -- Healing abilities
    -------------------------------------------------------------------------------
    {
        spellID = 401417,  -- Regeneration (Chest rune)
        name = "Regeneration",
        description = "Heals the target for a large amount of health over 3 sec.",
        tags = {C.HEAL, C.HEAL_SINGLE, C.HOT, C.HAS_HOT, C.PVE},
        cooldown = 0,
        duration = 3,
        auraTarget = AT.ALLY,
        specs = {},
    },
    {
        spellID = 412510,  -- Mass Regeneration (Pants rune)
        name = "Mass Regeneration",
        description = "Heals all of target player's party members within 43.5 yards of target player over 3 sec.",
        tags = {C.HEAL, C.HEAL_AOE, C.AOE, C.HOT, C.HAS_HOT, C.PVE},
        cooldown = 12,
        duration = 3,
        auraTarget = AT.ALLY,
        specs = {},
    },
    {
        spellID = 436516,  -- Chronostatic Preservation (Boots rune)
        name = "Chronostatic Preservation",
        description = "Heals a friendly target and applies a Temporal Beacon to them, healing them when you cast healing spells on other targets.",
        tags = {C.HEAL, C.HEAL_SINGLE, C.PVE},
        cooldown = 6,
        specs = {},
    },
    {
        spellID = 401462,  -- Rewind Time (Bracers rune)
        name = "Rewind Time",
        description = "Your current target with your Temporal Beacon instantly heals all damage taken over the last 5 seconds.",
        tags = {C.HEAL, C.HEAL_SINGLE, C.MINOR, C.PVE},
        cooldown = 30,
        specs = {},
    },

    -------------------------------------------------------------------------------
    -- Maintenance buffs
    -------------------------------------------------------------------------------
    {
        spellID = 428741,  -- Molten Armor (Bracers rune)
        name = "Molten Armor",
        description = "Causes Fire damage when hit, increases spell critical strike chance, and reduces the chance you are critically hit. Only one type of Armor spell can be active on the Mage at any time. Lasts 30 min.",
        tags = {C.BUFF, C.MAINTENANCE, C.LONG_BUFF, C.HAS_BUFF, C.PVE_PVP},
        cooldown = 0,
        duration = 1800,
        auraTarget = AT.SELF,
        specs = {S.ARCANE, S.FIRE, S.FROST},
        buffGroup = "MAGE_ARMOR",
    },
}, "MAGE")
