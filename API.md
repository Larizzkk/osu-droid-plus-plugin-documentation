# osu!droid+ Plugin API Reference

This reference covers the Lua API injected by `LuaPluginSandbox` (LuaJ 3.0.1)
and the hooks dispatched by the current `GameScene`/`PluginManager` in this
repository.

It is intentionally explicit about which parts are wired up. Some globals are
available in the sandbox but return defaults because the gameplay side does not
set the corresponding `GameState` fields yet. Those functions are marked
**Not populated** below. See [`README.md`](README.md) for installation,
security overview and examples.

## Loading and lifecycle

A plugin is one UTF-8 `.lua` file in either of these scanned folders:

- `context.filesDir/plugins/`
- `<shared storage>/osu!droid/Plugins/`

Only immediate `.lua` files are considered. The script is executed when the
app starts or when **Settings → Plugins → Reload plugins** is pressed. A
top-level Lua error prevents the file from loading; the error is logged.

Metadata is read from globals after execution:

```lua
name = "My Plugin"       -- optional; filename without .lua is the fallback
version = "1.0.0"        -- defaults to "0.0.0"
author = "YourName"      -- defaults to "Unknown"
description = "..."      -- defaults to ""
```

`onLoad()` is called only for enabled plugins. `onUnload()` is called when
plugins are reloaded and when the activity is destroyed. Plugin globals and
per-plugin settings persist while the plugin remains loaded.

`onLoad()` runs before gameplay overlay layers exist. Do not call
`createText()`, `addSprite()` or `addRect()` there; they return `-1`. Wait for
`onBeatmapLoaded()` or the first `onGameUpdate()`.

## Current bridge status

The following are actually populated in this source tree:

| API | Status |
|---|---|
| `getBeatmapName()` | Set when a beatmap loads. |
| `getBeatmapArtist()` | Set when a beatmap loads. |
| `getBeatmapDifficulty()` | Set when a beatmap loads; this is the beatmap version/difficulty name. |
| `getObjectCount()` | Set when a beatmap loads. |
| `getScreenSize()` | Read from the engine configuration. |
| `isGamePlaying()` | `true` after gameplay initialisation, until gameplay is destroyed. It does not track pause. |

The following getters are exposed but are **not populated** by the current
`GameScene`/`GameState` bridge:

| API | Current value / behaviour |
|---|---|
| `getGameTime()` | `0`; use the `gameTime` argument of `onGameUpdate` instead. |
| `isPaused()` | Always `false`. |
| `getScore()`, `getAccuracy()`, `getCombo()`, `getMaxCombo()` | Default value `0`. |
| `getObjectsHit()`, `getMisses()` | `0`. |
| `getUnstableRate()` | `nil` while the underlying value is negative. |
| `getPP()` | `nil` while the underlying value is negative. |
| `getAR()`, `getCS()`, `getOD()`, `getHP()` | Defaults `9`, `4`, `8`, `6`. |
| `getSpeedMultiplier()` | Default `1.0`. |
| `getCurrentHp()` | Default `100`. |
| `getCursorX()`, `getCursorY()` | `0`. |
| `getActiveMods()`, `getMods()` | Empty string. |
| `isKiai()`, `isSliderTracking()`, `isFlashlight()`, `isRelax()`, `isAutoplay()` | `false`. |
| `getActiveObjectCount()` | `0`. |
| `getPlayfieldSize()` | `512x384` unless the bridge starts setting it. |

Event history details:

- Only circle hits are recorded; slider and spinner judgements are not.
- The circular buffer holds at most 500 circle hits.
- `getRecentHits(count)` returns up to `count` newest events, oldest first.
- `getTimingErrors()` is computed as `(1 - accuracy) * 100` from the recorded
  circle accuracy values. It is not derived from actual hit timestamps.
- `getRecentHits()` entries contain `time`, `objectId`, `accuracy`, `x`, `y`,
  `score` and `endCombo`. The `time` field is currently always `0` because the
  elapsed-time value used for it is not updated.
- History is cleared when gameplay is destroyed, not automatically at every
  beatmap transition.

## Gameplay events

These hooks are dispatched in the current build. All callbacks run on the game
thread. Exceptions thrown by a hook are logged and isolated from other plugins.

### `onGameUpdate(dt, gameTime)`

Called once per gameplay frame.

- `dt`: seconds since the previous frame.
- `gameTime`: current gameplay clock in seconds. This is the reliable time
  source for plugins; it is not the same as the unpopulated `getGameTime()`.

