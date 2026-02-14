local QBCore = exports['qb-core']:GetCoreObject()

-- Player Rep & Cooldown Storage
local PlayerRep = {}
local PlayerCooldown = {}
local PlayerHeat = {}
local PlayerMission = {}  -- { contractId, citizenid, acceptedAt, missionPlate, difficulty }
local InvalidVehicles = {}  -- Track vehicles from cancelled missions (prevent chop actions)
local PlateCounter = 0    -- Counter for generating unique plates

-- Load player rep from DB
local function LoadPlayerRep(citizenid)
  if PlayerRep[citizenid] then
    return PlayerRep[citizenid]
  end

  local result = MySQL.Sync.fetchAll('SELECT rep FROM player_chop_rep WHERE citizenid = ?', {
    citizenid,
  })

  if result[1] then
    PlayerRep[citizenid] = result[1].rep
  else
    PlayerRep[citizenid] = Config.RepSystem.startingRep
    MySQL.Sync.insert('INSERT INTO player_chop_rep (citizenid, rep) VALUES (?, ?)', {
      citizenid,
      Config.RepSystem.startingRep,
    })
  end

  return PlayerRep[citizenid]
end

-- Save player rep to DB
local function SavePlayerRep(citizenid, rep)
  PlayerRep[citizenid] = rep
  MySQL.Sync.execute('UPDATE player_chop_rep SET rep = ? WHERE citizenid = ?', {
    rep,
    citizenid,
  })
end

