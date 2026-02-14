import React, { useRef } from 'react';
import DifficultyMeter from './DifficultyMeter';
import { useRipple } from '../hooks/useRipple';

interface Contract {
  id: string;
  carName: string;
  carClass: string;
  difficulty: 'easy' | 'medium' | 'hard';
  payout: number;
  payoutMax?: number;
  timeLimit: number;
  preview: string;
  tags: string[];
  risks: { heat: number; security: number; tracker: number; time: number };
  tools: string[];
  minRep: number;
  cooldown: number;
  locked: boolean;
}

interface ContractDetailsProps {
  contract: Contract;
  onAccept: (contractId: string) => void;
  onPreview: (contractId: string) => void;
  activeMission?: Contract | null;
  onMissionDetails?: () => void;
}

export default function ContractDetails({
  contract,
  onAccept,
  onPreview,
  activeMission,
  onMissionDetails,
}: ContractDetailsProps) {
  const { rippleRef: acceptRef, handleClick: handleAcceptClick } = useRipple();
  const { rippleRef: previewRef, handleClick: handlePreviewClick } = useRipple();
  const { rippleRef: detailsRef, handleClick: handleDetailsClick } = useRipple();
  const getToolName = (tool: string) => {
    const toolNames: Record<string, string> = {
      lockpick: 'Lockpick',
      advanced_lockpick: 'Advanced Lockpick',
      tracker_jammer: 'Tracker Jammer',
      tow_rope: 'Tow Rope',
    };
    return toolNames[tool] || tool;
  };

  const isHighValue = contract.payout >= 5000;
  const isRare = contract.payoutMax && contract.payoutMax > contract.payout * 1.5;

  return (
    <div className="contract-details">
      {/* Vehicle Preview */}
      <div className="contract-preview">
        <img src={contract.preview} alt={contract.carName} />
        <div className="preview-tags">
          {contract.tags.map((tag) => (
            <span
              key={tag}
              className={`preview-tag ${
                (tag === 'High Value' && 'high-value') || (tag === 'Rare Parts' && 'rare') || ''
              }`}
            >
              {tag}
            </span>
          ))}
          {isHighValue && <span className="preview-tag high-value">High Value</span>}
          {isRare && <span className="preview-tag rare">Rare Parts</span>}
        </div>
      </div>

      {/* Difficulty Breakdown */}
      <div className="mission-section">
        <div className="section-title">⚙️ Risk Assessment</div>
        <DifficultyMeter risks={contract.risks} />
      </div>

      {/* Mission Details */}
      <div className="mission-section">
        <div className="section-title">📋 Mission Details</div>
        <div className="requirements-list">
          <div className="requirement-item">
            <span className="requirement-icon">⏱️</span>
            <span className="requirement-text">Time Limit</span>
            <span className="requirement-status">{contract.timeLimit} minutes</span>
          </div>
          <div className="requirement-item">
            <span className="requirement-icon">💰</span>
            <span className="requirement-text">Payout</span>
            <span className="requirement-status">
              ${contract.payout.toLocaleString()}
              {contract.payoutMax && ` - $${contract.payoutMax.toLocaleString()}`}
            </span>
          </div>
        </div>
      </div>

      {/* Requirements */}
      <div className="mission-section">
        <div className="section-title">🔧 Requirements</div>
        <div className="requirements-list">
          {contract.tools.map((tool) => (
            <div key={tool} className="requirement-item">
              <span className="requirement-icon">✓</span>
              <span className="requirement-text">{getToolName(tool)}</span>
            </div>
          ))}
          {contract.minRep > 0 && (
            <div className="requirement-item">
              <span className="requirement-icon">⭐</span>
              <span className="requirement-text">Reputation</span>
              <span className="requirement-status">Level {contract.minRep}</span>
            </div>
          )}
          {contract.cooldown > 0 && (
            <div className="requirement-item">
              <span className="requirement-icon">⏳</span>
              <span className="requirement-text">Cooldown</span>
              <span className="requirement-status">{contract.cooldown}s</span>
            </div>
          )}
        </div>
      </div>

      {/* Action Buttons */}
      <div className="contract-actions">
        {activeMission?.id === contract.id ? (
          <>
            <button
              ref={detailsRef}
              className="btn btn-primary"
              onClick={(e) => {
                handleDetailsClick(e);
                onMissionDetails?.();
              }}
            >
              Contract Details
            </button>
          </>
        ) : (
          <>
            <button
              ref={acceptRef}
              className="btn btn-primary"
              onClick={(e) => {
                handleAcceptClick(e);
                onAccept(contract.id);
              }}
              disabled={contract.locked}
            >
              Accept Contract
            </button>
            <button
              ref={previewRef}
              className="btn btn-secondary"
              onClick={(e) => {
                handlePreviewClick(e);
                onPreview(contract.id);
              }}
            >
              Preview Location
            </button>
          </>
        )}
      </div>
    </div>
  );
}
