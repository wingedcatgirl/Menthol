SMODS.Joker {
    key = "voice",
    name = "A voice...",
    pronouns = "she_her",
    atlas = 'jokerdoodles2',
    pos = {
        x = 0,
        y = 0
    },
    soul_pos = {
        x = 1,
        y = 0
    },
    rarity = 1,
    cost = 7,
    unlocked = true,
    discovered = false,
    eternal_compat = true,
    perishable_compat = true,
    blueprint_compat = true,
    demicoloncompat = false,
    config = {
        extra = {
            mult = 5,
            unbound = "j_minty_voice_unbound"
        }
    },
    attributes = {
        "mult", "overrule_compat"
    },
    loc_vars = function(self, info_queue, card)
        local key = self.key
        local flavor_key = key
        if next(SMODS.find_mod("neonmod")) and (math.random(12) == 12) then
            flavor_key = flavor_key.."_alt"
        end
        local main_end = MINTY.flavorize(flavor_key)
        return {
            key = key,
            main_end = main_end,
            vars = {
                card.ability.extra.mult
            }
        }
    end,
    load = function (self, card, card_table, other_card)
        MINTY.event(function ()
            if G.STATE == G.STATES.SELECTING_HAND and card == SMODS.find_card(self.key, true)[1] and not next(SMODS.find_card("j_minty_voice_unbound", true)) then
                for i,v in ipairs(G.hand.cards) do
                    if v.ability.minty_suggested then
                        juice_card_until(v, function ()
                            return v.ability.minty_suggested
                        end)
                    end
                end
            end
            return true
        end)
    end,
    calculate = function(self, card, context)
        if context.hand_drawn then
            for i,v in ipairs(G.hand.cards) do
                if v.ability.minty_suggested then return end
            end

            ---@type Card
            local target = pseudorandom_element(G.hand.cards, "voice_suggestion")
            target:add_sticker("minty_suggested", true)
        end

        if context.initial_scoring_step then
            local played_command, scored_command
            for i,v in ipairs(context.full_hand) do
                if v.ability.minty_suggested then
                    played_command = true
                    if SMODS.in_scoring(v, context.scoring_hand) then
                        scored_command = true
                        break
                    end
                end
            end
            if played_command then
                local ret = {mult_mod = card.ability.extra.mult, message = localize{type = 'variable',key = 'a_mult',vars = {card.ability.extra.mult}}, sound = "minty_target_confirmed"}
                if not scored_command and not card.ability.extra.sneaky then
                    card.ability.extra.sneaky = true
                    local msg = {message = localize("k_minty_sneaky_el"), message_card = card, extra = ret}
                    return msg
                end
                return ret
            end
        end
    end
}