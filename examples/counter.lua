-- counter.lua — Circle Hit Counter
-- Counts circle/slider/spinner hits and shows a live HUD

name = "Circle Counter"
version = "2.0.0"
author = "osu-droid+"
description = "Counts hits and shows live combo/score overlay"

local circleHits = 0
local sliderHits = 0
local spinnerHits = 0
local totalHits = 0
local comboText = nil

function onLoad()
    log("Circle Counter v2 loaded!")
end

function onCircleHit(objectId, accuracy, x, y, endCombo, scoreValue)
    if scoreValue > 0 then
        circleHits = circleHits + 1
        totalHits = totalHits + 1
    end
end

function onSliderHit(objectId, scoreType, x, y, endCombo)
    if scoreType > 0 then
        sliderHits = sliderHits + 1
        totalHits = totalHits + 1
    end
end

function onSliderEnd(objectId, accuracy)
end

function onSpinnerStart(objectId)
end

function onSpinnerHit(objectId, scoreValue)
    if scoreValue > 0 then
        spinnerHits = spinnerHits + 1
        totalHits = totalHits + 1
    end
end

function onSpinnerEnd(objectId)
end

function onBeatmapLoaded(name, artist, difficulty, objectCount)
    log("Map: " .. name .. " - " .. artist .. " [" .. difficulty .. "] (" .. objectCount .. " objects)")
    comboText = createText("Hits: 0", 10, 10, 24, {1, 1, 1, 0.9})
end

function onGameUpdate(dt, gameTime)
    if comboText then
        updateText(comboText, "Hits: " .. totalHits)
    end
end

function onBeatmapFinished(totalScore, maxCombo, accuracy, grade)
    log("Finished! Circles=" .. circleHits .. " Sliders=" .. sliderHits .. " Spinners=" .. spinnerHits)
    showNotification("Hits: " .. totalHits .. " | Grade: " .. grade, 3.0)
    circleHits = 0
    sliderHits = 0
    spinnerHits = 0
    totalHits = 0
end

function onUnload()
    if comboText then destroyText(comboText) end
    log("Circle Counter v2 unloaded")
end
