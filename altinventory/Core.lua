-- Alt Inventory - saved data and scanning.
--
-- Counts per character (bags, bank, mail) and for the warband bank, plus a
-- name for every item held, so the search window can find items by name:
--
--   AltInventoryDB = {
--     chars = { ["Name-Realm"] = { class, bags = { [itemID] = count },
--                                  bank = {...}, bankScannedAt,
--                                  mail = {...}, mailScannedAt,
--                                  mailExpiry = { { at, items, money } }  mail holding
--                                    items or gold, when each one expires,
--                                  mailItemExpiry = { [itemID] = soonest expiry },
--                                  money (copper), seenAt (last login or logout, 2.0),
--                                  currencies = { [currencyID] = amount },
--                                  and what Characters.lua keeps } },
--     warband = { [itemID] = count }, warbandScannedAt,
--     warbandMoney, warbandMoneyAt,
--     names = { [itemID] = { n = name, q = quality, i = icon } },
--     currencyNames = { [currencyID] = { n = name, i = icon } },
--     window = { point, x, y },
--   }
--
-- Only the logged-in character can be read, so a character's counts are
-- as of the last time it was on (and its bank and mail as of the last time
-- those were opened).

local _, ns = ...

-- ---------------------------------------------------------------------
-- Bag ID lists
--
-- Built from Enum.BagIndex by name rather than hardcoded numbers, since
-- Blizzard has renamed/shuffled these across recent patches. Missing
-- names are silently skipped so the addon degrades gracefully instead of
-- erroring if an ID isn't present on a given client build.
-- ---------------------------------------------------------------------

local function BuildBagList(names)
    local list = {}
    for _, name in ipairs(names) do
        local id = Enum.BagIndex[name]
        if id ~= nil then
            table.insert(list, id)
        end
    end
    return list
end

-- One addon for every game version (1.7.0): Retail, WoW Forever, MoP
-- Classic, TBC Anniversary and Classic Era all list their bags here by
-- name, and a name a client doesn't have is skipped. The keyring is Era
-- and TBC's; the reagent bag and bank tabs are Retail and Forever's.
local BAGS = BuildBagList({
    "Backpack", "Bag_1", "Bag_2", "Bag_3", "Bag_4", "ReagentBag", "Keyring",
})

-- Patch 11.2 replaced the bag-slot character bank with purchasable tabs
-- (CharacterBankTab_N) and dropped Bank/BankBag_N from the enum. Both sets
-- are listed so whichever the client actually has gets scanned (Forever
-- has up to nine tabs, the Classic versions the old bank and its bags).
local BANK_BAGS = BuildBagList({
    "CharacterBankTab_1", "CharacterBankTab_2", "CharacterBankTab_3",
    "CharacterBankTab_4", "CharacterBankTab_5", "CharacterBankTab_6",
    "CharacterBankTab_7", "CharacterBankTab_8", "CharacterBankTab_9",
    "Bank", "BankBag_1", "BankBag_2", "BankBag_3", "BankBag_4", "BankBag_5", "BankBag_6", "BankBag_7",
})

local WARBAND_BAGS = BuildBagList({
    "AccountBankTab_1", "AccountBankTab_2", "AccountBankTab_3", "AccountBankTab_4", "AccountBankTab_5",
    "AccountBankTab_6", "AccountBankTab_7", "AccountBankTab_8", "AccountBankTab_9",
})

-- Forever exposes the modern APIs for professions and currencies, including
-- the bank API, even though only Retail offers a player-accessible Warband Bank.
ns.HAS_ACCOUNT_BANK_API = (C_Bank and C_Bank.FetchDepositedMoney and Enum.BankType and Enum.BankType.Account) and true or false
ns.HAS_WARBAND = ns.HAS_ACCOUNT_BANK_API and WOW_PROJECT_ID ~= nil and WOW_PROJECT_ID == WOW_PROJECT_MAINLINE

-- Places a character's items can be, in the order they're shown.
ns.PLACES = { "bags", "bank", "mail" }

-- ---------------------------------------------------------------------
-- Item names
-- ---------------------------------------------------------------------

-- Remembers an item's name, quality and icon. The name comes from the
-- item's link, which always carries it, even when the game hasn't cached
-- the item yet.
local function NoteName(itemID, link, quality, icon)
    local names = AltInventoryDB.names
    local name = link and link:match("|h%[(.-)%]|h")
    if not name or name == "" then return end
    local entry = names[itemID]
    if not entry then
        names[itemID] = { n = name, q = quality, i = icon }
    else
        entry.n, entry.q, entry.i = name, quality or entry.q, icon or entry.i
    end
