import React, { useState, useEffect } from 'react';

export default function TabletStatusBar() {
  const [time, setTime] = useState(new Date());

  useEffect(() => {
    const timer = setInterval(() => {
      setTime(new Date());
    }, 1000);
    return () => clearInterval(timer);
  }, []);

  const formatTime = (date: Date) => {
    const hours = date.getHours().toString().padStart(2, '0');
    const minutes = date.getMinutes().toString().padStart(2, '0');
    return `${hours}:${minutes}`;
  };

  const signalBars = 4;
  const batteryPercent = 92;

  return (
    <>
      {/* Time - Centered below notch */}
      <div className="tablet-time-display">{formatTime(time)}</div>

      {/* Signal & Bluetooth - Left side below notch */}
      <div className="tablet-signal-bar">
        {/* Signal Strength */}
        <div className="signal-icon">
          {[...Array(5)].map((_, i) => (
            <div
              key={i}
              className={`signal-bar ${i < signalBars ? 'active' : ''}`}
              style={{ height: `${5 + i * 2}px` }}
            ></div>
          ))}
        </div>

        {/* Bluetooth */}
        <div className="bluetooth-icon">✦</div>
      </div>

      {/* Battery & WiFi - Right side in notch */}
      <div className="tablet-status-bar">
        {/* WiFi */}
        <div className="wifi-icon">◆</div>

        {/* Battery */}
        <div className="battery-icon">
          <div className="battery-fill" style={{ width: `${batteryPercent}%` }}></div>
          <div className="battery-text">{batteryPercent}%</div>
        </div>
      </div>
    </>
  );
}