### `onCircleHit(objectId, accuracy, x, y, endCombo, scoreValue)`

Called for a circle judgement.

- `accuracy`: absolute hit offset in **seconds** (`abs(hitOffset)`), not 0–1.
  Expired misses pass `10.0`; other misses pass their absolute offset.
- `x`, `y`: scene coordinates of the hit object.
- `endCombo`: whether this hit ends the combo.
- `scoreValue`: `0` (miss), `50`, `100` or `300`.

### `onSliderHit(objectId, scoreType, x, y, endCombo)`

Called for slider judgements.

- `scoreType`: despite the parameter name in the Java wrapper, the value is the
  slider **score**: `0`, `50`, `100` or `300`.
- `x`, `y`: judgement position in scene coordinates.
- `endCombo`: whether this judgement ends the combo.

There is no slider-type argument (`start`/`repeat`/`tick`/`end`) in this
callback.

### `onSliderEnd(objectId, accuracy)`

Called only for the `SLIDER_END` judgement.

- `accuracy`: `score / 300`, in the range `0`–`1`.

### `onSpinnerStart(objectId)` and `onSpinnerHit(objectId, scoreValue)`

`onSpinnerStart()` is called when a spinner starts. `onSpinnerHit()` is called
for spinner updates: intermediate rotations pass `1000`; the final judgement
passes `0`, `50`, `100` or `300`.

`onSpinnerEnd(objectId)` is accepted by the sandbox but is **never dispatched**
by `GameScene`; the final result arrives through `onSpinnerHit()`.

### `onBeatmapLoaded(name, artist, difficulty, objectCount)`

Called once when a beatmap is loaded, after the plugin overlay layers are ready.

- `name`: beatmap title.
- `artist`: beatmap artist.
- `difficulty`: beatmap version/difficulty name.
- `objectCount`: total hit-object count.

### `onBeatmapFinished(totalScore, maxCombo, accuracy, grade)`

Called from `GameScene.gameover()`.

- `totalScore`: total score with the score multiplier.
- `maxCombo`: max combo from the score state for this play.
- `accuracy`: `0`–`1`.
- `grade`: result mark string.

### `onPause()` / `onResume()` are not gameplay events

`onPause(callback)` and `onResume(callback)` are **registration functions** for
Android activity lifecycle callbacks. They fire when the activity pauses or
resumes, including while the app is in menus; they are unrelated to the
gameplay pause menu and `isPaused()`.

Registration requires the plugin to already be registered with
`PluginManager`. Subscriptions made inside `onLoad()` are therefore ignored;
register from `onBeatmapLoaded()` or later.

### Declared but not dispatched

These hooks exist in the wrapper but no code calls them in this tree:

- `onCursorUpdate(x, y, timestampMs)`
- `onKeyDown(key, pressed)`

As a result, `isKeyDown()` always returns `false` in this build. Do not build
input-dependent features on these hooks until dispatch is connected.

## Utility

```lua
log(message)
showNotification(text, duration)
random(a, b)
```

| Function | Behaviour |
|---|---|
| `log(message)` | Writes to logcat with tag `Plugin`. |
| `showNotification(text, duration)` | Shows a game toast prefixed with `[Plugin] `. `duration` is accepted but currently ignored. |
| `random(a, b)` | Returns an integer in `[a, b]`. Defaults: `a=0`, `b=1`. |

## Game state

```lua
getGameTime()
isGamePlaying()
isPaused()
getCurrentHp()
getCursorX()
getCursorY()
```