end
ns.NoteName = NoteName

-- ---------------------------------------------------------------------
-- Scanning
-- ---------------------------------------------------------------------

local function ScanContainer(bagID, target)
    local numSlots = C_Container.GetContainerNumSlots(bagID)
    if not numSlots or numSlots == 0 then return end
    for slot = 1, numSlots do
        local info = C_Container.GetContainerItemInfo(bagID, slot)
        if info and info.itemID then
            target[info.itemID] = (target[info.itemID] or 0) + (info.stackCount or 1)
            NoteName(info.itemID, info.hyperlink, info.quality, info.iconFileID)
        end
    end
end

-- The character's name as the game shows it. On WoW Forever every character
-- has a surname too, and two characters can share a first name, so it's
-- "First Surname" there. UnitName("player") gives the surname as its second
-- value on Forever; everywhere else that slot is the realm, which is always
-- nil for your own character, so nothing changes on the other versions.
local function PlayerName()
    local name, surname = UnitName("player")
    if not name or name == "" then return nil end
    if type(surname) == "string" and surname ~= "" and surname ~= GetRealmName()
        and surname ~= GetNormalizedRealmName() then
        local sep = Constants and Constants.CharacterNameSeparatorConsts
            and Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR or " "
        name = name .. sep .. surname
    end
    return name
end

-- The server part of a player GUID ("Player-<server>-<id>"), the same for
-- every character on one server.
local function ServerOf(guid)
    return type(guid) == "string" and guid:match("^Player%-(%d+)%-") or nil
end

-- Since WoW Forever 1.60.1 (71037) the game can report an empty realm name.
-- Then the realm is the one this character, or another character on the
-- same server, was saved under before, so existing characters keep their
-- place; a brand new server with nothing saved shows as "Forever".
local function FallbackRealm()
    local db = AltInventoryDB
    local guid = UnitGUID("player")
    local server = ServerOf(guid)
    if type(db) == "table" and type(db.chars) == "table" then
        local sameServer
        for key, data in pairs(db.chars) do
            local realm = key:match("%-(.+)$")
            if realm and realm ~= "" and type(data) == "table" then
                if guid and data.guid == guid then return realm end
                if server and not sameServer and ServerOf(data.guid) == server then sameServer = realm end
            end
        end
        if sameServer then return sameServer end
    end
    return "Forever"
end

local function RealmName()
    local realm = GetNormalizedRealmName and GetNormalizedRealmName()
    if type(realm) ~= "string" or realm == "" then
        realm = (GetRealmName() or ""):gsub("[%s%-]", "")
    end
    return realm
end

-- Remembered once known: at logout the game can return nil for the realm.
local charKey
function ns.GetCharKey()
    if charKey then return charKey end
    local name = PlayerName()
    if not name then return nil end
    local realm = RealmName()
    if realm == "" then
        -- Saved data isn't loaded before PLAYER_LOGIN, so wait for it.
        if type(AltInventoryDB) ~= "table" then return nil end
        realm = FallbackRealm()
    end
    charKey = name .. "-" .. realm
    return charKey
end

-- ---------------------------------------------------------------------
-- Who you can trade with (2.3)
-- ---------------------------------------------------------------------

-- Two optional filters for the item counts (tooltips, the profession window
-- panel and Search), both off by default:
--   AltInventoryDB.sameFaction  only characters of your current faction
--   AltInventoryDB.sameRealm    only characters on your realm, or a realm
--                               connected to it (each ruleset on Forever is
--                               its own realm, so this hides the others)
-- Characters with no faction saved yet, or Neutral, always show. The Warband
-- Bank always shows: any of your characters can use it.
local reachRealms
local function ReachRealms()
    if reachRealms then return reachRealms end
    local key = ns.GetCharKey()
    local mine = key and key:match("%-(.+)$")
    if not mine then return nil end
    reachRealms = { [mine] = true }
    local ok, connected = pcall(GetAutoCompleteRealms or function() end)
    if ok and type(connected) == "table" then
        for _, realm in ipairs(connected) do
            if type(realm) == "string" and realm ~= "" then reachRealms[(realm:gsub("[%s%-]", ""))] = true end
        end
    end
    return reachRealms
