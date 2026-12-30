-- pma-voice server state routing patch
RegisterNetEvent('pma-voice:setVoiceIntentState', function(value)
    local src = source
    Player(src).state:set('voiceIntent', value, true)
end)

RegisterNetEvent('pma-voice:setProximityState', function(index, distance, custom)
    local src = source
    Player(src).state:set('proximity', { index = index, distance = distance, mode = custom and 'Custom' or 'Default' }, true)
end)

RegisterNetEvent('pma-voice:setDisableRadioState', function(value)
    local src = source
    Player(src).state:set('disableRadio', value, true)
end)

RegisterNetEvent('pma-voice:setRadioActiveState', function(value)
    local src = source
    Player(src).state:set('radioActive', value, true)
end)

RegisterNetEvent('pma-voice:setVolumeState', function(value, volumeType)
    local src = source
    Player(src).state:set(volumeType, value, true)
end)

