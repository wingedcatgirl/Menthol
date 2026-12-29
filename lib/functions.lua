---Debug messages
---@param message string Message to send
---@param level? string 
---|"'FATAL'" # Something has gone horribly wrong and crashes are likely
---|"'ERROR'" # Something has gone horribly wrong, but crashes aren't likely (yet)
---|"'WARN '" # Something has gone wrong, but the program can handle it (e.g. call to a deprecated function)
---|"'INFO '" # Information even a casual player might want if they added DebugPlus
---|"'DEBUG'" # Debugging info most people don't need (default value)
---|"'TRACE'" # Potential debugging info even we don't (yet) need
function MINTY.say(message, level)
    message = message or "???"
    level = level or "DEBUG"
    while #level < 5 do
        level = level .. " "
    end
    if level == "TRACE" and not (MINTY.config.dev_mode and not MINTY.config.suppress_trace) then
        return
    end
    sendMessageToConsole(level, "Menthol", message)
end

---Checks whether a card is in the collection (as opposed to e.g. the hand or Jokers tray)
---@param card table Card to check
---@return boolean
MINTY.in_collection = function(card)
    return card.area and card.area.config.collection
end

---Enables Bunco's exotics and anything that relies on them
MINTY.enable_exotics = function()
    if G.GAME then G.GAME.Exotic = true end
    MINTY.say("Enabled Bunco's exotic system, for some reason", "TRACE")
end

---Disables Bunco's exotics and anything that relies on them. I don't remember why I wanted these 👍️
MINTY.disable_exotics = function()
    if G.GAME then G.GAME.Exotic = false end
    MINTY.say("Disabled Bunco's exotic system, for some reason", "TRACE")
end

---Checks if Bunco's exotics are enabled
MINTY.exotic_in_pool = function()
    return G.GAME and G.GAME.Exotic
end

---Enables 3 suit and accessories
MINTY.enable_threeSuit = function()
    if not G.GAME then
        MINTY.say("Attempted to enable 3 suit, but there is no game.", "DEBUG")
        return
    end
    G.GAME.threeSuitEnabled = true
    if G.GAME.Exotic then
        MINTY.say("Attempted to enable 3 suit, but Exotic suits are already enabled.", "TRACE")
    else
        MINTY.say("Enabled 3 suit.", "TRACE")
    end
end

---Disables 3 suit and accessories
MINTY.disable_threeSuit = function()
    if not G.GAME then
        MINTY.say("Attempted to disable 3 suit, but there is no game.", "DEBUG")
        return
    end
    G.GAME.threeSuitEnabled = false
    if G.GAME.Exotic then
        MINTY.say("Attempted to disable 3 suit, but Exotic suits are still enabled.", "TRACE")
    else
        MINTY.say("Disabled 3 suit.", "TRACE")
    end
end

---Checks whether 3s and 3 accessories should spawn; a Spectrum has been played or 3s or Exotics have been force-enabled
---@param fallback? boolean Forces true if Spectrum Framework is not active; default false
---@return boolean
MINTY.threeSuit_in_pool = function(fallback)
    if G.GAME.starting_params.start_with_3s then return true end

    local threelock = G.GAME.starting_params.minty_three_lock or MINTY.config.three_lock.current_option

    if threelock == 3 then
        return false
    elseif threelock == 1 then
        return true
    end
    local spectrum = false

    if SPECF then
        spectrum = SPECF.spectrum_played()
    else
        if fallback then return true end
    end
    return G.GAME and (spectrum or G.GAME.threeSuitEnabled or G.GAME.Exotic)
end

