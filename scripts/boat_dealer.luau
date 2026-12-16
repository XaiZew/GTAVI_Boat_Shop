-- Boat Dealer (prototype) for GTA VI 1.0.2.1, on VISE (github.com/letilav0/VISE, MIT).
--
-- A seller at the dock sells boats, paid from BuckMe or cash. The boat you own
-- is always marked on the map, waits at its harbour berth, and comes back where
-- you left it.
--
-- The saved record is the real boat; the one in the water is a copy of it. The
-- copy is made when you come near and removed when you go far away, so the game
-- despawning it loses nothing.
--
-- Install: scripts\boat_dealer.luau beside vodka.exe, with VISE and its
-- scripts\lib folder installed.
--
-- With it, plugins\boat-dealer-helper.asi: without that, boats can't be deleted
-- and are only moved out of the way.
--
-- Keys (hold Ctrl):
--   Ctrl+F6  a new boat shop, its seller where you stand (within 15 m of one: moves that seller)
--   Ctrl+F7  that shop's berth: the water ahead of you, or the boat you are in
--   Ctrl+F5  remove the shop you are at (press twice)
--   Ctrl+F8  the mod's state, and the model of the vehicle you are in
--   Ctrl+F10 try the next icon for your boat's marker
--
-- Shops are kept in scripts\.data\boat_dealer.json, for every save.
--
-- Kept to syntax plain Lua also has, so it can be tested outside the game.

local GameUI = require("game_ui")
local NpcDirector = require("npc_director")
local Prompt = require("prompt_helpers")
local UI = require("ui_kit")

-- ---------------------------------------------------------------------------
-- Settings
-- ---------------------------------------------------------------------------

-- Cheapest first, as the shop lists them. An `unsold` boat is not offered, but a
-- save may still hold one. (The Jetmax's model never loads, in VISE's own menu too.)
local BOATS = {
    { id = "kayak", name = "Crest Kayak", model = "0x590417B30B283C70", price = 150 }, -- vise-validate: model-hash
    { id = "airgator", name = "Airgator airboat", model = "0x10880FEC5B245C35", price = 2000 }, -- vise-validate: model-hash
    { id = "seashark", name = "Hydroblast jet ski", model = "0x22E9AE3CD4DC5EFF", price = 3500 }, -- vise-validate: model-hash
    { id = "azure", name = "Seashark Azure", model = "0x56A1339AB42CC155", price = 4200 }, -- vise-validate: model-hash
    { id = "sedna", name = "Seashark Sedna", model = "0x5C11A6E01395A464", price = 4900 }, -- vise-validate: model-hash
    { id = "seaenchantress", name = "Sea Enchantress", model = "0x1D607A69053F1E1D", price = 5500 }, -- vise-validate: model-hash
    { id = "dinghy", name = "Dingus Como dinghy", model = "0xCA0D7CD291657C2A", price = 5800 }, -- vise-validate: model-hash
    { id = "skivvy", name = "Lure Predator L20S", model = "0xAF87F68524660D3C", price = 6000 }, -- vise-validate: model-hash
    { id = "bombora", name = "Bombora S23 CCS", model = "0xC82C4ABAAC7897A2", price = 6500 }, -- vise-validate: model-hash
    { id = "lurepredator", name = "Lure Predator L35P", model = "0x4788466D317AC90C", price = 7800 }, -- vise-validate: model-hash
    { id = "nepa", name = "Dingus Nepa", model = "0x32C29D59D28ACF7A", price = 8500 }, -- vise-validate: model-hash
    { id = "squalo", name = "Shitzu Squalo", model = "0x1894B0C683E7E218", price = 9500 }, -- vise-validate: model-hash
    { id = "rhode", name = "Rugger Rhode", model = "0x9B5FFA9D722EF2D7", price = 10000 }, -- vise-validate: model-hash
    { id = "hemming", name = "Rugger Hemming", model = "0x743D62FABE07D567", price = 12500 }, -- vise-validate: model-hash
    { id = "speeder700gt", name = "Speeder 700 GT", model = "0xEED924E131E0F119", price = 32000 }, -- vise-validate: model-hash
    { id = "shasa", name = "Calder Shasa", model = "0x59428F74A4FF74E6", price = 65000 }, -- vise-validate: model-hash
    { id = "torlan", name = "Calder Torlan", model = "0x132AA45AE110FEDB", price = 78000 }, -- vise-validate: model-hash
    { id = "calder", name = "Calder CB69", model = "0x7929BE798B1D0469", price = 145000 }, -- vise-validate: model-hash
    { id = "yakuruna", name = "Calder Yakuruna", model = "0x13BE53D008CE965F", price = 225000 }, -- vise-validate: model-hash
    { id = "dibnah", name = "Calder Dibnah", model = "0x253F459366E7DC59", price = 350000 }, -- vise-validate: model-hash
    { id = "marquis", name = "Calder Marquis yacht", model = "0xBACEFD457E065833", price = 425000 }, -- vise-validate: model-hash
    -- not for sale
    { id = "crake", name = "Decker Crake", model = "0x785D0AEFE4DFABBB", unsold = true }, -- vise-validate: model-hash
    { id = "pontoon", name = "Hulls Pontoon", model = "0x786497C08FD081F8", unsold = true }, -- vise-validate: model-hash
    { id = "flatdeck", name = "Hulls Flatdeck", model = "0xC5BD523449A93C6F", unsold = true }, -- vise-validate: model-hash
    { id = "seacab", name = "Hulls Seacab", model = "0x00408EADCA42BEF4", unsold = true }, -- vise-validate: model-hash
    { id = "voyager", name = "Voyager", model = "0x2D3AD15FD56BCBC0", unsold = true }, -- vise-validate: model-hash
    { id = "fortune", name = "Rugger Fortune", model = "0x14B868D41CBF2B96", unsold = true }, -- vise-validate: model-hash
    { id = "cretacean", name = "Rugger Cretacean", model = "0xEB823EA1DAEE0460", unsold = true }, -- vise-validate: model-hash
    { id = "jetmax", name = "Jetmax", model = "0x71C465A140565342", unsold = true }, -- vise-validate: model-hash
}

-- A man dressed for fishing; the skater is the model VISE itself was tested with.
local SELLER_MODELS = {
    "0xCB89FE8D3EFFF135", -- vise-validate: model-hash
    "0x4BEC7AD8E68C98D3", -- vise-validate: model-hash
}

local SAVE_NAME = "Boat Dealer"

local WALLET = 0x96F2DE61 -- PATHSET_PLAYER_CURRENCY
local BUCKME = 0x545AA73A -- PATHSET_PLAYER_CURRENCY_BANK

local SELLER_NEAR = 80 -- metres: the seller appears
local SELLER_FAR = 120 -- metres: the seller is removed
local PROMPT_NEAR = 12
local BOAT_NEAR = 180 -- metres: the boat appears
local BOAT_FAR = 280 -- metres: the boat is removed
local HARBOUR_RADIUS = 35 -- metres from the berth that count as docked
local BERTH_AHEAD = 8 -- metres in front of you for Ctrl+F7
local MODEL_WAIT = 30 -- seconds a boat's model may take to load
local PREVIEW_WAIT = 8 -- and one only looked at
local MOVE_NEAR = 15 -- metres from a shop: Ctrl+F6 moves its seller, Ctrl+F5 removes it
local BERTH_NEAR = 150 -- metres: how far from its seller a berth may be
local RESPAWN_WAIT = 8 -- seconds before a vanished boat is made again
local WRECK_WAIT = 30 -- seconds before a sunk boat is back at its berth

