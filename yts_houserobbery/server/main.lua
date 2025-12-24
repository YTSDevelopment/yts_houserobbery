ESX = exports['es_extended']:getSharedObject()

local cooldowns = {}  

RegisterServerEvent('yts_houserobbery:startJob')
AddEventHandler('yts_houserobbery:startJob', function()
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    local identifier = xPlayer.identifier
    local currentTime = os.time() * 1000  
    
    
    local policeCount = #ESX.GetExtendedPlayers('job', Config.PoliceJobName)
    if policeCount < Config.MinPolice then
        TriggerClientEvent('esx:showNotification', src, 'Not enough police online (' .. policeCount .. '/' .. Config.MinPolice .. ')!')
        return
    end

   
    local cooldownMs = Config.CooldownTime * 60000
    if cooldowns[identifier] and (currentTime - cooldowns[identifier]) < cooldownMs then
        local remainingMs = cooldownMs - (currentTime - cooldowns[identifier])
        local remainingMin = math.ceil(remainingMs / 60000)  
        TriggerClientEvent('esx:showNotification', src, 'You must wait ' .. remainingMin .. ' minutes before requesting another job!')
        return
    end

    if #Config.Houses > 0 then
        local houseIndex = math.random(1, #Config.Houses)
        TriggerClientEvent('yts_houserobbery:setHouse', src, Config.Houses[houseIndex])
        cooldowns[identifier] = currentTime  
    else
        TriggerClientEvent('esx:showNotification', src, 'No houses configured!')
    end   
end)

RegisterServerEvent('yts_houserobbery:alertPolice')
AddEventHandler('yts_houserobbery:alertPolice', function(streetName)
    local xPlayers = ESX.GetExtendedPlayers('job', 'police')
    for _, xPlayer in pairs(xPlayers) do
        TriggerClientEvent('esx:showNotification', xPlayer.source, 'House robbery in progress near ' .. streetName .. '!')
    end
end)

ESX.RegisterServerCallback('yts_houserobbery:getLoot', function(source, cb, spot)
    local xPlayer = ESX.GetPlayerFromId(source)
    local nothingChance = spot.nothingChance or 0.2
    if math.random() < nothingChance then
        cb(nil, 0)  
        return
    end

    
    local totalChance = 0.0
    for _, item in ipairs(spot.items) do
        totalChance = totalChance + item.chance
    end

    local rand = math.random() * totalChance
    local cumulative = 0.0
    for _, item in ipairs(spot.items) do
        cumulative = cumulative + item.chance
        if rand <= cumulative then
            local quantity = math.random(item.min, item.max)
            xPlayer.addInventoryItem(item.name, quantity)
            cb(item.name, quantity)
            return
        end
    end

    cb(nil, 0)  
end)

ESX.RegisterServerCallback('yts_houserobbery:hasLockpick', function(source, cb)
    local xPlayer = ESX.GetPlayerFromId(source)
    cb(xPlayer.getInventoryItem(Config.LockpickItem).count > 0)
end)

RegisterServerEvent('yts_houserobbery:consumeLockpick')
AddEventHandler('yts_houserobbery:consumeLockpick', function(isFail)
    local xPlayer = ESX.GetPlayerFromId(source)
    if isFail then
        
        xPlayer.removeInventoryItem(Config.LockpickItem, 1)
    else
        
        xPlayer.removeInventoryItem(Config.LockpickItem, 1)
    end
end)