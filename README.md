# [osu!droid+](https://github.com/Larizzkk/osu-droid-plus) Plugin System

Plugins are single `.lua` files executed by LuaJ 3.0.1 inside a restricted
sandbox. They receive gameplay callbacks and can draw text, sprites and
rectangles over the gameplay scene.

This README describes the plugin system as it exists in this repository. Some
API functions are exposed by the sandbox but are not populated or dispatched by
the current gameplay bridge; those cases are marked explicitly below and in
[`API.md`](API.md).

## Quick start

1. Create a UTF-8 `.lua` file, for example `my-plugin.lua`.
2. Put it in one of the scanned folders:
   - External (recommended): `osu!droid/Plugins/` on shared storage.
     On most devices this is `/sdcard/osu!droid/Plugins/`.
   - Internal: `context.filesDir/plugins/`. For a release build this is usually
     `/data/data/ru.nsu.ccfit.zuev.osuplusplus/files/plugins/`.
3. Open **Settings → Plugins**. The installed list shows every discovered
   `.lua` file, and **Open plugins folder** opens the external folder.
4. Use **Reload plugins** after adding or changing a file. Plugins are also
   scanned when the app starts.

Only files directly inside those folders are scanned. Subdirectories are not
searched, and the extension must be lowercase `.lua`.

Plugins are enabled by default. A disabled plugin still remains visible in
Settings; it is executed to read its metadata, but its `onLoad()` and gameplay
callbacks are skipped.

## Minimal plugin

```lua
name = "My Plugin"
version = "1.0.0"
author = "YourName"
description = "Counts circle hits"

local hits = 0
local label = nil

function onLoad()
    log("My Plugin loaded")
end

function onBeatmapLoaded(beatmapName, artist, difficulty, objectCount)
    hits = 0
    label = createText("Hits: 0", 10, 10, 18, {1, 1, 1, 1})
end

function onCircleHit(objectId, accuracy, x, y, endCombo, scoreValue)
    if scoreValue > 0 then
        hits = hits + 1
        if label then
            updateText(label, "Hits: " .. hits)
        end
    end
end

function onBeatmapFinished(totalScore, maxCombo, accuracy, grade)
    showNotification("Hits: " .. hits, 3)
end

function onUnload()
    if label then
        destroyText(label)
        label = nil
    end
end
```

Do not create text or sprites in `onLoad()`: gameplay overlay layers do not
exist until a beatmap starts. Create them in `onBeatmapLoaded()` or on the
first `onGameUpdate()` call instead.

## Metadata

Metadata must be global variables in the script:

| Field | Required | Behaviour |
|---|---|---|
| `name` | No | Used in Settings and as the plugin identity. If it is missing, the file name without `.lua` is used. An explicitly empty `name` causes the plugin to be skipped. |
| `version` | No | Defaults to `"0.0.0"`. |
| `author` | No | Defaults to `"Unknown"`. |
| `description` | No | Defaults to an empty string. |

Metadata is read after the script finishes executing. A syntax error or an
error in top-level code prevents the plugin from loading; the error is written
to logcat.

## Lifecycle

| Hook | When it is called |
|---|---|
| top-level script | Once when the plugin is discovered or reloaded. |
| `onLoad()` | After metadata is read and only if the plugin is enabled. |
| `onUnload()` | When plugins are reloaded, or when the app activity is destroyed. |
| `onPause()` / `onResume()` | These are API functions, not hooks. They register callbacks for the Android activity's `onPause()` / `onResume()`. They are not gameplay pause/resume events. |

`onUnload()` is the place to destroy your own text, sprites, rectangles and
timers. A plugin's Lua globals persist between beatmaps for as long as the
plugin stays loaded, so reset per-map counters in `onBeatmapLoaded()`.

## Supported gameplay events

These hooks are called by the current `GameScene`:

| Hook | Arguments and notes |
|---|---|
| `onGameUpdate(dt, gameTime)` | Called once per gameplay frame. `dt` is seconds since the previous frame. `gameTime` is the gameplay clock in seconds. This is the reliable time source for plugins; `getGameTime()` is not populated (see below). |
| `onCircleHit(objectId, accuracy, x, y, endCombo, scoreValue)` | Called for circles. `accuracy` is the **absolute hit offset in seconds** (`abs(hitOffset)`), not a 0–1 value. Expired misses pass `10.0`; other misses pass their absolute offset. `scoreValue` is `0`, `50`, `100` or `300`. `x`/`y` are scene coordinates. |
| `onSliderHit(objectId, scoreType, x, y, endCombo)` | Called for slider judgements. Despite the parameter name, the second argument is the **slider judgement score** (`0`, `50`, `100` or `300`), because `GameScene` passes its `score` value. `x`/`y` are the judgement position. |
| `onSliderEnd(objectId, accuracy)` | Called only for the `SLIDER_END` judgement. `accuracy` is `score / 300`, so its range is `0`–`1`. |
| `onSpinnerStart(objectId)` | Called when a spinner starts. |
| `onSpinnerHit(objectId, scoreValue)` | Called for spinner updates. Intermediate rotations use `1000`; the final judgement uses `0`, `50`, `100` or `300`. |
| `onBeatmapLoaded(name, artist, difficulty, objectCount)` | Called after the beatmap and plugin overlay layers are ready. `difficulty` is the beatmap version/difficulty name. `objectCount` is the total number of hit objects. |
| `onBeatmapFinished(totalScore, maxCombo, accuracy, grade)` | Called from `GameScene.gameover()`. `maxCombo` is the score state's max combo for the play; `accuracy` is 0–1; `grade` is the result mark. |

### Declared but not dispatched

The sandbox also accepts these hooks, but the current source tree does not call
them:

