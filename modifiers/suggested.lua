SMODS.Sticker{
    key = "suggested",
    atlas = "stickers",
    pos = {x=100, y=100},
    badge_colour = HEX("CA7CA7"),
    calculate = function (self, card, context)
        if context.after then
            SMODS.Sticker.apply(self, card, false)
        end
    end,
    load = function ()
        
    end,
    should_apply = function (self, card, center, area, bypass_roll)
        return bypass_roll
    end,
    apply = function (self, card, val)
        SMODS.Sticker.apply(self, card, val)
        if val then
            if not G.OVERLAY_MENU then
                play_sound("minty_target")
            end
            juice_card_until(card, function ()
                return card.ability.minty_suggested
            end)
        end
    end
}