See [Current bridge status](#current-bridge-status) for which values are real.
`getGameTime()` is not updated; `onGameUpdate`'s second argument is.

## Scoring and difficulty

```lua
getAccuracy()
getScore()
getCombo()
getMaxCombo()
getObjectsHit()
getMisses()
getObjectCount()
getUnstableRate()
getPP()

getAR()
getCS()
getOD()
getHP()
getSpeedMultiplier()
```

| Function | Return type | Notes |
|---|---|---|
| `getAccuracy()` | number | Intended 0–1; currently not populated. |
| `getScore()` | number | Currently not populated. |
| `getCombo()` | number | Currently not populated. |
| `getMaxCombo()` | number | Currently not populated; for the finished-play value use the `maxCombo` argument of `onBeatmapFinished`. |
| `getObjectsHit()` | number | Currently not populated. |
| `getMisses()` | number | Currently not populated. |
| `getObjectCount()` | number | Populated at beatmap load. |
| `getUnstableRate()` | number or `nil` | `nil` while the value is negative. |
| `getPP()` | number or `nil` | `nil` while the value is negative. |
| `getAR()`, `getCS()`, `getOD()`, `getHP()` | number | Currently return defaults `9`, `4`, `8`, `6`. |
| `getSpeedMultiplier()` | number | Currently returns `1.0`. |

## Mods and engine state

```lua
getActiveMods()
getMods()                  -- alias of getActiveMods()
isKiai()
isSliderTracking()
isFlashlight()
isRelax()
isAutoplay()
getActiveObjectCount()
```

`getActiveMods()` and `getMods()` return an empty string in the current bridge.
The boolean engine-state functions return `false`; `getActiveObjectCount()`
returns `0`. See the status table above.

## Input

```lua
isKeyDown(key)
```

Accepted keys are `"k1"` (Z), `"k2"` (X), `"m1"` (left touch) and `"m2"`
(right touch). Unknown keys return `false`. In this build every key returns
`false` because `dispatchKeyDown()` and `GameState.setKeyState()` are never
called during gameplay.

`onKeyDown()` and `onCursorUpdate()` are declared but not dispatched; see
[Declared but not dispatched](#declared-but-not-dispatched).

## Beatmap information

```lua
getBeatmapName()
getBeatmapArtist()
getBeatmapDifficulty()
```

These are populated by `GameScene` when a beatmap loads.
`getBeatmapDifficulty()` is the beatmap version string, not an integer star
rating.

## Screen and playfield

```lua
local screen = getScreenSize()       -- { width, height }
local playfield = getPlayfieldSize() -- { width, height }
```

- `getScreenSize()` returns the AndEngine camera resolution from
  `Config.getRES_WIDTH()` / `getRES_HEIGHT()`. The engine normalises the width
  to 1280 and preserves the display aspect ratio.
- Text, sprite and rectangle coordinates use this scene coordinate system,
  with the origin at the top-left.
- `getPlayfieldSize()` returns the osu! playfield size. It currently returns the
  defaults `512x384` because gameplay does not update it.

Hit-event `x`/`y` values are also scene coordinates.

## Event history

```lua
getHitCount()
getTimingErrors()
getRecentHits(count)
```

| Function | Returns | Notes |
|---|---|---|
| `getHitCount()` | int | Number of stored circle-hit events, up to 500. |
| `getTimingErrors()` | table | Array of `(1 - accuracy) * 100` values from stored circle events. Not actual timing offsets in milliseconds. |
| `getRecentHits(count)` | table | Up to `count` newest circle events, oldest first. Each entry has `time`, `objectId`, `accuracy`, `x`, `y`, `score`, `endCombo`; `time` is currently `0`. |

Only `onCircleHit` adds entries. Slider and spinner events are not in this
history. The buffer is cleared when `PluginManager.destroyGameplay()` runs.

## Text rendering

```lua
handle = createText(text, x, y, size, {r, g, b, a})
updateText(handle, text)
moveText(handle, x, y)
setTextColor(handle, {r, g, b, a})
setTextSize(handle, size)
setTextAlpha(handle, alpha)
setTextVisible(handle, visible)
setTextAlignment(handle, alignment)   -- accepted, does nothing
setTextOutline(handle, {r, g, b, a}, thickness) -- accepted, does nothing
destroyText(handle)
```

- `createText` defaults: `text=""`, `x=0`, `y=0`, `size=24`, color white
  opaque. It returns `-1` if the text layer or font is unavailable. Create
  text only after gameplay has started.
- `x`, `y` are the top-left position in scene coordinates.
- Text is limited to 256 characters.
- Bundled AndEngine fonts are not scalable. `size` is mapped to the closest
  bundled font: `>26` uses `font`, `>22` uses `middleFont`, otherwise
  `smallFont`. `setTextSize()` rebuilds the text using those buckets, so it does
  not produce an arbitrary exact size.
- `setTextAlignment()` and `setTextOutline()` are compatibility no-ops in the
  current `PluginTextManager`. They accept arguments but do not change the
  rendering.
- `setTextColor()` and `setTextAlpha()` affect the rendered text. Color
  components are normally in `0`–`1`.

## Sprites

```lua
handle = addSprite(textureName, x, y)
moveSprite(handle, x, y)
scaleSprite(handle, scale)
setSpriteSize(handle, width, height)
setSpriteAlpha(handle, alpha)
setSpriteColor(handle, r, g, b, a)
setSpriteRotation(handle, degrees)
setSpriteVisible(handle, visible)
setSpriteZIndex(handle, index)
destroySprite(handle)
```

- `textureName` is a key in the game's `ResourceManager`, not a filesystem path.
  `addSprite` defaults to `"cursor"` and `(0, 0)`. It returns `-1` when the
  overlay is not initialised or the texture does not exist.
- `x`, `y` are the **centre** of the sprite, matching the game cursor
  convention.
- `scaleSprite` clamps the scale to `0`–`100`.
- `setSpriteSize` clamps width and height to `0`–`4096` scene pixels.
- `setSpriteZIndex` moves the sprite to the requested child index; the index is
  clamped to the layer's child range.
- Color components are normally `0`–`1`.

## Rectangles

Rectangles need no texture and are useful for panels, bars and gauges.

```lua
handle = addRect(x, y, width, height, {r, g, b, a})
moveRect(handle, x, y)
resizeRect(handle, width, height)
setRectColor(handle, {r, g, b, a})
setRectVisible(handle, visible)
setRectZIndex(handle, index)
destroyRect(handle)
```

- `x`, `y` are the top-left corner in scene coordinates.
- Color defaults are `r=1, g=1, b=1, a=0.5`; pass all four components.
- Positions are clamped to `-10000`–`10000`; sizes to `0`–`4096`; color
  components to `0`–`1`.
- `setRectZIndex` uses the same clamped child-index behaviour as sprites.

## Audio

```lua
playSound(soundName)
playCustomSound(soundName, count)
```

Both look up sounds through `ResourceManager`. A missing sound or playback
error is silently ignored. `playCustomSound` uses a custom sound name and a
count; the default count is `1`.

## Settings

```lua
value = getSetting(key)                 -- game setting, read-only
value = getPluginSetting(key)           -- per-plugin setting
setPluginSetting(key, value)            -- value = nil deletes the key
```

- `getSetting(key)` reads the game's `game` SharedPreferences. A stored numeric
  string is returned as a Lua number; other values are returned as strings;
  missing keys return `nil`.
- `getPluginSetting(key)` returns a boolean, number or string from the plugin's
  own SharedPreferences file; unset keys return `nil`.
- `setPluginSetting(key, value)` stores booleans, integers, floats and strings.
  Passing `nil` removes the key. Changes are applied asynchronously by
  `SharedPreferences.Editor.apply()`.
- Settings survive plugin reloads and app restarts. They are separate for each
  plugin.

## Timers

```lua
handle = setTimeout(callback, delayMs)
handle = setInterval(callback, intervalMs)
clearTimeout(handle)
clearInterval(handle)
```

- Delays and intervals are milliseconds. `setTimeout` defaults to `0`;
  `setInterval` defaults to `1000`.
- Timers run on the main thread.
- `clearTimeout` is an alias of `clearInterval`.
- `PluginTimerManager` is global, not owned by a plugin. Clear every timer you
  create in `onUnload()`. All timers are also cancelled when gameplay is
  destroyed; reloading plugins does not associate existing timer handles with
  the new sandbox.
- Timer callbacks are not covered by the 15 ms hook warning.

## File I/O

Each plugin gets a private data directory:

```text
context.filesDir/plugins/<sanitized-name>/data/
```

The directory name is based on the literal `name` metadata read from the file,
or on the file name without `.lua` when no literal `name = "..."` is present.
Characters outside `[a-zA-Z0-9_-]` are replaced with `_`.

```lua
ok = fileWrite(filename, content)
content = fileRead(filename)    -- nil if missing or rejected
exists = fileExists(filename)
ok = fileDelete(filename)
csv = fileList()
```

- Content is UTF-8. Writes and reads are capped at 1,000,000 bytes.
- File names longer than 200 characters, empty names and names containing a
  NUL byte are rejected.
- Canonical paths must remain inside the plugin data directory; traversal and
  symlinks escaping it are rejected.
- `fileRead()` returns `nil` for missing, oversized or rejected files.
- `fileDelete()` only deletes files, not directories.
- `fileList()` returns a comma-separated string of file names. It is not a Lua
  table and the order is unspecified.

## HTTP

```lua
httpGet(url, callback)
httpPost(url, body, callback)
```

Callbacks have the form:

```lua
function callback(url, statusCode, responseBody)
end
```

- Requests are asynchronous. Callbacks run on the main thread.
- Only `https://` URLs are accepted. URLs longer than 2048 characters,
  credentials in the URL, local hostnames and resolved loopback, LAN,
  link-local, private, multicast or otherwise non-public addresses are
  rejected.
- Redirects are not followed. A `3xx` response is delivered to the callback as
  its actual status code.
- Connect and read timeouts are 10 seconds each.
- POST bodies are UTF-8, capped at 64,000 bytes and sent with
  `Content-Type: application/json; charset=utf-8`.
- Responses are capped at 1,000,000 bytes.
- A rejected URL, oversized body, too-large response or network error calls the
  callback with status `-1` and a body starting with `Error: `.
- There are no APIs for custom headers, cookies or other HTTP methods.

## Inter-plugin event bus

```lua
emit(eventName, ...)
on(eventName, callback)
off(eventName)
```

- `emit()` invokes listeners registered for the exact, case-sensitive event
  name.
- Listener callbacks receive only the extra arguments passed after
  `eventName`; the event name itself is not passed.
- `off(eventName)` removes all listeners registered by the calling plugin for
  that event.
- Listeners run on the thread that calls `emit()`. The event bus is cleared
  when gameplay is destroyed and when plugins are reloaded.
- Register with `on()` from `onBeatmapLoaded()` or later, not from
  `onLoad()`: during `onLoad()` the plugin is not yet registered in
  `PluginManager`, so the owner lookup fails and the subscription is ignored.

## Pause/resume registration

```lua
onPause(function() end)
onResume(function() end)
```

These register callbacks for the Android activity lifecycle. They are not
gameplay pause hooks. Multiple callbacks can be registered. Register them from
`onBeatmapLoaded()` or later for the same reason as event-bus subscriptions.

## Math helpers

| Function | Behaviour |
|---|---|
| `lerp(a, b, t)` | `a + (b - a) * t`. Defaults: `a=0`, `b=1`, `t=0.5`. |
| `clamp(value, min, max)` | Clamps `value` to `[min, max]`. |
| `distance(x1, y1, x2, y2)` | Euclidean distance. |
| `angle(x1, y1, x2, y2)` | `atan2(y2-y1, x2-x1)` in degrees. |
| `smoothstep(edge0, edge1, x)` | Hermite smoothstep, clamped to `0`–`1`. |
| `map(value, inMin, inMax, outMin, outMax)` | Linear range remapping. |
| `random(a, b)` | Integer in `[a, b]`; defaults `0`, `1`. |
| `formatNumber(number, decimals)` | Formats with a fixed number of decimals using a dot as the separator. |

Standard Lua `math`, `string`, `table` and `coroutine` libraries remain
available. The dangerous libraries and functions listed in the security
section are removed.

## Table and string helpers

```lua
tableSize(t)
tableKeys(t)
formatNumber(number, decimals)
```

- `tableSize(t)` returns Lua's array length (`#t`) for a table; non-tables
  return `0`.
- `tableKeys(t)` returns a new array containing the non-nil **values** from the
  source table's array part. Despite the name, it does not return the keys.
- `formatNumber()` is also listed under math helpers.

## Security model

The sandbox is created with LuaJ `JsePlatform.standardGlobals()`, then removes:

```text
io, os, debug, package, loadlib, collectgarbage,
rawget, rawset, rawequal, rawlen, setmetatable, getmetatable,
newproxy, module, require, luajava, java, javax,
load, loadstring, dofile, loadfile
```

Plugins therefore have no Java bridge, no file loader outside the plugin data
directory and no access to arbitrary Android APIs. The game API is read-only:
it contains no function for modifying score, timing, PP, replays or submitted
results.

Execution limits are intentionally modest:

- Hooks and their callbacks dispatched through `LuaPlugin` are timed. A call
  that takes longer than 15 ms is logged; it is **not interrupted**. Infinite
  loops can still freeze the game.
- Plugin callbacks normally run on the main thread. Keep per-frame work small
  and schedule longer work through timers or the asynchronous HTTP API.
- Lua errors in a hook are caught and logged so one plugin does not crash the
  other plugins.

## Minimal working example

```lua
name = "Circle Counter"
version = "1.0"
author = "Me"
description = "Counts circle hits for the current beatmap"

local hits = 0
local label = nil

function onBeatmapLoaded(name, artist, difficulty, objectCount)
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

This example deliberately uses only values and hooks that the current build
actually provides. For a broader set of examples, see the
[`examples/`](examples/) folder and the status notes in [`README.md`](README.md).