-- Generate 4 random contracts with locked status
local function GenerateContracts(citizenid, src)
  local rep = LoadPlayerRep(citizenid)
  local selected = {}
  local poolCopy = {}

  -- Shuffle pool
  for _, contract in ipairs(Config.ContractPool) do
    table.insert(poolCopy, contract)
  end

  for i = #poolCopy, 2, -1 do
    local j = math.random(i)
    poolCopy[i], poolCopy[j] = poolCopy[j], poolCopy[i]
  end

  -- Pick first 4 and add lock status
  for i = 1, math.min(4, #poolCopy) do
    local contract = poolCopy[i]
    local locked = false
    local lockReason = nil

    -- Check if player has enough rep
    if rep < contract.minRep then
      locked = true
      lockReason = 'Requires Rep ' .. contract.minRep
    end

    -- Check if on cooldown
    if IsOnCooldown(src) then
      locked = true
      if lockReason then
        lockReason = lockReason .. ' / On Cooldown'
      else
        lockReason = 'On Cooldown'
      end
    end

    local contractData = {
      id = contract.id,
      carName = contract.carName,
      carClass = contract.carClass,
      difficulty = contract.difficulty,
      payout = contract.payout,
      payoutMax = contract.payoutMax,
      timeLimit = contract.timeLimit,
      thumbnail = contract.thumbnail,
      preview = contract.preview,
      locked = locked,
      lockReason = lockReason,
      tags = contract.tags,
      risks = contract.risks,
      tools = contract.tools,
      minRep = contract.minRep,
      cooldown = 0,
    }

    table.insert(selected, contractData)
  end

  return selected
end

-- Get player rep multiplier
local function GetRepMultiplier(rep)
  local multiplier = 0.8

  for repLevel, mult in pairs(Config.RepMultipliers) do
    if rep >= repLevel then
      multiplier = mult
    end
  end

  return multiplier
end

-- Check if player is on cooldown
local function IsOnCooldown(source)
  if not PlayerCooldown[source] then
    return false
  end

  local timePassed = os.time() - PlayerCooldown[source]
  local cooldownSeconds = Config.RepSystem.cooldownMinutes * 60

  return timePassed < cooldownSeconds
end

-- Server Event: Request Contracts
RegisterNetEvent('chop:requestContracts')
AddEventHandler('chop:requestContracts', function()
  local src = source
  local player = QBCore.Functions.GetPlayer(src)

  if not player then
    return
  end

  -- **MITIGATION #7: Check if mission has timed out**
  if HasMissionTimedOut(src) then
    FailTimedOutMission(src)
  end

  local citizenid = player.PlayerData.citizenid
  local contracts = GenerateContracts(citizenid, src)

  TriggerClientEvent('chop:setContracts', src, contracts)
end)

-- Server Event: Request Player Data
RegisterNetEvent('chop:requestPlayerData')
AddEventHandler('chop:requestPlayerData', function()
  local src = source
  local player = QBCore.Functions.GetPlayer(src)

  if not player then
    return
  end

  -- **MITIGATION #7: Check if mission has timed out**
  if HasMissionTimedOut(src) then
    FailTimedOutMission(src)
  end

  local citizenid = player.PlayerData.citizenid
  local rep = LoadPlayerRep(citizenid)
  local onCooldown = IsOnCooldown(src)
  local heat = PlayerHeat[citizenid] or 0

  local cooldownRemaining = 0
  if onCooldown then
    local timePassed = os.time() - PlayerCooldown[src]
    local cooldownSeconds = Config.RepSystem.cooldownMinutes * 60
    cooldownRemaining = math.ceil((cooldownSeconds - timePassed) / 60)
  end

  local status = {
    active = false,
    cooldown = cooldownRemaining,
    reputation = rep,
    policeHeat = heat,
  }

  TriggerClientEvent('chop:setPlayerStatus', src, status)
end)

-- Generate unique mission plate
local function GenerateMissionPlate()
  PlateCounter = PlateCounter + 1
  if PlateCounter > 9999 then PlateCounter = 1 end
  return string.format(Config.MissionPlateFormat, PlateCounter)
end

-- Check if mission has timed out (stuck for 30+ minutes)
local function HasMissionTimedOut(src)
  if not PlayerMission[src] then
    return false
  end
  
  local missionAge = os.time() - PlayerMission[src].acceptedAt
  local timeoutSeconds = Config.RepSystem.missionTimeoutMinutes * 60
  
  return missionAge > timeoutSeconds
end

-- Force-fail timed out mission (cleanup after resource restart or crash)
local function FailTimedOutMission(src)
  if not PlayerMission[src] then
    return
  end
  
  TriggerClientEvent('QBCore:Notify', src, 'Mission expired (30 min timeout)', 'error', 5000)
  PlayerMission[src] = nil
end

-- Server Event: Cancel Mission (client-triggered)
RegisterNetEvent('chop:cancelMission')
AddEventHandler('chop:cancelMission', function()
  local src = source
  local player = QBCore.Functions.GetPlayer(src)

  if not player or not PlayerMission[src] then
    return
  end

  local missionPlate = PlayerMission[src].missionPlate

  -- **MITIGATION #6: Mark this plate as invalid (prevent chop actions)**
  if missionPlate then
    InvalidVehicles[missionPlate] = os.time()
  end

  -- Clear mission
  PlayerMission[src] = nil

  TriggerClientEvent('QBCore:Notify', src, 'Mission cancelled.', 'error', 3000)
end)

-- Export to check if vehicle is from cancelled mission
exports('isInvalidMissionVehicle', function(vehiclePlate)
  return InvalidVehicles[vehiclePlate] ~= nil
end)

-- NUI Callback: Accept Contract
RegisterNUICallback('acceptContract', function(data, cb)
  local src = source
  local player = QBCore.Functions.GetPlayer(src)
  local contractId = data.contractId

  if not player or not contractId then
    return cb({ success = false, message = 'Invalid request' })
  end

  -- **MITIGATION #1: Cooldown check on ACCEPT**
  if IsOnCooldown(src) then
    return cb({ success = false, message = 'On cooldown' })
  end

  -- Validate contract exists
  local selectedContract = nil
  for _, contract in ipairs(Config.ContractPool) do
    if contract.id == contractId then
      selectedContract = contract
      break
    end
  end

  if not selectedContract then
    return cb({ success = false, message = 'Contract not found' })
  end

  local citizenid = player.PlayerData.citizenid
  local rep = LoadPlayerRep(citizenid)

  if rep < selectedContract.minRep then
    return cb({ success = false, message = 'Not enough reputation' })
  end

  -- **MITIGATION #1: Set cooldown on ACCEPT (prevents reroll spam)**
  -- Even if they cancel the mission, cooldown is active
  PlayerCooldown[src] = os.time()

  -- Add heat
  PlayerHeat[citizenid] = (PlayerHeat[citizenid] or 0) + Config.Difficulties[selectedContract.difficulty].heatGain

  -- **MITIGATION #3: Generate unique plate for this mission**
  local missionPlate = GenerateMissionPlate()

  -- Track active mission on server for validation
  PlayerMission[src] = {
    contractId = selectedContract.id,
    citizenid = citizenid,
    acceptedAt = os.time(),
    missionPlate = missionPlate,  -- Store unique plate
    difficulty = selectedContract.difficulty,
  }

  TriggerClientEvent('QBCore:Notify', src, 'Contract accepted! Head to the drop-off location.', 'success', 5000)

  cb({
    success = true,
    message = 'Contract accepted',
    contract = selectedContract,
    missionPlate = missionPlate,  -- Send to client
  })
end

-- **MITIGATION #7: Check for expired missions on player load**
AddEventHandler('playerSpawned', function(source)
  local src = source
  local player = QBCore.Functions.GetPlayer(src)

  if not player or not PlayerMission[src] then
    return
  end

  local missionData = PlayerMission[src]
  local missionAge = os.time() - missionData.acceptedAt
  local maxMissionDuration = 30 * 60  -- 30 minutes

  if missionAge > maxMissionDuration then
    print('^1[Chop Shop] Expiring mission for player ' .. player.PlayerData.citizenid .. ' (age: ' .. missionAge .. 's)^7')
    -- Auto-fail expired mission
    PlayerMission[src] = nil
    TriggerClientEvent('QBCore:Notify', src, 'Your contract expired (30 min timeout)', 'error', 5000)
    TriggerClientEvent('chop:missionExpired', src)
  end
end)

-- **MITIGATION #6: Handle mission cancellation from client**
RegisterNetEvent('chop:missionCancelled')
AddEventHandler('chop:missionCancelled', function(contractId)
  local src = source
  
  if not PlayerMission[src] or PlayerMission[src].contractId ~= contractId then
    return
  end

  -- Clear active mission (vehicle already deleted on client)
  PlayerMission[src] = nil
  print('^3[Chop Shop] Mission cancelled by player: ' .. contractId .. '^7')
end))

-- Server Event: Complete Mission
RegisterNetEvent('chop:completeMission')
AddEventHandler('chop:completeMission', function(contractId, vehicleNetId, vehiclePlate)
  local src = source
  local player = QBCore.Functions.GetPlayer(src)

  if not player or not contractId then
    return
  end

  -- **MITIGATION #2: Server validates active mission**
  if not PlayerMission[src] or PlayerMission[src].contractId ~= contractId then
    TriggerClientEvent('QBCore:Notify', src, 'No active contract', 'error', 3000)
    return
  end

  local missionData = PlayerMission[src]

  -- **MITIGATION #2: Validate drop-off location (prevent teleport exploit)**
  local playerCoords = GetEntityCoords(GetPlayerPed(src))
  local returnDistance = #(playerCoords - vector3(Config.ReturnLocation.x, Config.ReturnLocation.y, Config.ReturnLocation.z))

  if returnDistance > Config.ReturnLocationRadius then
    TriggerClientEvent('QBCore:Notify', src, 'You must be at the chop shop to return the vehicle', 'error', 3000)
    return
  end

  local selectedContract = nil
  for _, contract in ipairs(Config.ContractPool) do
    if contract.id == contractId then
      selectedContract = contract
      break
    end
  end

  if not selectedContract then
    return
  end

  -- **MITIGATION #3: Validate vehicle plate matches (prevent delivery of wrong car)**
  if not vehiclePlate or vehiclePlate ~= missionData.missionPlate then
    TriggerClientEvent('QBCore:Notify', src, 'This is not the correct vehicle. License plate mismatch.', 'error', 3000)
    return
  end

  local citizenid = player.PlayerData.citizenid
  local difficulty = selectedContract.difficulty
  local diffConfig = Config.Difficulties[difficulty]
  local rep = LoadPlayerRep(citizenid)
  local multiplier = GetRepMultiplier(rep)

  -- Calculate rewards using contract's payout field
  local payoutReward = math.ceil(selectedContract.payout * multiplier)
  local repReward = math.ceil(diffConfig.repReward * multiplier)

  -- Award rep
  SavePlayerRep(citizenid, rep + repReward)

  -- Award money (server-side, never trust client)
  player.Functions.AddMoney('cash', payoutReward)

  -- Reduce heat
  PlayerHeat[citizenid] = math.max(0, (PlayerHeat[citizenid] or 0) - 1)

  -- Clear active mission
  PlayerMission[src] = nil

  -- Send completion event to client
  TriggerClientEvent('chop:missionCompleted', src, repReward, payoutReward)

  -- Send updated contracts and status
  local updatedContracts = GenerateContracts(citizenid, src)
  TriggerClientEvent('chop:setContracts', src, updatedContracts)

  local updatedStatus = {
    active = false,
    cooldown = 0,
    reputation = rep + repReward,
    policeHeat = math.max(0, (PlayerHeat[citizenid] or 0) - 1),
  }
  TriggerClientEvent('chop:setPlayerStatus', src, updatedStatus)
end)

-- Periodic status updates while mission is active
CreateThread(function()
  while true do
    Wait(5000) -- Update every 5 seconds

    for src = 1, 255 do
      if GetPlayerName(src) then
        local player = QBCore.Functions.GetPlayer(src)
        if player then
          local citizenid = player.PlayerData.citizenid
          local rep = LoadPlayerRep(citizenid)
          local onCooldown = IsOnCooldown(src)
          local heat = PlayerHeat[citizenid] or 0

          local cooldownRemaining = 0
          if onCooldown then
            local timePassed = os.time() - PlayerCooldown[src]
            local cooldownSeconds = Config.RepSystem.cooldownMinutes * 60
            cooldownRemaining = math.ceil((cooldownSeconds - timePassed) / 60)
          end

          local status = {
            active = false,
            cooldown = cooldownRemaining,
            reputation = rep,
            policeHeat = heat,
          }

          TriggerClientEvent('chop:setPlayerStatus', src, status)
        end
      end
    end
  end
end)

-- Clean up player data on disconnect
AddEventHandler('playerDropped', function(reason)
  local src = source
  PlayerCooldown[src] = nil
  PlayerMission[src] = nil
end)

-- Auto-cleanup stale missions on player join
AddEventHandler('playerSpawned', function()
  local src = source
  local player = QBCore.Functions.GetPlayer(src)

  if not player then return end

  -- **MITIGATION #7: Check if player has old active mission**
  if PlayerMission[src] then
    local missionAge = os.time() - PlayerMission[src].acceptedAt

    -- If mission older than 30 minutes, auto-fail and cleanup
    if missionAge > 1800 then  -- 30 minutes = 1800 seconds
      TriggerClientEvent('QBCore:Notify', src, 'Your mission expired due to inactivity.', 'error', 5000)
      PlayerMission[src] = nil
      PlayerCooldown[src] = nil

      -- Send cleanup event to client
      TriggerClientEvent('chop:cleanupExpiredMission', src)
    end
  end
end)

-- Cleanup invalid vehicles table periodically (remove entries older than 1 hour)
CreateThread(function()
  while true do
    Wait(3600000)  -- Every 1 hour

    local currentTime = os.time()
    for plate, timestamp in pairs(InvalidVehicles) do
      if currentTime - timestamp > 3600 then  -- 1 hour
        InvalidVehicles[plate] = nil
      end
    end
  end
end)

-- Create DB table on resource start
CreateThread(function()
  MySQL.Sync.execute(
    'CREATE TABLE IF NOT EXISTS player_chop_rep (citizenid VARCHAR(50) PRIMARY KEY, rep INT DEFAULT 0)',
    {}
  )
  
  -- **MITIGATION #7: Startup cleanup
  print('^2[Chop Shop] Resource started. Checking for timed-out missions...^7')
  -- Note: Active missions are stored in memory (PlayerMission[src])
  -- On server restart, all active missions are cleared automatically
  print('^2[Chop Shop] All in-progress missions cleared on startup.^7')
end)
