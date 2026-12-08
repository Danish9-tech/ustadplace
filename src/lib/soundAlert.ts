// Web Audio API dispatch ring/beep alerts for nearby available technicians.
// Avoids external MP3 dependencies and handles browser autoplay restrictions cleanly.

let sharedAudioCtx: AudioContext | null = null;

function getAudioContext(): AudioContext | null {
  if (typeof window === 'undefined') return null;
  const Ctor =
    window.AudioContext ||
    (window as unknown as { webkitAudioContext?: typeof AudioContext })
      .webkitAudioContext;
  if (!Ctor) return null;
  if (!sharedAudioCtx) {
    sharedAudioCtx = new Ctor();
  }
  return sharedAudioCtx;
}

export type AlertAudioState = 'running' | 'suspended' | 'unsupported';

export function getAlertAudioState(): AlertAudioState {
  const ctx = getAudioContext();
  if (!ctx) return 'unsupported';
  return ctx.state === 'running' ? 'running' : 'suspended';
}

export async function unlockAlertAudio(): Promise<AlertAudioState> {
  const ctx = getAudioContext();
  if (!ctx) return 'unsupported';
  if (ctx.state === 'suspended') {
    try {
      await ctx.resume();
    } catch {
      return 'suspended';
    }
  }
  return ctx.state === 'running' ? 'running' : 'suspended';
}

function playToneBurst(
  ctx: AudioContext,
  startOffsetSec: number,
  freqHz: number,
  durationSec: number
) {
  const now = ctx.currentTime + startOffsetSec;
  const osc = ctx.createOscillator();
  const gain = ctx.createGain();

  osc.type = 'sine';
  osc.frequency.setValueAtTime(freqHz, now);

  gain.gain.setValueAtTime(0.0001, now);
  gain.gain.exponentialRampToValueAtTime(0.28, now + 0.02);
  gain.gain.exponentialRampToValueAtTime(0.0001, now + durationSec);

  osc.connect(gain);
  gain.connect(ctx.destination);

  osc.start(now);
  osc.stop(now + durationSec + 0.02);
}

/**
 * Plays a Yango-style dual-tone chime beep and vibrates on supported mobile devices.
 * Returns true if audio played, false if blocked by browser autoplay policy.
 */
export async function playCustomerRequestBeep(): Promise<boolean> {
  if (typeof navigator !== 'undefined' && typeof navigator.vibrate === 'function') {
    try {
      navigator.vibrate([220, 90, 220]);
    } catch {
      // Ignore vibration errors on unsupported environments
    }
  }

  const ctx = getAudioContext();
  if (!ctx) return false;

  if (ctx.state === 'suspended') {
    try {
      await ctx.resume();
    } catch {
      return false;
    }
  }

  if (ctx.state !== 'running') return false;

  // Dual chime ring: A5 -> D6 -> A5
  playToneBurst(ctx, 0, 880, 0.16);
  playToneBurst(ctx, 0.18, 1174.66, 0.2);
  playToneBurst(ctx, 0.42, 880, 0.18);
  return true;
}

/**
 * Starts a repeating dispatch beep ring for at least durationMs (default 10.5s),
 * or continuously (never stops until stop() is called) when continuous is true.
 */
export function startIncomingJobRing(options?: {
  continuous?: boolean;
  durationMs?: number;
  intervalMs?: number;
  onBlocked?: () => void;
  onEnded?: () => void;
}): () => void {
  const continuous = Boolean(options?.continuous);
  const durationMs = Math.max(10_000, options?.durationMs ?? 10_500);
  const intervalMs = options?.intervalMs ?? 1400;
  const startedAt = Date.now();
  let stopped = false;
  let intervalTimer: number | null = null;
  let endTimer: number | null = null;

  const stop = () => {
    if (stopped) return;
    stopped = true;
    if (intervalTimer !== null && typeof window !== 'undefined') {
      window.clearInterval(intervalTimer);
      intervalTimer = null;
    }
    if (endTimer !== null && typeof window !== 'undefined') {
      window.clearTimeout(endTimer);
      endTimer = null;
    }
    options?.onEnded?.();
  };

  const triggerRing = () => {
    if (stopped) return;
    if (!continuous && Date.now() - startedAt >= durationMs) {
      stop();
      return;
    }
    void playCustomerRequestBeep().then((played) => {
      if (!played && !stopped) {
        options?.onBlocked?.();
      }
    });
  };

  triggerRing();
  if (typeof window !== 'undefined') {
    intervalTimer = window.setInterval(triggerRing, intervalMs);
    if (!continuous) {
      endTimer = window.setTimeout(stop, durationMs);
    }
  }

  return stop;
}
