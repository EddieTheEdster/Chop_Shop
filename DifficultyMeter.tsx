import React from 'react';

interface Risks {
  heat: number;
  security: number;
  tracker: number;
  time: number;
}

interface DifficultyMeterProps {
  risks: Risks;
}

export default function DifficultyMeter({ risks }: DifficultyMeterProps) {
  const getRiskLabel = (value: number) => {
    if (value <= 1) return 'Low';
    if (value <= 2) return 'Low-Med';
    if (value <= 3) return 'Medium';
    if (value <= 4) return 'Med-High';
    return 'High';
  };

  const getRiskColor = (value: number) => {
    // Color gradient: low (blue) -> medium (yellow) -> high (red)
    if (value <= 1) return '#3b82f6'; // blue
    if (value <= 2) return '#0ea5e9'; // light blue
    if (value <= 3) return '#f59e0b'; // amber
    if (value <= 4) return '#f97316'; // orange
    return '#ef4444'; // red
  };

  const riskMeters = [
    { label: '🔥 Heat', value: risks.heat, emoji: '🚨' },
    { label: '🔐 Security', value: risks.security, emoji: '🛡️' },
    { label: '📡 Tracker', value: risks.tracker, emoji: '🎯' },
    { label: '⏱️ Time', value: risks.time, emoji: '⚡' },
  ];

  return (
    <div className="difficulty-grid">
      {riskMeters.map((meter) => (
        <div key={meter.label} className="risk-meter">
          <div className="risk-label">
            <span>{meter.label}</span>
            <span className="risk-value">{getRiskLabel(meter.value)}</span>
          </div>
          <div className="risk-bar">
            <div
              className="risk-fill"
              style={{
                width: `${(meter.value / 5) * 100}%`,
                background: `linear-gradient(90deg, ${getRiskColor(meter.value)}, ${getRiskColor(meter.value)}dd)`,
              }}
            ></div>
          </div>
        </div>
      ))}
    </div>
  );
}
