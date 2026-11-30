-- combo-fire.lua — Combo Milestones
-- Shows notifications and screen effects at combo milestones

name = "Combo Milestones"
version = "2.0.0"
author = "osu-droid+"
description = "Notifications at combo milestones with visual effects"

local milestones = {50, 100, 150, 200, 300, 400, 500, 750, 1000, 1500, 2000, 3000, 5000}
local currentCombo = 0
local lastMilestone = 0
local fireSprite = nil
local milestoneText = nil

function onLoad()
    log("Combo Milestones v2 loaded!")
end

function onCircleHit(objectId, accuracy, x, y, endCombo, scoreValue)
    if endCombo then
        currentCombo = 0
        lastMilestone = 0
        if fireSprite then
            setSpriteAlpha(fireSprite, 0)
        end
    elseif scoreValue > 0 then
        currentCombo = currentCombo + 1

        for _, milestone in ipairs(milestones) do
            if currentCombo >= milestone and lastMilestone < milestone then
                lastMilestone = milestone

                showNotification(milestone .. "x Combo!", 2.0)

                local size = math.min(1.0 + milestone / 500, 3.0)
                if milestoneText then destroyText(milestoneText) end
                milestoneText = createText(milestone .. "x", 320, 180, 32 * size, {1, 0.8, 0, 1})

                log("Combo milestone: " .. milestone)
                break
            end
        end
    end
end

function onBeatmapLoaded(name, artist, difficulty, objectCount)
    log("Map: " .. name .. " [" .. difficulty .. "]")
end

function onBeatmapFinished(totalScore, maxCombo, accuracy, grade)
    currentCombo = 0
    lastMilestone = 0
    if milestoneText then
        destroyText(milestoneText)
        milestoneText = nil
    end
    log("Max combo: " .. maxCombo .. " | Grade: " .. grade)
end

function onUnload()
    if milestoneText then destroyText(milestoneText) end
    if fireSprite then destroySprite(fireSprite) end
    log("Combo Milestones v2 unloaded")
end
