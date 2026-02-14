import { useRef } from 'react';

export function useRipple() {
  const rippleRef = useRef<HTMLButtonElement>(null);

  const handleClick = (e: React.MouseEvent<HTMLButtonElement>) => {
    const button = rippleRef.current;
    if (!button) return;

    const rect = button.getBoundingClientRect();
    const x = e.clientX - rect.left;
    const y = e.clientY - rect.top;

    const ripple = document.createElement('span');
    ripple.style.position = 'absolute';
    ripple.style.left = `${x}px`;
    ripple.style.top = `${y}px`;
    ripple.style.width = '1px';
    ripple.style.height = '1px';
    ripple.style.background = 'currentColor';
    ripple.style.borderRadius = '50%';
    ripple.style.pointerEvents = 'none';
    ripple.style.animation = 'ripple 0.6s ease-out';

    button.appendChild(ripple);

    // Clean up ripple after animation
    setTimeout(() => ripple.remove(), 600);
  };

  return { rippleRef, handleClick };
}
