-- Resource restarts can happen while Mumble is already connected, so there
-- may be no new mumbleConnected event to initialize the reference client.
CreateThread(function()
    while true do
        if MumbleIsConnected() and not isInitialized and handleInitialState then
            handleInitialState()
        end
        Wait(500)
    end
end)

RegisterCommand('nvm_voicedebug', function()
    local match
    if GetResourceState('hopouts') == 'started' then
        match = exports.hopouts:GetVoicePeers()
    end
    print('[voice] ' .. json.encode({
        connected = MumbleIsConnected(),
        initialized = isInitialized == true,
        source = playerServerId,
        assignedChannel = LocalPlayer.state.assignedChannel,
        actualChannel = MumbleGetVoiceChannelFromServerId(playerServerId),
        talking = MumbleIsPlayerTalking(PlayerId()),
        proximity = MumbleGetTalkerProximity(),
        matchId = match and match.matchId,
        matchPeers = match and match.peers,
    }))
end, false)
