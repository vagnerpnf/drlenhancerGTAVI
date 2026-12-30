-- DRL Enhancer 1.1.0 | vagnerpnf | VISE
local key = vise.joaat("light_override_vehicle_intensity")
local held, elapsed = false, 1

local function reset()
    if not held then return end
    local ok, cleared = pcall(vise.native.call, "VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", key)
    if ok and cleared then held = false end
end

local function gainAt(hour, minute)
    local time = hour * 60 + minute
    if time >= 7 * 60 and time < 18 * 60 then return 30 end
    if time >= 18 * 60 and time < 19 * 60 + 35 then return 8 end
    return 2
end

local function valid(value, limit)
    return type(value) == "number" and value >= 0 and value < limit
end

vise.on_tick(function(dt)
    if not vise.native.available() then return end
    elapsed = elapsed + dt
    if elapsed < 0.25 then return end
    elapsed = 0

    local okH, hour = pcall(vise.native.call, "CLOCK::GET_CLOCK_HOURS", "->i32")
    local okM, minute = pcall(vise.native.call, "CLOCK::GET_CLOCK_MINUTES", "->i32")
    if not okH or not valid(hour, 24) or not okM or not valid(minute, 60) then
        reset()
        return
    end

    local read, base = pcall(vise.native.call, "VISE::_GET_TIMECYCLE_VAR", "u32->f32", key)
    if not read or type(base) ~= "number" or base ~= base or base < 0 or base > 100 then
        reset()
        return
    end
    -- Preserve the original intensity cap.
    local target = math.max(base, math.min(64, base * gainAt(hour, minute)))
    local good, accepted = pcall(vise.native.call, "VISE::_SET_TIMECYCLE_VAR_OVERRIDE", "u32,f32->b", key, target)
    if not good or not accepted then
        reset()
        return
    end
    held = true
end)

vise.on_unload(function(reason)
    if reason ~= "shutdown" then reset() end
end)
