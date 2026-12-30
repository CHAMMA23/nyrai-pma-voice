-- Match targets use server IDs, including peers outside OneSync ped scope.
-- Phones stay disabled; this extends the existing proximity target refresh.
local previous, listened, globalMuted = {}, {}, {}
local refreshProximity = addNearbyPlayers
function addNearbyPlayers()
    refreshProximity()
    local data, muted
    if GetResourceState('hopouts') == 'started' then
        data, muted = exports.hopouts:GetVoicePeers()
    end
    if not data and GetResourceState('ranked') == 'started' then
        data, muted = exports.ranked:GetVoicePeers()
    end
    -- Clear explicit player targets left by the previous phase, then restore
    -- any radio/call targets before applying the current match roster.
    if data or next(previous) then
        globalMuted = exports['pma-voice']:getMutedPlayers()
        MumbleClearVoiceTargetPlayers(voiceTarget)
        addVoiceTargets((radioPressed and isRadioEnabled()) and radioData or {}, callData or {})
    end
    local current, allowed = {}, {}
    if data then
        for _, src in ipairs(data.peers) do
            allowed[src] = true
        end
        for _, src in ipairs(data.all) do
            if src ~= playerServerId then
                current[src] = true
                local audible = allowed[src] and not muted[src] and not globalMuted[src]
                MumbleSetVolumeOverrideByServerId(src, audible and 1.0 or 0.0)
                local channel = MumbleGetVoiceChannelFromServerId(src)
                if audible then
                    MumbleAddVoiceTargetPlayerByServerId(voiceTarget, src)
                    if channel and channel >= 0 then
                        if listened[src] and listened[src] ~= channel then
                            MumbleRemoveVoiceChannelListen(listened[src])
                        end
                        MumbleAddVoiceChannelListen(channel)
                        listened[src] = channel
                    end
                elseif listened[src] then
                    MumbleRemoveVoiceChannelListen(listened[src])
                    listened[src] = nil
                end
            end
        end
    end
    for src in pairs(previous) do
        if not current[src] then
            MumbleSetVolumeOverrideByServerId(src, globalMuted[src] and 0.0 or -1.0)
            if listened[src] then
                MumbleRemoveVoiceChannelListen(listened[src])
                listened[src] = nil
            end
        end
    end
    previous = current
end
AddEventHandler('onClientResourceStop', function(resource)
    if resource ~= 'hopouts' and resource ~= 'ranked' and resource ~= GetCurrentResourceName() then
        return
    end
    for src in pairs(previous) do
        MumbleSetVolumeOverrideByServerId(src, globalMuted[src] and 0.0 or -1.0)
    end
    for _, channel in pairs(listened) do
        MumbleRemoveVoiceChannelListen(channel)
    end
    previous, listened = {}, {}
end)
