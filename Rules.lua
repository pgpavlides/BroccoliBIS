-- BroccoliBIS: what each class can wear and what each spec values.
--
-- The weights are rough, per point of each stat, written for this addon (2026-11-29). Where
-- George's own guides on wow.mprokolo.gr say what a class wants first, they follow it: a Mage
-- takes intellect and stamina before spell power, a Rogue agility, then attack power or
-- strength, then stamina, with expertise, hit and crit. They rank the items of a dungeon; they
-- are not a theorycrafted list.
local _, ns = ...

-- stats as the game names them (GetItemStats keys), matched by a piece of the key
ns.STAT_KEYS = {
	{ "RANGED_ATTACK_POWER", "rap" }, { "ATTACK_POWER", "ap" },
	{ "STRENGTH", "str" }, { "AGILITY", "agi" }, { "STAMINA", "sta" }, { "INTELLECT", "int" }, { "SPIRIT", "spi" },
	{ "EXPERTISE", "exp" }, { "HASTE", "haste" }, { "CRIT", "crit" }, { "HIT", "hit" },
	{ "SPELL_HEALING", "heal" }, { "HEALING", "heal" }, { "SPELL_DAMAGE", "sp" }, { "SPELL_POWER", "sp" },
	{ "MANA_REGENERATION", "mp5" }, { "POWER_REGEN0", "mp5" },
	{ "DEFENSE", "def" }, { "DODGE", "dodge" }, { "PARRY", "parry" }, { "BLOCK_VALUE", "blockv" }, { "BLOCK", "block" },
	{ "RESISTANCE0", "armor" }, { "DAMAGE_PER_SECOND", "dps" },
}
ns.STAT_NAMES = { str = "Strength", agi = "Agility", sta = "Stamina", int = "Intellect", spi = "Spirit",
	ap = "Attack power", rap = "Ranged attack power", crit = "Crit", hit = "Hit", haste = "Haste", exp = "Expertise",
	sp = "Spell power", heal = "Healing", mp5 = "Mana per 5", def = "Defense", dodge = "Dodge", parry = "Parry",
	block = "Block", blockv = "Block value", armor = "Armor", dps = "Weapon DPS" }

local MELEE = { str = 1.0, agi = 0.8, ap = 0.5, crit = 0.9, hit = 1.0, haste = 0.7, exp = 0.9, sta = 0.3, armor = 0.01, dps = 4.0 }
local TANK = { sta = 1.0, def = 1.0, dodge = 0.9, parry = 0.8, block = 0.6, blockv = 0.3, armor = 0.06,
	str = 0.5, agi = 0.6, hit = 0.4, exp = 0.5, ap = 0.1, dps = 1.5 }
local HEAL = { heal = 1.0, sp = 0.8, int = 0.9, spi = 0.4, mp5 = 1.4, crit = 0.5, haste = 0.5, sta = 0.2 }
local CASTER = { sp = 1.0, int = 0.5, sta = 0.4, hit = 1.1, crit = 0.7, haste = 0.8, spi = 0.3, mp5 = 0.6 }
local function with(base, changes)
	local t = {}
	for k, v in pairs(base) do t[k] = v end
	for k, v in pairs(changes) do t[k] = v end
	return t
end

