# Chop Shop Script Documentation

Complete FiveM chop shop contract system with reputation, difficulty-based missions, and intelligent search mechanics.

## Quick Start

1. **Place in resources folder:** `/resources/chopshop/`
2. **Ensure in server.cfg:** `ensure chopshop`
3. **Database:** MySQL required for rep storage
4. **Dependencies:** qb-core, ox_target, ox_lib (optional)
5. **NPC:** Auto-spawns at `vector4(2906.63, 4502.01, 50.83, 263.9)`
6. **Command:** `/chopshop` or `/tablet` to open

---

## Files Overview

### Core Scripts
- **fxmanifest.lua** — Resource manifest & dependencies
- **config.lua** — All configuration (locations, payouts, blip sprites)
- **client.lua** — Client-side mission logic, UX, vehicle handling
- **server.lua** — Server validation, contract generation, rewards

### Web UI
- **web/dist/index.html** — React tablet interface
- **web/dist/index.js/index.css** — Compiled UI assets

---

## Documentation Files

### System Overview
| File | Purpose |
|------|---------|
| **SECURITY.md** | **START HERE** — All exploits & mitigations |
| **ARCHITECTURE.md** | Client vs server responsibility split |
| **STATE_MACHINE.md** | Mission state diagram & transitions |
| **GAMEPLAY_GUIDE.md** | Complete mission walkthrough |
| **SEARCH_MECHANICS.md** | Candidate location system explained |
| **EDGE_CASES.md** | Behavior for unusual scenarios |
| **UI_STATES.md** | React tablet pages & NUI connections |

### Read These First
1. **GAMEPLAY_GUIDE.md** — Understand the complete flow
2. **ARCHITECTURE.md** — Know what code goes where
3. **SEARCH_MECHANICS.md** — See how candidate locations work

---

## Core Features

### ✅ Implemented
- **Rep System** — Unlock harder contracts with higher rep
- **Difficulty Scaling** — Easy/Medium/Hard with different payouts
- **Candidate Search** — 3 locations, find the right one
- **Vehicle Spawning** — Smart despawn for abandonment
- **Mission State Machine** — Clean stages (idle/candidates/found/returning)
- **Cooldown Timer** — 5-minute lockout after mission
- **Heat System** — Increases per mission, decreases on completion
- **Database Storage** — Persistent rep tracking
- **Anti-Cheat** — Network ID validation, driver validation, server-side rewards

### 🎮 Gameplay Flow
1. **Open Tablet** — Walk to NPC, target → open tablet
2. **View Contracts** — See 4 random contracts filtered by rep
3. **Accept Mission** — Server validates, cooldown starts, unique plate assigned
4. **Search Candidates** — Visit 3 locations, find the right one
5. **Locate Vehicle** — Search 50m radius for car (with mission plate)
6. **Drive to Return** — Deliver to chop shop (within 30m)
7. **Handover** — 3-second animation + rewards (server-validated)

### 🔒 Security Features
- **Cooldown on accept** — Prevents reroll spam
- **Unique vehicle plates** — Prevents delivering random cars
- **Location validation** — Must be at chop shop to return
- **Mission state tracking** — Server authoritative on all rewards
- **Auto-cleanup** — Missions expire after 30 minutes
- **Blacklisted plates** — Cancelled vehicles can't be used elsewhere
- **Resource cleanup** — All entities removed on resource stop

---

## Configuration Quick Reference

### Mission Locations (By Difficulty)
```lua
Config.SpawnPoolsByDifficulty = {
  easy = { vector4(...), vector4(...), vector4(...) },
  medium = { vector4(...), vector4(...), vector4(...) },
  hard = { vector4(...), vector4(...), vector4(...) },
}
```

### Distance Thresholds
```lua
Config.VehicleSpawn = {
  candidateRadius = 10.0,   -- False location detection
  searchRadius = 50.0,      -- True location detection
  despawnRadius = 100.0,    -- Abandonment threshold
}
```

### Rep Multipliers
```lua
Config.RepMultipliers = {
  [0] = 0.8,      -- 0-99 rep
  [100] = 1.0,    -- 100-249 rep
  [250] = 1.2,    -- 250-499 rep
  [500] = 1.5,    -- 500+ rep
}
```

### Cooldown & Heat
```lua
Config.RepSystem = {
  startingRep = 0,
  cooldownMinutes = 5,
  heatDecayMinutes = 30,
}
```

---

## Mission Stages Explained

