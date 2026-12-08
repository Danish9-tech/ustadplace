'use client';

import { useEffect } from 'react';

function isBrowserExtensionNoise(message?: string, source?: string): boolean {
  const combined = `${message || ''} ${source || ''}`;
  return (
    combined.includes('chrome-extension://') ||
    combined.includes('moz-extension://') ||
    combined.includes('safari-extension://') ||
    combined.includes('Failed to connect to MetaMask') ||
    combined.includes('MetaMask')
  );
}

export function ExtensionErrorGuard() {
  useEffect(() => {
    const onUnhandledRejection = (event: PromiseRejectionEvent) => {
      const reason = event.reason;
      const msg =
        typeof reason === 'string'
          ? reason
          : (reason?.message ?? String(reason || ''));
      const stack = typeof reason?.stack === 'string' ? reason.stack : '';
      if (isBrowserExtensionNoise(msg, stack)) {
        event.preventDefault();
        event.stopImmediatePropagation();
      }
    };

    const onError = (event: ErrorEvent) => {
      if (isBrowserExtensionNoise(event.message, event.filename)) {
        event.preventDefault();
        event.stopImmediatePropagation();
      }
    };

    window.addEventListener('unhandledrejection', onUnhandledRejection, true);
    window.addEventListener('error', onError, true);
    return () => {
      window.removeEventListener('unhandledrejection', onUnhandledRejection, true);
      window.removeEventListener('error', onError, true);
    };
  }, []);

  return null;
}