---Checks how many times a card counts as a 3
---@param bypass_debuff boolean?
---@return integer|boolean --Number of times the card counts as a 3, or `false` if it doesn't count as a 3 (0 is truthy in lua...)
function Card:is_3(bypass_debuff)
    local count = 0
    if self.debuff and not bypass_debuff then return false end
    if SMODS.has_any_suit(self) or self.base.suit == 'minty_3s' or (next(find_joker("Treat-o-Vision")) and self.base.suit == G.GAME.treatovision_suit) then
        count = count + 1
    end
    if self:get_id() == 3 then
        count = count + 1
    end
    --[[if self.ability.name == "fuzzy enhancement" then
            count = count + 3
        end]]
    --[[if (has kity seal) then
            count = count + 3
        end]]

    local gems = SMODS.find_mod("Gemstone")[1]

    if gems and gems.can_load then
        if self.ability.gemslot_catseye then
            count = count + 2
        end
    end
    --[[if (is feline edition) then
            count = count * 2
        end]]

    local aikoshen = SMODS.find_mod("aikoyorisshenanigans")[1]

    if aikoshen and aikoshen.can_load then
        if self.get_letter_with_pretend and self:get_letter_with_pretend() == "3" then count = count + 1 end     --Completely useless bc math deck ignores 98% of mechanics, but funny
    end

    if count == 0 then return false else return count end
end

function Card:is_kity()
    if self.ability.minty_cat_ears then return true end
    if self.has_attribute then return self:has_attribute("kity") end

    local minty_kity = self.config.center.pools and self.config.center.pools.kity
    local yahicat = self.config.center.pools and self.config.center.pools.Cat
    local valkitty
    if next(SMODS.find_mod("vallkarri")) and self.is_kitty then
        valkitty = self:is_kitty()
    end
    return minty_kity or valkitty or yahicat
end

MINTY.getSpecKey = (SPECF and SPECF.getSpecKey) or function(HandName)
    MINTY.say("Using Minty's function for this")
    if not G.GAME then return "ERROR: Hands don't exist yet!" end
    HandName = HandName or "Spectrum"
    local lowest_key = nil
    local lowest_order = math.huge
    local escaped_name = HandName:gsub("([^%w])", "%%%1") -- escape magic chars

    local suffix_pattern = "_" .. escaped_name .. "$"

    for key, hand in pairs(G.GAME.hands) do
        if key:match(suffix_pattern) and type(hand.order) == "number" then
            if hand.order < lowest_order then
                lowest_order = hand.order
                lowest_key = key
            end
        end
    end

    if lowest_key == nil then return "ERROR: No spectrum mod loaded!" else return lowest_key end
end

---Adds to a global count when lucky cards hit; currently disabled because I can't figure out how to distinguish "unnatural" hits
---@param mod integer
MINTY.luckyCount = function(mod)
    mod = mod or 1
    G.GAME.total_lucky_count = G.GAME.total_lucky_count and (G.GAME.total_lucky_count + mod) or mod
    MINTY.say("Lucky counted", "TRACE")
    --[[if G and G.GAME and not G.GAME.unnatural_lucky then
        G.GAME.natural_lucky_count = G.GAME.natural_lucky_count and (G.GAME.natural_lucky_count + mod) or mod
        MINTY.say("Natural lucky counted", "DEBUG")
    end--]]
end

---Testing function cause I keep forgetting how pairs and ipairs work, don't worry about it
MINTY.centercount = function(args)
    args = args or {}
    local mod = args.mod or "Menthol"
    local modprefix = SMODS.Mods[mod].prefix .. "_"
    local itemprefix = args.itemprefix or "sleeve_"
    local count = 0
    for k, v in pairs(G.P_CENTERS) do
        if string.find(k, itemprefix .. modprefix) then
            count = count + 1
            MINTY.say(k)
        end
    end
    MINTY.say(tostring(count))
end

---@param current_sleeve? string Pass a sleeve key to check if it already got unlocked
---@param debug? boolean Print debugging strings
---@return string result Key of the stake that will unlock next sleeve, or that already did unlock `current_sleeve` if applicable
---@return integer count Count (order) of the same stake as `result`
MINTY.sleeveunlockcheck = function(current_sleeve, debug)
    G.PROFILES[G.SETTINGS.profile].mintysleeves = G.PROFILES[G.SETTINGS.profile].mintysleeves or {}

    local sleeves = {}
    for k, _ in pairs(G.P_CENTERS) do
        if string.find(k, "sleeve_minty_") then
            table.insert(sleeves, k)
        end
    end
    local count = 1
    for _, sleeve in ipairs(sleeves) do
        if G.P_CENTERS[sleeve] and G.P_CENTERS[sleeve].unlocked == true then
            count = count + 1
        end
    end

    local stakes = {
        "stake_minty_scarlet",
        "stake_minty_irrigo",
        "stake_minty_void",
        "stake_minty_sky",
        "stake_minty_mint",
        "stake_minty_tungsten",
        "stake_minty_catcat",
    }

    local result = stakes[count] or "stake_minty_catcat"
    local index = G.P_STAKES[result].order

    G.PROFILES[G.SETTINGS.profile].mintysleeves.key, G.PROFILES[G.SETTINGS.profile].mintysleeves.result = result, index
    if G.PROFILES[G.SETTINGS.profile].mintysleeves[current_sleeve] then --put it in the settings?
        result = G.PROFILES[G.SETTINGS.profile].mintysleeves[current_sleeve]
    end

    G:save_settings()
    return result, index
