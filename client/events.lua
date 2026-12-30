isInitialized = false
local initializing = false

function handleInitialState()
    if initializing or not MumbleIsConnected() then
        return
    end
    initializing = true
    local deadline = GetGameTimer() + 10000
    local channel = LocalPlayer.state.assignedChannel
    while type(channel) ~= 'number' or channel < 1 or channel > 65535 do
        if not MumbleIsConnected() or GetGameTimer() >= deadline then
            initializing = false
            return
        end
        Wait(100)
        channel = LocalPlayer.state.assignedChannel
    end
    local voiceModeData = Cfg.voiceModes[mode]
    MumbleSetTalkerProximity(voiceModeData[1] + 0.0)
    MumbleClearVoiceTarget(voiceTarget)
    MumbleSetVoiceTarget(voiceTarget)
    MumbleSetVoiceChannel(channel)

    while MumbleGetVoiceChannelFromServerId(playerServerId) ~= channel do
        if not MumbleIsConnected() or GetGameTimer() >= deadline then
            initializing = false
            return
        end
        Wait(100)
        MumbleSetVoiceChannel(channel)
    end

    isInitialized = true
    initializing = false

    MumbleAddVoiceTargetChannel(voiceTarget, LocalPlayer.state.assignedChannel)

    addNearbyPlayers()
end

AddEventHandler('mumbleConnected', function(address, isReconnecting)
    logger.info(
        'Connected to mumble server with address of %s, is this a reconnect %s',
        GetConvarInt('voice_hideEndpoints', 1) == 1 and 'HIDDEN' or address,
        isReconnecting
    )

    logger.log('Connecting to mumble, setting targets.')
    -- don't try to set channel instantly, we're still getting data.
    local voiceModeData = Cfg.voiceModes[mode]
    LocalPlayer.state:set('proximity', {
        index = mode,
        distance = voiceModeData[1],
        mode = voiceModeData[2],
    }, true)

    handleInitialState()

    logger.log('Finished connection logic')
end)

AddEventHandler('mumbleDisconnected', function(address)
    isInitialized = false
    logger.info(
        'Disconnected from mumble server with address of %s',
        GetConvarInt('voice_hideEndpoints', 1) == 1 and 'HIDDEN' or address
    )
end)

-- TODO: Convert the last Cfg to a Convar, while still keeping it simple.
AddEventHandler('pma-voice:settingsCallback', function(cb)
    cb(Cfg)
end)
