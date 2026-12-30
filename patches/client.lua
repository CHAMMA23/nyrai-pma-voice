local sourcePlayer = LocalPlayer

---@type table<string, fun(value: any)>
local stateHandlers = {
    voiceIntent = function(value)
        TriggerServerEvent('pma-voice:setVoiceIntentState', value)
    end,
    proximity = function(value)
        TriggerServerEvent('pma-voice:setProximityState', value.index, value.distance, value.mode == 'Custom')
    end,
    disableRadio = function(value)
        TriggerServerEvent('pma-voice:setDisableRadioState', value)
    end,
    radioActive = function(value)
        TriggerServerEvent('pma-voice:setRadioActiveState', value)
    end,
}

for _, volumeType in ipairs({ 'radio', 'call', 'click_on', 'click_off' }) do
    stateHandlers[volumeType] = function(value)
        TriggerServerEvent('pma-voice:setVolumeState', value, volumeType)
    end
end

---@param value any
---@return string
local function formatValue(value)
    if type(value) == 'table' then
        return json.encode(value)
    end

    return tostring(value)
end

---@param key string
---@param value any
---@return boolean routed
local function routeToServer(key, value)
    local handler = stateHandlers[key]
    if not handler then
        return false
    end

    logger.verbose('[patches] Routing state %s to server, value: %s', key, formatValue(value))
    handler(value)
    return true
end

---@param key string
---@param value any
---@param replicated boolean?
local function patchedSet(_, key, value, replicated)
    if routeToServer(key, value) then
        logger.verbose('[patches] Applying state %s locally unreplicated, value: %s', key, formatValue(value))
        sourcePlayer.state:set(key, value, false)
        return
    end

    logger.error(
        '[patches] Unrouted state set %s (replicated: %s), value: %s',
        key,
        tostring(replicated),
        formatValue(value)
    )
end

local patchedState = setmetatable({}, {
    __index = function(_, key)
        if key == 'set' then
            return patchedSet
        end

        return sourcePlayer.state[key]
    end,
    __newindex = function(_, key, value)
        if routeToServer(key, value) then
            logger.verbose(
                '[patches] Applying state %s locally unreplicated, value: %s',
                key,
                formatValue(value)
            )
            sourcePlayer.state:set(key, value, false)
            return
        end

        logger.error('[patches] Unrouted state assignment %s, value: %s', key, formatValue(value))
    end,
})

LocalPlayer = setmetatable({}, {
    __index = function(_, key)
        if key == 'state' then
            return patchedState
        end

        return sourcePlayer[key]
    end,
    __newindex = function(_, key, value)
        sourcePlayer[key] = value
    end,
})
