-- api-test.lua — Comprehensive API Reference & Test
-- Exercises every API function available to plugins

name = "API Reference"
version = "2.0.0"
author = "osu-droid+"
description = "Complete API reference — logs all available functions on load"

local statusText = nil
local initialized = false

function onLoad()
    log("=== API Reference v2 ===")

    -- Game state
    log("getGameTime: " .. tostring(getGameTime()))
    log("isGamePlaying: " .. tostring(isGamePlaying()))
    log("isPaused: " .. tostring(isPaused()))

    -- Difficulty
    log("getAR: " .. tostring(getAR()))
    log("getCS: " .. tostring(getCS()))
    log("getOD: " .. tostring(getOD()))
    log("getHP: " .. tostring(getHP()))
    log("getSpeedMultiplier: " .. tostring(getSpeedMultiplier()))

    -- Scoring
    log("getAccuracy: " .. tostring(getAccuracy()))
    log("getScore: " .. tostring(getScore()))
    log("getCombo: " .. tostring(getCombo()))
    log("getMaxCombo: " .. tostring(getMaxCombo()))
    log("getObjectCount: " .. tostring(getObjectCount()))
    log("getObjectsHit: " .. tostring(getObjectsHit()))
    log("getMisses: " .. tostring(getMisses()))

    -- Cursor
    log("getCursorX: " .. tostring(getCursorX()))
    log("getCursorY: " .. tostring(getCursorY()))

    -- Beatmap
    log("getBeatmapName: " .. tostring(getBeatmapName()))
    log("getBeatmapArtist: " .. tostring(getBeatmapArtist()))
    log("getBeatmapDifficulty: " .. tostring(getBeatmapDifficulty()))
    log("getActiveMods: " .. tostring(getActiveMods()))

    -- Keys
    log("isKeyDown k1: " .. tostring(isKeyDown("k1")))
    log("isKeyDown m1: " .. tostring(isKeyDown("m1")))

    -- Event history
    log("getHitCount: " .. tostring(getHitCount()))
    local errors = getTimingErrors()
    log("Timing errors count: " .. tostring(#errors))

    -- API existence checks
    log("emit: " .. tostring(type(emit)))
    log("on: " .. tostring(type(on)))
    log("off: " .. tostring(type(off)))
    log("onPause: " .. tostring(type(onPause)))
    log("onResume: " .. tostring(type(onResume)))
    log("getMods: " .. tostring(type(getMods)))
    log("getPP: " .. tostring(type(getPP)))
    log("getScreenSize: " .. tostring(type(getScreenSize)))
    log("getPlayfieldSize: " .. tostring(type(getPlayfieldSize)))

    -- Timers
    log("setTimeout: " .. tostring(type(setTimeout)))
    log("setInterval: " .. tostring(type(setInterval)))
    log("clearTimeout: " .. tostring(type(clearTimeout)))
    log("clearInterval: " .. tostring(type(clearInterval)))

    -- HTTP
    log("httpGet: " .. tostring(type(httpGet)))
    log("httpPost: " .. tostring(type(httpPost)))

    -- File I/O
    log("fileWrite: " .. tostring(type(fileWrite)))
    log("fileRead: " .. tostring(type(fileRead)))
    log("fileExists: " .. tostring(type(fileExists)))
    log("fileDelete: " .. tostring(type(fileDelete)))
    log("fileList: " .. tostring(type(fileList)))

    -- Graphics
    log("addSprite: " .. tostring(type(addSprite)))
    log("moveSprite: " .. tostring(type(moveSprite)))
    log("scaleSprite: " .. tostring(type(scaleSprite)))
    log("setSpriteAlpha: " .. tostring(type(setSpriteAlpha)))
    log("setSpriteColor: " .. tostring(type(setSpriteColor)))
    log("setSpriteRotation: " .. tostring(type(setSpriteRotation)))
    log("setSpriteVisible: " .. tostring(type(setSpriteVisible)))
    log("destroySprite: " .. tostring(type(destroySprite)))
    log("createText: " .. tostring(type(createText)))
    log("updateText: " .. tostring(type(updateText)))
    log("moveText: " .. tostring(type(moveText)))
    log("setTextColor: " .. tostring(type(setTextColor)))
    log("setTextSize: " .. tostring(type(setTextSize)))
    log("setTextAlpha: " .. tostring(type(setTextAlpha)))
    log("setTextVisible: " .. tostring(type(setTextVisible)))
    log("setTextAlignment: " .. tostring(type(setTextAlignment)))
    log("setTextOutline: " .. tostring(type(setTextOutline)))
    log("destroyText: " .. tostring(type(destroyText)))

    -- Audio
    log("playSound: " .. tostring(type(playSound)))
    log("playCustomSound: " .. tostring(type(playCustomSound)))

    -- Notifications
    log("showNotification: " .. tostring(type(showNotification)))

    -- Math
    log("random(1,10): " .. tostring(random(1, 10)))
    log("=== End API Reference ===")
end

function onGameUpdate(dt, gameTime)
    if not initialized then
        initialized = true
        statusText = createText("API Test: OK", 10, 10, 20, {0, 1, 0, 0.9})
    end
    if statusText then
        updateText(statusText, "Time: " .. string.format("%.1f", gameTime) .. "s | Hits: " .. getHitCount())
    end
end

function onCircleHit(objectId, accuracy, x, y, endCombo, scoreValue)
    log("Circle " .. objectId .. " hit: acc=" .. string.format("%.2f", accuracy) .. " score=" .. scoreValue)
end

function onBeatmapLoaded(name, artist, difficulty, objectCount)
    local screen = getScreenSize()
    local playfield = getPlayfieldSize()
    log("Screen: " .. screen.width .. "x" .. screen.height)
    log("Playfield: " .. playfield.width .. "x" .. playfield.height)
end

function onBeatmapFinished(totalScore, maxCombo, accuracy, grade)
    showNotification("API Test complete! Grade: " .. grade, 3.0)
    initialized = false
    if statusText then destroyText(statusText) statusText = nil end
end

function onUnload()
    if statusText then destroyText(statusText) end
    log("API Reference v2 unloaded")
end
