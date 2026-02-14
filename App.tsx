import React, { useState, useEffect } from 'react';
import './styles/tablet.css';
import TabletStatusBar from './components/TabletStatusBar';
import StatusBar from './components/StatusBar';
import ContractsList from './components/ContractsList';
import ContractDetails from './components/ContractDetails';
import Modals from './components/Modals';
import { useNuiEvent } from './hooks/useNuiEvent';
import { fetchNui } from './utils/fetchNui';

interface Contract {
  id: string;
  carName: string;
  carClass: string;
  difficulty: 'easy' | 'medium' | 'hard';
  payout: number;
  payoutMax?: number;
  timeLimit: number;
  thumbnail: string;
  preview: string;
  locked: boolean;
  lockReason?: string;
  tags: string[];
  risks: {
    heat: number;
    security: number;
    tracker: number;
    time: number;
  };
  tools: string[];
  minRep: number;
  cooldown: number;
}

interface PlayerStatus {
  active: boolean;
  cooldown: number;
  reputation: number;
  policeHeat: number;
}

export default function App() {
  const [selectedContract, setSelectedContract] = useState<Contract | null>(null);
  const [playerStatus, setPlayerStatus] = useState<PlayerStatus>({
    active: false,
    cooldown: 0,
    reputation: 0,
    policeHeat: 0,
  });
  const [contracts, setContracts] = useState<Contract[]>([
    {
      id: '1',
      carName: 'Sultan RS',
      carClass: 'Sports',
      difficulty: 'easy',
      payout: 2500,
      payoutMax: 3200,
      timeLimit: 12,
      thumbnail: 'https://via.placeholder.com/120x80?text=Sultan+RS',
      preview: 'https://via.placeholder.com/400x300?text=Sultan+RS+Preview',
      locked: false,
      tags: ['4 doors', 'AWD', 'Popular'],
      risks: { heat: 1, security: 2, tracker: 1, time: 2 },
      tools: ['lockpick'],
      minRep: 0,
      cooldown: 0,
    },
    {
      id: '2',
      carName: 'Adder',
      carClass: 'Super',
      difficulty: 'hard',
      payout: 8500,
      payoutMax: 12000,
      timeLimit: 18,
      thumbnail: 'https://via.placeholder.com/120x80?text=Adder',
      preview: 'https://via.placeholder.com/400x300?text=Adder+Preview',
      locked: false,
      tags: ['2 doors', 'RWD', 'Rare', 'High Value'],
      risks: { heat: 4, security: 5, tracker: 4, time: 4 },
      tools: ['lockpick', 'advanced_lockpick', 'tracker_jammer'],
      minRep: 100,
      cooldown: 300,
    },
    {
      id: '3',
      carName: 'Oracle XE',
      carClass: 'Luxury',
      difficulty: 'medium',
      payout: 5200,
      payoutMax: 7500,
      timeLimit: 15,
      thumbnail: 'https://via.placeholder.com/120x80?text=Oracle+XE',
      preview: 'https://via.placeholder.com/400x300?text=Oracle+XE+Preview',
      locked: true,
      lockReason: 'Requires Rep level 150',
      tags: ['4 doors', 'AWD', 'Luxury'],
      risks: { heat: 2, security: 3, tracker: 2, time: 3 },
      tools: ['lockpick', 'advanced_lockpick'],
      minRep: 150,
      cooldown: 0,
    },
    {
      id: '4',
      carName: 'Granger',
      carClass: 'SUV',
      difficulty: 'easy',
      payout: 1800,
      payoutMax: 2400,
      timeLimit: 10,
      thumbnail: 'https://via.placeholder.com/120x80?text=Granger',
      preview: 'https://via.placeholder.com/400x300?text=Granger+Preview',
      locked: false,
      tags: ['5 doors', 'AWD'],
      risks: { heat: 1, security: 1, tracker: 0, time: 1 },
      tools: ['lockpick'],
      minRep: 0,
      cooldown: 0,
    },
  ]);

  const [acceptedModal, setAcceptedModal] = useState(false);
  const [previewModal, setPreviewModal] = useState(false);
  const [activeMission, setActiveMission] = useState<Contract | null>(null);
  const [missionDetailsModal, setMissionDetailsModal] = useState(false);

  // Listen for contract data from server (randomly selected 4 contracts)
  useNuiEvent<Contract[]>('setContracts', (data) => {
    setContracts(data);
  });

  // Request random contracts on mount
  useEffect(() => {
    const requestContracts = async () => {
      try {
        // Request server to get random contracts and check rep
        await fetchNui('requestContracts', {}, {
          mockResponse: contracts,
        });
      } catch (error) {
        console.error('Failed to request contracts:', error);
      }
    };
    requestContracts();
  }, []);

  // Listen for player status updates from server (includes rep from DB)
  useNuiEvent<PlayerStatus>('setPlayerStatus', (data) => {
    setPlayerStatus(data);
  });

  // Request player rep data from server on component mount
  useEffect(() => {
    const requestPlayerData = async () => {
      try {
        // Server queries DB for current player rep
        await fetchNui('requestPlayerData', {}, {
          mockResponse: {
            active: false,
            cooldown: 0,
            reputation: 250,
            policeHeat: 2,
          },
        });
      } catch (error) {
        console.error('Failed to request player data:', error);
      }
    };
    requestPlayerData();
  }, []);

  // Handle contract acceptance
  const handleAcceptContract = async (contractId: string) => {
    const contract = contracts.find((c) => c.id === contractId);
    if (!contract) return;

    try {
      const response = await fetchNui<{ success: boolean; message: string }>(
        'acceptContract',
        { contractId },
        { mockResponse: { success: true, message: 'Contract accepted!' } }
      );

      if (response.success) {
        setActiveMission(contract);
        setAcceptedModal(true);
      }
    } catch (error) {
      console.error('Failed to accept contract:', error);
    }
  };

  // Handle mission completion
  const handleCompleteMission = async () => {
    if (activeMission) {
      await fetchNui('completeMission', { contractId: activeMission.id }, {
        mockResponse: { success: true },
      });
      setActiveMission(null);
      setAcceptedModal(false);
      setSelectedContract(null);
    }
  };

  // Handle mission cancellation
  const handleCancelMission = async () => {
    if (activeMission) {
      await fetchNui('cancelMission', { contractId: activeMission.id }, {
        mockResponse: { success: true },
      });
      setActiveMission(null);
      setAcceptedModal(false);
      setSelectedContract(null);
    }
  };

  // Handle GPS opening
  const handleOpenGPS = async (contractId: string) => {
    try {
      await fetchNui<{ success: boolean }>(
        'openGPS',
        { contractId },
        { mockResponse: { success: true } }
      );
    } catch (error) {
      console.error('Failed to open GPS:', error);
    }
  };

  // Handle contract details button
  const handleContractDetails = () => {
    setMissionDetailsModal(true);
  };

  return (
    <div className="tablet-container">
      <div className="tablet-frame">
        <div className="tablet-inner">
          {/* Noise texture overlay */}
          <div className="tablet-noise"></div>

          {/* Tablet Status Bar (Signal, Time, Battery) */}
          <TabletStatusBar />

          {/* Status Bar */}
          <StatusBar status={playerStatus} activeMission={activeMission} />

          {/* Main Content */}
          <div className="tablet-content">
          {/* Left Panel - Contracts List */}
          <ContractsList
            contracts={contracts}
            selected={selectedContract}
            onSelect={setSelectedContract}
            activeMission={activeMission}
          />

          {/* Right Panel - Contract Details */}
          {selectedContract ? (
            <ContractDetails
              contract={selectedContract}
              onAccept={handleAcceptContract}
              onPreview={handleOpenGPS}
              activeMission={activeMission}
              onMissionDetails={handleContractDetails}
            />
          ) : (
            <div className="contract-empty">
              <div className="empty-state">
                <div className="empty-icon">📋</div>
                <p>Select a contract to view details</p>
              </div>
            </div>
           )}
         </div>
        </div>
      </div>

      {/* Modals */}
      <Modals
        contract={selectedContract}
        acceptedModal={acceptedModal}
        setAcceptedModal={setAcceptedModal}
        previewModal={previewModal}
        setPreviewModal={setPreviewModal}
        activeMission={activeMission}
        onComplete={handleCompleteMission}
        onCancel={handleCancelMission}
        missionDetailsModal={missionDetailsModal}
        setMissionDetailsModal={setMissionDetailsModal}
        onOpenGPS={handleOpenGPS}
      />
    </div>
  );
}
