export type ThemePreference = 'auto' | 'daylight' | 'obsidian';
export type ResolvedTheme = 'daylight' | 'obsidian';

const THEME_STORAGE_KEY = 'ustadplace_theme_preference_v1';

/**
 * Resolves 'auto' | 'daylight' | 'obsidian' to an active visual theme.
 * In 'auto' mode:
 * - Prefers Daylight Glass between 06:00 and 18:59 (Karachi outdoor sunlight hours)
 *   when OS color-scheme isn't explicitly dark;
 * - Falls back to Obsidian Glass at night (19:00–05:59) or if OS prefers dark.
 */
export function resolveThemeMode(
  preference: ThemePreference,
  options?: { hour?: number; systemPrefersDark?: boolean }
): ResolvedTheme {
  if (preference === 'daylight' || preference === 'obsidian') {
    return preference;
  }
  const systemDark = options?.systemPrefersDark ?? false;
  if (systemDark) {
    return 'obsidian';
  }
  const hour =
    typeof options?.hour === 'number' ? options.hour : new Date().getHours();
  return hour >= 6 && hour < 19 ? 'daylight' : 'obsidian';
}

export function cycleThemePreference(current: ThemePreference): ThemePreference {
  if (current === 'daylight') return 'obsidian';
  if (current === 'obsidian') return 'auto';
  return 'daylight';
}

export function loadThemePreference(): ThemePreference {
  if (typeof window === 'undefined') return 'daylight';
  try {
    const saved = window.localStorage.getItem(THEME_STORAGE_KEY);
    if (saved === 'auto' || saved === 'daylight' || saved === 'obsidian') {
      return saved;
    }
  } catch {
    // ignore storage restrictions
  }
  return 'daylight';
}

export function saveThemePreference(pref: ThemePreference): void {
  if (typeof window === 'undefined') return;
  try {
    window.localStorage.setItem(THEME_STORAGE_KEY, pref);
  } catch {
    // ignore storage restrictions
  }
}

export function applyResolvedThemeToDocument(resolved: ResolvedTheme): void {
  if (typeof document === 'undefined') return;
  const root = document.documentElement;
  if (resolved === 'obsidian') {
    root.classList.add('dark');
    root.dataset.theme = 'obsidian';
  } else {
    root.classList.remove('dark');
    root.dataset.theme = 'daylight';
  }
  const metaTheme = document.querySelector('meta[name="theme-color"]');
  if (metaTheme) {
    metaTheme.setAttribute(
      'content',
      resolved === 'obsidian' ? '#090D16' : '#F3F4F6'
    );
  }
}

export interface LiveApproachMetrics {
  remainingKm: number;
  remainingEtaMinutes: number;
  progressPct: number;
  arrived: boolean;
}

/**
 * Computes live remaining distance (km) and ETA (minutes) for an approaching technician.
 */
export function computeLiveApproachMetrics(
  totalDistanceKm: number,
  initialEtaMinutes: number,
  progressPct: number
): LiveApproachMetrics {
  const clampedPct = Math.max(0, Math.min(100, Math.round(progressPct)));
  const remainingFraction = (100 - clampedPct) / 100;
  const safeDist = Math.max(0.2, totalDistanceKm);
  const safeEta = Math.max(3, initialEtaMinutes);

  if (clampedPct >= 100) {
    return {
      remainingKm: 0,
      remainingEtaMinutes: 0,
      progressPct: 100,
      arrived: true,
    };
  }

  const remainingKm = Math.max(
    0.1,
    Math.round(safeDist * remainingFraction * 10) / 10
  );
  const remainingEtaMinutes = Math.max(
    1,
    Math.ceil(safeEta * remainingFraction)
  );

  return {
    remainingKm,
    remainingEtaMinutes,
    progressPct: clampedPct,
    arrived: false,
  };
}

/**
 * Estimates arrival ETA minutes from distance in Karachi traffic (~18 km/h motorbike average + 3 min prep).
 */
export function estimateKarachiEtaMinutes(distanceKm: number): number {
  const safeKm = Math.max(0.2, distanceKm);
  return Math.max(5, Math.min(45, Math.round(safeKm * 3.8 + 4)));
}
