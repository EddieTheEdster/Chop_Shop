import React from 'react';
import ContractCard from './ContractCard';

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

interface ContractsListProps {
  contracts: Contract[];
  selected: Contract | null;
  onSelect: (contract: Contract) => void;
  activeMission?: Contract | null;
}

export default function ContractsList({
  contracts,
  selected,
  onSelect,
  activeMission,
}: ContractsListProps) {
  return (
    <div className="contracts-list">
      {contracts.map((contract) => (
        <ContractCard
          key={contract.id}
          contract={contract}
          selected={selected?.id === contract.id}
          onClick={() => !activeMission && onSelect(contract)}
          disabled={!!activeMission}
        />
      ))}
    </div>
  );
}