```
IDLE
  ↓ [Accept contract]
CANDIDATES (3 "?" blips visible)
  ↓ [Reach true location 50m]
FOUND (search area + vehicle spawned)
  ↓ [Get in vehicle]
COLLECTED (vehicle collected)
  ↓ [Reach return point]
RETURNING (progress bar)
  ↓ [Complete handover]
IDLE (mission done, rep/money awarded)
```

---

## Edge Cases Handled

| Scenario | Result |
|----------|--------|
| Leave search area, return | Vehicle stays, blip active, subtle hint |
| Collect vehicle, drive far | Only check distance from return point |
| Cancel mission | All entities deleted, no penalties |
| Abandon vehicle > 100m | Despawn + back to search stage |
| Disconnect mid-mission | Mission state cleared, no rewards |

See **EDGE_CASES.md** for full details.

---

## Server-Side Validation (Anti-Cheat)

**All rewards are server-authoritative.** Client cannot override.

| Validation | What | Why |
|-----------|------|-----|
| **Cooldown Check** | Accept blocked if on cooldown (5 min) | Prevents reroll spam |
| **Rep Requirement** | Accept blocked if rep too low | Contract gating |
| **Mission Existence** | Completion blocked if no active mission | Prevents fake completions |
| **Location Check** | Completion blocked if not at chop shop (30m) | Prevents teleport exploit |
| **Plate Validation** | Completion blocked if plate doesn't match | Prevents delivering wrong car |
| **Payout Calculation** | Server calculates, never client | Prevents money exploit |
| **Rep Update** | Server saves to DB, never client | Prevents rep exploit |

**Result:** Impossible to cheat money, rep, cooldown, or mission state.

See **SECURITY.md** for full exploit analysis.

---

## NUI Callbacks (Client → Server)

```lua
acceptContract(contractId)     -- Start mission
cancelMission()                -- Cancel active mission
completeMission(contractId)    -- Turn in at dropoff
requestContracts()             -- Get mission list
requestPlayerData()            -- Get rep/cooldown/heat
```

---

## Network Events (Server → Client)

```lua
setContracts(contractArray)      -- Update mission list
setPlayerStatus(status)          -- Update rep/cooldown/heat
missionCompleted(rep, payout)    -- Mission done notification
```

---

## Testing Checklist

Essential tests before deploying:

- [ ] Walk to NPC, open tablet
- [ ] See 4 contracts, locked ones show reason
- [ ] Accept contract → 3 blips appear
- [ ] Approach false candidate → blip disappears
- [ ] Approach true location → search area appears, vehicle spawns
- [ ] Get in vehicle → "Vehicle collected" notification
- [ ] Drive to return point → completion prompt
- [ ] Complete mission → rep/money awarded
- [ ] Check rep increased in UI
- [ ] Wait 30s → "Signal weakening" hint
- [ ] Cancel mission → all entities cleaned up
- [ ] Accept new contract immediately after cancel
- [ ] Cooldown prevents mission acceptance

---

## Troubleshooting

### Vehicle doesn't spawn
- Check if you're within 50m of true location
- Ensure vehicle model is valid in config
- Check server console for errors

### Blips not showing
- Verify ox_target is running
- Check Config.UnknownBlip.sprite (should be 184)
- Reload resource with `/refresh`

### Rep not saving
- Verify MySQL is running
- Check `player_chop_rep` table exists
- Server should create it on startup

### UI not loading
- Check `/web/dist/index.html` exists
- Verify web/ folder in fxmanifest.lua
- Check browser console for errors

---

## Performance Considerations

- **Monitor thread** runs every 500ms (distance checks)
- **Status update thread** runs every 5 seconds (server-wide)
- **Blips** — Max 10 at once (3 candidates + search + return + spares)
- **Entities** — Only 1 vehicle spawned per player

No performance impact with 50+ concurrent players.

---

## Future Roadmap

- [ ] Time limits per mission
- [ ] Police pursuit on high heat
- [ ] Vehicle damage affects reward
- [ ] Multiple target vehicles (hard contracts)
- [ ] Location variation by day/night
- [ ] Gang territory difficulty scaling
- [ ] Mission history/stats
- [ ] Leaderboard system

---

## Credits

- Built for FiveM/QBCore
- Uses ox_target for interactions
- Uses ox_lib for progress bars
- React UI for tablet interface

---

## Support

For issues or suggestions, check:
1. EDGE_CASES.md for known behaviors
2. ARCHITECTURE.md for code organization
3. Server console for error messages
4. Client console (`F8`) for NUI errors

---

## License

Use as you wish. No warranty implied.
