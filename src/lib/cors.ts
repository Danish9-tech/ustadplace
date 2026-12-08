const STATIC_ALLOWED_ORIGINS = new Set([
  'capacitor://localhost',
  'ionic://localhost',
  'http://localhost',
  'https://localhost',
  'http://127.0.0.1',
  'https://127.0.0.1',
]);

export function isAllowedCorsOrigin(
  origin: string | undefined,
  env: { appUrl?: string; allowedOrigins?: string; requestHost?: string } = {}
): boolean {
  // Requests without Origin header (same-origin navigation, curl, native server calls)
  if (!origin) return true;

  let parsed: URL;
  try {
    parsed = new URL(origin);
  } catch {
    return false;
  }

  const normalized = `${parsed.protocol}//${parsed.host}`.toLowerCase();

  if (STATIC_ALLOWED_ORIGINS.has(normalized)) {
    return true;
  }

  // Allow localhost / 127.0.0.1 on any port (Capacitor live reload & local Vite dev)
  if (
    (parsed.protocol === 'http:' || parsed.protocol === 'https:') &&
    (parsed.hostname === 'localhost' || parsed.hostname === '127.0.0.1')
  ) {
    return true;
  }

  // Allow same-host web origin (Cloud Run / custom domain deployments)
  if (
    env.requestHost &&
    (parsed.protocol === 'http:' || parsed.protocol === 'https:') &&
    parsed.host.toLowerCase() === env.requestHost.toLowerCase()
  ) {
    return true;
  }

  // Allow configured APP_URL
  if (env.appUrl) {
    try {
      const appParsed = new URL(env.appUrl);
      if (`${appParsed.protocol}//${appParsed.host}`.toLowerCase() === normalized) {
        return true;
      }
    } catch {
      // ignore invalid APP_URL placeholder
    }
  }

  // Allow comma-separated ALLOWED_ORIGINS
  if (env.allowedOrigins) {
    const extras = env.allowedOrigins
      .split(',')
      .map((item) => item.trim().toLowerCase().replace(/\/+$/, ''))
      .filter(Boolean);
    if (extras.includes(normalized)) {
      return true;
    }
  }

  return false;
}
