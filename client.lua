local QBCore = exports['qb-core']:GetCoreObject()

local TabletOpen = false
local NpcPed = nil

-- Mission State Machine
local Mission = {
  active = false,
  contractId = nil,
  contract = nil,
  difficulty = nil,           -- easy/medium/hard
  missionPlate = nil,         -- Unique plate assigned by server
  candidates = {},            -- All 3 candidate locations
  trueLocation = nil,         -- The actual spawn location
  candidateBlips = {},        -- Blip IDs for ? marks
  searchAreaBlip = nil,       -- Blip ID for search area (when found)
  searchBlips = {},           -- Old search blips (deprecated, keep for compat)
  dropoffBlip = nil,
  vehicle = nil,
  vehicleNetId = nil,
  vehicleFound = false,       -- Has vehicle been spawned yet?
  vehicleCollected = false,   -- Is player in the vehicle?
  stage = 'idle',             -- idle/candidates/found/returning
  lastSignalWarning = 0,      -- Timestamp of last "signal weakening" message
}

-- NPC Ped Config
local PED_MODEL = 'CSB_RafDeAngelis'
local PED_LOCATION = vector4(2906.63, 4502.01, 50.83, 263.9)

-- Load and spawn NPC ped
local function SpawnChopShopPed()
  if NpcPed ~= nil and DoesEntityExist(NpcPed) then
    return
  end

  RequestModel(GetHashKey(PED_MODEL))
  while not HasModelLoaded(GetHashKey(PED_MODEL)) do
    Wait(10)
  end

  NpcPed = CreatePed(4, GetHashKey(PED_MODEL), PED_LOCATION.x, PED_LOCATION.y, PED_LOCATION.z, PED_LOCATION.w, true, false)

  if NpcPed ~= 0 then
    SetBlockingOfNonTemporaryEvents(NpcPed, true)
    TaskStartScenarioInPlace(NpcPed, 'WORLD_HUMAN_MOBILE', 0, true)

    -- Add ox_target interaction
    exports.ox_target:addLocalEntity(NpcPed, {
      {
        name = 'chopshop_tablet',
        icon = 'fas fa-mobile',
        label = 'Open Chopshop Tablet',
        distance = 2.0,
        onSelect = OpenTablet,
      },
    })
  end
end

-- Open tablet UI
local function OpenTablet()
  if TabletOpen then return end

  TabletOpen = true
  SetNuiFocus(true, true)
  SendNUIMessage({ action = 'open' })

  -- Request initial data
  TriggerServerEvent('chop:requestContracts')
  TriggerServerEvent('chop:requestPlayerData')

  HandleUIKeyPress()
end

-- Close tablet UI
-- NOTE: Closing tablet does NOT cancel mission
-- Mission state is unaffected - player can reopen to see "Active Contract"
-- Only CancelMission() actually cancels the mission
local function CloseTablet()
  if not TabletOpen then return end

  TabletOpen = false
  SetNuiFocus(false, false)
  SendNUIMessage({ action = 'close' })
end

-- Toggle tablet
local function ToggleTablet()
  if TabletOpen then
    CloseTablet()
  else
    OpenTablet()
  end
end

-- Handle UI key press to close
local function HandleUIKeyPress()
  CreateThread(function()
    while TabletOpen do
      Wait(0)

      if IsControlJustReleased(0, 322) then -- ESC
        CloseTablet()
        break
      end
    end
  end)
end

-- Clean up all mission-related entities
local function CleanupMission()
  -- Remove candidate blips
  for _, blipId in ipairs(Mission.candidateBlips) do
    if DoesBlipExist(blipId) then
      RemoveBlip(blipId)
    end
  end
  Mission.candidateBlips = {}

  -- Remove search area blip
  if Mission.searchAreaBlip and DoesBlipExist(Mission.searchAreaBlip) then
    RemoveBlip(Mission.searchAreaBlip)
  end
  Mission.searchAreaBlip = nil

  -- Remove dropoff blip
  if Mission.dropoffBlip and DoesBlipExist(Mission.dropoffBlip) then
    RemoveBlip(Mission.dropoffBlip)
  end
  Mission.dropoffBlip = nil

  -- Delete vehicle
  if Mission.vehicle and DoesEntityExist(Mission.vehicle) then
    DeleteEntity(Mission.vehicle)
  end
  Mission.vehicle = nil
  Mission.vehicleNetId = nil

  -- Remove return zone
  exports.ox_target:removeZone('return_zone_chopshop')
