-- DRL Enhancer 1.0.0 | Author: vagnerpnf | VISE
local held, elapsed, visible = false, 1, 0
local message = ""
local key = vise.joaat("light_override_vehicle_intensity")
local function status(s)
    if s == message then return end
    message, visible = s, 2
    vise.log("[DRL Enhancer | vagnerpnf] "..s)
end
local function reset(s)
    if held then
        local ok, cleared = pcall(vise.native.call,"VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE","u32->b",key)
        if not ok or not cleared then
            status("Falha ao restaurar luzes")
            return
        end
        held = false
    end
    status(s)
end
vise.on_tick(function(dt)
    visible = math.max(0,visible-dt)
    if not vise.native.available() then return end
    elapsed = elapsed + dt
    if elapsed < 0.25 then return end
    elapsed = 0
    local ok, hour = pcall(vise.native.call,"CLOCK::GET_CLOCK_HOURS","->i32")
    if not ok or type(hour) ~= "number" or hour ~= hour or hour < 0 or hour >= 24 then
        reset("Relogio indisponivel")
        return
    end
    local day = hour >= 7 and hour < 18
    local gain = day and 30 or 16
    local label = day and "30x | Dia / Day" or "16x | Noite / Night"
    local read, base = pcall(vise.native.call,"VISE::_GET_TIMECYCLE_VAR","u32->f32",key)
    if not read or type(base) ~= "number" or base ~= base or base < 0 or base > 100 then
        reset("Intensidade indisponivel")
        return
    end
    local target = math.max(base, math.min(64,base*gain))
    local good, accepted = pcall(vise.native.call,"VISE::_SET_TIMECYCLE_VAR_OVERRIDE","u32,f32->b",key,target)
    if not good or not accepted then reset("Ajuste indisponivel") return end
    if not held or message ~= label then vise.log("[DRL Enhancer | vagnerpnf] base="..tostring(base).." alvo="..tostring(target)) end
    held = true
    status(label)
end)
vise.ui.on_hud(function()
    if visible <= 0 then return end
    vise.ui.draw_rect(30,80,430,40,0.02,0.03,0.05,0.92,6)
    vise.ui.draw_text(42,91,"DRL | vagnerpnf | "..message,0.7,0.95,1,1)
end)
vise.on_unload(function(reason)
    if reason ~= "shutdown" then reset("Original") end
end)



