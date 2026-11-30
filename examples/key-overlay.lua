-- key-overlay.lua — Key State Visualizer
-- Shows real-time key/mouse state during gameplay

name = "Key Overlay"
version = "2.0.0"
author = "osu-droid+"
description = "Visualizes K1/K2/M1/M2 key states in real time"

local k1Text = nil
local k2Text = nil
local m1Text = nil
local m2Text = nil
local initialized = false

function onLoad()
    log("Key Overlay v2 loaded!")
end

function onGameUpdate(dt, gameTime)
    if not initialized then
        initialized = true
        k1Text = createText("K1", 10, 300, 20, {1, 1, 1, 0.4})
        k2Text = createText("K2", 40, 300, 20, {1, 1, 1, 0.4})
        m1Text = createText("M1", 10, 330, 20, {1, 1, 1, 0.4})
        m2Text = createText("M2", 40, 330, 20, {1, 1, 1, 0.4})
    end

    if k1Text then
        if isKeyDown("k1") then
            setTextColor(k1Text, {1, 0, 0, 1})
        else
            setTextColor(k1Text, {1, 1, 1, 0.4})
        end
    end
    if k2Text then
        if isKeyDown("k2") then
            setTextColor(k2Text, {0, 1, 0, 1})
        else
            setTextColor(k2Text, {1, 1, 1, 0.4})
        end
    end
    if m1Text then
        if isKeyDown("m1") then
            setTextColor(m1Text, {0, 0, 1, 1})
        else
            setTextColor(m1Text, {1, 1, 1, 0.4})
        end
    end
    if m2Text then
        if isKeyDown("m2") then
            setTextColor(m2Text, {1, 0.5, 0, 1})
        else
            setTextColor(m2Text, {1, 1, 1, 0.4})
        end
    end
end

function onBeatmapLoaded(name, artist, difficulty, objectCount)
    initialized = false
end

function onBeatmapFinished(totalScore, maxCombo, accuracy, grade)
    initialized = false
    if k1Text then destroyText(k1Text) k1Text = nil end
    if k2Text then destroyText(k2Text) k2Text = nil end
    if m1Text then destroyText(m1Text) m1Text = nil end
    if m2Text then destroyText(m2Text) m2Text = nil end
end

function onUnload()
    if k1Text then destroyText(k1Text) end
    if k2Text then destroyText(k2Text) end
    if m1Text then destroyText(m1Text) end
    if m2Text then destroyText(m2Text) end
    log("Key Overlay v2 unloaded")
end