end

-- Reset mission state to idle
local function ResetMission()
  CleanupMission()

  Mission.active = false
  Mission.contractId = nil
  Mission.contract = nil
  Mission.difficulty = nil
  Mission.missionPlate = nil
  Mission.candidates = {}
  Mission.trueLocation = nil
  Mission.vehicleFound = false
  Mission.vehicleCollected = false
  Mission.lastSignalWarning = 0
  Mission.stage = 'idle'
end

-- Cancel mission from tablet
local function CancelMission()
  if not Mission.active then
    return
  end

  -- **MITIGATION #6: Notify server to mark vehicle as invalid**
  -- This prevents player from delivering a cancelled mission vehicle
  TriggerServerEvent('chop:cancelMission')

  -- **MITIGATION #6: Delete vehicle immediately + mark as non-mission**
  if Mission.vehicle and DoesEntityExist(Mission.vehicle) then
    SetEntityAsMissionEntity(Mission.vehicle, false, false)
    DeleteEntity(Mission.vehicle)
  end

  ResetMission()
  QBCore.Functions.Notify('Mission cancelled', 'error', 3000)
end

-- Create candidate blips with question marks
local function CreateCandidateBlips(locations)
  Mission.candidates = locations

  for i, loc in ipairs(locations) do
    local blip = AddBlipForCoord(loc.x, loc.y, loc.z)
    SetBlipAsNoGps(blip)
    SetBlipSprite(blip, Config.UnknownBlip.sprite)
    SetBlipColour(blip, Config.UnknownBlip.color)
    SetBlipScale(blip, Config.UnknownBlip.scale)
    SetBlipAsShortRange(blip, false)
    AddTextComponentString('Unknown #' .. i)
    BeginTextCommandDisplayHelp(0)
    EndTextCommandDisplayHelp(0, false, true, -1)

    table.insert(Mission.candidateBlips, blip)
  end

  QBCore.Functions.Notify('Search for the marked locations. One contains the target.', 'info', 5000)
end

-- Change blip to search area indicator
local function ChangeBlipToSearchArea(blip, location)
  if DoesBlipExist(blip) then
    RemoveBlip(blip)
  end

  Mission.searchAreaBlip = AddBlipForCoord(location.x, location.y, location.z)
  SetBlipAsNoGps(Mission.searchAreaBlip)
  SetBlipSprite(Mission.searchAreaBlip, Config.SearchAreaBlip.sprite)
  SetBlipColour(Mission.searchAreaBlip, Config.SearchAreaBlip.color)
  SetBlipScale(Mission.searchAreaBlip, Config.SearchAreaBlip.scale)
  SetBlipRoute(Mission.searchAreaBlip, true)
  SetBlipAsShortRange(Mission.searchAreaBlip, false)
  AddTextComponentString('Search Area')
  BeginTextCommandDisplayHelp(0)
  EndTextCommandDisplayHelp(0, false, true, -1)
end

-- Remove a false candidate blip
local function RemoveCandidateBlip(index)
  if Mission.candidateBlips[index] and DoesBlipExist(Mission.candidateBlips[index]) then
    RemoveBlip(Mission.candidateBlips[index])
    Mission.candidateBlips[index] = nil
  end
end

-- Spawn vehicle at location with mission plate
local function SpawnVehicle(modelName, location)
  RequestModel(GetHashKey(modelName))
  while not HasModelLoaded(GetHashKey(modelName)) do
    Wait(10)
  end

  Mission.vehicle = CreateVehicle(GetHashKey(modelName), location.x, location.y, location.z, location.w, true, false)

  if Mission.vehicle ~= 0 then
    SetEntityAsMissionEntity(Mission.vehicle, true, true)
    TaskStartScenarioInPlace(GetPedInVehicleSeat(Mission.vehicle, -1), 'WORLD_HUMAN_MOBILE', 0, true)
    TriggerEvent('vehiclekeys:client:SetOwner', GetVehicleNumberPlateText(Mission.vehicle))

    -- Set mission plate (server-assigned for anti-cheat)
    if Mission.missionPlate then
      SetVehicleNumberPlateText(Mission.vehicle, Mission.missionPlate)
    end

    -- Store network ID for validation
    Mission.vehicleNetId = NetworkGetNetworkIdFromEntity(Mission.vehicle)
    Mission.vehicleFound = true
  end