end

function ns.Reachable(key, data)
    local db = AltInventoryDB
    if not db or not (db.sameFaction or db.sameRealm) then return true end
    if db.sameRealm then
        local realms = ReachRealms()
        local realm = key:match("%-(.+)$")
        if realms and realm and not realms[realm] then return false end
    end
    if db.sameFaction then
        local mine = UnitFactionGroup("player")
        local theirs = data and data.faction
        if mine and mine ~= "Neutral" and theirs and theirs ~= "Neutral" and theirs ~= mine then return false end
    end
    return true
end

-- Turns a filter ("faction" or "realm") off or on and redraws what uses it.
-- Returns whether it's now on.
function ns.ToggleReach(which)
    local field = which == "faction" and "sameFaction" or "sameRealm"
    AltInventoryDB[field] = not AltInventoryDB[field] or nil
    if ns.ReagentFinder and ns.ReagentFinder.frame then
        pcall(ns.ReagentFinder.Show, ns.ReagentFinder, ns.ReagentFinder.recipeID, ns.ReagentFinder.order)
    end
    if ns.SearchWindow then ns.SearchWindow:QueueRefresh() end
    return AltInventoryDB[field] == true
end

-- How many saved characters the filters hide right now.
function ns.HiddenCount()
    local hidden = 0
    for key, data in pairs(AltInventoryDB and AltInventoryDB.chars or {}) do
        if not ns.Reachable(key, data) then hidden = hidden + 1 end
    end
    return hidden
end