- `onCursorUpdate(x, y, timestampMs)` — `PluginManager.dispatchCursorUpdate()`
  exists, but no gameplay code calls it.
- `onKeyDown(key, pressed)` — `PluginManager.dispatchKeyDown()` exists, but no
  gameplay code calls it. Consequently `isKeyDown()` is also always `false`.
- `onSpinnerEnd(objectId)` — there is no spinner-end dispatch; the final result
  arrives through `onSpinnerHit()`.

If you need cursor or key input, do not rely on these hooks in the current
build.

## Read-only game state: current status

The API exposes many game-state getters. Only the following are populated by
the current bridge:

- `getBeatmapName()`, `getBeatmapArtist()`, `getBeatmapDifficulty()` and
  `getObjectCount()` after `onBeatmapLoaded()`.
- `getScreenSize()` from the engine configuration.
- `isGamePlaying()` becomes `true` when gameplay is initialised and stays true
  until gameplay is destroyed; it does not become false while paused.

Most other getters return their initial values because `GameScene` does not
call the corresponding `GameState` setters in this tree. In particular:

- `getGameTime()`, `getScore()`, `getAccuracy()`, `getCombo()`,
  `getMaxCombo()`, `getObjectsHit()` and `getMisses()` are not updated.
- `getUnstableRate()` and `getPP()` return `nil` while their values remain
  negative.
- `getAR()`, `getCS()`, `getOD()`, `getHP()`, `getSpeedMultiplier()` and
  `getCurrentHp()` return the defaults (`9`, `4`, `8`, `6`, `1.0`, `100`).
- `getCursorX()` / `getCursorY()` return `0`.
- `getActiveMods()` / `getMods()` return an empty string.
- `isKiai()`, `isSliderTracking()`, `isFlashlight()`, `isRelax()` and
  `isAutoplay()` return `false`.
- `getActiveObjectCount()` returns `0`.
- `isPaused()` returns `false`.
- `getPlayfieldSize()` returns `512x384` unless the bridge starts setting it.

Event history is recorded only for circle hits (`onCircleHit`), not sliders or
spinners. `getRecentHits()` stores up to 500 events, and `getHitCount()` is the
number currently stored. `getTimingErrors()` is derived as
`(1 - accuracy) * 100` from the stored circle accuracy values; it is not a
measurement of actual hit timestamps. The history is cleared when gameplay is
destroyed, not automatically at every beatmap transition.

Use `onGameUpdate(dt, gameTime)` for timing. Use the arguments passed to hit
callbacks for per-object data.

## Settings, files and networking

- `getSetting(key)` reads the game's `game` SharedPreferences (numbers stored as
  strings are converted to Lua numbers).
- `getPluginSetting(key)` / `setPluginSetting(key, value)` use a separate
  SharedPreferences file for each plugin. Booleans, integers, floats and strings
  are supported; setting `nil` deletes the key.
- File I/O is limited to
  `files/plugins/<sanitized plugin name>/data/`. Path traversal and symlinks
  escaping that directory are rejected; files are capped at 1,000,000 bytes
  and file names at 200 characters.
- `fileList()` returns a comma-separated string of file names, not a Lua table.
- HTTP is asynchronous and HTTPS-only. See [`API.md`](API.md#http) for the full
  address policy, limits and callback contract.

## Security and execution model

The Lua sandbox removes the Java bridge and dangerous libraries, including
`io`, `os`, `debug`, `package`, `require`, `load`, `loadstring`, `dofile`,
`loadfile`, `luajava`, `java`, `javax`, `rawget`, `rawset`, `setmetatable`,
`getmetatable`, `collectgarbage` and `loadlib`.

Plugins cannot modify scores, timing, PP, replays or submitted results through
this API. They also cannot read arbitrary files or reach loopback, LAN,
link-local or private network addresses through `httpGet()` / `httpPost()`.

Two limitations matter when writing code:

- Plugin callbacks run on the main game thread. A blocking or long-running
  callback freezes the game.
- A callback that takes longer than 15 ms is logged as a warning, but it is
  **not interrupted or killed**. Always keep loops short.

## Examples

See the [`examples/`](examples/) folder:

| File | Status |
|---|---|
| `counter.lua` | Uses supported circle/slider/spinner events and text; a good starting point. |
| `combo-fire.lua` | Uses circle events and notifications; works with the supported callbacks. |
| `api-test.lua` | Logs API presence and values; it is a reference/diagnostic script, not an assertion-based test. |
| `fps-display.lua` | Shows FPS from `onGameUpdate`; score/combo/accuracy/UR panels depend on getters that are not populated yet. |
| `ur-counter.lua` | Its own circle-offset average works; `getUnstableRate()` is not populated yet. |
| `key-overlay.lua` | Needs `isKeyDown()`, which currently always returns `false`. |
| `main.lua` | Legacy/scratch example. It uses functions that are not part of this API (`onCursorDown`, `onTouchDown`, `onSceneChange`, `getScreenWidth`, `setText`, `setTextProperties`), so it does not run correctly in the current build. |

## Troubleshooting

- Use logcat tags `Plugin`, `PluginManager`, `LuaPlugin` and `LuaSandbox`.
  `log("text")` writes with tag `Plugin`; plugin load failures and callback
  errors are written with the other tags.
- The old `/sdcard/plugin_log.txt` file is no longer created; older builds'
  file is deleted at startup.
- If a plugin is missing from Settings, check the folder, the lowercase `.lua`
  extension and the logcat output.
- If a plugin is listed but inactive, check its toggle in Settings and press
  **Reload plugins**.
- If text or sprites never appear, make sure you create them after
  `onBeatmapLoaded()` or in `onGameUpdate()`, not in `onLoad()`.

The complete function reference, defaults and limits are in [`API.md`](API.md).