end

-- Create return zone with ox_target
local function CreateReturnZone()
  exports.ox_target:addBoxZone({
    name = 'return_zone_chopshop',
    coords = vector3(Config.ReturnLocation.x, Config.ReturnLocation.y, Config.ReturnLocation.z),
    size = vector3(10.0, 10.0, 5.0),
    rotation = 0,
    debug = false,
    options = {
      {
        name = 'return_vehicle',
        icon = 'fas fa-check-circle',
        label = 'Return Vehicle',
        distance = 10.0,
        onSelect = ReturnVehicle,
        canInteract = function()
          return Mission.active and Mission.vehicle and DoesEntityExist(Mission.vehicle)
        end,
      },
    },
  })
end

-- Return vehicle to chop shop
local function ReturnVehicle()
  if not Mission.active or not Mission.vehicle or not DoesEntityExist(Mission.vehicle) then
    return
  end

  local playerPed = PlayerPedId()
  local vehicleDriver = GetPedInVehicleSeat(Mission.vehicle, -1)

  -- Validate player is driver of spawned vehicle
  if playerPed ~= vehicleDriver then
    QBCore.Functions.Notify('You must be the driver of the vehicle', 'error', 3000)
    return
  end

  -- Validate it's the correct vehicle by network ID
  if NetworkGetNetworkIdFromEntity(Mission.vehicle) ~= Mission.vehicleNetId then
    QBCore.Functions.Notify('This is not the target vehicle', 'error', 3000)
    return
  end

  Mission.stage = 'returning'

  -- Show progress bar (using exports.ox_lib if available, or custom)
  if GetResourceState('ox_lib') == 'started' then
    local progress = exports.ox_lib:progress({
      duration = 3000,
      label = 'Returning vehicle...',
      useWhileDead = false,
      canCancel = false,
      disable = {
        car = true,
        move = true,
      },
    })

    if not progress then
      Mission.stage = 'found'
      return
    end
  else
    -- Fallback: simple wait
    QBCore.Functions.Notify('Returning vehicle...', 'info', 3000)
    Wait(3000)
  end

  -- Freeze vehicle during handover
  FreezeEntityPosition(Mission.vehicle, true)

  -- Get vehicle plate for validation
  local vehiclePlate = GetVehicleNumberPlateText(Mission.vehicle)

  -- Complete mission (send plate to server for anti-cheat validation)
  TriggerServerEvent('chop:completeMission', Mission.contractId, Mission.vehicleNetId, vehiclePlate)
  ResetMission()
end

