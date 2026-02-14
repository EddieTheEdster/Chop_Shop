import React from 'react';

interface Contract {
  id: string;
  carName: string;
  carClass: string;
  preview: string;
  timeLimit: number;
  payout: number;
  payoutMax?: number;
}

interface ModalsProps {
  contract: Contract | null;
  acceptedModal: boolean;
  setAcceptedModal: (visible: boolean) => void;
  previewModal: boolean;
  setPreviewModal: (visible: boolean) => void;
  activeMission?: Contract | null;
  onComplete?: () => void;
  onCancel?: () => void;
  missionDetailsModal?: boolean;
  setMissionDetailsModal?: (visible: boolean) => void;
  onOpenGPS?: (contractId: string) => void;
}

export default function Modals({
  contract,
  acceptedModal,
  setAcceptedModal,
  previewModal,
  setPreviewModal,
  activeMission,
  onComplete,
  onCancel,
  missionDetailsModal,
  setMissionDetailsModal,
  onOpenGPS,
}: ModalsProps) {
  if (!contract) return null;

  const tasks = ['Locate vehicle', 'Disable tracker', 'Deliver to chop zone'];

  return (
    <>
      {/* Contract Accepted Modal */}
      {acceptedModal && (
        <div className="modal-overlay" onClick={() => setAcceptedModal(false)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <div className="modal-content">
              <div className="modal-title">✅ Contract Accepted</div>

              <div className="modal-subtitle">
                {contract.carName} • {contract.carClass}
              </div>

              <div className="modal-thumbnail">
                <img src={contract.preview} alt={contract.carName} />
              </div>

              <div className="modal-subtitle" style={{ marginTop: '16px' }}>
                Objectives:
              </div>

              <div className="checklist">
                {tasks.map((task, idx) => (
                  <div key={idx} className="checklist-item">
                    <div className="checklist-icon">○</div>
                    <span>{task}</span>
                  </div>
                ))}
              </div>

              <div className="modal-actions">
                <button className="btn btn-primary" onClick={() => setAcceptedModal(false)}>
                  Open GPS
                </button>
                {activeMission && (
                  <button
                    className="btn btn-secondary"
                    onClick={() => {
                      onCancel?.();
                      setAcceptedModal(false);
                    }}
                  >
                    Cancel Mission
                  </button>
                )}
              </div>
            </div>
          </div>
        </div>
      )}

      {/* Vehicle Preview Modal */}
      {previewModal && (
        <div className="modal-overlay" onClick={() => setPreviewModal(false)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <div className="modal-content">
              <div className="modal-title">📍 Vehicle Preview</div>

              <div className="modal-subtitle">
                {contract.carName} • {contract.carClass}
              </div>

              <div className="modal-thumbnail">
                <img src={contract.preview} alt={contract.carName} />
              </div>

              <div className="modal-subtitle" style={{ marginTop: '24px', textAlign: 'left' }}>
                Details:
              </div>

              <div className="checklist">
                <div className="checklist-item">
                  <div className="checklist-icon">⏱️</div>
                  <span>Time Limit: {contract.timeLimit} minutes</span>
                </div>
                <div className="checklist-item">
                  <div className="checklist-icon">💰</div>
                  <span>
                    Payout: ${contract.payout.toLocaleString()}
                    {contract.payoutMax && ` - $${contract.payoutMax.toLocaleString()}`}
                  </span>
                </div>
              </div>

              <div className="modal-actions">
                <button className="btn btn-primary" onClick={() => setPreviewModal(false)}>
                  Close
                </button>
              </div>
            </div>
          </div>
        </div>
      )}

      {/* Mission Details Modal */}
      {missionDetailsModal && activeMission && (
        <div className="modal-overlay" onClick={() => setMissionDetailsModal?.(false)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <div className="modal-content">
              <div className="modal-title">📋 Mission Details</div>

              <div className="modal-subtitle">
                {activeMission.carName} • {activeMission.carClass}
              </div>

              <div className="modal-thumbnail">
                <img src={activeMission.preview} alt={activeMission.carName} />
              </div>

              <div className="modal-subtitle" style={{ marginTop: '24px', textAlign: 'left' }}>
                Objectives:
              </div>

              <div className="checklist">
                <div className="checklist-item">
                  <div className="checklist-icon">○</div>
                  <span>Locate vehicle</span>
                </div>
                <div className="checklist-item">
                  <div className="checklist-icon">○</div>
                  <span>Disable tracker</span>
                </div>
                <div className="checklist-item">
                  <div className="checklist-icon">○</div>
                  <span>Deliver to chop zone</span>
                </div>
              </div>

              <div className="modal-subtitle" style={{ marginTop: '16px', textAlign: 'left' }}>
                Details:
              </div>

              <div className="checklist">
                <div className="checklist-item">
                  <div className="checklist-icon">⏱️</div>
                  <span>Time Limit: {activeMission.timeLimit} minutes</span>
                </div>
                <div className="checklist-item">
                  <div className="checklist-icon">💰</div>
                  <span>
                    Payout: ${activeMission.payout.toLocaleString()}
                    {activeMission.payoutMax && ` - $${activeMission.payoutMax.toLocaleString()}`}
                  </span>
                </div>
              </div>

              <div className="modal-actions">
                <button
                  className="btn btn-primary"
                  onClick={() => {
                    onOpenGPS?.(activeMission.id);
                    setMissionDetailsModal?.(false);
                  }}
                >
                  Open GPS
                </button>
                <button
                  className="btn btn-secondary"
                  onClick={() => {
                    onCancel?.();
                    setMissionDetailsModal?.(false);
                  }}
                >
                  Cancel Mission
                </button>
              </div>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