end

MINTY.rocklist = function()
    MINTY.rocks = MINTY.rocks or {}
    MINTY.rockbag = {}
    for i,v in ipairs(MINTY.get_clean_attribute_pool("minty_rock_card")) do
        MINTY.rockbag[#MINTY.rockbag+1] = v
        MINTY.rocks[v] = true
    end

    for k, v in pairs(G.P_CENTERS) do
        if v.minty_rock and not (v.attributes and v.attributes.minty_rock_card) then
            MINTY.say("Rock enhancement "..localize{type="Enhancement", key = k}.." from mod "..v.original_mod.display_name.." needs to be updated to attribute system! Legacy method will be removed in 1.2", "WARN ")
            MINTY.rockbag[#MINTY.rockbag+1] = v
            MINTY.rocks[v] = true
            SMODS.add_attribute("minty_rock_card", {v.key})
        end
    end
end

---Takes a table in the form `{A, B, C}` and converts it to a map in the form `{A=true, B=true, C=true}`.
---@param t any[]
---@return table<any, true>
MINTY.bag_to_map = function(t)
    local ret = {}
    for _,v in ipairs(t) do
        ret[v] = true
    end
    return ret
end

---Takes a map in the form `{A=true, B=true, C=true}` and converts it to a table in the form `{A, B, C}`.
---@param t table<any, true>
---@return any[]
MINTY.map_to_bag = function (t)
    local ret = {}
    for k in pairs(t) do
        ret[#ret+1] = k
    end
    return ret
end

---Converts a map of enhancements into an info-queue tip
---@param table table<string, true> A map (list of `key = true`) of the relevant enhancements
---@param name string The name of the enhancement list
---@return table
function MINTY.enhancement_list(table, name)
    local key = 'minty_' .. name .. '_enhancements'
    local text = {}
    local text_parsed = {}

    for k, _ in pairs(table) do
        if G.P_CENTERS[k] then
            text[#text + 1] = localize { type = 'name_text', set = 'Enhanced', key = k }
        end
    end

    for _, v in ipairs(text) do
        text_parsed[#text_parsed + 1] = loc_parse_string(v)
    end

    G.localization.descriptions.Other[key] = G.localization.descriptions.Other[key] or {}
    G.localization.descriptions.Other[key].text = text
    G.localization.descriptions.Other[key].text_parsed = text_parsed

    return {
        set = 'Other',
        key = key,
    }
end

---Because I don't know if this is intentional.
---@param attribute string
---@return string[]
function MINTY.get_clean_attribute_pool(attribute)
    local keys = SMODS.get_attribute_pool(attribute)
    local ret = {}
    for i,v in ipairs(keys) do
        if G.P_CENTERS[v] then
            ret[#ret+1] = v
        end
    end

    return ret
end

---... from target areas, excluding self
---@param card Card|table The object that's looking at highlighted things (it won't see itself)
---@param areas string[] List of keys of `CardArea`s in `G`
---@return table cards List of highlighted cards
function MINTY.get_all_highlighted(card, areas)
    local cards = {}

    for _, area in ipairs(areas) do
        for _, v in ipairs(G[area].highlighted or {}) do
            if v ~= card then cards[#cards + 1] = v end
        end
    end

    return cards
end

---Do the tarot flip thing to all of G.hand.highlighted
---@param card Card
---@param args table|{rank:string?, suit:string?, enh:string?, edi:string?, random_ranks:table?, random_suits:table?, random_enhs:table?, random_edis:table?, seed:string?, sound:string?} Keys of the appropriate target modifications. `random_` tables are lists of same keys to pick one at random, in which case you need `seed` to seed the seed. Note: To clear an edition, pass the string "base", "none", "false", or "remove" as the edition key.
MINTY.tarotflip = function(card, args)
    if not args then
        MINTY.say("hey you forgor to say anything when trying to change these cards", "ERROR")
        return
    end
    local rank = args.rank
    local ranks = args.random_ranks
    local suit = args.suit
    local suits = args.random_suits
    local enh = args.enh
    local enhs = args.random_enhs
    local edi = args.edi
    local edis = args.random_edis
    local seed = args.seed or "minty_tarotflip_seedless_probably_shouldn't_happen_tbh"
    local sound = args.sound
    if not (rank or ranks or suit or suits or enh or enhs or edi or edis) or (rank and ranks) or (suit and suits) or (enh and enhs) or (edi and edis) or ((ranks or suits or enhs or edis) and not args.seed) then
        MINTY.say("hey you didn't type the right arguments?", "ERROR")
        tprint(args or {})
    end

    if card then
        G.E_MANAGER:add_event(Event({
            trigger = 'after',
            delay = 0.4,
            func = function()
                play_sound('tarot1')
                card:juice_up(0.3, 0.5)
                return true
            end
        }))
    end

    if (rank or ranks or suit or suits or enh or enhs) then
        for i = 1, #G.hand.highlighted do
            local percent = 1.15 - (i - 0.999) / (#G.hand.highlighted - 0.998) * 0.3
            G.E_MANAGER:add_event(Event({
                trigger = 'after',
                delay = 0.15,
                func = function()
                    G.hand.highlighted[i]:flip()
                    play_sound('card1', percent)
                    G.hand.highlighted[i]:juice_up(0.3, 0.3)
                    return true
                end
            }))
        end
        delay(0.2)
        for i = 1, #G.hand.highlighted do
            G.E_MANAGER:add_event(Event({
                trigger = 'after',
                delay = 0.1,
                func = function()
                    if ranks then rank = pseudorandom_element(ranks, pseudoseed(seed)) end
                    if suits then suit = pseudorandom_element(suits, pseudoseed(seed)) end
                    if enhs then enh = SMODS.poll_enhancement({ options = enhs, key = seed, guaranteed = true }) end
                    if rank or suit then
                        assert(SMODS.change_base(G.hand.highlighted[i], suit, rank))
                    end
                    if enh then
                        G.hand.highlighted[i]:set_ability(G.P_CENTERS[enh])
                    end
                    return true
                end
            }))
        end
        for i = 1, #G.hand.highlighted do
            local percent = 0.85 + (i - 0.999) / (#G.hand.highlighted - 0.998) * 0.3
            G.E_MANAGER:add_event(Event({
                trigger = 'after',
                delay = 0.15,
                func = function()
                    G.hand.highlighted[i]:flip()
                    play_sound(sound or 'tarot2', percent, 0.6)
                    G.hand.highlighted[i]:juice_up(0.3, 0.3)
                    return true
                end
            }))
        end
    end

    if (edi or edis) then
        for i = 1, #G.hand.highlighted do
            G.E_MANAGER:add_event(Event({
                trigger = 'after',
                delay = 0.1,
                func = function()
                    if edis then edi = SMODS.poll_edition({ options = enhs, key = seed, guaranteed = true }) end
                    if edi then
                        if edi == "base" or edi == "none" or edi == "false" or edi == "remove" then edi = nil end
                        G.hand.highlighted[i]:set_edition(edi)
                        G.hand.highlighted[i]:juice_up(0.3, 0.3)
                    end
                    return true
                end
            }))
        end
    end

    G.E_MANAGER:add_event(Event({
        trigger = 'after',
        delay = 0.15,
        func = function()
            G.hand:unhighlight_all()
            return true
        end
    }))
    delay(0.5)
end

---Checks whether any of the specified rank exist in the player's entire deck
---@param rank string Key of the rank to find
---@return boolean
function MINTY.find_rank(rank)
    if not G.playing_cards then return true end
    for k, v in ipairs(G.playing_cards) do
        if v:get_id() == SMODS.Ranks[rank].id then
            return true
        end
    end
    return false
end

---Checks if you own an enhancement
---@param enh string Key of the enhancement
---@param quantum? boolean Include quantum enhancements (default false)
---@param count? boolean Return the number of found enhancements instead of a boolean
function MINTY.find_enhancement(enh, quantum, count)
    if not G.playing_cards then return count and 0 or true end
    local num = 0
    for k, v in ipairs(G.playing_cards) do
        if (v.config.center.key == enh) or quantum and SMODS.has_enhancement(v, enh) then
            num = num + 1
            if not count then return true end
        end
    end
    return count and num or num > 0
end

---Counts how many things in a given mod have been discovered
---@param mod? string ID of the mod to check for; Menthol by default
---@param set? string Type of thing to check for; Jokers by default
---@return integer
MINTY.discover_count = function(set, mod, debug)
    mod = (mod or "Menthol")
    if mod:lower() == "vanilla" then mod = "vanilla" end
    set = set or "Joker"
    local found = 0

    if debug then
        MINTY.say("Counting discovered items of set " .. set .. " from mod with id " .. mod)
    end

    for k, v in pairs(G.P_CENTERS) do
        if v.discovered then
            if ((mod == "all") or (mod == "vanilla" and not v.mod) or (v.mod and v.mod.id == mod))
                and ((v.set == set) or (set == "all")) then
                if debug then
                    MINTY.say("Discovered center found with key " .. k)
                end
                found = found + 1
            end
        end
    end

    if set:lower() == "blind" then
        for k, v in pairs(G.P_BLINDS) do
            if v.discovered then
                if ((mod == "all") or (mod == "vanilla" and not v.mod) or (v.mod and v.mod.id == mod)) then
                    if debug then
                        MINTY.say("Discovered blind found with key " .. k)
                    end
                    found = found + 1
                end
            end
        end
    end

    if set:lower() == "tag" then
        for k, v in pairs(G.P_TAGS) do
            if v.discovered then
                if ((mod == "all") or (mod == "vanilla" and not v.mod) or (v.mod and v.mod.id == mod)) then
                    if debug then
                        MINTY.say("Discovered tag found with key " .. k)
                    end
                    found = found + 1
                end
            end
        end
    end

    return found
end

---Faster than typing out all this crap :v
---Remember to return `true` to resolve the event!
---@param func function The function to queue
---@param args? table Other arguments
MINTY.event = function(func, args)
    args = args or {}
    args.func = args.func or func
    G.E_MANAGER:add_event(Event(args), args.queue, args.front)
end

function MINTY.select_card_from_deck(args)
    if not G.playing_cards then return nil end
    args = args or {}

    local valid_cards = {}

    for k, v in ipairs(G.playing_cards) do
        local valid = true
        valid = valid and not (args.must_be_ranked and SMODS.has_no_rank(v))
        valid = valid and not (args.must_be_suited and SMODS.has_no_suit(v))
        valid = valid and not (args.exclude_suit and v:is_suit(args.exclude_suit))
        if valid then
            valid_cards[#valid_cards + 1] = v
        end
    end
    if valid_cards[1] then
        return pseudorandom_element(valid_cards, pseudoseed((args.seed or "minty_select_random_card")))
    end
end

---Shuffles which suit is made equivalent to 3s by Treat-o-vision; pulls a random card with a non-3 suit from the deck and uses that.
function MINTY.reset_treat_card()
    G.GAME.treatovision_suit = 'Spades'
    local valid_treat_cards = {}
    for k, v in ipairs(G.playing_cards) do
        if not SMODS.has_no_suit(v) and v.base.suit ~= 'minty_3s' then
            valid_treat_cards[#valid_treat_cards + 1] = v
        end
    end
    if valid_treat_cards[1] then
        local treat_card = pseudorandom_element(valid_treat_cards, pseudoseed('treat' .. G.GAME.round_resets.ante))
        G.GAME.treatovision_suit = treat_card.base.suit
    end
    --sendDebugMessage('[Minty] Treat-o-vision suit reset to '..G.GAME.treatovision_suit)
end

---Can this cross-mod card appear
---@param mod_id string ID of the mod to check
---@param strict boolean? Set `true` for cards that need the other mod loaded to function
---@param dev_override boolean? Set `true` to allow dev mode to force this card into existence
---@return boolean
function MINTY.can_crossover(mod_id, strict, dev_override)
    if next(SMODS.find_mod(mod_id)) then return true end

    return not strict and ((dev_override and MINTY.config.dev_mode) or ((G.STAGE == G.STAGES.RUN and G.GAME.minty_crossover) or MINTY.config.include_crossover))
end

function SMODS.current_mod.reset_game_globals(init)
    G.GAME.languageEgg = G.GAME.languageEgg or {}
    local lang = G.SETTINGS.language
    local en = lang:lower():find("^en%W") or lang:lower():find("%Wen$")
    if en then lang = "en-us" end
    G.GAME.languageEgg[lang] = true

    if init then
        G.GAME.starting_params.minty_three_lock = MINTY.config.three_lock.current_option
        G.GAME.minty_no_dumb_shit = MINTY.config.no_dumbass_shit
        G.GAME.minty_crossover = MINTY.config.include_crossover
        G.GAME.modifiers.extra_vouchers = math.max(math.floor(#G.P_CENTER_POOLS.Voucher / 32) - 1,
            G.GAME.modifiers.extra_vouchers or 0)
    end

    G.GAME.minty_hyperfix = G.GAME.minty_hyperfix or { active = true, value = 0 }
    if G.GAME.minty_hyperfix.active and not init then
        G.GAME.minty_hyperfix.value = (G.GAME.minty_hyperfix.value or 0) + 1
    end

    MINTY.reset_treat_card()
end

SMODS.current_mod.set_debuff = function(card)
    if
        card.seal == "minty_cement"
        or SMODS.has_enhancement(card, "m_minty_marble")
        or (card.ability or {}).dekaja == G.GAME.round
    then
        return "prevent_debuff"
    end
end


SMODS.current_mod.calculate = function(self, context)
    if context.using_consumeable then
        local legmap = {
            c_soul = true,
            c_minty_wand = true
        }

        local key = context.consumeable.config and context.consumeable.config.center and
        context.consumeable.config.center.key or "nope"

        if legmap[key] then
            G.GAME.soul_or_wand_used = true
        end
    end

    if context.skip_blind then
        if context.skipped_blind == "bl_minty_absence" then
            discover_card(G.P_BLINDS.bl_minty_absence)
        end
    end

    if context.setting_blind and (G.GAME.minty_suit_focus_force_first_pack or 0) < 5 then
        G.GAME.minty_suit_focus_force_first_pack = 5
    end

    if context.setting_blind and G.GAME.minty_total_piracy_punishment then
        local final_chips = G.GAME.blind.chips * (1.03 ^ G.GAME.minty_total_piracy_punishment)
        G.GAME.blind.chips = final_chips
        G.GAME.blind.chip_text = number_format(G.GAME.blind.chips)
    end

    if (G.GAME.modifiers.minty_taxation and G.GAME.modifiers.minty_taxation ~= 0) and context.initial_scoring_step then
        return {
            mult = G.GAME.dollars * -G.GAME.modifiers.minty_taxation
        }
    end

    if context.minty_card_shaken and MINTY.dev then
        local succ,cardname = pcall(localize, {type = "name_text", set = context.other_card.config.center.set, key = context.other_card.config.center_key})

        if succ then print("Card shaken!", cardname) else print("localize crashed fsr :sob:", cardname) end
    end
end


MINTY.enhancecheck = function()
    MINTY.say("Building Inkbleed table...")
    MINTY.inkbleedtable = MINTY.inkbleedtable or {}
    for k, v in pairs(G.P_CENTERS) do
        if v.set == "Enhanced" then
            for kk, vv in pairs(G.P_CENTERS) do
                if vv.set == "Enhanced" then
                    if (localize { type = 'name_text', set = 'Enhanced', key = k } == localize { type = 'name_text', set = 'Enhanced', key = kk }) and (k ~= kk) then
                        local k1, k2 = v.key, vv.key
                        MINTY.inkbleedtable[k1] = MINTY.inkbleedtable[k1] or {}
                        MINTY.inkbleedtable[k1][k2] = true

                        MINTY.inkbleedtable[k2] = MINTY.inkbleedtable[k2] or {}
                        MINTY.inkbleedtable[k2][k1] = true
                    end
                end
            end
        end
    end
end

---Checks whether one stake is above another
---@param stake number|string Index or key of stake to evaluate
---@param target number|string Index or key of stake we're checking against
---@return boolean
MINTY.at_least_stake = function(stake, target)
    if not (stake and target) then return false end
    local stake_index, target_index, stake_key, target_key
    if type(stake) == "string" then
        stake_key = stake
        stake_index = SMODS.Stakes[stake].order
    end
    if type(stake) == "number" then
        stake_key = G.P_CENTER_POOLS.Stake[stake].key
        stake_index = stake
    end
    if type(target) == "string" then
        target_key = target
        target_index = SMODS.Stakes[target].order
    end
    if type(target) == "number" then
        target_key = G.P_CENTER_POOLS.Stake[target].key
        target_index = target
    end

    if stake_key == target_key then return true end

    local function get_all_applied_stakes(key, ret)
        ret = ret or {}
        for _, v in ipairs(SMODS.Stakes[key].applied_stakes) do
            ret[v] = true
            get_all_applied_stakes(v, ret)
        end
        return ret
    end

    local stakes = get_all_applied_stakes(stake_key)
    return stakes[target_key] == true --, stakes
end

MINTY.get_all_top_stakes = function()
    local stakes = {}
    for k, v in pairs(SMODS.Stakes) do
        if k ~= "stake_minty_barber" then
            if stakes[k] == nil then stakes[k] = true end
            for _, vv in ipairs(v.applied_stakes) do
                stakes[vv] = false
            end
        end
    end
    local ret = {}
    for k, v in pairs(stakes) do
        if v == true then
            ret[#ret + 1] = k
        end
    end

    return ret
end

MINTY.gradient_check = function()
    if not dp then return end
    loc_colour()
    for k, v in pairs(G.ARGS.LOC_COLOURS) do
        if v[1] and string.find(k, "menthol") then dp.handleLog(v, "INFO", k) end
    end
end

---Creates the main_end nodes to be returned in loc_vars
---@param key string
---@param vars? table Vars to be passed to the flavor text. Separate from the normal description.
---@return table? main_end
MINTY.flavorize = function(key, vars)
    if not MINTY.config.flavor_text then return nil end

    local flavor_data = G.localization.descriptions.Flavor[key]
    if not flavor_data then return nil end

    local text = { {
        n = G.UIT.R,
        config = { colour = G.C.CLEAR, align = "cm" },
        nodes = { { n = G.UIT.T, config = { text = " ", colour = G.C.CLEAR, scale = 0.256 } } }
    } }
    local flavor_nodes = { {
        n = G.UIT.C,
        config = { colour = G.C.CLEAR, align = "cm" },
        nodes = text
    } }

    for i, lines in ipairs(flavor_data.text_parsed) do
        local final_line = SMODS.localize_box(lines, {vars = vars})
        text[#text + 1] = {
            n = G.UIT.R,
            config = { colour = G.C.CLEAR, align = "cm" },
            nodes = final_line
        }
    end

    return flavor_nodes
end

SMODS.current_mod.process_loc_text = function()
    G.localization.descriptions.Enhanced.m_stone_alt = G.localization.descriptions.Enhanced.m_stone_alt or {}
    G.localization.descriptions.Enhanced.m_stone_alt.text = G.localization.descriptions.Enhanced.m_stone.text

    local default_applies_text = G.localization.descriptions.Stake.stake_red.text[#G.localization.descriptions.Stake.stake_red.text]

    for k,v in pairs(SMODS.Stakes) do
        if not v.original_mod then
            local stake_text = G.localization.descriptions.Stake[k].text
            --print(k, stake_text[#stake_text] == default_applies_text)
            if stake_text[#stake_text] == default_applies_text and v.applied_stakes[1] then
                --TODO is it not possible to localizify the new phrasing?
                --We tried but localization processing seems to happen before localization injection fsr.
                stake_text[#stake_text] = "{s:0.8}Applies "..localize{type = "name_text", set = "Stake", key = v.applied_stakes[1]}
                if v.applied_stakes[1] == "stake_white" then
                    stake_text[#stake_text] = stake_text[#stake_text].."... {s:0.4}technically..."
                end
                --print("Hit!", stake_text[#stake_text])
            end
        end
    end
end
