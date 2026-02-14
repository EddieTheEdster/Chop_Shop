import React from 'react';

interface PlayerStatus {
  active: boolean;
  cooldown: number;
  reputation: number;
  policeHeat: number;
}

interface StatusBarProps {
  status: PlayerStatus;
  activeMission?: { carName: string; carClass: string } | null;
}

const REP_TIERS = [
  { tier: 1, minRep: 0, maxRep: 100, label: 'Rookie', unlocks: ['Basic contracts', 'Low payouts'] },
  { tier: 2, minRep: 100, maxRep: 250, label: 'Trusted', unlocks: ['Intermediate cars', '+25% payout'] },
  { tier: 3, minRep: 250, maxRep: 500, label: 'Professional', unlocks: ['High-end vehicles', '+50% payout', '-20% cooldown'] },
  { tier: 4, minRep: 500, maxRep: 1000, label: 'Elite', unlocks: ['Rare supercars', '+75% payout', '-40% cooldown'] },
  { tier: 5, minRep: 1000, maxRep: 999999, label: 'Legend', unlocks: ['All vehicles', '+100% payout', '-60% cooldown'] },
];

export default function StatusBar({ status, activeMission }: StatusBarProps) {
  const formatCooldown = (seconds: number) => {
    const mins = Math.floor(seconds / 60);
    const secs = seconds % 60;
    return `${mins}:${secs.toString().padStart(2, '0')}`;
  };

  // Calculate current tier based on reputation from DB
  const getCurrentTier = () => {
    for (let i = REP_TIERS.length - 1; i >= 0; i--) {
      if (status.reputation >= REP_TIERS[i].minRep) {
        return REP_TIERS[i];
      }
    }
    return REP_TIERS[0];
  };

  // Calculate next tier
  const getNextTier = () => {
    const currentTier = getCurrentTier();
    const nextTierIndex = currentTier.tier;
    return nextTierIndex < REP_TIERS.length ? REP_TIERS[nextTierIndex] : null;
  };

  // Calculate progress to next tier
  const getRepProgress = () => {
    const currentTier = getCurrentTier();
    const nextTier = getNextTier();

    if (!nextTier) return 100; // Legend tier, max progress

    const tierMin = currentTier.minRep;
    const tierMax = nextTier.minRep;
    const repInTier = status.reputation - tierMin;
    const tierRange = tierMax - tierMin;

    return (repInTier / tierRange) * 100;
  };

  const currentTier = getCurrentTier();
  const nextTier = getNextTier();
  const repToNext = nextTier ? nextTier.minRep - status.reputation : 0;
  const repProgress = getRepProgress();

  return (
    <div className="status-bar">
      <div className="status-title">Chop Shop Contracts</div>

      <div className="status-main">
        {/* Quick Status Chips */}
        <div className="status-chips">
          <div className={`chip ${activeMission ? 'status-chip-active' : 'status-chip-ready'}`}>
            <span className="chip-label">Status:</span>
            <span
              className="chip-value"
              style={{
                color: activeMission ? '#ef4444' : '#10b981',
                fontWeight: 700,
              }}
            >
              {activeMission ? '● Active' : '▶ Ready'}
            </span>
          </div>
          {activeMission && (
            <div className="chip" style={{ background: 'rgba(239, 68, 68, 0.1)', borderColor: 'rgba(239, 68, 68, 0.3)' }}>
              <span className="chip-label">Mission:</span>
              <span className="chip-value" style={{ color: '#ef4444' }}>
                {activeMission.carName}
              </span>
            </div>
          )}

          {status.cooldown > 0 && (
            <div className="chip">
              <span className="chip-label">Cooldown:</span>
              <span className="chip-value">{formatCooldown(status.cooldown)}</span>
            </div>
          )}

          <div className="chip">
            <span className="chip-label">Heat:</span>
            <span className={`chip-value ${status.policeHeat >= 3 ? 'text-red-400' : ''}`}>
              {status.policeHeat}/5
            </span>
          </div>
        </div>

        {/* Reputation Section */}
        <div className="reputation-section">
          <div className="rep-header">
            <div className="rep-tier">
              <span className="tier-badge">{currentTier.tier}</span>
              <div className="tier-info">
                <div className="tier-name">{currentTier.label}</div>
                <div className="tier-rep">{status.reputation} Rep</div>
              </div>
            </div>

            {nextTier && (
              <div className="next-tier-hint">
                <span className="next-label">Next:</span>
                <span className="next-name">{nextTier.label}</span>
                <span className="next-points">+{repToNext}</span>
              </div>
            )}
          </div>

          {/* Rep Progress Bar */}
          {nextTier && (
            <div className="rep-progress-container">
              <div className="rep-progress-bar">
                <div className="rep-progress-fill" style={{ width: `${repProgress}%` }}></div>
              </div>
            </div>
          )}

          {/* Tier Unlocks */}
          <div className="tier-unlocks">
            {currentTier.unlocks.map((unlock, idx) => (
              <span key={idx} className="unlock-badge">
                ✓ {unlock}
              </span>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}
