import { getCurrentAccessToken } from './supabase';

/**
 * Configurable API base URL for both web preview (same-origin '')
 * and native Capacitor Android/iOS builds (e.g. https://api.ustadplace.pk).
 */
export function normalizeApiBaseUrl(raw?: string): string {
  if (!raw || typeof raw !== 'string') return '';
  const trimmed = raw.trim();
  if (!trimmed) return '';
  // Allow only http(s) absolute URLs; ignore malformed schemes
  if (!/^https?:\/\//i.test(trimmed)) return '';
  return trimmed.replace(/\/+$/, '');
}

export const API_BASE_URL: string = normalizeApiBaseUrl(
  typeof import.meta !== 'undefined' && import.meta.env
    ? (import.meta.env.VITE_API_BASE_URL as string | undefined)
    : undefined
);

export function buildApiUrl(path: string, baseUrl: string = API_BASE_URL): string {
  const normalizedPath = path.startsWith('/') ? path : `/${path}`;
  const cleanBase = normalizeApiBaseUrl(baseUrl);
  return cleanBase ? `${cleanBase}${normalizedPath}` : normalizedPath;
}

export async function apiFetch(
  path: string,
  init?: RequestInit
): Promise<Response> {
  const url = buildApiUrl(path);
  const headers = new Headers(init?.headers);
  if (!headers.has('Authorization')) {
    const token = await getCurrentAccessToken();
    if (token) {
      headers.set('Authorization', `Bearer ${token}`);
    }
  }
  try {
    return await fetch(url, { ...init, headers });
  } catch {
    throw new Error(
      API_BASE_URL
        ? `Unable to reach UstadPlace API at ${API_BASE_URL}. Check your mobile internet connection.`
        : 'Unable to reach the UstadPlace server. Please check your internet connection and try again.'
    );
  }
}
