-- fps-display.lua — Game Info HUD
-- Shows FPS, score, combo, accuracy, and unstable rate during gameplay

name = "Game Info HUD"
version = "2.0.0"
author = "osu-droid+"
description = "Live HUD showing FPS, score, combo, accuracy and UR"

local fpsText = nil
local scoreText = nil
local comboText = nil
local accText = nil
local urText = nil
local modsText = nil
local frameCount = 0
local lastFpsUpdate = 0
local initialized = false

function onLoad()
    log("Game Info HUD v2 loaded!")
end

function onGameUpdate(deltaTime, gameTime)
    if not initialized then
        initialized = true
        fpsText = createText("FPS: --", 10, 10, 18, {0, 1, 0, 0.9})
        scoreText = createText("Score: 0", 10, 30, 18, {1, 1, 1, 0.9})
        comboText = createText("Combo: 0", 10, 50, 18, {1, 1, 0, 0.9})
        accText = createText("Acc: 100.00%", 10, 70, 18, {0, 0.8, 1, 0.9})
        urText = createText("UR: --", 10, 90, 18, {1, 0.5, 0.5, 0.9})
        modsText = createText("Mods: None", 10, 110, 18, {0.6, 0.6, 0.6, 0.7})
    end

    frameCount = frameCount + 1
    if gameTime - lastFpsUpdate >= 0.5 then
        local fps = math.floor(frameCount / (gameTime - lastFpsUpdate) + 0.5)
        if fpsText then updateText(fpsText, "FPS: " .. fps) end
        frameCount = 0
        lastFpsUpdate = gameTime
    end

    if scoreText then updateText(scoreText, "Score: " .. getScore()) end
    if comboText then updateText(comboText, "Combo: " .. getCombo() .. "/" .. getMaxCombo()) end

    local acc = getAccuracy()
    if acc and accText then
        updateText(accText, "Acc: " .. string.format("%.2f%%", acc * 100))
    end

    local ur = getUnstableRate()
    if ur and urText then
        updateText(urText, "UR: " .. string.format("%.1f", ur))
    end

    local mods = getActiveMods()
    if mods and mods ~= "" and modsText then
        updateText(modsText, "Mods: " .. mods)
    end
end

function onBeatmapLoaded(name, artist, difficulty, objectCount)
    log("Map: " .. name .. " - " .. artist .. " [" .. difficulty .. "]")
end

function onBeatmapFinished(totalScore, maxCombo, accuracy, grade)
    showNotification("Grade: " .. grade .. " | Score: " .. totalScore, 5.0)
    initialized = false
    if fpsText then destroyText(fpsText) fpsText = nil end
    if scoreText then destroyText(scoreText) scoreText = nil end
    if comboText then destroyText(comboText) comboText = nil end
    if accText then destroyText(accText) accText = nil end
    if urText then destroyText(urText) urText = nil end
    if modsText then destroyText(modsText) modsText = nil end
end

function onUnload()
    if fpsText then destroyText(fpsText) end
    if scoreText then destroyText(scoreText) end
    if comboText then destroyText(comboText) end
    if accText then destroyText(accText) end
    if urText then destroyText(urText) end
    if modsText then destroyText(modsText) end
    log("Game Info HUD v2 unloaded")
end