-- A renamed character keeps its GUID, so an older entry with the same GUID
-- under another name is this character before the rename: its saved data
-- moves to the new name (or is dropped if the new name already has some),
-- keeping whether it was folded on the Characters tab. Checked once per
-- session.
--
-- Before 2.0.1, Forever characters were saved under their first name only,
-- so two characters with the same first name shared one entry. When that old
-- entry moves to "First Surname", its bank and mail may be the other
-- character's, so those are cleared until this character opens them again.
local renameChecked = false
local function DropOldNames(key, guid)
    if renameChecked or not guid then return end
    renameChecked = true
    local first, realm = key:match("^([^%s%-]+)%s.-%-(.+)$")
    local firstOnly = first and (first .. "-" .. realm)
    -- Collected first: adding a key while looping with pairs isn't allowed.
    local found = {}
    for other, data in pairs(AltInventoryDB.chars) do
        if other ~= key and data.guid == guid then found[#found + 1] = other end
    end
    for _, other in ipairs(found) do
        local data = AltInventoryDB.chars[other]
        if not AltInventoryDB.chars[key] then
            AltInventoryDB.chars[key] = data
            if other == firstOnly then
                data.bank, data.mail = {}, {}
                data.bankScannedAt, data.mailScannedAt = nil, nil
                data.mailExpiry, data.mailItemExpiry = nil, nil
            end
        end
        AltInventoryDB.chars[other] = nil
        if AltInventoryDB.collapsed[other] then AltInventoryDB.collapsed[key] = true end
        AltInventoryDB.collapsed[other] = nil
    end
end

local function GetCharData()
    local key = ns.GetCharKey()
    -- No name from the game yet: nothing is saved, but nothing errors either.
    if not key then return { bags = {}, bank = {}, mail = {} } end
    local guid = UnitGUID("player")
    DropOldNames(key, guid)
    local data = AltInventoryDB.chars[key]
    if data then data.guid = guid or data.guid end
    if not data then
        data = { class = select(2, UnitClass("player")), guid = guid, bags = {}, bank = {}, mail = {} }
        AltInventoryDB.chars[key] = data
    else
        data.class = select(2, UnitClass("player"))
        data.bags = data.bags or {}
        data.bank = data.bank or {}
        data.mail = data.mail or {}
    end
    return data
end

function ns.InitDB()
    AltInventoryDB = AltInventoryDB or {}
    AltInventoryDB.chars = AltInventoryDB.chars or {}
    AltInventoryDB.warband = AltInventoryDB.warband or {}
    AltInventoryDB.names = AltInventoryDB.names or {}
    AltInventoryDB.currencyNames = AltInventoryDB.currencyNames or {}
    -- Characters folded away on the Characters tab: ["Name-Realm"] = true.
    AltInventoryDB.collapsed = AltInventoryDB.collapsed or {}
end

function ns.ScanBags()
    local data = GetCharData()
    wipe(data.bags)
    for _, bagID in ipairs(BAGS) do
        ScanContainer(bagID, data.bags)
    end
end

-- Banks only update while open, so each scan stamps when it happened and
-- the tooltip can say how old a bank count is.
function ns.ScanBank()
    local data = GetCharData()
    wipe(data.bank)
    for _, bagID in ipairs(BANK_BAGS) do
        ScanContainer(bagID, data.bank)
    end
    data.bankScannedAt = time()
end

function ns.ScanWarband()
    if not ns.HAS_WARBAND then return end
    wipe(AltInventoryDB.warband)
    for _, bagID in ipairs(WARBAND_BAGS) do
        ScanContainer(bagID, AltInventoryDB.warband)
    end
    AltInventoryDB.warbandScannedAt = time()
end

-- When this character was last on (2.0, the Characters page's Last played):
-- written at login and logout.
function ns.NoteSeen()
    local key = ns.GetCharKey()
    local data = key and AltInventoryDB.chars[key]
    if data then data.seenAt = time() end
end

-- The mailbox can only be read while it's open. Items still attached to
-- mail count; gold and letters don't.
function ns.ScanMail()
    if not GetInboxNumItems or not GetInboxItem then return end
    local data = GetCharData()
    wipe(data.mail)
    local expiry, itemExpiry = {}, {}
    local now = time()
    local attachments = ATTACHMENTS_MAX_RECEIVE or 16
    for i = 1, GetInboxNumItems() do
        -- daysLeft is a fraction of a day: when the mail is returned or deleted.
        local daysLeft, money = nil, 0
        if GetInboxHeaderInfo then
            local _, _, _, _, gold, _, days = GetInboxHeaderInfo(i)
            money, daysLeft = tonumber(gold) or 0, tonumber(days)
        end
        local at = daysLeft and (now + math.floor(daysLeft * 86400)) or nil
        local items = 0
        for a = 1, attachments do
            local _, itemID, icon, count, quality = GetInboxItem(i, a)
            if itemID then
                items = items + 1
                data.mail[itemID] = (data.mail[itemID] or 0) + (count or 1)
                local link = GetInboxItemLink and GetInboxItemLink(i, a)
                NoteName(itemID, link, quality, icon)
                if at and (not itemExpiry[itemID] or at < itemExpiry[itemID]) then itemExpiry[itemID] = at end
            end
        end
        if at and (items > 0 or money > 0) then
            expiry[#expiry + 1] = { at = at, items = items, money = money }
        end
    end
    data.mailExpiry = expiry
    data.mailItemExpiry = itemExpiry
    data.mailScannedAt = now
end

-- Mail that expires within `within` seconds, per character, soonest first:
-- { { key, count, soonest, items, money }, ... }. Mail already past its
-- time is left out (the game has returned or deleted it by then).
ns.MAIL_WARN_SECONDS = 3 * 86400
function ns.ExpiringMail(within)
    within = within or ns.MAIL_WARN_SECONDS
    local now, list = time(), {}
    for key, data in pairs(AltInventoryDB.chars) do
        local entry
        for _, mail in ipairs(data.mailExpiry or {}) do
            if mail.at > now and mail.at - now <= within then
                entry = entry or { key = key, count = 0, items = 0, money = 0 }
                entry.count = entry.count + 1
                entry.items = entry.items + (mail.items or 0)
                entry.money = entry.money + (mail.money or 0)
                if not entry.soonest or mail.at < entry.soonest then entry.soonest = mail.at end
            end
        end
        if entry then list[#list + 1] = entry end
    end
    table.sort(list, function(a, b) return a.soonest < b.soonest end)
    return list
end

-- "2d 4h", "5h" or "40m" until a time.
function ns.TimeLeftText(at)
    local left = math.max(0, at - time())
    local days, hours = math.floor(left / 86400), math.floor(left % 86400 / 3600)
    if days > 0 then return days .. "d " .. hours .. "h" end
    if hours > 0 then return hours .. "h" end
    return math.max(1, math.floor(left / 60)) .. "m"
end

-- ---------------------------------------------------------------------
-- Gold and currencies
-- ---------------------------------------------------------------------

function ns.ScanMoney()
    GetCharData().money = GetMoney()
end

-- The Warband Bank's gold can be read without the bank open.
function ns.ScanWarbandMoney()
    if not ns.HAS_WARBAND then return end
    local ok, money = pcall(C_Bank.FetchDepositedMoney, Enum.BankType.Account)
    if ok and type(money) == "number" then
        AltInventoryDB.warbandMoney = money
        AltInventoryDB.warbandMoneyAt = time()
    end
end

-- The currency list: C_CurrencyInfo on Retail and Forever, the older
-- global functions on the Classic versions, wrapped to look the same.
local function CurrencyAPI()
    local C = C_CurrencyInfo
    if C and C.GetCurrencyListSize and C.GetCurrencyListInfo then return C end
    if not (GetCurrencyListSize and GetCurrencyListInfo) then return nil end
    return {
        GetCurrencyListSize = GetCurrencyListSize,
        GetCurrencyListInfo = function(index)
            local name, isHeader, isExpanded, _, _, count, icon = GetCurrencyListInfo(index)
            if not name then return nil end
            return { name = name, isHeader = isHeader, isHeaderExpanded = isExpanded, quantity = count, iconFileID = icon }
        end,
        ExpandCurrencyList = ExpandCurrencyList and function(index, expand) ExpandCurrencyList(index, expand and 1 or 0) end,
        -- Classic keeps this one in C_CurrencyInfo, as its currency window does.
        GetCurrencyListLink = (C and C.GetCurrencyListLink) or GetCurrencyListLink,
    }
end

local function CurrencyID(C, index, info)
    if info.currencyID then return info.currencyID end
    local link = C.GetCurrencyListLink and C.GetCurrencyListLink(index)
    return link and tonumber(link:match("currency:(%d+)"))
end

-- Only currencies each character keeps for itself that can be moved to
-- another character (the game's Transfer option): account-wide ones are
-- the same everywhere, and the rest can't be moved, so neither is worth a
-- per-character list. The Classic versions have no warband: no transfers
-- or account-wide currencies (the fields are there, always false), so
-- there every currency is each character's own and all of them count.
function ns.IsTransferable(info)
    if not info or info.isHeader then return false end
    if not ns.HAS_ACCOUNT_BANK_API then return true end
    return info.isAccountTransferable and not info.isAccountWide
end

-- Collapsed headers hide their currencies from the list, so they're opened
-- for the scan and closed again after; left alone while the currency tab
-- is up, so it doesn't jump about under the mouse.
function ns.ScanCurrencies()
    local C = CurrencyAPI()
    if not C then return end
    local opened = {}
    if C.ExpandCurrencyList and not (TokenFrame and TokenFrame:IsVisible()) then
        local i = 1
        while i <= C.GetCurrencyListSize() do
            local info = C.GetCurrencyListInfo(i)
            if info and info.isHeader and not info.isHeaderExpanded then
                C.ExpandCurrencyList(i, true)
                opened[info.name] = true
            end
            i = i + 1
        end
    end
    local found, patch = {}, {}
    local inPatch = false
    for index = 1, C.GetCurrencyListSize() do
        local info = C.GetCurrencyListInfo(index)
        -- This patch's currencies, for the Characters tab: anything under
        -- a top-level header for this expansion or season. Account-wide ones
        -- read the same everywhere, so they're not kept per character.
        if info and info.isHeader then
            if (info.currencyListDepth or 0) == 0 then inPatch = ns.Characters.IsPatchHeader(info.name) end
        elseif info and inPatch and ns.HAS_ACCOUNT_BANK_API and not info.isAccountWide then
            local id = CurrencyID(C, index, info)
            if id then
                AltInventoryDB.currencyNames[id] = { n = info.name, i = info.iconFileID }
                if (info.quantity or 0) > 0 then patch[id] = info.quantity end
            end
        end
        if ns.IsTransferable(info) then
            local id = CurrencyID(C, index, info)
            if id then
                AltInventoryDB.currencyNames[id] = { n = info.name, i = info.iconFileID }
                if (info.quantity or 0) > 0 then found[id] = info.quantity end
            end
        end
    end
    for index = C.GetCurrencyListSize(), 1, -1 do
        local info = C.GetCurrencyListInfo(index)
        if info and info.isHeader and info.isHeaderExpanded and opened[info.name] then
            C.ExpandCurrencyList(index, false)
        end
    end
    local data = GetCharData()
    data.currencies = found
    if ns.HAS_ACCOUNT_BANK_API then data.patch = patch end
end

-- 1234567 copper as "123g" with a gold icon, thousands separated.
function ns.GoldText(copper)
    local gold = math.floor((copper or 0) / 10000)
    local text = BreakUpLargeNumbers and BreakUpLargeNumbers(gold) or tostring(gold)
    return text .. "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
end

function ns.WarbandMoney()
    if ns.HAS_WARBAND and AltInventoryDB then return AltInventoryDB.warbandMoney end
end

-- Characters with gold, most first, the total, and the Warband Bank's.
function ns.GoldList()
    local list, total = {}, 0
    for key, data in pairs(AltInventoryDB and AltInventoryDB.chars or {}) do
        if data.money then
            list[#list + 1] = { key = key, name = ns.ClassName(key, data.class), money = data.money }
            total = total + data.money
        end
    end
    table.sort(list, function(a, b) return a.money > b.money or (a.money == b.money and a.key < b.key) end)
    local warband = ns.WarbandMoney()
    return list, total + (warband or 0), warband
end

-- ---------------------------------------------------------------------
-- Name upkeep
-- ---------------------------------------------------------------------

-- Every item ID held anywhere: { [itemID] = true }.
local function HeldItems()
    local held = {}
    for _, charData in pairs(AltInventoryDB.chars) do
        for _, place in ipairs(ns.PLACES) do
            for itemID in pairs(charData[place] or {}) do held[itemID] = true end
        end
    end
    for itemID in pairs(AltInventoryDB.warband) do held[itemID] = true end
    return held
end

-- Drops names of items nobody holds any more, and looks up names for items
-- saved before names were kept (a few at a time, so login doesn't stutter).
local LOOKUPS_PER_TICK = 20
function ns.TidyNames()
    local held = HeldItems()
    local names = AltInventoryDB.names
    for itemID in pairs(names) do
        if not held[itemID] then names[itemID] = nil end
    end
    if not (Item and Item.CreateFromItemID and C_Timer) then return end
    local missing = {}
    for itemID in pairs(held) do
        if not names[itemID] then missing[#missing + 1] = itemID end
    end
    if #missing == 0 then return end
    local index = 0
    local ticker
    ticker = C_Timer.NewTicker(0.2, function()
        for _ = 1, LOOKUPS_PER_TICK do
            index = index + 1
            local itemID = missing[index]
            if not itemID then ticker:Cancel(); return end
            local item = Item:CreateFromItemID(itemID)
            if not item:IsItemEmpty() then
                item:ContinueOnItemLoad(function()
                    NoteName(itemID, item:GetItemLink(), item:GetItemQuality(), item:GetItemIcon())
                end)
            end
        end
    end)
end

-- ---------------------------------------------------------------------
-- Ages
-- ---------------------------------------------------------------------

-- Counts under a day old are treated as current and get no age note.
local STALE_AFTER = 24 * 60 * 60

function ns.AgeText(scannedAt)
    if not scannedAt then return nil end
    local age = time() - scannedAt
    if age < STALE_AFTER then return nil end
    return math.floor(age / STALE_AFTER) .. "d ago"
end

function ns.WithAge(text, scannedAt)
    local age = ns.AgeText(scannedAt)
    if not age then return text end
    return text .. " |cff999999(" .. age .. ")|r"
end

function ns.ClassName(charKey, class)
    local name = charKey:match("^[^%-]+") or charKey
    local classColor = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if classColor then name = classColor:WrapTextInColorCode(name) end
    return name
end

-- One character's holding of an item as "Bags: 12, Bank: 20, Mail: 3",
-- with ages on bank and mail, and the total. places limits which count.
function ns.HoldingText(charData, itemID, places)
    local parts, total = {}, 0
    for _, place in ipairs(ns.PLACES) do
        if not places or places[place] then
            local count = charData[place] and charData[place][itemID] or 0
            if count > 0 then
                total = total + count
                local label = place == "bags" and "Bags" or place == "bank" and "Bank" or "Mail"
                local text = label .. ": " .. count
                if place ~= "bags" then text = ns.WithAge(text, charData[place .. "ScannedAt"]) end
                -- Mail about to expire: say when, in orange.
                local at = place == "mail" and charData.mailItemExpiry and charData.mailItemExpiry[itemID]
                if at and at > time() and at - time() <= ns.MAIL_WARN_SECONDS then
                    text = text .. " |cffff9933(expires in " .. ns.TimeLeftText(at) .. ")|r"
                end
                parts[#parts + 1] = text
            end
        end
    end
    return table.concat(parts, ", "), total
end
