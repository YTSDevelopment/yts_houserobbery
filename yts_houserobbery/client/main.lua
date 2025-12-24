local ped = nil
local currentHouse = nil
local isInside = false
local blip = nil
local pedBlip = nil
local enterTime = 0
local alerted = false
local lootedSpots = {}


Citizen.CreateThread(function()
    local modelHash = Config.Ped.model
    RequestModel(modelHash)
    while not HasModelLoaded(modelHash) do
        Wait(20)
    end
    ped = CreatePed("PED_TYPE_CIVMALE", modelHash, Config.Ped.location.xyz, Config.Ped.location.w, false, true)
    SetEntityInvincible(ped, true)
    FreezeEntityPosition(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    TaskSetBlockingOfNonTemporaryEvents(ped, true)

    exports.ox_target:addLocalEntity(ped, {
        {
            name = 'robbery_contact',
            icon = 'fas fa-mask',
            label = 'Request Robbery Job',
            onSelect = function()
                TriggerServerEvent('yts_houserobbery:startJob')
            end,
            distance = 2.0
        }
    })
end)


Citizen.CreateThread(function()
    while true do
        Wait(0)
        local playerPed = PlayerPedId()
        local playerPos = GetEntityCoords(playerPed)

        if currentHouse then
            if not isInside then
                if #(playerPos - currentHouse.exterior) < 2.0 then
                    ESX.ShowHelpNotification('Press ~INPUT_CONTEXT~ to lockpick the door')
                    if IsControlJustReleased(0, 38) then
                        ESX.TriggerServerCallback('yts_houserobbery:hasLockpick', function(hasItem)
                            if hasItem then
                                SetNuiFocus(true, true)
                                SendNUIMessage({action = 'start'})
                            else
                                ESX.ShowNotification('You need a lockpick to do this!')
                            end
                        end)
                    end
                end
            else
                if not alerted and GetGameTimer() - enterTime > Config.AlertTime then
                    alerted = true
                    local streetHash, _ = GetStreetNameAtCoord(currentHouse.exterior.x, currentHouse.exterior.y, currentHouse.exterior.z)
                    local streetName = GetStreetNameFromHashKey(streetHash)
                    TriggerServerEvent('yts_houserobbery:alertPolice', streetName)
                    ESX.ShowNotification('Police have been alerted!')
                end

                for i, spot in ipairs(currentHouse.lootSpots or {}) do
                    if not lootedSpots[i] and #(playerPos - spot.pos) < 1.5 then
                        ESX.ShowHelpNotification('Press ~INPUT_CONTEXT~ to search here')
                        if IsControlJustReleased(0, 38) then
                            searchLootSpot(i)
                        end
                    end
                end

                if #(playerPos - currentHouse.interior) < 2.0 then
                    ESX.ShowHelpNotification('Press ~INPUT_CONTEXT~ to exit the house')
                    if IsControlJustReleased(0, 38) then
                        DoScreenFadeOut(500)
                        while not IsScreenFadedOut() do Wait(10) end
                        SetEntityCoords(playerPed, currentHouse.exterior)
                        SetEntityHeading(playerPed, currentHouse.interiorHeading + 180.0)
                        if currentHouse.ipl then
                            RemoveIpl(currentHouse.ipl)
                        end
                        DoScreenFadeIn(500)
                        isInside = false
                        completeRobbery()
                    end
                end
            end
        end
    end
end)

function searchLootSpot(spotIndex)
    if lootedSpots[spotIndex] then return end

    local ped = PlayerPedId()
    lootedSpots[spotIndex] = true

    RequestAnimDict(Config.SearchAnimDict)
    while not HasAnimDictLoaded(Config.SearchAnimDict) do Wait(10) end

    TaskPlayAnim(
        ped,
        Config.SearchAnimDict,
        Config.SearchAnim,
        8.0, -8.0,
        -1,
        1,
        0,
        false, false, false
    )

    CreateThread(function()
        local success = lib.progressBar({
            duration = Config.SearchTime,
            label = 'Searching...',
            canCancel = true,
            disable = {
                move = true,
                combat = true,
                car = true
            }
        })

        ClearPedTasks(ped)

        if not success then
            lootedSpots[spotIndex] = false
            return
        end

        
        ESX.TriggerServerCallback('yts_houserobbery:getLoot', function(item, quantity)
            if item then
                ESX.ShowNotification(('You found %sx %s'):format(quantity, item))
            else
                ESX.ShowNotification('You found nothing.')
            end
        end, currentHouse.lootSpots[spotIndex])
    end)
end



function completeRobbery()
    if blip then
        RemoveBlip(blip)
        blip = nil
    end
    currentHouse = nil
    lootedSpots = {}
    alerted = false
    enterTime = 0
    ESX.ShowNotification('Robbery completed. Return to the contact for another job.')
end

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        if ped and DoesEntityExist(ped) then
            exports.ox_target:removeLocalEntity(ped, 'robbery_contact')
            DeleteEntity(ped)
        end
        if pedBlip then
            RemoveBlip(pedBlip)
        end
        if blip then
            RemoveBlip(blip)
        end
    end
end)

RegisterNetEvent('yts_houserobbery:setHouse')
AddEventHandler('yts_houserobbery:setHouse', function(house)
    currentHouse = house
    enterTime = 0
    alerted = false
    lootedSpots = {}
    isInside = false
    ESX.ShowNotification('A house location has been marked on your map.')

    if blip then
        RemoveBlip(blip)
    end
    blip = AddBlipForCoord(currentHouse.exterior)
    SetBlipSprite(blip, 40)
    SetBlipColour(blip, 1)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName('House to Rob')
    EndTextCommandSetBlipName(blip)
end)

RegisterNUICallback('success', function(data, cb)
    SetNuiFocus(false, false)
    TriggerServerEvent('yts_houserobbery:consumeLockpick', false)
    if currentHouse.ipl then
        RequestIpl(currentHouse.ipl)
    end
    DoScreenFadeOut(500)
    while not IsScreenFadedOut() do Wait(10) end
    SetEntityCoords(PlayerPedId(), currentHouse.interior)
    SetEntityHeading(PlayerPedId(), currentHouse.interiorHeading)
    DoScreenFadeIn(500)
    enterTime = GetGameTimer()
    alerted = false
    isInside = true
    
    
    local timeInSeconds = math.floor(Config.AlertTime / 1000)
    ESX.ShowNotification('Lockpick successful! Police will be alerted in ' .. timeInSeconds .. ' seconds.')
    cb('ok')
end)

RegisterNUICallback('fail', function(data, cb)
    SetNuiFocus(false, false)
    if math.random() < Config.ConsumeOnFailChance then
        TriggerServerEvent('yts_houserobbery:consumeLockpick', true)
        ESX.ShowNotification('Lockpick failed and broke!')
    else
        ESX.ShowNotification('Lockpick failed!')
    end
    cb('ok')
end)