-- Start mission - pick 3 random locations
local function StartMission(contract)
  if Mission.active then
    return
  end

  Mission.active = true
  Mission.contractId = contract.id
  Mission.contract = contract
  Mission.difficulty = contract.difficulty
  Mission.stage = 'candidates'
  CloseTablet()

  -- Get spawn pool for this difficulty
  local pool = Config.SpawnPoolsByDifficulty[Mission.difficulty]

  if not pool or #pool < 3 then
    QBCore.Functions.Notify('Error: Not enough spawn locations', 'error', 5000)
    ResetMission()
    return
  end

  -- Shuffle pool and pick 3 unique candidates
  local candidates = {}
  local shuffled = {}

  for _, loc in ipairs(pool) do
    table.insert(shuffled, loc)
  end

  -- Fisher-Yates shuffle
  for i = #shuffled, 2, -1 do
    local j = math.random(i)
    shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
  end

  -- Pick first 3 (or fewer if not enough)
  for i = 1, math.min(3, #shuffled) do
    table.insert(candidates, shuffled[i])
  end

  -- Pick true location
  Mission.trueLocation = candidates[math.random(#candidates)]

  -- Create question mark blips for all candidates
  CreateCandidateBlips(candidates)

  -- Monitor player proximity
  MonitorProximity()
end

-- Monitor player proximity to candidates and true location
local function MonitorProximity()
  CreateThread(function()
    while Mission.active and Mission.stage ~= 'idle' do
      Wait(500)

      if not Mission.active then
        break
      end

      local playerPed = PlayerPedId()
      local playerCoords = GetEntityCoords(playerPed)

      -- Stage: candidates → Check proximity to all candidates
      if Mission.stage == 'candidates' then
        -- Check false candidates (10m radius)
        for i, candidate in ipairs(Mission.candidates) do
          if candidate ~= Mission.trueLocation and #(playerCoords - vector3(candidate.x, candidate.y, candidate.z)) < Config.VehicleSpawn.candidateRadius then
            QBCore.Functions.Notify('Not here — try somewhere else.', 'warning', 3000)
            RemoveCandidateBlip(i)
            Mission.candidates[i] = nil  -- Mark as checked
          end
        end

        -- Check true location (50m radius)
        if #(playerCoords - vector3(Mission.trueLocation.x, Mission.trueLocation.y, Mission.trueLocation.z)) < Config.VehicleSpawn.searchRadius then
          QBCore.Functions.Notify('You\'re close. Search the area for the vehicle.', 'success', 5000)

          -- Change all remaining blips to search area
          for _, blipId in ipairs(Mission.candidateBlips) do
            if DoesBlipExist(blipId) then
              RemoveBlip(blipId)
            end
          end
          Mission.candidateBlips = {}

          -- Create search area blip
          ChangeBlipToSearchArea(nil, Mission.trueLocation)

          -- Add return blip
          Mission.dropoffBlip = AddBlipForCoord(Config.ReturnLocation.x, Config.ReturnLocation.y, Config.ReturnLocation.z)
          SetBlipRoute(Mission.dropoffBlip, true)
          SetBlipSprite(Mission.dropoffBlip, 227)
          SetBlipColour(Mission.dropoffBlip, 2)
          SetBlipScale(Mission.dropoffBlip, 0.8)

          -- Spawn vehicle
          SpawnVehicle(Mission.contract.carName, Mission.trueLocation)

          -- Create return zone
          CreateReturnZone()

          Mission.stage = 'found'
        end
      end

      -- Stage: found → Check if player is in vehicle or left search area
      if Mission.stage == 'found' and Mission.vehicle and DoesEntityExist(Mission.vehicle) then
        local vehicleCoords = GetEntityCoords(Mission.vehicle)
        local playerVehicle = GetVehiclePedIsIn(playerPed, false)
        
        -- Check if player got in the vehicle
        if playerVehicle == Mission.vehicle and not Mission.vehicleCollected then
          Mission.vehicleCollected = true
          -- Clear search blips, show return blip only
          if Mission.searchAreaBlip and DoesBlipExist(Mission.searchAreaBlip) then
            RemoveBlip(Mission.searchAreaBlip)
            Mission.searchAreaBlip = nil
          end
          QBCore.Functions.Notify('Vehicle collected. Return to the chop shop.', 'success', 3000)
        end
        
        -- Only check abandonment if player hasn't collected vehicle
        if not Mission.vehicleCollected then
          local distanceToVehicle = #(playerCoords - vehicleCoords)
          local distanceToSearchArea = #(playerCoords - vector3(Mission.trueLocation.x, Mission.trueLocation.y, Mission.trueLocation.z))
          
          -- Left search area without collecting vehicle
          if distanceToSearchArea > Config.VehicleSpawn.searchRadius then
            -- Search area blip stays active (player can come back)
            
            -- Subtle hint: "Signal weakening..." (only every 30 seconds)
            local currentTime = GetGameTimer()
            if currentTime - Mission.lastSignalWarning > 30000 then
              QBCore.Functions.Notify('Signal weakening... return to search area.', 'warning', 3000)
              Mission.lastSignalWarning = currentTime
            end
          end
        else
          -- Player has vehicle, check for despawn if driven too far
          if #(playerCoords - vehicleCoords) > Config.VehicleSpawn.despawnRadius then
            QBCore.Functions.Notify('You\'ve driven too far from the return point!', 'error', 5000)
            DeleteEntity(Mission.vehicle)
            Mission.vehicle = nil
            Mission.vehicleNetId = nil
            Mission.vehicleFound = false
            Mission.vehicleCollected = false
            
            -- Return to candidates stage
            Mission.stage = 'candidates'
            CreateCandidateBlips(Mission.candidates)
          end
        end
      end
    end
  end)
end

-- Open tablet command
RegisterCommand('chopshop', function()
  ToggleTablet()
end, false)

-- Open tablet with /tablet alias
RegisterCommand('tablet', function()
  ToggleTablet()
end, false)

-- NUI Callback: Close UI
RegisterNUICallback('closeUI', function(data, cb)
  CloseTablet()
  cb({ success = true })
end)

-- NUI Callback: Request contracts
RegisterNUICallback('requestContracts', function(data, cb)
  TriggerServerEvent('chop:requestContracts')
  cb({ success = true })
end)

-- NUI Callback: Request player data
RegisterNUICallback('requestPlayerData', function(data, cb)
  TriggerServerEvent('chop:requestPlayerData')
  cb({ success = true })
end)

-- NUI Callback: Accept contract
RegisterNUICallback('acceptContract', function(data, cb)
  TriggerServerEvent('chop:acceptContract', data.contractId, function(response)
    if response.success then
      -- Store mission plate from server
      response.contract.missionPlate = response.missionPlate
      StartMission(response.contract)
    end
    cb(response)
  end)
end)

-- NUI Callback: Cancel mission
RegisterNUICallback('cancelMission', function(data, cb)
  CancelMission()
  cb({ success = true })
end)

-- NUI Callback: Open GPS
RegisterNUICallback('openGPS', function(data, cb)
  if Mission.active then
    SetNewWaypoint(Config.ReturnLocation.x, Config.ReturnLocation.y)
  end
  cb({ success = true })
end)

-- Server Events
RegisterNetEvent('chop:setContracts')
AddEventHandler('chop:setContracts', function(contracts)
  SendNUIMessage({
    action = 'setContracts',
    data = contracts,
  })
end)

RegisterNetEvent('chop:setPlayerStatus')
AddEventHandler('chop:setPlayerStatus', function(status)
  SendNUIMessage({
    action = 'setPlayerStatus',
    data = status,
  })
end)

RegisterNetEvent('chop:missionCompleted')
AddEventHandler('chop:missionCompleted', function(repGained, payoutGained)
  ResetMission()
  QBCore.Functions.Notify('Mission completed! +' .. repGained .. ' rep, $' .. payoutGained, 'success', 5000)
  OpenTablet()
end)

-- **MITIGATION #7: Handle mission expiry (30 min timeout)**
RegisterNetEvent('chop:cleanupExpiredMission')
AddEventHandler('chop:cleanupExpiredMission', function()
  -- Force cleanup of expired mission
  if Mission.active then
    ResetMission()
  end
end)

-- Export to open tablet from other scripts
exports('openTablet', OpenTablet)
exports('closeTablet', CloseTablet)

-- **MITIGATION #7: Clean up on resource stop**
AddEventHandler('onResourceStop', function(resourceName)
  if resourceName ~= GetCurrentResourceName() then
    return
  end

  -- Delete any active mission vehicle
  if Mission.vehicle and DoesEntityExist(Mission.vehicle) then
    DeleteEntity(Mission.vehicle)
  end

  -- Remove all blips
  CleanupMission()

  -- Close tablet if open
  if TabletOpen then
    CloseTablet()
  end

  -- Delete NPC
  if NpcPed and DoesEntityExist(NpcPed) then
    DeleteEntity(NpcPed)
  end
end)

-- Spawn NPC on resource start
CreateThread(function()
  Wait(1000)
  SpawnChopShopPed()
end)

-- **MITIGATION #7: Clean up on resource stop**
AddEventHandler('onResourceStop', function(resourceName)
  if GetCurrentResourceName() ~= resourceName then
    return
  end

  -- Clean up all mission state
  if Mission.active then
    print('^3[Chop Shop] Cleaning up active mission on resource stop^7')
    ResetMission()
  end

  -- Clean up NPC
  if NpcPed and DoesEntityExist(NpcPed) then
    DeleteEntity(NpcPed)
  end

  -- Close tablet
  if TabletOpen then
    CloseTablet()
  end
end)

-- **MITIGATION #7: Cleanup on resource stop
AddEventHandler('onResourceStop', function(resourceName)
  if GetCurrentResourceName() ~= resourceName then
    return
  end

  -- Force cleanup of all mission entities
  if Mission.active then
    print('^2[Chop Shop] Resource stopping. Cleaning up active mission...^7')
    CleanupMission()
    ResetMission()
  end

  -- Remove all ox_target zones we created
  exports.ox_target:removeZone('return_zone_chopshop')

  print('^2[Chop Shop] Resource stopped. All mission data cleaned.^7')
end)