local VK_CONTROL = 0x11
local NO_ENTITY = string.rep("\0", 16)

-- ---------------------------------------------------------------------------
-- Small helpers
-- ---------------------------------------------------------------------------

local function log(message)
    vise.log("boat_dealer: " .. string.sub(tostring(message), 1, 230))
end

local function tell(title, body)
    log(title .. ": " .. body)
    GameUI.notice("hint", title, body, { seconds = 6 })
end

-- A native call that never throws: its first result, or nil.
local function call(name, sig, ...)
    local ok, a = pcall(vise.native.call, name, sig, ...)
    if not ok then
        return nil
    end
    return a
end

local function call3(name, sig, ...)
    local ok, x, y, z = pcall(vise.native.call, name, sig, ...)
    if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
        return x, y, z
    end
    return nil, nil, nil
end

local function is_entity(h)
    return type(h) == "string" and #h == 16 and h ~= NO_ENTITY
end

local function exists(h)
    return is_entity(h) and call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true
end

local function coords_of(h)
    return call3("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
end

local function dist(ax, ay, bx, by)
    return math.sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by))
end

-- "0x" hex in one spelling, so two model hashes compare.
local function same_model(a, b)
    return type(a) == "string" and string.upper(a) == string.upper(b)
end

local function model_of(h)
    return call("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
end

local function player_ped()
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if is_entity(ped) then
        return ped
    end
    return nil
end

local function vehicle_of(ped)
    local veh = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    if exists(veh) then
        return veh
    end
    return nil
end

local function on_mission()
    return call("VISE::_IS_MISSION_ACTIVE", "->b") == true
end

-- The natives that end a script's claim on an entity take a pointer to the handle.
local function handle_pointer(h)
    local b = buffer.create(16)
    buffer.writestring(b, 0, h, 16)
    return b
end

-- Height of the water's surface at x, y, or nil.
local function water_z(x, y, near_z)
    local out = buffer.create(16)
    if call("WATER::GET_WATER_HEIGHT", "v3,buf->b", x, y, near_z + 5, out) == true then
        local z = buffer.readf32(out, 0)
        if z == z and math.abs(z - near_z) < 60 then
            return z
        end
    end
    return nil
end

local function boat_by_id(id)
    for _, b in ipairs(BOATS) do
        if b.id == id then
            return b
        end
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- Places set with the keys: kept for every playthrough
-- ---------------------------------------------------------------------------

local function valid_place(p)
    return type(p) == "table" and type(p.x) == "number" and type(p.y) == "number"
        and type(p.z) == "number" and type(p.h) == "number"
end

-- Each { seller, berth }, berth nil until set. `at_shop` is the one nearest to
-- the player; seller_at and berth are its places.
local shops = {}
local at_shop = nil
local seller_at, berth = nil, nil

local function keep_shops()
    vise.storage.set("shops", shops)
end

local function use_shop(p)
    at_shop = p
    seller_at = p ~= nil and p.seller or nil
    berth = p ~= nil and p.berth or nil
end

do
    local kept = vise.storage.get("shops")
    if type(kept) == "table" then
        for _, p in ipairs(kept) do
            if type(p) == "table" and valid_place(p.seller) then
                shops[#shops + 1] = { seller = p.seller, berth = valid_place(p.berth) and p.berth or nil }
            end
        end
    else
        -- from when there was one shop
        local s = vise.storage.get("seller")
        if valid_place(s) then
            local b = vise.storage.get("berth")
            shops[1] = { seller = s, berth = valid_place(b) and b or nil }
        end
    end
end

local function nearest_shop(x, y)
    local best, best_d = nil, math.huge
    for _, p in ipairs(shops) do
        local d = dist(x, y, p.seller.x, p.seller.y)
        if d < best_d then
            best, best_d = p, d
        end
    end
    return best, best_d
end

local function nearest_berth(x, y)
    local best, best_d = nil, math.huge
    for _, p in ipairs(shops) do
        if p.berth ~= nil then
            local d = dist(x, y, p.berth.x, p.berth.y)
            if d < best_d then
                best, best_d = p.berth, d
            end
        end
    end
    return best, best_d
end

-- ---------------------------------------------------------------------------
-- The boat you own: one record in each story save
-- ---------------------------------------------------------------------------

-- { id, docked, x, y, z, h, paid }; nil when you own none
local owned = nil
local save_gen = nil -- nil while the save can't be read
local loaded_gen = nil -- the save our record came from
local save_note = ""

local function encode(r)
    if r == nil then
        return "1|none"
    end
    local docked = "out"
    if r.docked then
        docked = "docked"
    end
    return string.format("1|%s|%s|%.2f|%.2f|%.2f|%.4f|%d", r.id, docked, r.x, r.y, r.z, r.h, r.paid or 0)
end

local function decode(s)
    if type(s) ~= "string" then
        return nil
    end
    -- What it cost comes last; records from before that was kept have none.
    local rest, paid = string.match(s, "^(1|[%w_]+|%a+|[%-%d%.]+|[%-%d%.]+|[%-%d%.]+|[%-%d%.]+)|(%d+)$")
    s = rest or s
    local id, where, x, y, z, h = string.match(s, "^1|([%w_]+)|(%a+)|([%-%d%.]+)|([%-%d%.]+)|([%-%d%.]+)|([%-%d%.]+)$")
    x, y, z, h = tonumber(x), tonumber(y), tonumber(z), tonumber(h)
    if id == nil or boat_by_id(id) == nil or x == nil or y == nil or z == nil or h == nil then
        return nil
    end
    return { id = id, docked = where == "docked", x = x, y = y, z = z, h = h, paid = tonumber(paid) or 0 }
end

local function store()
    if save_gen == nil then
        return false
    end
    local ok, done, why = pcall(vise.gameui.save_set, SAVE_NAME, save_gen, encode(owned))
    if ok and done == true then
        return true
    end
    save_note = "save_set: " .. tostring(ok and why or done)
    return false
end

-- ---------------------------------------------------------------------------
-- Money
-- ---------------------------------------------------------------------------

-- The spendable balance, or nil. VISE::_GET_BANK_BALANCE is not used: it adds
-- up both BuckMe accounts, and one may not be spendable.
local function balance(bucket)
    local n = call("VISE::_ADD_CASH", "u32,i64->i64", bucket, 0)
    n = tonumber(n)
    if n == nil or n < 0 then
        return nil
    end
    return n
end

-- Takes `amount`. VISE stops a balance at 0 and does not refuse, so the money
-- is checked before and after.
local function charge(bucket, amount)
    local before = balance(bucket)
    if before == nil or before < amount then
        return false
    end
    local after = tonumber(call("VISE::_ADD_CASH", "u32,i64->i64", bucket, -amount))
    if after == nil or after < 0 then
        -- No answer: trust the balance, not the call.
        after = balance(bucket)
    end
    return after ~= nil and after < before
end

local function refund(bucket, amount)
    local after = tonumber(call("VISE::_ADD_CASH", "u32,i64->i64", bucket, amount))
    if after == nil or after < 0 then
        log("paying back $" .. amount .. " failed")
        return false
    end
    return true
end

-- Half of what it cost, not of today's price.
local function worth(r)
    return math.floor((r.paid or 0) / 2)
end

-- ---------------------------------------------------------------------------
-- Map markers
-- ---------------------------------------------------------------------------

-- The game's own look for a vehicle of yours, with its boat icon. The style is in
-- the game's table; the icon's name is a guess from BLIP_CAR, which is real, so
-- Ctrl+F10 goes through other names.
local PERSONAL_VEHICLE = vise.joaat("BLIP_STYLE_PERSONAL_VEHICLE")
local ICONS = { "BLIP_BOAT", "BLIP_BOATS", "BLIP_VEHICLE_BOAT", "BLIP_PERSONAL_BOAT", "BLIP_PLAYER_BOAT",
    "BLIP_SPEEDBOAT", "BLIP_WATERCRAFT", "BLIP_MARINA", "BLIP_DOCK", "BLIP_CAR" }
local icon_at = 1
do
    local kept = vise.storage.get("icon")
    if type(kept) == "number" and ICONS[kept] ~= nil then
        icon_at = kept
    end
end

local styles = { boat = nil, dealer = nil }
local styles_tried = 0
local boat_blip = nil
local shop_blips = {} -- by shop
local boat_blip_x, boat_blip_y = 0, 0
local blip_wait = 0

-- A 64x64 white sailing boat on a clear ground, as RGBA bytes.
local function boat_picture()
    local rows = {}
    local clear, white = string.char(0, 0, 0, 0), string.char(255, 255, 255, 255)
    for y = 0, 63 do
        local row = {}
        for x = 0, 63 do
            local on = false
            if y >= 10 and y <= 40 then
                -- main sail right of the mast, small sail left of it
                local drop = y - 10
                on = (x >= 33 and x <= 33 + drop * 0.6) or (x <= 29 and x >= 29 - drop * 0.4)
            elseif y >= 45 and y <= 55 then
                local inset = (y - 45) * 1.1
                on = x >= 9 + inset and x <= 54 - inset
            end
            row[#row + 1] = on and white or clear
        end
        rows[#rows + 1] = table.concat(row)
    end
    return table.concat(rows)
end

-- Our own marker styles: the safehouse style is the one VISE has seen drawing.
local function make_styles()
    if styles.boat ~= nil or styles_tried >= 5 then
        return
    end
    styles_tried = styles_tried + 1
    local sprite, why = GameUI.map.sprite("boat_dealer_boat", {
        rgba = boat_picture(), width = 64, height = 64,
        shape = "circle", ground = 0x0B6E99, rim = 8, rim_color = 0xFFFFFF,
    })
    if sprite == nil then
        log("no boat icon, using the game's: " .. tostring(why))
    end
    styles.boat, why = GameUI.map.style("boat_dealer_owned", {
        parent = PERSONAL_VEHICLE, sprite = vise.joaat(ICONS[icon_at]),
    })
    if styles.boat == nil then
        log("no marker style: " .. tostring(why))
    end
    styles.dealer = GameUI.map.style("boat_dealer_shop", { sprite = sprite, size = 0.9 })
end

local function add_blip(x, y, z, style, text)
    local id, why = GameUI.map.blip({ x = x, y = y, z = z }, { style = style, text = text })
    if id == nil then
        -- A marker without its name beats no marker.
        id, why = GameUI.map.blip({ x = x, y = y, z = z }, { style = style })
    end
    if id == nil then
        log("no marker: " .. tostring(why))
    end
    return id
end

local function blip_gone(id)
    local x, y, z = call3("MAP::GET_BLIP_COORDS", "i32->v3", id)
    return x == 0 and y == 0 and z == 0
end

local function drop_blips()
    if boat_blip ~= nil then
        GameUI.remove_blip(boat_blip)
        boat_blip = nil
    end
    for _, id in pairs(shop_blips) do
        GameUI.remove_blip(id)
    end
    shop_blips = {}
end

local function next_icon()
    icon_at = icon_at % #ICONS + 1
    vise.storage.set("icon", icon_at)
    styles.boat = nil
    styles_tried = 0
    if boat_blip ~= nil then
        GameUI.remove_blip(boat_blip)
        boat_blip = nil
    end
    blip_wait = 0
    tell("Boat Dealer", "Boat icon " .. icon_at .. " of " .. #ICONS .. ": " .. ICONS[icon_at])
end

local was_aboard = false

local function update_blips(dt, aboard)
    blip_wait = blip_wait - dt
    -- No marker for the boat you are in.
    if aboard and boat_blip ~= nil then
        GameUI.remove_blip(boat_blip)
        boat_blip = nil
    elseif was_aboard and not aboard then
        blip_wait = 0
    end
    was_aboard = aboard
    if blip_wait <= 0 then
        blip_wait = 5
        make_styles()
        if boat_blip ~= nil and blip_gone(boat_blip) then
            GameUI.remove_blip(boat_blip)
            boat_blip = nil
        end
        local now = {}
        for _, p in ipairs(shops) do
            local id = shop_blips[p]
            if id ~= nil and blip_gone(id) then
                GameUI.remove_blip(id)
                id = nil
            end
            now[p] = id or add_blip(p.seller.x, p.seller.y, p.seller.z, styles.dealer, "Boat shop")
        end
        shop_blips = now
        if boat_blip == nil and owned ~= nil and not aboard then
            boat_blip = add_blip(owned.x, owned.y, owned.z, styles.boat, "Your boat")
            boat_blip_x, boat_blip_y = owned.x, owned.y
        end
    end
    if boat_blip ~= nil and owned == nil then
        GameUI.remove_blip(boat_blip)
        boat_blip = nil
    elseif boat_blip ~= nil and dist(owned.x, owned.y, boat_blip_x, boat_blip_y) > 1 then
        call("MAP::SET_BLIP_COORDS", "i32,v3->b", boat_blip, owned.x, owned.y, owned.z)
        boat_blip_x, boat_blip_y = owned.x, owned.y
    end
end

-- ---------------------------------------------------------------------------
-- The boat in the water
-- ---------------------------------------------------------------------------

local boat = nil -- its handle while it is in the world
local anchored = false
local making = nil -- { phase, waited, model, x, y, z, h, before }
local boat_wait = 0 -- seconds before it may be made (again)
local failures = 0
local written = "" -- what the save was last given
local write_wait = 0

local doomed = {} -- { h, model, waited, again }: told to go, not seen gone yet

local function release_model(model)
    call("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", model)
end

local function stop_making()
    if making ~= nil then
        release_model(making.model)
        making = nil
    end
end

-- Ways to delete a boat, tried in turn until it is gone. Once a boat has been
-- claimed for a while none of the first three worked in the game; VISE's notes
-- have the vehicle delete working right after a first claim.
local function claim(h)
    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
end

local helper = false -- true once boat-dealer-helper.asi has answered
vise.events.on("boat_dealer:helper", function(ready)
    helper = ready == true
end)

local function hex(h)
    local out = ""
    for i = 1, 16 do
        out = out .. string.format("%02x", string.byte(h, i))
    end
    return out
end

-- The loose things the game fixed to a boat, which would be left behind.
local function things_on(h)
    local found = {}
    local list = call("ENTITY::_GET_ALL_ATTACHED_ENTITIES", "h->u64", h)
    if type(list) ~= "string" then
        return found
    end
    -- a script array: its count at 8, the size of one at 16, the handles from 40
    local head = vise.memory.read(list, 40)
    if head == nil then
        return found
    end
    local n, size = buffer.readu32(head, 8), buffer.readu32(head, 16)
    if size ~= 16 or n < 1 or n > 128 then
        return found
    end
    local all = vise.memory.read(list, 40 + n * 16)
    if all == nil then
        return found
    end
    for i = 0, n - 1 do
        local e = buffer.readstring(all, 40 + i * 16, 16)
        if e ~= h and exists(e) and call("ENTITY::IS_ENTITY_AN_OBJECT", "h->b", e) == true then
            found[#found + 1] = e
        end
    end
    return found
end

local WAYS = {
    { "helper", function(h)
        if helper then
            vise.events.emit("boat_dealer:delete", hex(h))
        end
    end },
    { "vehicle delete", function(h)
        claim(h)
        call("VEHICLE::DELETE_VEHICLE", "buf->", handle_pointer(h))
    end },
    { "deferred delete", function(h)
        claim(h)
        call("ENTITY::_DELETE_ENTITY_DEFERRED", "h->", h)
    end },
    { "entity delete", function(h)
        claim(h)
        call("ENTITY::DELETE_ENTITY", "buf->", handle_pointer(h))
    end },
    { "release, then vehicle delete", function(h)
        call("ENTITY::SET_VEHICLE_AS_NO_LONGER_NEEDED", "buf->", handle_pointer(h))
        claim(h)
        call("VEHICLE::DELETE_VEHICLE", "buf->", handle_pointer(h))
    end },
}
local WAY_TIME = 0.6 -- seconds each gets
local best_way = 1 -- the one that worked last goes first
local told = 0

local function ownership(h)
    return tostring(call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h)) .. "/"
        .. tostring(call("ENTITY::DOES_ENTITY_BELONG_TO_THIS_SCRIPT", "h->b", h))
end

-- Asked again at each step: VISE runs in more than one game script, and only the
-- one that holds the boat may delete it.
local function try_way(d)
    local before = ownership(d.h)
    call("VEHICLE::SET_BOAT_ANCHOR", "h,b->", d.h, false)
    WAYS[d.way][2](d.h)
    if d.waited == 0 and told < 24 then
        told = told + 1
        log(WAYS[d.way][1] .. ": mission/ours " .. before .. " then " .. ownership(d.h))
    end
end

local function doom(h, model)
    if not exists(h) then
        return
    end
    local things = things_on(h)
    if #things > 0 then
        log(#things .. " things on the boat go with it")
        for _, e in ipairs(things) do
            WAYS[1][2](e)
        end
    end
    local d = { h = h, model = model, way = best_way, left = #WAYS - 1, waited = 0, total = 0 }
    doomed[#doomed + 1] = d
    try_way(d)
end

local function move_boat(h, x, y, z, heading)
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, x, y, z, false, false, false, 0)
    call("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, heading)
end

-- When nothing deletes it: out of the way, and handed to the game to clean up.
local function give_up(d)
    local x, y, z = coords_of(d.h)
    log("nothing deletes the boat: released; mission=" .. tostring(call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", d.h))
        .. " ours=" .. tostring(call("ENTITY::DOES_ENTITY_BELONG_TO_THIS_SCRIPT", "h->b", d.h)))
    if x ~= nil and berth ~= nil and dist(x, y, berth.x, berth.y) < 60 then
        move_boat(d.h, berth.x - math.sin(berth.h) * 250, berth.y + math.cos(berth.h) * 250, z, berth.h)
    end
    call("ENTITY::SET_VEHICLE_AS_NO_LONGER_NEEDED", "buf->", handle_pointer(d.h))
end

local function update_doomed(dt)
    local left = {}
    for _, d in ipairs(doomed) do
        d.waited = d.waited + dt
        d.total = d.total + dt
        if not exists(d.h) then
            best_way = d.way
            log(string.format("boat deleted by the %s after %.1f s", WAYS[d.way][1], d.total))
        elseif d.waited < WAY_TIME then
            try_way(d)
            left[#left + 1] = d
        elseif d.left > 0 then
            d.left = d.left - 1
            d.way = d.way % #WAYS + 1
            d.waited = 0
            try_way(d)
            left[#left + 1] = d
        else
            give_up(d)
        end
    end
    doomed = left
end

-- Takes the copy out of the world. `leave` hands it to the game instead, for a
-- wreck the player may be looking at.
local function remove_boat(leave)
    stop_making()
    if exists(boat) then
        if leave then
            call("ENTITY::SET_VEHICLE_AS_NO_LONGER_NEEDED", "buf->", handle_pointer(boat))
        else
            doom(boat, model_of(boat))
        end
    end
    boat = nil
    anchored = false
end

-- Which search flags return boats is not documented, so a few are tried; the
-- model has to match whatever comes back.
local SEARCH_FLAGS = { 0, 70, 12294, 16384, 8192, 127 }

local function find_boat(m, skip, radius)
    for _, flags in ipairs(SEARCH_FLAGS) do
        local h = call("VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", m.x, m.y, m.z, radius or 15, m.model, flags)
        if exists(h) and h ~= skip and same_model(model_of(h), m.model) then
            return h
        end
    end
    return nil
end

local function adopt(h)
    boat = h
    anchored = false
    failures = 0
    stop_making()
    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
    log("boat is in the water")
end

local function making_failed(why)
    log("boat not made: " .. why)
    stop_making()
    failures = failures + 1
    boat_wait = 15
    if failures == 3 then
        tell("Boat Dealer", "Your boat didn't appear: " .. why .. ". It's still yours. Ctrl+F7 tries again.")
    end
end

local function make(spec, x, y, z, h, done, fail)
    local wz = water_z(x, y, z)
    making = {
        phase = "load", waited = 0, asked = 0, id = spec.id, model = spec.model,
        x = x, y = y, z = (wz or z) + 0.5, h = h, done = done, fail = fail,
    }
    call("STREAMING::REQUEST_MODEL", "u64->", spec.model)
end

local function start_making()
    local spec = boat_by_id(owned.id)
    if spec == nil then
        return
    end
    if #doomed > 0 then
        return -- the last one is still going
    end
    -- Never two: one left by a reloaded script is taken back.
    local left = find_boat({ x = owned.x, y = owned.y, z = owned.z, model = spec.model }, nil, 40)
    if left ~= nil and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", left) == true then
        log("the boat is already here")
        adopt(left)
        return
    end
    log("loading " .. spec.id)
    make(spec, owned.x, owned.y, owned.z, owned.h, adopt, making_failed)
end

local function keep_making(dt)
    local m = making
    m.waited = m.waited + dt
    if m.phase == "load" then
        if call("STREAMING::HAS_MODEL_LOADED", "u64->b", m.model) == true then
            log(string.format("model loaded after %.1f s", m.waited))
            m.phase = "create"
            m.waited = 0
            m.before = find_boat(m, nil)
        elseif m.waited > (m.wait or MODEL_WAIT) then
            m.fail("its model did not load")
        elseif m.waited - m.asked >= 1 then
            -- Asked every second, as VISE's own menu does: one request can be lost.
            m.asked = m.waited
            call("STREAMING::REQUEST_MODEL", "u64->", m.model)
        end
    elseif m.phase == "create" then
        local taken = call("VISE::_CREATE_VEHICLE", "u64,v3,f32->i32", m.model, m.x, m.y, m.z, m.h)
        if taken == 1 then
            m.phase = "find"
            m.waited = 0
        elseif taken ~= 0 then
            m.fail("the game refused it")
        elseif m.waited > 5 then
            m.fail("the game's create queue stayed busy")
        end
    else
        local h = find_boat(m, m.before)
        if h ~= nil then
            m.done(h)
        elseif m.waited > 5 then
            m.fail("it was asked for but not found")
        end
    end
end

-- Called when the boat's place may have changed: writes it to the save data at
-- most every 5 seconds.
local function store_if_changed(now)
    local text = encode(owned)
    if text ~= written and (now or write_wait <= 0) then
        if store() then
            written = text
        end
        write_wait = 5
    end
end

local function to_berth(b)
    if owned ~= nil and b ~= nil then
        owned.docked = true
        owned.x, owned.y, owned.z, owned.h = b.x, b.y, b.z, b.h
    end
end

local function update_boat(dt, ped, px, py, busy)
    boat_wait = boat_wait - dt
    write_wait = write_wait - dt
    if owned == nil then
        if making ~= nil then
            keep_making(dt) -- a preview still on its way when the shop closed
        end
        return
    end

    if making ~= nil then
        -- Boarded before the search found it: that settles which one it is.
        local sat_in = vehicle_of(ped)
        if making.phase == "find" and sat_in ~= nil and same_model(model_of(sat_in), making.model) then
            adopt(sat_in)
        else
            keep_making(dt)
        end
        return
    end

    if boat == nil then
        -- Still aboard after the script was reloaded: carry on with that one.
        local spec, sat_in = boat_by_id(owned.id), vehicle_of(ped)
        if spec ~= nil and sat_in ~= nil and same_model(model_of(sat_in), spec.model)
            and dist(px, py, owned.x, owned.y) < 60 then
            adopt(sat_in)
            return
        end
        if boat_wait <= 0 and not busy and failures < 3 and dist(px, py, owned.x, owned.y) < BOAT_NEAR then
            start_making()
        end
        return
    end

    if not exists(boat) then
        log("the game removed the boat; it comes back where it was")
        boat = nil
        anchored = false
        boat_wait = RESPAWN_WAIT
        return
    end

    local aboard = vehicle_of(ped) == boat

    if call("ENTITY::IS_ENTITY_DEAD", "h->b", boat) == true
        or call("VEHICLE::_IS_BOAT_SINKING", "h->b", boat) == true then
        remove_boat(true)
        to_berth((nearest_berth(owned.x, owned.y)))
        store_if_changed(true)
        boat_wait = WRECK_WAIT
        tell("Boat Dealer", "Your boat is lost. A replacement is on its way to the harbour.")
        return
    end

    local x, y, z = coords_of(boat)
    if x == nil then
        return
    end
    local h = call("ENTITY::GET_ENTITY_HEADING", "h->f32", boat)
    owned.x, owned.y, owned.z = x, y, z
    if type(h) == "number" then
        owned.h = h
    end
    local dock, away = nearest_berth(x, y)
    owned.docked = away < HARBOUR_RADIUS

    if aboard and anchored then
        call("VEHICLE::SET_BOAT_ANCHOR", "h,b->", boat, false)
        anchored = false
    elseif not aboard and not anchored then
        -- Asked again each time round until the boat is slow and clear enough.
        if call("VEHICLE::CAN_ANCHOR_BOAT_HERE", "h->b", boat) == true then
            call("VEHICLE::SET_BOAT_ANCHOR", "h,b->", boat, true)
            call("VEHICLE::SET_BOAT_LOW_LOD_ANCHOR_DISTANCE", "h,f32->", boat, BOAT_FAR + 50)
            anchored = call("VEHICLE::IS_BOAT_ANCHORED", "h->b", boat) == true
            if anchored then
                log("boat anchored")
            end
        end
    end

    if not aboard and not busy and dist(px, py, x, y) > BOAT_FAR then
        -- A docked boat is back on its berth, straight, next time.
        if owned.docked then
            to_berth(dock)
        end
        store_if_changed(true)
        remove_boat(false)
        log("boat put away")
        return
    end
    store_if_changed(false)
end

-- ---------------------------------------------------------------------------
-- Buying
-- ---------------------------------------------------------------------------

-- The shop is a screen of its own: the camera over the berth, the chosen boat in
-- the water, its name top left, the balances top right, the boats bottom left.
local PAY = { { bucket = BUCKME, name = "BuckMe" }, { bucket = WALLET, name = "cash" } }
local SWITCH_WAIT = 0.25 -- seconds a choice rests before its boat is made

local shop = nil -- open while not nil; see open_shop
local last_pay = 1

local function price_of(spec)
    return spec.price
end

-- True when the boat was paid for and saved. The one on show becomes yours.
local function buy(spec, pay)
    local price = price_of(spec)
    if owned ~= nil or berth == nil or save_gen == nil then
        return false, "Can't sell a boat right now"
    end
    if not charge(pay.bucket, price) then
        return false, "Payment from " .. pay.name .. " didn't go through"
    end
    owned = { id = spec.id, docked = true, x = berth.x, y = berth.y, z = berth.z, h = berth.h, paid = price }
    if not store() then
        owned = nil
        refund(pay.bucket, price)
        return false, "The boat couldn't be saved, so you were refunded"
    end
    written = encode(owned)
    failures = 0
    boat_wait = 0
    blip_wait = 0
    if shop.preview ~= nil and shop.shown == spec.id then
        local h = shop.preview
        shop.preview = nil
        adopt(h)
    end
    return true
end

local function money_text(n)
    if n == nil then
        return "unavailable"
    end
    local digits = string.format("%d", n)
    local out = ""
    while #digits > 3 do
        out = "," .. string.sub(digits, #digits - 2) .. out
        digits = string.sub(digits, 1, #digits - 3)
    end
    return "$" .. digits .. out
end

-- The boat's length from its model, for the camera's distance.
local function length_of(model)
    local low, high = buffer.create(16), buffer.create(16)
    call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, low, high)
    local n = math.max(buffer.readf32(high, 4) - buffer.readf32(low, 4), buffer.readf32(high, 0) - buffer.readf32(low, 0))
    if n ~= n or n < 2 or n > 60 then
        return 9
    end
    return n
end

local SET_HUD_ENABLED = "0xE51744387071BD00" -- HUD::_SET_HUD_ENABLED, by hash as VISE's photo mode does
local CAMERA = vise.joaat("DEFAULT_SCRIPTED_CAMERA")
local ROT_ZYX = 2

-- Where the camera is and looks: off the berth's water side, swinging slowly.
local function camera_place()
    local away = math.min(math.max(shop.length * 1.1 + 4, 8), 34)
    local a = berth.h + 0.65 + 0.35 * math.sin(shop.time * 0.3)
    local x, y = berth.x - math.sin(a) * away, berth.y + math.cos(a) * away
    local z = berth.z + away * 0.32 + 0.8
    local dx, dy, dz = berth.x - x, berth.y - y, berth.z + 0.6 - z
    return x, y, z, math.atan2(dz, math.sqrt(dx * dx + dy * dy)), math.atan2(-dx, dy)
end

local function update_camera(dt)
    local k = math.min(1, dt * 3)
    shop.length = shop.length + (shop.want_length - shop.length) * k
    local x, y, z, pitch, yaw = camera_place()
    if shop.cam == nil then
        if shop.cam_failed then
            return
        end
        local cam = call("CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", CAMERA, x, y, z, pitch, 0, yaw,
            50, true, ROT_ZYX)
        if type(cam) ~= "number" or cam == 0 then
            shop.cam_failed = true
            log("no shop camera")
            return
        end
        shop.cam = cam
        call("CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, true)
        call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, true, 700, true, false, 0)
        return
    end
    call("CAMERA::SET_CAM_COORD", "i32,v3,b->", shop.cam, x, y, z, false)
    call("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", shop.cam, pitch, 0, yaw, ROT_ZYX, false)
end

local function drop_camera()
    if shop.cam ~= nil then
        call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, true, 500, true, false, 0)
        call("CAMERA::SET_CAM_ACTIVE", "i32,b->", shop.cam, false)
        call("CAMERA::DESTROY_CAM", "i32,b->", shop.cam, false)
        shop.cam = nil
    end
end

-- Keeps the boat on show the chosen one: the last goes before the next is made.
local function update_preview(dt)
    local want = shop.boats[shop.at]
    shop.rest = shop.rest - dt
    if making ~= nil then
        if making.id ~= want.id and making.phase ~= "find" then
            stop_making()
        else
            keep_making(dt) -- one already asked for has to arrive to be removed
        end
        return
    end
    if shop.preview ~= nil and not exists(shop.preview) then
        shop.preview = nil
    end
    if shop.preview ~= nil then
        if shop.shown ~= want.id then
            doom(shop.preview, model_of(shop.preview))
            shop.preview = nil
        elseif not shop.held and call("VEHICLE::CAN_ANCHOR_BOAT_HERE", "h->b", shop.preview) == true then
            call("VEHICLE::SET_BOAT_ANCHOR", "h,b->", shop.preview, true)
            shop.held = true
        end
        return
    end
    if #doomed > 0 or shop.rest > 0 or shop.no_show == want.id then
        return
    end
    make(want, berth.x, berth.y, berth.z, berth.h, function(h)
        stop_making()
        -- Not claimed: the delete known to work is for a vehicle no script has yet.
        shop.preview, shop.shown, shop.held = h, want.id, false
    end, function(why)
        log("no preview of " .. want.id .. ": " .. why)
        stop_making()
        shop.no_show = want.id
    end)
    making.wait = PREVIEW_WAIT
end

local screen = {}

local function choose(at)
    local n = #shop.boats
    shop.at = (at - 1) % n + 1
    shop.rest = SWITCH_WAIT
    shop.no_show = nil
    shop.want_length = length_of(shop.boats[shop.at].model)
end

local function read_balances()
    for i, p in ipairs(PAY) do
        shop.money[i] = balance(p.bucket)
    end
end

-- The owner's choices, on the same screen.
local OWNER = { { name = "Return boat to harbour" }, { name = "Sell boat" }, { name = "Leave" } }

local function return_boat()
    if boat ~= nil and vehicle_of(player_ped() or NO_ENTITY) == boat then
        return "You're in it"
    end
    to_berth(berth)
    store_if_changed(true)
    failures = 0
    if exists(boat) then
        move_boat(boat, berth.x, berth.y, berth.z + 0.5, berth.h)
        anchored = false
    else
        boat_wait = 0
    end
    log("boat returned to the berth")
    return "Your boat is at its berth"
end

-- Sells the boat. What was paid, or nil when it stays yours.
local function sell_boat()
    local was, money = owned, worth(owned)
    owned = nil
    if not store() then
        owned = was
        return nil
    end
    written = encode(nil)
    remove_boat(false)
    if money > 0 and not refund(BUCKME, money) then
        money = 0
    end
    log("boat sold for $" .. money)
    return money
end

-- One tick with the owner's choices. False closes it.
local function update_owner()
    local pressed = UI.input.pressed
    if shop.confirm then
        if pressed("back") then
            shop.confirm = false
        elseif pressed("accept") then
            shop.parted = sell_boat()
            if shop.parted ~= nil then
                return false
            end
            shop.confirm = false
            shop.note = "The sale couldn't be saved. It's still yours"
        end
    elseif pressed("back") then
        return false
    elseif pressed("up") or pressed("down") then
        shop.note = nil
        shop.at = (shop.at - 1 + (pressed("down") and 1 or -1)) % #OWNER + 1
    elseif pressed("accept") then
        if shop.at == 1 then
            shop.note = return_boat()
        elseif shop.at == 2 then
            shop.note = nil
            shop.confirm = true
        else
            return false
        end
    end
    return true
end

-- One tick of the shop. False closes it.
function screen.update(_, dt)
    if shop == nil or shop.quit then
        return false
    end
    shop.time = shop.time + dt
    if shop.owner then
        if not update_owner() then
            return false
        end
        update_camera(dt)
        return true
    end
    local pressed = UI.input.pressed
    local spec = shop.boats[shop.at]
    if shop.confirm then
        if pressed("back") then
            shop.confirm = false
        elseif pressed("accept") then
            local ok, why = buy(spec, PAY[shop.pay])
            if ok then
                shop.bought = spec
                return false
            end
            shop.confirm = false
            shop.note = why
            log(why)
            read_balances()
        end
    elseif pressed("back") then
        return false
    elseif pressed("up") then
        shop.note = nil
        choose(shop.at - 1)
    elseif pressed("down") then
        shop.note = nil
        choose(shop.at + 1)
    elseif pressed("left") or pressed("right") or pressed("tab_left") or pressed("tab_right") then
        shop.note = nil
        shop.pay = 3 - shop.pay
        last_pay = shop.pay
    elseif pressed("accept") then
        local has = shop.money[shop.pay]
        if shop.no_show == spec.id then
            shop.note = "This one can't be delivered"
        elseif has == nil or has < price_of(spec) then
            shop.note = "Not enough money in " .. PAY[shop.pay].name
        else
            shop.note = nil
            shop.confirm = true
        end
    end
    update_preview(dt)
    update_camera(dt)
    return true
end

local WHITE = { 249, 249, 249, 1 }
local GREY = { 190, 190, 198, 0.75 }
local INK = { 32, 32, 44, 1 }
local PINK = { 253, 138, 180, 1 }
local LEFT, ROW_W, ROW_H, LIST_END = 44, 500, 46, 930
local ROWS = 8

-- Words with their capitals' top at y, `cap` units tall.
local function words(text, x, y, cap, face, color, align)
    UI.text(text, x, y, { size = UI.draw.cap_size(cap, face), face = face, color = color, align = align, capline = true })
end

function screen.draw(_, on_top)
    if shop == nil then
        return
    end
    local draw, right = UI.draw, UI.width() - LEFT
    local spec = shop.owner or shop.boats[shop.at]
    draw.shape("fade_right", 0, 0, 820, UI.height(), { 10, 10, 18, 0.7 })
    words("BOAT DEALER /", LEFT, 36, 22, "condensed", GREY)
    words(string.upper(spec.name), LEFT, 72, 34, "condensed", WHITE)

    for i, p in ipairs(PAY) do
        local color = i == shop.pay and WHITE or GREY
        local y = 36 + (i - 1) * 38
        words(string.upper(p.name), right, y, 18, "condensed", i == shop.pay and PINK or GREY, "right")
        words(money_text(shop.money[i]), right - 96, y - 2, 22, "condensed", color, "right")
    end

    -- up to ROWS of them, the chosen one kept in view
    local rows = math.min(ROWS, #shop.boats)
    local first = math.max(1, math.min(shop.at - math.floor(rows / 2), #shop.boats - rows + 1))
    local top = LIST_END - rows * ROW_H
    words(shop.at .. " / " .. #shop.boats, LEFT, top - 30, 15, "plain", GREY)
    for i = first, first + rows - 1 do
        local b = shop.boats[i]
        local y = top + (i - first) * ROW_H
        local color = WHITE
        if i == shop.at then
            UI.parts.highlight(LEFT, y, ROW_W, ROW_H)
            color = INK
        else
            draw.rect(LEFT, y + ROW_H - 1, ROW_W, 1, { 255, 255, 255, 0.15 })
        end
        words(b.name, LEFT + 16, y + 15, 16, "plain", color)
        if not shop.owner then
            words(money_text(price_of(b)), LEFT + ROW_W - 16, y + 15, 16, "bold", i == shop.at and WHITE or color, "right")
        end
    end

    local line = "Pay with " .. PAY[shop.pay].name
    local color = WHITE
    if shop.owner then
        line = shop.note or "Yours"
        if shop.confirm then
            local money = worth(owned)
            line, color = "Sell it for " .. money_text(money) .. "? Paid to BuckMe", PINK
            if money == 0 then
                line = "Get rid of it for good? It isn't worth anything"
            end
        end
    elseif shop.confirm then
        line = "Buy for " .. money_text(price_of(spec)) .. " with " .. PAY[shop.pay].name .. "?"
        color = PINK
    elseif shop.note ~= nil then
        line, color = shop.note, PINK
    elseif shop.no_show == spec.id then
        line = "This one isn't available"
    end
    words(line, LEFT, LIST_END + 22, 17, "plain", color)
    if on_top then
        if shop.confirm then
            UI.hints({ { "accept", "Confirm" }, { "back", "Cancel" } })
        elseif shop.owner then
            UI.hints({ { "accept", "Select" }, { "back", "Back" } })
        else
            UI.hints({ { "accept", "Buy" }, { "tab_right", "Payment" }, { "back", "Back" } })
        end
    end
end

-- However the shop closes, the player gets the game back.
function screen._closed()
    if shop == nil then
        return
    end
    if shop.owner then
        -- the owned boat's own making goes on
    elseif making ~= nil and making.phase == "find" then
        -- Already asked for, so it will turn up: yours if you bought it, else it goes.
        local model = making.model
        if shop.bought ~= nil and making.id == shop.bought.id then
            making.done, making.fail = adopt, making_failed
        else
            making.done = function(h)
                stop_making()
                doom(h, model)
            end
            making.fail = stop_making
        end
    else
        stop_making()
    end
    if shop.preview ~= nil then
        doom(shop.preview, model_of(shop.preview))
    end
    drop_camera()
    call(SET_HUD_ENABLED, "b->", true)
    local ped = player_ped()
    if ped ~= nil then
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ped, false)
    end
    local bought, pay, parted = shop.bought, PAY[shop.pay], shop.parted
    shop = nil
    if parted ~= nil then
        tell("Boat Dealer", parted > 0 and "Boat sold. " .. money_text(parted) .. " is in BuckMe." or "Your boat is gone. You can buy another.")
    end
    if bought ~= nil then
        tell("Boat Dealer", bought.name .. " bought with " .. pay.name .. ". Save your game to keep it.")
    end
end

-- Opens the shop, or with `owner` (a boat of BOATS) the choices for that one.
local function open_shop(owner)
    local ped = player_ped()
    if ped == nil then
        return
    end
    shop = { owner = owner, at = 1, pay = last_pay, money = {}, time = 0, rest = 0, length = 9, want_length = 9 }
    if owner ~= nil then
        shop.boats = OWNER
        shop.want_length = length_of(owner.model)
    else
        shop.boats = {}
        for _, b in ipairs(BOATS) do
            if not b.unsold then
                shop.boats[#shop.boats + 1] = b
            end
        end
        choose(1)
        shop.rest = 0
    end
    shop.length = shop.want_length
    read_balances()
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ped, true)
    call(SET_HUD_ENABLED, "b->", false)
    UI.focus(screen)
    log(owner ~= nil and "owner's choices open" or "shop open")
end

local function shop_menu()
    if berth == nil then
        tell("Boat Dealer", "No berth yet. Face open water at the dock's edge and press Ctrl+F7.")
        return
    end
    if save_gen == nil then
        tell("Boat Dealer", "Your save can't be read yet. Try again in a moment.")
        return
    end
    if owned ~= nil then
        open_shop(boat_by_id(owned.id))
        return
    end
    open_shop()
end

-- ---------------------------------------------------------------------------
-- The seller
-- ---------------------------------------------------------------------------

local cast = NpcDirector.Director.new()
local seller = nil
local seller_asked = false
local seller_tries = 0
local prompt = nil
local prompt_on = nil -- the seller the prompt is on, or nil for the spot itself

local function drop_prompt()
    if prompt ~= nil then
        Prompt.remove(prompt)
        prompt = nil
        prompt_on = nil
    end
end

local function drop_seller()
    drop_prompt()
    cast:cleanup("delete")
    seller = nil
    seller_asked = false
    seller_tries = 0
end

local function ask_for_seller()
    seller_asked = true
    seller_tries = seller_tries + 1
    cast:spawn_async({
        model = SELLER_MODELS[math.min(seller_tries, #SELLER_MODELS)],
        x = seller_at.x, y = seller_at.y, z = seller_at.z, heading = seller_at.h,
        invincible = true, block_non_temp_events = true,
        timeout_ms = 8000,
    }, function(ped, why)
        seller_asked = false
        seller = ped
        if ped == nil then
            log("no seller: " .. tostring(why))
        else
            log("seller is here")
        end
    end)
end

local function update_seller(dt, px, py, pz, busy)
    cast:tick(dt)
    local near = nearest_shop(px, py)
    if near ~= at_shop and shop == nil then
        drop_seller()
        use_shop(near)
    end
    if at_shop == nil then
        return
    end
    local d = dist(px, py, seller_at.x, seller_at.y)
    if d > SELLER_FAR or busy then
        if seller ~= nil or seller_asked or seller_tries > 0 then
            drop_seller()
        end
        drop_prompt()
        return
    end
    if seller ~= nil and not exists(seller) then
        seller = nil
        drop_prompt()
    end
    if seller == nil and not seller_asked and d < SELLER_NEAR and seller_tries < #SELLER_MODELS then
        ask_for_seller()
    end
    if shop ~= nil then
        drop_prompt()
        return
    end
    -- Without a seller the prompt is on the spot, so the shop still works.
    if prompt ~= nil and (prompt_on ~= seller or not Prompt.exists(prompt) or d > PROMPT_NEAR) then
        drop_prompt()
    end
    if prompt == nil and d < PROMPT_NEAR and math.abs(pz - seller_at.z) < 6 then
        local why
        if seller ~= nil then
            prompt, why = Prompt.on(seller, "Browse boats", 0, 0, 0.3)
        else
            prompt, why = Prompt.at(seller_at.x, seller_at.y, seller_at.z + 0.3, "Browse boats")
        end
        prompt_on = seller
        if prompt == nil then
            log("no prompt: " .. tostring(why))
        end
    end
end

-- ---------------------------------------------------------------------------
-- Keys
-- ---------------------------------------------------------------------------

local function set_seller(ped)
    local x, y, z = coords_of(ped)
    local h = call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    if x == nil or type(h) ~= "number" then
        return
    end
    drop_seller()
    local p, d = nearest_shop(x, y)
    local place = { x = x, y = y, z = z, h = h }
    local said = "Seller moved here. Step aside."
    if p ~= nil and d < MOVE_NEAR then
        p.seller = place
        if shop_blips[p] ~= nil then
            GameUI.remove_blip(shop_blips[p])
            shop_blips[p] = nil
        end
    else
        p = { seller = place }
        shops[#shops + 1] = p
        said = "Boat shop " .. #shops .. " opened. Now face the water and press Ctrl+F7 for its berth."
    end
    use_shop(p)
    keep_shops()
    blip_wait = 0
    tell("Boat shop", said)
end

local closing, closing_at = nil, 0

local function remove_shop(ped)
    local x, y = coords_of(ped)
    if x == nil then
        return
    end
    local p, d = nearest_shop(x, y)
    if p == nil or d > MOVE_NEAR then
        tell("Boat shop", "No boat shop here. Stand by its seller.")
        return
    end
    local now = vise.time.clock()
    if closing ~= p or now - closing_at > 6 then
        closing, closing_at = p, now
        tell("Boat shop", "Press Ctrl+F5 again to remove this shop.")
        return
    end
    closing = nil
    drop_seller()
    if shop_blips[p] ~= nil then
        GameUI.remove_blip(shop_blips[p])
        shop_blips[p] = nil
    end
    local left = {}
    for _, q in ipairs(shops) do
        if q ~= p then
            left[#left + 1] = q
        end
    end
    shops = left
    use_shop((nearest_shop(x, y)))
    keep_shops()
    tell("Boat shop", "Shop removed. " .. #shops .. " left.")
end

local function set_berth(ped)
    local veh = vehicle_of(ped)
    local from = veh or ped
    local x, y, z = coords_of(from)
    local h = call("ENTITY::GET_ENTITY_HEADING", "h->f32", from)
    if x == nil or type(h) ~= "number" then
        return
    end
    if veh == nil then
        -- Headings are radians: 0 faces +Y, pi/2 faces -X.
        x = x - math.sin(h) * BERTH_AHEAD
        y = y + math.cos(h) * BERTH_AHEAD
    end
    local wz = water_z(x, y, z)
    if wz == nil then
        tell("Boat Dealer", "No water there. Stand at the edge and face the water.")
        return
    end
    local p, d = nearest_shop(x, y)
    if p == nil or d > BERTH_NEAR then
        tell("Boat shop", "No seller near here. Make the shop first with Ctrl+F6.")
        return
    end
    local old = p.berth
    p.berth = { x = x, y = y, z = wz, h = h }
    use_shop(p)
    keep_shops()
    failures = 0
    boat_wait = 0
    -- a boat kept at the old place and not in the water yet goes along
    if owned ~= nil and owned.docked and boat == nil
        and (old == nil or dist(owned.x, owned.y, old.x, old.y) < HARBOUR_RADIUS) and dist(owned.x, owned.y, x, y) < BERTH_NEAR then
        stop_making()
        to_berth(p.berth)
        store_if_changed(true)
    end
    tell("Boat shop", "Berth set. This shop is ready.")
end

local function report()
    local ped = player_ped()
    local veh = ped ~= nil and vehicle_of(ped) or nil
    if veh ~= nil then
        -- to find out which boat this is
        local model = model_of(veh)
        local name = "not one of the mod's"
        for _, b in ipairs(BOATS) do
            if same_model(b.model, model) then
                name = b.name .. " (" .. b.id .. ")"
            end
        end
        tell("This vehicle", name .. ", model " .. tostring(model))
        return
    end
    local what = "no boat"
    if owned ~= nil then
        what = owned.id .. (owned.docked and " docked" or " out")
            .. string.format(" at %.0f, %.0f", owned.x, owned.y)
            .. (boat ~= nil and ", in the world" or "")
            .. (anchored and ", anchored" or "")
    end
    local ready = 0
    for _, p in ipairs(shops) do
        if p.berth ~= nil then
            ready = ready + 1
        end
    end
    tell("Boat Dealer", what .. "; " .. #shops .. " shops, " .. ready .. " with a berth"
        .. (helper and "; helper ok" or "; NO helper")
        .. (save_gen ~= nil and "; save ok" or "; save NOT ready " .. save_note))
end

-- ---------------------------------------------------------------------------
-- The tick
-- ---------------------------------------------------------------------------

-- A story save was loaded: its record replaces ours.
local function watch_save()
    local ok, gen, payload, note = pcall(vise.gameui.save_get, SAVE_NAME)
    if not ok or type(gen) ~= "number" then
        save_gen = nil
        save_note = tostring(ok and payload or gen)
        return
    end
    if note == "not_read" then
        -- The save may hold a boat we can't see: sell nothing over it.
        save_gen = nil
        save_note = "not_read"
        return
    end
    save_gen = gen
    if gen == loaded_gen then
        return -- the same save, perhaps readable again after a gap
    end
    loaded_gen = gen
    if shop ~= nil then
        shop.quit = true
    end
    remove_boat(false)
    drop_blips()
    owned = decode(payload)
    written = encode(owned)
    failures = 0
    boat_wait = 3
    blip_wait = 0
    log("save " .. gen .. ": " .. written)
end

local slow = 0
local hello_wait = 0

local function tick(dt)
    if not vise.native.available() then
        return
    end
    GameUI.update()
    UI.tick(dt)

    local ped = player_ped()
    if ped == nil then
        return
    end

    -- Asked every tick, Ctrl or not: a key VISE last saw down gives no new press.
    if shop == nil and vise.input.is_down(VK_CONTROL) then
        if vise.input.just_pressed("F6") then
            set_seller(ped)
        elseif vise.input.just_pressed("F7") then
            set_berth(ped)
        elseif vise.input.just_pressed("F8") then
            report()
        elseif vise.input.just_pressed("F5") then
            remove_shop(ped)
        elseif vise.input.just_pressed("F10") then
            next_icon()
        end
    end

    if shop == nil and prompt ~= nil and Prompt.pressed(prompt) then
        drop_prompt()
        shop_menu()
    end

    -- The rest does not need every frame.
    slow = slow + dt
    if slow < 0.2 then
        return
    end
    local step = slow
    slow = 0

    hello_wait = hello_wait - step
    if not helper and hello_wait <= 0 then
        hello_wait = 5
        vise.events.emit("boat_dealer:hello")
        if helper then
            log("helper found")
        end
    end
    watch_save()
    local px, py, pz = coords_of(ped)
    if px == nil then
        return
    end
    local busy = on_mission()
    if shop ~= nil and (busy or call("ENTITY::IS_ENTITY_DEAD", "h->b", ped) == true) then
        shop.quit = true
    end
    update_doomed(step)
    update_seller(step, px, py, pz, busy)
    if shop == nil or shop.owner then
        update_boat(step, ped, px, py, busy)
    end
    update_blips(step, boat ~= nil and vehicle_of(ped) == boat)
end

vise.on_tick(tick)

vise.on_unload(function(reason)
    if reason == "shutdown" then
        return -- natives are gone by then
    end
    pcall(UI.close_all)
    pcall(drop_seller)
    -- Never delete the boat from under the player; the next version takes it on.
    local ped = player_ped()
    if ped == nil or boat == nil or vehicle_of(ped) ~= boat then
        pcall(remove_boat, false)
    else
        pcall(store_if_changed, true)
    end
    -- No later tick to try again in: every way now.
    for _, d in ipairs(doomed) do
        for _, way in ipairs(WAYS) do
            if exists(d.h) then
                pcall(way[2], d.h)
            end
        end
    end
    pcall(GameUI.close_all)
end)

log("loaded; " .. #shops .. " shops; Ctrl+F6 new shop, Ctrl+F7 berth, Ctrl+F5 remove, Ctrl+F8 status")
