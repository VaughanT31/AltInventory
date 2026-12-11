-- Alt Inventory - finding items by name across every character.
--
-- Search.Find(text, filters) -> results, newest data only (what was saved
-- the last time each character was on):
--   { { itemID or currencyID, name, quality, icon, total,
--       holders = { { key, name, text, count }, ... },  -- one per character
--       warband = count }, ... }
-- text matches anywhere in the item's or currency's name, ignoring case. A
-- number, or an item link, matches that item ID. filters: { char =
-- "Name-Realm" | nil, place = "bags" | "bank" | "mail" | "warband" |
-- "currency" | nil, sort = "name" | "total" }. Currencies are the
-- transferable ones (Core.lua ScanCurrencies). Characters hidden by the
-- faction and realm filters (Core.lua ns.Reachable) are left out, unless
-- asked for by name with filters.char.

local _, ns = ...

local Search = {}
ns.Search = Search

local MAX_RESULTS = 200

-- Retail's lumber (one type per expansion, oldest first) and Essence of
-- Lumber, for the Lumber tab. All Warbound: they move freely between alts.
Search.LUMBER_IDS = {
    245586, 242691, 251762, 251764, 251763, 251766, 251767, 251768, 251772, 251773, 248012, 256963,
}
Search.ESSENCE_ID = 269010

-- What was typed, as { id = itemID } or { text = lowercased plain text }.
local function ParseQuery(text)
    -- A fixed set of item IDs ({ ids = { [itemID] = true } }), for the Lumber tab.
    if type(text) == "table" then return text end
    text = strtrim and strtrim(text or "") or (text or ""):match("^%s*(.-)%s*$")
    if text == "" then return nil end
    local linked = text:match("|Hitem:(%d+)")
    if linked then return { id = tonumber(linked) } end
    if text:match("^%d+$") then return { id = tonumber(text) } end
    -- A typed name pasted with its brackets still matches.
    return { text = text:gsub("^%[", ""):gsub("%]$", ""):lower() }
end
Search.ParseQuery = ParseQuery

local function Matches(query, itemID, entry)
    if query.ids then return itemID ~= nil and query.ids[itemID] == true end
    if query.id then return itemID == query.id end
    return entry ~= nil and entry.n:lower():find(query.text, 1, true) ~= nil
end

function Search.Find(text, filters)
    filters = filters or {}
    local query = ParseQuery(text)
    if not query or not AltInventoryDB then return {}, 0 end
    local names = AltInventoryDB.names or {}
    local places = nil
    if filters.place and filters.place ~= "warband" then places = { [filters.place] = true } end
    local skipChars = filters.place == "warband" or filters.place == "currency"
    local skipWarband = filters.char ~= nil or (filters.place ~= nil and filters.place ~= "warband")
    local withCurrencies = (filters.place == nil or filters.place == "currency") and query.text ~= nil

    -- Every item ID worth looking at: named items that match, plus the
    -- typed ID even if its name isn't known yet.
    local byID = {}
    local function Result(itemID)
        local result = byID[itemID]
        if not result then
            local entry = names[itemID]
            result = {
                itemID = itemID, name = entry and entry.n or ("Item " .. itemID),
                quality = entry and entry.q, icon = entry and entry.i,
                total = 0, holders = {}, warband = 0,
            }
            byID[itemID] = result
        end
        return result
    end

    if not skipChars then
        for charKey, charData in pairs(AltInventoryDB.chars or {}) do
            if filters.char == charKey or (not filters.char and ns.Reachable(charKey, charData)) then
                local seen = {}
                for _, place in ipairs(ns.PLACES) do
                    if not places or places[place] then
                        for itemID in pairs(charData[place] or {}) do
                            if not seen[itemID] and Matches(query, itemID, names[itemID]) then
                                seen[itemID] = true
                                local holdingText, count = ns.HoldingText(charData, itemID, places)
                                if count > 0 then
                                    local result = Result(itemID)
                                    result.total = result.total + count
                                    table.insert(result.holders, {
                                        key = charKey, name = ns.ClassName(charKey, charData.class),
                                        text = holdingText, count = count,
                                    })
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    if ns.HAS_WARBAND and not skipWarband then
        for itemID, count in pairs(AltInventoryDB.warband or {}) do
            if count > 0 and Matches(query, itemID, names[itemID]) then
                local result = Result(itemID)
                result.warband = count
                result.total = result.total + count
            end
        end
    end

    if withCurrencies then
        local Number = BreakUpLargeNumbers or tostring
        local currencyNames = AltInventoryDB.currencyNames or {}
        local byCurrency = {}
        for charKey, charData in pairs(AltInventoryDB.chars or {}) do
            if filters.char == charKey or (not filters.char and ns.Reachable(charKey, charData)) then
                for currencyID, amount in pairs(charData.currencies or {}) do
                    local entry = currencyNames[currencyID]
                    if amount > 0 and Matches(query, nil, entry) then
                        local result = byCurrency[currencyID]
                        if not result then
                            result = { currencyID = currencyID, name = entry.n, icon = entry.i, total = 0, holders = {}, warband = 0 }
                            byCurrency[currencyID] = result
                            byID["c" .. currencyID] = result
                        end
                        result.total = result.total + amount
                        table.insert(result.holders, {
                            key = charKey, name = ns.ClassName(charKey, charData.class), text = Number(amount), count = amount,
                        })
                    end
                end
            end
        end
    end

    local results = {}
    for _, result in pairs(byID) do
        table.sort(result.holders, function(a, b) return a.count > b.count or (a.count == b.count and a.key < b.key) end)
        results[#results + 1] = result
    end
    if filters.sort == "total" then
        table.sort(results, function(a, b) return a.total > b.total or (a.total == b.total and a.name < b.name) end)
    else
        table.sort(results, function(a, b)
            return a.name < b.name or (a.name == b.name and (a.itemID or 0) < (b.itemID or 0))
        end)
    end
    local found = #results
    for i = #results, MAX_RESULTS + 1, -1 do results[i] = nil end
    return results, found
end

-- Every tracked character key, sorted.
function Search.Characters()
    local keys = {}
    for key in pairs(AltInventoryDB and AltInventoryDB.chars or {}) do keys[#keys + 1] = key end
    table.sort(keys)
    return keys
end
