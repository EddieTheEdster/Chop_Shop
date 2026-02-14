import React from 'react';

interface Contract {
  id: string;
  carName: string;
  carClass: string;
  difficulty: 'easy' | 'medium' | 'hard';
  payout: number;
  payoutMax?: number;
  timeLimit: number;
  thumbnail: string;
  locked: boolean;
  lockReason?: string;
}

interface ContractCardProps {
  contract: Contract;
  selected: boolean;
  onClick: () => void;
  disabled?: boolean;
}

export default function ContractCard({ contract, selected, onClick, disabled }: ContractCardProps) {
  const getDifficultyEmoji = (difficulty: string) => {
    switch (difficulty) {
      case 'easy':
        return '⚙️';
      case 'medium':
        return '⚡';
      case 'hard':
        return '🔥';
      default:
        return '❓';
    }
  };

  return (
    <div
      className={`contract-card ${selected ? 'selected' : ''} ${contract.locked ? 'locked' : ''} ${disabled ? 'disabled' : ''}`}
      onClick={!contract.locked && !disabled ? onClick : undefined}
      title={contract.locked ? contract.lockReason : disabled ? 'Complete or cancel your active mission first' : ''}
    >
      <div className="contract-thumbnail">
        <img src={contract.thumbnail} alt={contract.carName} />
      </div>

      <div className="contract-info">
        {selected && <span className="contract-selected-badge">Selected</span>}
        <div className="contract-header">
          <span className="contract-name">{contract.carName}</span>
          <span className="contract-class">• {contract.carClass}</span>
        </div>

        <div className={`contract-difficulty difficulty-${contract.difficulty}`}>
          {getDifficultyEmoji(contract.difficulty)}
          <span>{contract.difficulty}</span>
        </div>

        <div className="contract-footer">
          <span className="contract-payout">
            ${contract.payout.toLocaleString()}
            {contract.payoutMax && ` - $${contract.payoutMax.toLocaleString()}`}
          </span>
          <span className="contract-time">~{contract.timeLimit} min</span>
        </div>
      </div>

      {contract.locked && (
        <div
          style={{
            position: 'absolute',
            top: 0,
            left: 0,
            right: 0,
            bottom: 0,
            background: 'rgba(0, 0, 0, 0.5)',
            borderRadius: '12px',
            display: 'flex',
            flexDirection: 'column',
            alignItems: 'center',
            justifyContent: 'center',
            gap: '8px',
            pointerEvents: 'none',
            backdropFilter: 'blur(2px)',
          }}
        >
          <span style={{ fontSize: '28px' }}>🔒</span>
          <span
            style={{
              fontSize: '11px',
              fontWeight: 600,
              color: '#fff',
              textAlign: 'center',
              padding: '0 8px',
            }}
          >
            {contract.lockReason || 'Locked'}
          </span>
        </div>
      )}
    </div>
  );
}
