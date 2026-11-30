-- ur-counter.lua — Unstable Rate Tracker
-- Shows real-time UR value and hit timing distribution

name = "UR Tracker"
version = "2.0.0"
author = "osu-droid+"
description = "Tracks and displays unstable rate with a live graph-like visualization"

local urText = nil
local hitBar = nil
local avgOffsetText = nil
local initialized = false
local sumOffset = 0
local hitCount = 0

function onLoad()
    log("UR Tracker v2 loaded!")
end

function onCircleHit(objectId, accuracy, x, y, endCombo, scoreValue)
    if accuracy > 0 then
        local offsetMs = (1.0 - accuracy) * 100
        sumOffset = sumOffset + offsetMs
        hitCount = hitCount + 1
    end
end

function onSliderHit(objectId, scoreType, x, y, endCombo)
    if scoreType > 0 then
        local accuracy = scoreType / 300
        local offsetMs = (1.0 - accuracy) * 100
        sumOffset = sumOffset + offsetMs
        hitCount = hitCount + 1
    end
end

function onSpinnerHit(objectId, scoreValue)
    if scoreValue > 0 then
        hitCount = hitCount + 1
    end
end

function onGameUpdate(dt, gameTime)
    if not initialized then
        initialized = true
        urText = createText("UR: --", 10, 140, 20, {1, 0.5, 0.5, 0.9})
        avgOffsetText = createText("Avg: --ms", 10, 165, 18, {0.6, 0.6, 0.6, 0.7})
    end

    local ur = getUnstableRate()
    if ur and urText then
        updateText(urText, "UR: " .. string.format("%.1f", ur))
        local r = math.min(ur / 200, 1.0)
        local g = math.max(1.0 - ur / 200, 0.0)
        setTextColor(urText, {r, g, 0.2, 0.9})
    end

    if hitCount > 0 and avgOffsetText then
        updateText(avgOffsetText, "Avg: " .. string.format("%.1f", sumOffset / hitCount) .. "ms")
    end
end

function onBeatmapLoaded(name, artist, difficulty, objectCount)
    log("UR Tracker: " .. name .. " [" .. difficulty .. "]")
end

function onBeatmapFinished(totalScore, maxCombo, accuracy, grade)
    local finalUr = getUnstableRate()
    local urStr = finalUr and string.format("%.1f", finalUr) or "N/A"
    showNotification("UR: " .. urStr .. " | Grade: " .. grade, 3.0)
    sumOffset = 0
    hitCount = 0
    initialized = false
    if urText then destroyText(urText) urText = nil end
    if avgOffsetText then destroyText(avgOffsetText) avgOffsetText = nil end
    if hitBar then destroySprite(hitBar) hitBar = nil end
end

function onUnload()
    if urText then destroyText(urText) end
    if avgOffsetText then destroyText(avgOffsetText) end
    if hitBar then destroySprite(hitBar) end
    log("UR Tracker v2 unloaded")
end
