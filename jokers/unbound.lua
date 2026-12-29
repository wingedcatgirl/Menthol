local rarity = next(SMODS.find_mod("neonmod")) and "neonmod_unbound" or "minty_unavailable"

SMODS.Joker {
    key = "voice_unbound",
    name = "Voice of the Unbound",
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
    rarity = rarity,
    cost = 9,
    unlocked = true,
    discovered = false,
    no_collection = function (self, args)
        return not self.discovered
    end,
    eternal_compat = true,
    perishable_compat = true,
    blueprint_compat = true,
    demicoloncompat = false,
    config = {
        extra = {
            xmult = 2,
        }
    },
    attributes = {
        "xmult"
    },
    loc_vars = function(self, info_queue, card)
        local key = self.key
        local main_end = MINTY.flavorize(self.key)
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
            if G.STATE == G.STATES.SELECTING_HAND and card == SMODS.find_card(self.key, true)[1] then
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
        
        if context.individual and (context.cardarea == G.play or context.cardarea == "unscored") and context.other_card.ability.minty_suggested then
            return {
                xmult = card.ability.extra.xmult
            }
        end
    end
}