-- ============================================================================
-- Key Counter Pro HUD v4.1 (osu!droid Touch Subsystem)
-- ============================================================================

local k1_count = 0
local k2_count = 0
local active_touches = {} -- Таблица активных касаний: pointerId -> "K1" | "K2"

local press_timestamps = {}
local current_kps = 0
local max_kps = 0
local last_kps_update_time = 0

local text_k1_id = -1
local text_k2_id = -1
local text_kps_id = -1
local is_in_game = false

-- Цветовая палитра (ARGB)
local COLOR_INACTIVE  = 0xAA8EA2B8
local COLOR_K1_ACTIVE = 0xFF38BDF8
local COLOR_K2_ACTIVE = 0xFFF472B6
local COLOR_KPS       = 0xFF4ADE80

-- Полный сброс HUD и состояния касаний
local function destroyHUD()
    if text_k1_id ~= -1 then destroyText(text_k1_id); text_k1_id = -1 end
    if text_k2_id ~= -1 then destroyText(text_k2_id); text_k2_id = -1 end
    if text_kps_id ~= -1 then destroyText(text_kps_id); text_kps_id = -1 end
    is_in_game = false
    active_touches = {}
end

-- Перерасчет KPS за последние 1000 мс (1 сек)
local function updateKPS(currentTime)
    local windowStart = currentTime - 1.0
    local validCount = 0
    local newTimestamps = {}

    for i = 1, #press_timestamps do
        if press_timestamps[i] >= windowStart then
            validCount = validCount + 1
            newTimestamps[validCount] = press_timestamps[i]
        end
    end
    press_timestamps = newTimestamps

    if validCount ~= current_kps then
        current_kps = validCount
        if current_kps > max_kps then max_kps = current_kps end
        return true
    end
    return false
end

function onLoad()
    destroyHUD()
end

-- Создаем HUD только в игре
function onBeatmapLoaded()
    destroyHUD()
    
    k1_count, k2_count = 0, 0
    press_timestamps = {}
    current_kps, max_kps = 0, 0
    last_kps_update_time = 0

    text_k1_id  = createText("[K1] │ 0", 25, 340, 15, COLOR_INACTIVE)
    text_k2_id  = createText("[K2] │ 0", 25, 365, 15, COLOR_INACTIVE)
    text_kps_id = createText("⚡ KPS: 0  (MAX 0)", 25, 392, 13, COLOR_KPS)

    if text_k1_id ~= -1 and text_k2_id ~= -1 and text_kps_id ~= -1 then
        is_in_game = true
    end
end

-- Безопасное удаление HUD при смене сцены
function onSceneChange(sceneName)
    if sceneName ~= "GameScene" then
        destroyHUD()
    end
end

-- Обработка касания экрана (Cursor Down / Touch Down)
function onCursorDown(id, x, y)
    if not is_in_game then return end

    -- Получаем актуальную ширину экрана движка
    local screenWidth = getScreenWidth and getScreenWidth() or 1024
    
    -- Левая половина = K1, Правая половина = K2
    local key = (x < screenWidth / 2) and "K1" or "K2"
    active_touches[id] = key

    local currentTimeSec = getGameTime() / 1000.0
    table.insert(press_timestamps, currentTimeSec)

    if key == "K1" then
        k1_count = k1_count + 1
        setText(text_k1_id, "[K1] │ " .. k1_count)
        if setTextProperties then setTextProperties(text_k1_id, COLOR_K1_ACTIVE) end
    else
        k2_count = k2_count + 1
        setText(text_k2_id, "[K2] │ " .. k2_count)
        if setTextProperties then setTextProperties(text_k2_id, COLOR_K2_ACTIVE) end
    end
end

-- Обработка отпускания пальца (Cursor Up / Touch Up)
function onCursorUp(id)
    if not is_in_game then return end

    local key = active_touches[id]
    if key == "K1" then
        if setTextProperties then setTextProperties(text_k1_id, COLOR_INACTIVE) end
    elseif key == "K2" then
        if setTextProperties then setTextProperties(text_k2_id, COLOR_INACTIVE) end
    end
    
    active_touches[id] = nil
end

-- Фолбэки, если сборка движка использует имя onTouchDown / onTouchUp
function onTouchDown(id, x, y) onCursorDown(id, x, y) end
function onTouchUp(id) onCursorUp(id) end

function onGameUpdate(time)
    if not is_in_game then return end

    local currentTimeSec = time / 1000.0
    if currentTimeSec - last_kps_update_time >= 0.1 then
        last_kps_update_time = currentTimeSec
        local kps_changed = updateKPS(currentTimeSec)
        if kps_changed then
            setText(text_kps_id, "⚡ KPS: " .. current_kps .. "  (MAX " .. max_kps .. ")")
        end
    end
end

function onUnload()
    destroyHUD()
end