SMODS.Joker {
    key = "lune",
    name = "Lune",
    pronouns = "she_her",
    atlas = 'legends',
    pos = {
        x = 5,
        y = 0
    },
    soul_pos = {
        x = 5,
        y = 1
    },
    rarity = 4,
    cost = 20,
    unlocked = false,
    discovered = false,
    eternal_compat = true,
    perishable_compat = true,
    blueprint_compat = false,
    demicoloncompat = false,
    pools = {
        ["kity"] = true,
        ["Ortalab"] = true,
    },
    config = {
        extra = {
            drop = 33
        }
    },
    attributes = {
        "kity", "mod_chance", "passive"
    },
    
    locked_loc_vars = function (self, info_queue, card)
        if not MINTY.can_crossover("ortalab") then --iirc this doesn't actually work, todo check that
            return {
                key = "minty_joker_unavailable",
                vars = {
                    "Mod",
                    "Ortalab"
                }
            }
        else
            return {
                key = "minty_joker_locked_kity"
            }
        end
    end,
    --]]
    loc_vars = function(self, info_queue, card)
        if MINTY.in_collection(card) and not MINTY.can_crossover("ortalab") then
            info_queue[#info_queue+1] = { set = "Other", key = "minty_disabled_object_requirement", specific_vars = { "Mod", "Ortalab" } }
        end
        local key = self.key
        local main_end = MINTY.flavorize(self.key)
        return {
            key = key,
            main_end = main_end,
            vars = {
                card.ability.extra.drop,
            },
        }
    end,
    in_pool = function (self, args)
        return MINTY.can_crossover("ortalab")
    end,
    calculate = function(self, card, context)
        if context.mod_probability and not context.blueprint then
	        return {
                numerator = context.numerator / card.ability.extra.drop
            }
        end
    end
}