import { useEffect } from 'react';

export function useNuiEvent<T = any>(
  eventName: string,
  handler: (data: T) => void
): void {
  useEffect(() => {
    const handleMessage = (event: MessageEvent<any>) => {
      if (event.data.action === eventName) {
        handler(event.data.data);
      }
    };

    window.addEventListener('message', handleMessage);
    return () => window.removeEventListener('message', handleMessage);
  }, [eventName, handler]);
}
