SMODS.Back{
    key = "eusless",
    loc_vars = function (self, info_queue, card)
        return {
            vars = {
                SMODS.RunSelectPage.obj_table.minty_eusless_culling.config.base_ranks_removed
            }
        }
    end
}

if next(SMODS.find_mod("CardSleeves")) then
    CardSleeves.Sleeve{
        key = "eusless",
        atlas = "sleeves",
        pos = {x=4, y=1},
        loc_vars = function (self, info_queue, card)
            local key = self.key
            local amt = SMODS.RunSelectPage.obj_table.minty_eusless_culling.config.base_ranks_removed
            if self.get_current_deck_key() == "b_minty_eusless" then
                key = key.."_alt"
                amt = SMODS.RunSelectPage.obj_table.minty_eusless_culling.config.combo_ranks_removed - amt
            end

            return {
                key = key,
                vars = {
                    amt
                }
            }
        end
    }
end

---@param rank SMODS.Rank
---@return number
local function get_num(rank)
    return rank.nominal + (rank.face_nominal or 0)
end

---@param a SMODS.Rank
---@param b SMODS.Rank
---@return boolean
local function compare_ranks(a,b)
    return get_num(a) < get_num(b)
end

SMODS.RunSelectPage{
    key = "eusless_culling",
    page = 3,
    automatic_preview = true,
    generate_pool = function (self)
        local pool = {}
        for k,v in pairs(SMODS.Ranks) do
            if (not v.in_pool) or v:in_pool{initial_deck = true} then
                pool[#pool+1] = v
            end
        end
        table.sort(pool, compare_ranks)

        return pool
    end,
    optional = function (self)
        self.pool = self:generate_pool()

        local choices = SMODS.RunSelect.Setup.choices
        return choices.deck_choice == "b_minty_eusless" or choices.casl_sleeve_choice == "sleeve_minty_eusless"
    end,
    config = {
        base_ranks_removed = 2,
        combo_ranks_removed = 5
    },
    selected_text = function (self, selection)
        return localize("k_minty_selections")
    end,
    quick_start_text = function (self, choice)
        do return end --The game doesn't understand that it's looking at ranks, not centers, so this doesn't load properly...

        local ranks = {}
        for k in pairs(choice) do
            ranks[#ranks+1] = SMODS.Ranks[k]
        end
        table.sort(ranks, compare_ranks)

        local string = ""
        for i,v in ipairs(ranks) do
            if string ~= "" then string = string..", " end
            string = string..localize(v.key, "ranks")
        end

        return string ~= "" and string or localize("k_none")
    end,
    selection_limit = function (self)
        local choices = SMODS.RunSelect.Setup.choices
        if choices.deck_choice == "b_minty_eusless" and choices.casl_sleeve_choice == "sleeve_minty_eusless" then
            return self.config.combo_ranks_removed
        else
            return self.config.base_ranks_removed
        end
    end,
    create_selection_card = function (self, key, index, area)
        if key == "c_base" then key = self.pool[#index] end

        local card = SMODS.create_card{
            set = "Base",
            rank = key,
            suit = "Spades",
            no_edition = true,
            skip_materialize = true,
        }

        for k,v in pairs(SMODS.Stickers) do
            if card.ability[k] then card:remove_sticker(k) end
        end

        return card
    end,
    choose_random = function (self)
        SMODS.RunSelect.Setup.choices[self.key] = {}
        local choices = SMODS.RunSelect.Setup.choices[self.key]

        local ranks = self:generate_pool()

        for i=1,self:selection_limit() do
            local rank = table.remove(ranks, math.random(#ranks))
            self:handle_choice(rank, false)
        end
    end,
    handle_choice = function (self, choice, remove)
        --clone of the default function with `card.config.center.key` replaced with `card.base.value`
        SMODS.RunSelect.Setup.choices[self.key] = SMODS.RunSelect.Setup.choices[self.key] or {}
        
        local selection_limit = SMODS.RunSelect.Functions.get_selection_limit(self)

        if not remove then
            if self.double_click_advance then
                if (selection_limit > 1 and SMODS.RunSelect.Setup.choices[self.key][choice.base.value]) or SMODS.RunSelect.Setup.choices[self.key] == choice.base.value then
                    return SMODS.RunSelect.Functions.double_click_advance(self)
                end
            end
            if selection_limit > 1 then
                if SMODS.table_size(SMODS.RunSelect.Setup.choices[self.key]) < selection_limit and not SMODS.RunSelect.Setup.choices[self.key][choice.base.value] then
                    SMODS.RunSelect.Setup.choices[self.key][choice.base.value] = true
                else
                    if choice.juice_up then choice:juice_up() end
                    return
                end
            else
                SMODS.RunSelect.Setup.choices[self.key] = choice.base.value
            end
            if SMODS.RunSelect.Internals.preview_area then SMODS.RunSelect.Functions.populate_preview_ui(self.key, choice.base.value, self.silent) end
        elseif not self.no_remove then
            if selection_limit == 1 then
                SMODS.RunSelect.Setup.choices[self.key] = nil
            else
                SMODS.RunSelect.Setup.choices[self.key][choice.base.value] = nil
            end
            if SMODS.RunSelect.Internals.preview_area then SMODS.RunSelect.Functions.populate_preview_ui(self.key, choice, self.silent, true) end
        end
    end,
    start_run = function(self, choice)
        local to_destroy = {}
        local deck = {}

        for i,v in ipairs(G.playing_cards) do
            deck[v] = true
        end
        for i,v in ipairs(G.playing_cards) do
            if choice[v.base.value] and deck[v] then
                deck[v] = false
                to_destroy[#to_destroy+1] = v
            end
        end

        G.GAME.starting_deck_size = G.GAME.starting_deck_size - #to_destroy

        SMODS.destroy_cards(to_destroy, {immediate = true, bypass_eternal = true, silent = true, skip_calc = true})
    end
}