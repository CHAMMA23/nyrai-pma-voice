-- A modified sender targeting everyone is muted outside server-approved peers.
local known, allowed, inMatch, expires = {}, {}, false, 0
local setVolume = MumbleSetVolumeOverrideByServerId
local refreshTargets = addNearbyPlayers
local volumes = {}

local function volumeFor(src, volume)
    if volumes[src] ~= volume then
        volumes[src] = volume
        setVolume(src, volume)
    end
end

local function audible(src)
    return src == playerServerId or GetGameTimer() < expires and allowed[src] == true
end

function MumbleSetVolumeOverrideByServerId(src, volume)
    volumeFor(src, audible(src) and volume or 0.0)
end

local function apply()
    local muted = exports['pma-voice']:getMutedPlayers()
    local matchMuted = {}
    if GetResourceState('hopouts') == 'started' then
        local _
        _, matchMuted = exports.hopouts:GetVoicePeers()
        matchMuted = matchMuted or {}
    end
    for src in pairs(known) do
        if src ~= playerServerId then
            volumeFor(
                src,
                audible(src) and not muted[src] and not matchMuted[src] and (inMatch and 1.0 or -1.0) or 0.0
            )
        end
    end
end

RegisterNetEvent('pma-voice:topology', function(additions, removals, reset)
    if source ~= 65535 then
        return
    end
    if reset then
        known = {}
    end
    for _, src in ipairs(additions) do
        known[src] = true
        if not audible(src) then
            volumeFor(src, 0.0)
        end
    end
    for _, src in ipairs(removals) do
        known[src], allowed[src] = nil, nil
        volumeFor(src, 0.0)
    end
    apply()
end)

RegisterNetEvent('pma-voice:policy', function(peers, match)
    if source ~= 65535 then
        return
    end
    allowed, inMatch, expires = {}, match == true, GetGameTimer() + 6000
    for _, src in ipairs(peers) do
        allowed[src], known[src] = true, true
    end
    apply()
end)

function addNearbyPlayers()
    refreshTargets()
    -- Reapply denies after the reference camera/match volume overrides.
    -- Only explicit authorized peer targets are kept for transmission.
    MumbleClearVoiceTargetPlayers(voiceTarget)
    MumbleClearVoiceTargetChannels(voiceTarget)
    if LocalPlayer.state.disableProximity then
        return
    end
    local own = LocalPlayer.state.assignedChannel
    if own then
        MumbleAddVoiceTargetChannel(voiceTarget, own)
    end
    if GetGameTimer() < expires then
        for src in pairs(allowed) do
            MumbleAddVoiceTargetPlayerByServerId(voiceTarget, src)
        end
    end
    apply()
end

AddEventHandler('hopouts:voiceMuteChanged', function(src)
    volumes[src] = nil
    apply()
end)

CreateThread(function()
    while true do
        TriggerServerEvent('pma-voice:requestPolicy')
        apply()
        Wait(5000)
    end
end)

AddEventHandler('onClientResourceStop', function(resource)
    if resource == GetCurrentResourceName() then
        for src in pairs(known) do
            setVolume(src, -1.0)
        end
    end
end)
