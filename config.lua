Config = {}

-- Core Settings
Config.RepSystem = {
  startingRep = 0,
  cooldownMinutes = 5,          -- Cooldown on ACCEPT (not just completion)
  heatDecayMinutes = 30,
  missionTimeoutMinutes = 30,   -- Auto-fail missions older than this
}

-- Return point validation
Config.ReturnLocationRadius = 30.0  -- Must be within 30m of chop shop to return

-- Vehicle plate format
Config.MissionPlateFormat = 'CHP%04d'  -- CHP0001, CHP0002, etc

-- Contract Difficulty & Payouts
Config.Difficulties = {
  easy = {
    repReward = 10,
    payoutBase = 2500,
    heatGain = 1,
  },
  medium = {
    repReward = 25,
    payoutBase = 5200,
    heatGain = 2,
  },
  hard = {
    repReward = 50,
    payoutBase = 8500,
    heatGain = 4,
  },
}

-- Rep Multipliers by Rep Level
Config.RepMultipliers = {
  [0] = 0.8,
  [100] = 1.0,
  [250] = 1.2,
  [500] = 1.5,
}

-- Difficulty-based spawn point pools
Config.SpawnPoolsByDifficulty = {
  easy = {
    vector4(2149.35, 4796.99, 40.65, 70.52),
    vector4(1345.86, 4369.2, 43.85, 277.57),
    vector4(712.49, 4178.54, 40.22, 112.14),
  },
  medium = {
    vector4(409.26, 6629.9, 27.74, 47.4),
    vector4(63.85, 6376.94, 30.74, 206.11),
    vector4(-65.06, 6501.04, 31.0, 149.15),
  },
  hard = {
    vector4(-71.74, 903.55, 235.13, 119.29),
    vector4(319.79, 495.8, 152.11, 284.2),
    vector4(699.17, 225.02, 92.02, 252.4),
  },
}

-- Remove old SearchLocations
-- Config.SearchLocations = { ... }

-- Return point for completed mission
Config.ReturnLocation = vector4(2905.37, 4495.31, 47.59, 332.2)
Config.ReturnRadius = 5.0

-- Search blip settings
Config.SearchBlip = {
  sprite = 227,
  color = 1,
  scale = 0.8,
}

-- Question mark blip for unknown candidates
Config.UnknownBlip = {
  sprite = 184,  -- Question mark
  color = 1,
  scale = 0.7,
}

-- True location search area blip
Config.SearchAreaBlip = {
  sprite = 10,   -- Circle/radius
  color = 2,
  scale = 0.9,
}

-- Vehicle spawn settings
Config.VehicleSpawn = {
  candidateRadius = 10.0,  -- Distance to eliminate false candidates
  searchRadius = 50.0,     -- Distance to trigger search area
  despawnRadius = 100.0,   -- Distance to lose car
}

-- Contract Pool - Full vehicle data
Config.ContractPool = {
  {
    id = 'c_001',
    carName = 'Sultan RS',
    carClass = 'Sports',
    difficulty = 'easy',
    payout = 2500,
    payoutMax = 3200,
    timeLimit = 12,
    thumbnail = 'https://via.placeholder.com/120x80?text=Sultan+RS',
    preview = 'https://via.placeholder.com/400x300?text=Sultan+RS+Preview',
    tags = { '4 doors', 'AWD', 'Popular' },
    risks = { heat = 1, security = 2, tracker = 1, time = 2 },
    tools = { 'lockpick' },
    minRep = 0,
  },
  {
    id = 'c_002',
    carName = 'Adder',
    carClass = 'Super',
    difficulty = 'hard',
    payout = 8500,
    payoutMax = 12000,
    timeLimit = 18,
    thumbnail = 'https://via.placeholder.com/120x80?text=Adder',
    preview = 'https://via.placeholder.com/400x300?text=Adder+Preview',
    tags = { '2 doors', 'RWD', 'Rare', 'High Value' },
    risks = { heat = 4, security = 5, tracker = 4, time = 4 },
    tools = { 'lockpick', 'advanced_lockpick', 'tracker_jammer' },
    minRep = 100,
  },
  {
    id = 'c_003',
    carName = 'Oracle XE',
    carClass = 'Luxury',
    difficulty = 'medium',
    payout = 5200,
    payoutMax = 7500,
    timeLimit = 15,
    thumbnail = 'https://via.placeholder.com/120x80?text=Oracle+XE',
    preview = 'https://via.placeholder.com/400x300?text=Oracle+XE+Preview',
    tags = { '4 doors', 'AWD', 'Luxury' },
    risks = { heat = 2, security = 3, tracker = 2, time = 3 },
    tools = { 'lockpick', 'advanced_lockpick' },
    minRep = 150,
  },
  {
    id = 'c_004',
    carName = 'Granger',
    carClass = 'SUV',
    difficulty = 'easy',
    payout = 1800,
    payoutMax = 2400,
    timeLimit = 10,
    thumbnail = 'https://via.placeholder.com/120x80?text=Granger',
    preview = 'https://via.placeholder.com/400x300?text=Granger+Preview',
    tags = { '5 doors', 'AWD' },
    risks = { heat = 1, security = 1, tracker = 0, time = 1 },
    tools = { 'lockpick' },
    minRep = 0,
  },
  {
    id = 'c_005',
    carName = 'Infernus',
    carClass = 'Super',
    difficulty = 'hard',
    payout = 9500,
    payoutMax = 13500,
    timeLimit = 20,
    thumbnail = 'https://via.placeholder.com/120x80?text=Infernus',
    preview = 'https://via.placeholder.com/400x300?text=Infernus+Preview',
    tags = { '2 doors', 'RWD', 'High Value', 'Fast' },
    risks = { heat = 5, security = 4, tracker = 3, time = 3 },
    tools = { 'lockpick', 'advanced_lockpick', 'tracker_jammer' },
    minRep = 200,
  },
  {
    id = 'c_006',
    carName = 'Fugitive',
    carClass = 'Sedan',
    difficulty = 'medium',
    payout = 4500,
    payoutMax = 6200,
    timeLimit = 14,
    thumbnail = 'https://via.placeholder.com/120x80?text=Fugitive',
    preview = 'https://via.placeholder.com/400x300?text=Fugitive+Preview',
    tags = { '4 doors', 'RWD', 'Common' },
    risks = { heat = 2, security = 2, tracker = 1, time = 2 },
    tools = { 'lockpick', 'advanced_lockpick' },
    minRep = 50,
  },
}
