SMODS.Joker {
    key = "grilled_cheese",
    name = "Grilled Cheese",
    --pronouns = "",
    atlas = 'jokerdoodles2',
    pos = {
        x = 5,
        y = 1
    },
    rarity = 1,
    cost = 5,
    unlocked = true,
    discovered = false,
    eternal_compat = false,
    perishable_compat = true,
    blueprint_compat = true,
    demicoloncompat = false,
    config = {
        extra = {
            left = 5,
            blindsizepct = 25,
        }
    },
    attributes = {
        "food", "xblindsize", "scaling"
    },
    loc_vars = function(self, info_queue, card)
        local key = self.key
        local main_end = MINTY.flavorize(self.key)
        return {
            key = key,
            main_end = main_end,
            vars = {
                card.ability.extra.left,
                card.ability.extra.blindsizepct,
            }
        }
    end,
    calculate = function(self, card, context)
        if context.final_scoring_step and true --[[todo, check if blind already defeated]] then
            card.ability.extra.left = card.ability.extra.left - 1
            if card.ability.extra.left <= 0 then
                MINTY.event(function ()
                    SMODS.destroy_cards({card}, {bypass_eternal=true,pinch_anim=true})
                    SMODS.calculate_effect{message=localize("k_eaten_ex"), card=card}
                    return true
                end)
            end
            return {
                xblindsize = (100-card.ability.extra.blindsizepct)/100,
                remove_default_message = true,
                message = {
                    localize{
                        type = "variable",
                        key = "a_blind_size",
                        vars = {"-"..card.ability.extra.blindsizepct.."%"}
                    }
                }
            }
        end
    end
}