local uiReady = promise.new()
function sendUIMessage(message)
    Citizen.Await(uiReady)
    message.uiEnabled = false -- NYRA-I owns the mic indicator; PMA remains audio-only.
    SendNUIMessage(message)
end

RegisterNUICallback('uiReady', function(data, cb)
    uiReady:resolve(true)

    cb('ok')
end)