-- the classes, in the order the window shows them
ns.CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
ns.CLASS_NAMES = { WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest",
	SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid" }

-- class file -> { specs in order: { name, weights, role } }
ns.SPECS = {
	WARRIOR = { { "Fury", MELEE, "melee" }, { "Arms", with(MELEE, { str = 1.1, dps = 5.0 }), "melee" }, { "Protection", TANK, "tank" } },
	PALADIN = { { "Retribution", with(MELEE, { int = 0.2, sp = 0.3, exp = 0.8 }), "melee" },
		{ "Holy", HEAL, "heal" }, { "Protection", with(TANK, { sp = 0.3, int = 0.2 }), "tank" } },
	HUNTER = { { "Hunter", { agi = 1.0, rap = 0.5, ap = 0.45, crit = 0.9, hit = 1.0, haste = 0.7, int = 0.2, sta = 0.3, armor = 0.01, dps = 4.0 }, "ranged" } },
	ROGUE = { { "Rogue", with(MELEE, { agi = 1.0, str = 0.5, exp = 1.0 }), "melee" } },
	PRIEST = { { "Holy", HEAL, "heal" }, { "Shadow", with(CASTER, { hit = 1.2 }), "caster" } },
	SHAMAN = { { "Elemental", with(CASTER, { int = 0.6, mp5 = 1.0 }), "caster" },
		{ "Enhancement", with(MELEE, { int = 0.2 }), "melee" }, { "Restoration", with(HEAL, { mp5 = 1.5, spi = 0.2 }), "heal" } },
	MAGE = { { "Mage", { int = 1.0, sta = 0.8, sp = 0.7, crit = 0.6, hit = 0.9, haste = 0.6, spi = 0.2, mp5 = 0.6 }, "caster" } },
	WARLOCK = { { "Warlock", with(CASTER, { sta = 0.6, int = 0.4 }), "caster" } },
	DRUID = { { "Balance", with(CASTER, { int = 0.6, mp5 = 0.8 }), "caster" },
		{ "Feral cat", with(MELEE, { agi = 1.0, str = 0.8, dps = 0 }), "melee" },
		{ "Feral bear", with(TANK, { agi = 0.8, str = 0.4, dps = 0, armor = 0.1 }), "tank" },
		{ "Restoration", with(HEAL, { spi = 0.5 }), "heal" } },
}

-- what each class can wear at level 60: armour subclasses (0 jewellery/misc, 1 cloth, 2 leather,
-- 3 mail, 4 plate, 6 shield, 7 libram, 8 idol, 9 totem) and weapon subclasses (0 one-hand axe,
-- 1 two-hand axe, 2 bow, 3 gun, 4 one-hand mace, 5 two-hand mace, 6 polearm, 7 one-hand sword,
-- 8 two-hand sword, 10 staff, 13 fist, 15 dagger, 16 thrown, 18 crossbow, 19 wand)
local function set(list) local t = {} for _, v in ipairs(list) do t[v] = true end return t end
ns.WEAR = {
	WARRIOR = { armor = set({ 0, 1, 2, 3, 4, 6 }), weapon = set({ 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 }) },
	PALADIN = { armor = set({ 0, 1, 2, 3, 4, 6, 7 }), weapon = set({ 0, 1, 4, 5, 6, 7, 8 }) },
	HUNTER = { armor = set({ 0, 1, 2, 3 }), weapon = set({ 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18 }) },
	ROGUE = { armor = set({ 0, 1, 2 }), weapon = set({ 2, 3, 4, 7, 13, 15, 16, 18 }) },
	PRIEST = { armor = set({ 0, 1 }), weapon = set({ 4, 10, 15, 19 }) },
	SHAMAN = { armor = set({ 0, 1, 2, 3, 6, 9 }), weapon = set({ 0, 1, 4, 5, 10, 13, 15 }) },
	MAGE = { armor = set({ 0, 1 }), weapon = set({ 7, 10, 15, 19 }) },
	WARLOCK = { armor = set({ 0, 1 }), weapon = set({ 7, 10, 15, 19 }) },
	DRUID = { armor = set({ 0, 1, 2, 8 }), weapon = set({ 4, 5, 6, 10, 13, 15 }) },
}

-- the slots, in the order the overview shows them; `n` is how many of that slot you wear
ns.SLOTS = {
	{ key = "head", name = "Head", loc = { "INVTYPE_HEAD" } },
	{ key = "neck", name = "Neck", loc = { "INVTYPE_NECK" } },
	{ key = "shoulder", name = "Shoulders", loc = { "INVTYPE_SHOULDER" } },
	{ key = "back", name = "Back", loc = { "INVTYPE_CLOAK" } },
	{ key = "chest", name = "Chest", loc = { "INVTYPE_CHEST", "INVTYPE_ROBE" } },
	{ key = "wrist", name = "Wrists", loc = { "INVTYPE_WRIST" } },
	{ key = "hands", name = "Hands", loc = { "INVTYPE_HAND" } },
	{ key = "waist", name = "Waist", loc = { "INVTYPE_WAIST" } },
	{ key = "legs", name = "Legs", loc = { "INVTYPE_LEGS" } },
	{ key = "feet", name = "Feet", loc = { "INVTYPE_FEET" } },
	{ key = "finger", name = "Rings", loc = { "INVTYPE_FINGER" }, n = 2 },
	{ key = "trinket", name = "Trinkets", loc = { "INVTYPE_TRINKET" }, n = 2 },
	{ key = "twohand", name = "Two-hand", loc = { "INVTYPE_2HWEAPON" } },
	{ key = "onehand", name = "One-hand", loc = { "INVTYPE_WEAPON" }, n = 2 },
	{ key = "mainhand", name = "Main hand", loc = { "INVTYPE_WEAPONMAINHAND" } },
	{ key = "offhand", name = "Off hand", loc = { "INVTYPE_WEAPONOFFHAND", "INVTYPE_SHIELD", "INVTYPE_HOLDABLE" } },
	{ key = "ranged", name = "Ranged / relic", loc = { "INVTYPE_RANGED", "INVTYPE_RANGEDRIGHT", "INVTYPE_THROWN", "INVTYPE_RELIC" } },
}
-- a slot's picture: the game's own empty-slot picture (as on the character sheet), asked of the
-- game by the slot's name; the file path is there in case the game does not answer
local SLOT_PICTURE = {
	head = { "HeadSlot", "Head" }, neck = { "NeckSlot", "Neck" }, shoulder = { "ShoulderSlot", "Shoulder" },
	back = { "BackSlot", "Chest" }, chest = { "ChestSlot", "Chest" }, wrist = { "WristSlot", "Wrists" },
	hands = { "HandsSlot", "Hands" }, waist = { "WaistSlot", "Waist" }, legs = { "LegsSlot", "Legs" },
	feet = { "FeetSlot", "Feet" }, finger = { "Finger0Slot", "Finger" }, trinket = { "Trinket0Slot", "Trinket" },
	twohand = { "MainHandSlot", "MainHand" }, onehand = { "MainHandSlot", "MainHand" }, mainhand = { "MainHandSlot", "MainHand" },
	offhand = { "SecondaryHandSlot", "SecondaryHand" }, ranged = { "RangedSlot", "Ranged" },
}
function ns.SlotPicture(slot)
	local p = SLOT_PICTURE[slot.key]
	if not p then return "Interface\\Icons\\INV_Misc_QuestionMark" end
	if GetInventorySlotInfo then
		local ok, _, tex = pcall(GetInventorySlotInfo, p[1])
		if ok and tex then return tex end
	end
	return "Interface\\PaperDoll\\UI-PaperDoll-Slot-" .. p[2]
end

ns.SLOT_OF = {}
for _, s in ipairs(ns.SLOTS) do for _, l in ipairs(s.loc) do ns.SLOT_OF[l] = s end end
