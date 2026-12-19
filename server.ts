import 'dotenv/config';
import express from 'express';
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { GoogleGenAI, Type } from '@google/genai';
import { isAllowedCorsOrigin } from './src/lib/cors';
import {
  extractBearerToken,
  isSuspiciousProbePath,
  SlidingRateLimiter,
  verifySupabaseBearerToken,
  type VerifiedServerUser,
} from './src/lib/serverAuth';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const ALLOWED_AUDIO_MIME_PREFIXES = [
  'audio/webm',
  'audio/mp4',
  'audio/ogg',
  'audio/wav',
  'audio/mpeg',
  'audio/mp3',
  'audio/x-m4a',
];

const VALID_TRADES = [
  'plumber',
  'sanitary',
  'carpenter',
  'electrician',
  'ac_tech',
  'painter',
] as const;

let cachedAi: GoogleGenAI | null = null;
function getGeminiClient(): GoogleGenAI | null {
  const apiKey = process.env.GEMINI_API_KEY?.trim();
  if (!apiKey || apiKey === 'MY_GEMINI_API_KEY') {
    return null;
  }
  if (!cachedAi) {
    cachedAi = new GoogleGenAI({
      apiKey,
      httpOptions: {
        headers: {
          'User-Agent': 'aistudio-build',
        },
      },
    });
  }
  return cachedAi;
}

function sanitizeMimeType(raw?: string): string {
  if (!raw || typeof raw !== 'string') return 'audio/webm';
  const base = raw.split(';')[0].trim().toLowerCase();
  if (ALLOWED_AUDIO_MIME_PREFIXES.includes(base)) {
    return base;
  }
  return 'audio/webm';
}

interface AuthenticatedRequest extends express.Request {
  verifiedUser?: VerifiedServerUser;
}

const apiRateLimiter = new SlidingRateLimiter(60, 60_000);

async function requireOrVerifyAuth(
  req: AuthenticatedRequest,
  res: express.Response,
  options: { required: boolean }
): Promise<boolean> {
  const token = extractBearerToken(req.headers.authorization);
  if (!token) {
    if (options.required) {
      res.status(401).json({ error: 'Authentication required. Provide a valid Supabase Bearer token.' });
      return false;
    }
    return true;
  }

  const verified = await verifySupabaseBearerToken(token);
  if (!verified.ok) {
    res.status(verified.status).json({ error: verified.error });
    return false;
  }
  req.verifiedUser = verified.user;
  return true;
}

async function createServer() {
  const app = express();

  // Baseline HTTP security headers
  app.use((_req, res, next) => {
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('X-Frame-Options', 'DENY');
    res.setHeader('Referrer-Policy', 'strict-origin-when-cross-origin');
    next();
  });

  // Block secret/config/CMS probe paths before SPA index.html fallback
  app.use((req, res, next) => {
    if (isSuspiciousProbePath(req.originalUrl || req.path)) {
      res.status(404).json({ error: 'Not found' });
      return;
    }
    next();
  });

  // CORS middleware for web preview & Capacitor Android/iOS WebViews
  app.use((req, res, next) => {
    const origin = req.headers.origin;
    const requestHost =
      (typeof req.headers['x-forwarded-host'] === 'string'
        ? req.headers['x-forwarded-host'].split(',')[0].trim()
        : undefined) || req.headers.host;

    const allowed = isAllowedCorsOrigin(origin, {
      appUrl: process.env.APP_URL,
      allowedOrigins: process.env.ALLOWED_ORIGINS,
      requestHost,
    });

    if (origin && allowed) {
      res.setHeader('Access-Control-Allow-Origin', origin);
      res.setHeader('Vary', 'Origin');
      res.setHeader(
        'Access-Control-Allow-Methods',
        'GET, POST, PUT, PATCH, DELETE, OPTIONS'
      );
      res.setHeader(
        'Access-Control-Allow-Headers',
        'Content-Type, Authorization, X-Requested-With'
      );
      res.setHeader('Access-Control-Max-Age', '86400');
    }

    if (req.method === 'OPTIONS') {
      if (!origin || allowed) {
        res.status(204).end();
      } else {
        res.status(403).json({ error: 'Origin not allowed by CORS policy.' });
      }
      return;
    }

    next();
  });

  // Sliding-window rate limit across API routes
  app.use('/api', (req, res, next) => {
    const ip = req.ip || req.socket.remoteAddress || 'unknown';
    const check = apiRateLimiter.check(ip);
    if (!check.allowed) {
      res.setHeader('Retry-After', String(check.retryAfterSec));
      res.status(429).json({
        error: `Too many requests. Retry in ${check.retryAfterSec} seconds.`,
      });
      return;
    }
    next();
  });

  app.use(express.json({ limit: '12mb' }));

  app.get('/api/health', (_req, res) => {
    res.json({
      ok: true,
      geminiConfigured: Boolean(getGeminiClient()),
      supabaseAuthConfigured: Boolean(
        process.env.SUPABASE_URL || process.env.VITE_SUPABASE_URL
      ),
      requireSupabaseAuth: process.env.REQUIRE_SUPABASE_AUTH === 'true',
      timestamp: new Date().toISOString(),
    });
  });

  // Pattern A ("me" endpoint): derives identity strictly from verified Supabase JWT
  app.get('/api/me', async (req: AuthenticatedRequest, res) => {
    const ok = await requireOrVerifyAuth(req, res, { required: true });
    if (!ok) return;
    res.json({ user: req.verifiedUser });
  });

  // Protected Admin verification endpoint (enforces auth + admin role + AAL2 MFA when enrolled)
  app.get('/api/admin/status', async (req: AuthenticatedRequest, res) => {
    const ok = await requireOrVerifyAuth(req, res, { required: true });
    if (!ok) return;
    const user = req.verifiedUser!;
    if (user.role !== 'admin') {
      res.status(403).json({ error: 'Forbidden: admin role required.' });
      return;
    }
    if (user.mfaEnrolled && user.aal !== 'aal2') {
      res.status(403).json({ error: 'Forbidden: AAL2 MFA verification required for admin operations.' });
      return;
    }
    res.json({
      ok: true,
      adminId: user.id,
      aal: user.aal,
      timestamp: new Date().toISOString(),
    });
  });

  // Manual in-person technician registration (D-007, ADM-01)
  app.post('/api/admin/technicians', async (req: AuthenticatedRequest, res) => {
    const ok = await requireOrVerifyAuth(req, res, { required: true });
    if (!ok) return;
    const user = req.verifiedUser!;
    if (user.role !== 'admin') {
      res.status(403).json({ error: 'Forbidden: admin role required.' });
      return;
    }
    if (user.mfaEnrolled && user.aal !== 'aal2') {
      res.status(403).json({
        error: 'Forbidden: AAL2 MFA verification required for admin operations.',
      });
      return;
    }

    const {
      fullName,
      phone,
      email,
      password,
      trade,
      operatingBlocks,
      cnicNumber,
      notes,
      neighborhoodId,
      startingRatePkr,
    } = req.body ?? {};

    const cleanName = typeof fullName === 'string' ? fullName.trim() : '';
    const cleanPhone = typeof phone === 'string' ? phone.trim() : '';
    const cleanEmail =
      typeof email === 'string' && email.trim() ? email.trim() : undefined;
    const cleanPassword =
      typeof password === 'string' && password.trim().length >= 8
        ? password.trim()
        : undefined;
    const cleanTrade = typeof trade === 'string' ? trade.trim() : '';

    if (!cleanName || cleanName.length < 2) {
      res.status(400).json({ error: 'fullName is required (min 2 characters).' });
      return;
    }
    if (!cleanPhone || cleanPhone.length < 10) {
      res.status(400).json({ error: 'Valid phone number is required.' });
      return;
    }
    if (!VALID_TRADES.includes(cleanTrade as (typeof VALID_TRADES)[number])) {
      res.status(400).json({
        error: `Invalid trade. Must be one of: ${VALID_TRADES.join(', ')}.`,
      });
      return;
    }

    const supabaseUrl = (
      process.env.SUPABASE_URL ||
      process.env.VITE_SUPABASE_URL ||
      ''
    )
      .trim()
      .replace(/\/+$/, '');
    const serviceRoleKey = (process.env.SUPABASE_SERVICE_ROLE_KEY || '').trim();
    if (!supabaseUrl || !serviceRoleKey) {
      res.status(503).json({
        error:
          'SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY is not configured on the server.',
      });
      return;
    }

    const normalizedDigits = cleanPhone.replace(/\D/g, '');
    const e164Phone = normalizedDigits.startsWith('92')
      ? `+${normalizedDigits}`
      : normalizedDigits.startsWith('03')
        ? `+92${normalizedDigits.slice(1)}`
        : normalizedDigits.startsWith('3') && normalizedDigits.length === 10
          ? `+92${normalizedDigits}`
          : cleanPhone;

    const blocks: string[] = Array.isArray(operatingBlocks)
      ? operatingBlocks
          .map((b) => String(b).trim())
          .filter((b) => b.length > 0)
      : typeof operatingBlocks === 'string'
        ? operatingBlocks
            .split(',')
            .map((b) => b.trim())
            .filter((b) => b.length > 0)
        : [];

    const serviceHeaders = {
      'Content-Type': 'application/json',
      apikey: serviceRoleKey,
      Authorization: `Bearer ${serviceRoleKey}`,
    };

    try {
      const authPayload: Record<string, unknown> = {
        phone: e164Phone,
        phone_confirm: true,
        app_metadata: { role: 'worker' },
        user_metadata: { full_name: cleanName, onboarded_by: user.id },
      };
      if (cleanEmail) {
        authPayload.email = cleanEmail;
        authPayload.email_confirm = true;
      }
      if (cleanPassword) {
        authPayload.password = cleanPassword;
      }

      const createUserRes = await fetch(`${supabaseUrl}/auth/v1/admin/users`, {
        method: 'POST',
        headers: serviceHeaders,
        body: JSON.stringify(authPayload),
      });
      const createdUserBody = (await createUserRes.json().catch(() => ({}))) as {
        id?: string;
        msg?: string;
        error?: string;
        error_description?: string;
      };
      if (!createUserRes.ok || !createdUserBody.id) {
        res.status(createUserRes.status >= 400 ? createUserRes.status : 500).json({
          error:
            createdUserBody.msg ||
            createdUserBody.error_description ||
            createdUserBody.error ||
            'Failed to create Supabase Auth user for technician.',
        });
        return;
      }

      const techId = createdUserBody.id;

      const profileRes = await fetch(`${supabaseUrl}/rest/v1/profiles`, {
        method: 'POST',
        headers: {
          ...serviceHeaders,
          Prefer: 'resolution=merge-duplicates,return=minimal',
        },
        body: JSON.stringify({
          id: techId,
          full_name: cleanName,
          phone: e164Phone,
          role: 'worker',
        }),
      });
      if (!profileRes.ok) {
        const errText = await profileRes.text();
        res.status(500).json({
          error: `Created auth user but failed to upsert profile: ${errText}`,
        });
        return;
      }

      const cleanZone =
        typeof neighborhoodId === 'string' && neighborhoodId.trim()
          ? neighborhoodId.trim()
          : blocks[0] || 'johar-7';
      const cleanRate = Math.max(
        300,
        Math.min(50000, Number(startingRatePkr) || 700)
      );
      const cleanCnic =
        typeof cnicNumber === 'string' && cnicNumber.trim()
          ? cnicNumber.trim()
          : `VERIFIED-${techId.slice(0, 8)}`;
      const cleanNotes =
        typeof notes === 'string' && notes.trim()
          ? notes.trim().slice(0, 500)
          : 'Manually onboarded & verified in person by UstadPlace Admin.';

      const workerRes = await fetch(`${supabaseUrl}/rest/v1/worker_profiles`, {
        method: 'POST',
        headers: {
          ...serviceHeaders,
          Prefer: 'resolution=merge-duplicates,return=representation',
        },
        body: JSON.stringify({
          id: techId,
          trade: cleanTrade,
          cnic_number: cleanCnic,
          kyc_status: 'verified',
          is_online: false,
          is_suspended: false,
          onboarded_by: user.id,
          operating_blocks: blocks,
          neighborhood_id: cleanZone,
          starting_rate_pkr: cleanRate,
          bio_en: cleanNotes,
          updated_at: new Date().toISOString(),
        }),
      });
      if (!workerRes.ok) {
        const errText = await workerRes.text();
        res.status(500).json({
          error: `Created auth/profile but failed to upsert worker_profiles: ${errText}`,
        });
        return;
      }

      const workerRows = (await workerRes.json()) as Array<Record<string, unknown>>;
      res.status(201).json({
        ok: true,
        technicianId: techId,
        fullName: cleanName,
        phone: e164Phone,
        trade: cleanTrade,
        operatingBlocks: blocks,
        kycStatus: 'verified',
        isOnline: false,
        onboardedBy: user.id,
        worker: workerRows[0] ?? null,
      });
    } catch (error: unknown) {
      const err = error as { message?: string };
      res.status(500).json({
        error: err?.message || 'Failed to register technician.',
      });
    }
  });

  app.post('/api/analyze-job', async (req: AuthenticatedRequest, res) => {
    const requireAuth = process.env.REQUIRE_SUPABASE_AUTH === 'true';
    const ok = await requireOrVerifyAuth(req, res, { required: requireAuth });
    if (!ok) return;
    try {
      const { text, audioBase64, audioMimeType, neighborhood } = req.body ?? {};

      const cleanText = typeof text === 'string' ? text.trim().slice(0, 2000) : '';
      const hasAudio =
        typeof audioBase64 === 'string' &&
        audioBase64.trim().length > 20 &&
        audioBase64.length <= 10_000_000;

      if (!cleanText && !hasAudio) {
        res.status(400).json({
          error: 'Please record a voice note or describe your repair problem first.',
        });
        return;
      }

      const ai = getGeminiClient();
      if (!ai) {
        res.status(503).json({
          error:
            'Gemini API key is not configured on the server. Add GEMINI_API_KEY in Settings > Secrets, or fill the job details manually.',
        });
        return;
      }

      let transcript = cleanText;

      if (hasAudio) {
        const mimeType = sanitizeMimeType(audioMimeType);
        const transcriptionResponse = await ai.models.generateContent({
          model: 'gemini-3.5-transcribe',
          contents: {
            parts: [
              {
                inlineData: {
                  mimeType,
                  data: audioBase64.trim(),
                },
              },
              {
                text: 'Transcribe this household repair voice note from Karachi, Pakistan (may be in Urdu, Roman Urdu, or English). Return only the spoken words cleanly without commentary.',
              },
            ],
          },
        });

        const spoken = (transcriptionResponse.text ?? '').trim();
        if (spoken) {
          transcript = cleanText ? `${spoken} (${cleanText})` : spoken;
        }
      }

      const areaContext =
        typeof neighborhood === 'string' && neighborhood.trim()
          ? neighborhood.trim().slice(0, 120)
          : 'Karachi';

      const analysisResponse = await ai.models.generateContent({
        model: 'gemini-4-hydrogen',
        contents: `Analyze this home repair request from ${areaContext}, Karachi, Pakistan:
"${transcript}"

Extract:
1. A crisp 1-line English job title (max 60 chars).
2. A crisp 1-line Urdu job title in Urdu script (max 60 chars).
3. The best matching trade from: plumber, sanitary, carpenter, electrician, ac_tech, painter.
4. Urgency level: emergency, same_day, or standard.
5. Realistic Karachi local market labor price range in Pakistani Rupees (PKR): estimatedMinPkr, estimatedMaxPkr, and suggestedOfferPkr (e.g., 500 to 5000 PKR depending on task).
6. Short 1-2 sentence technical summary in English and Urdu for the technician.`,
        config: {
          systemInstruction:
            'You are a Karachi home-services dispatch estimator. Produce accurate, practical local PKR pricing (excluding heavy spare parts unless minor fittings) and concise Urdu/English job summaries.',
          responseMimeType: 'application/json',
          responseSchema: {
            type: Type.OBJECT,
            properties: {
              titleEn: { type: Type.STRING },
              titleUr: { type: Type.STRING },
              trade: {
                type: Type.STRING,
                enum: [...VALID_TRADES],
              },
              urgency: {
                type: Type.STRING,
                enum: ['emergency', 'same_day', 'standard'],
              },
              estimatedMinPkr: { type: Type.INTEGER },
              estimatedMaxPkr: { type: Type.INTEGER },
              suggestedOfferPkr: { type: Type.INTEGER },
              summaryEn: { type: Type.STRING },
              summaryUr: { type: Type.STRING },
            },
            required: [
              'titleEn',
              'titleUr',
              'trade',
              'urgency',
              'estimatedMinPkr',
              'estimatedMaxPkr',
              'suggestedOfferPkr',
              'summaryEn',
              'summaryUr',
            ],
          },
        },
      });

      const rawJson = (analysisResponse.text ?? '').trim();
      const parsed = JSON.parse(rawJson);

      const trade = VALID_TRADES.includes(parsed.trade) ? parsed.trade : 'plumber';
      const minPkr = Math.max(300, Math.min(50000, Number(parsed.estimatedMinPkr) || 800));
      const maxPkr = Math.max(minPkr + 200, Math.min(60000, Number(parsed.estimatedMaxPkr) || 1500));
      const suggested = Math.max(
        minPkr,
        Math.min(maxPkr, Number(parsed.suggestedOfferPkr) || Math.round((minPkr + maxPkr) / 2 / 100) * 100)
      );

      res.json({
        transcript,
        titleEn: String(parsed.titleEn || 'Home Repair Service').slice(0, 90),
        titleUr: String(parsed.titleUr || 'گھریلو مرمت کا کام').slice(0, 90),
        trade,
        urgency: ['emergency', 'same_day', 'standard'].includes(parsed.urgency)
          ? parsed.urgency
          : 'same_day',
        estimatedMinPkr: minPkr,
        estimatedMaxPkr: maxPkr,
        suggestedOfferPkr: suggested,
        summaryEn: String(parsed.summaryEn || transcript).slice(0, 280),
        summaryUr: String(parsed.summaryUr || parsed.titleUr || '').slice(0, 280),
      });
    } catch (error: unknown) {
      const err = error as { status?: number; message?: string };
      const status = typeof err?.status === 'number' && err.status >= 400 && err.status < 600 ? err.status : 500;
      const message =
        err?.message || 'Unable to analyze job request with Gemini right now. Please try again or fill details manually.';
      res.status(status).json({ error: message });
    }
  });

  // Option B multi-technician fan-out dispatch + FCM push trigger (D-001)
  app.post('/api/dispatch/trigger', async (req: AuthenticatedRequest, res) => {
    const requireAuth = process.env.REQUIRE_SUPABASE_AUTH === 'true';
    const ok = await requireOrVerifyAuth(req, res, { required: requireAuth });
    if (!ok) return;

    const { jobId, trade, lat, lng, offerPricePkr } = req.body ?? {};
    if (!jobId || typeof trade !== 'string') {
      res.status(400).json({ error: 'jobId and trade are required.' });
      return;
    }

    const fanoutCap = Math.max(
      1,
      Math.min(50, Number(process.env.DISPATCH_FANOUT_CAP) || 10)
    );
    const supabaseUrl = process.env.SUPABASE_URL || process.env.VITE_SUPABASE_URL;
    const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
    const fcmServerKey = process.env.FCM_SERVER_KEY;

    let notifiedCount = 0;
    let queuedWorkerIds: string[] = [];
    let targetWorkerIds: string[] = [];

    if (supabaseUrl && serviceRoleKey) {
      try {
        const cleanBaseUrl = supabaseUrl.replace(/\/+$/, '');
        const workersRes = await fetch(
          `${cleanBaseUrl}/rest/v1/worker_profiles?trade=eq.${encodeURIComponent(
            trade
          )}&kyc_status=eq.verified&is_online=eq.true&is_suspended=eq.false&is_busy=eq.false&select=id,lat,lng,pass_expires_at`,
          {
            headers: {
              apikey: serviceRoleKey,
              Authorization: `Bearer ${serviceRoleKey}`,
            },
          }
        );
        if (workersRes.ok) {
          const rows = (await workersRes.json()) as Array<{
            id: string;
            lat?: number;
            lng?: number;
          }>;
          const originLat = Number(lat) || 24.918;
          const originLng = Number(lng) || 67.1245;

          const ranked = rows
            .map((w) => {
              const dLat = ((Number(w.lat) || originLat) - originLat) * 111;
              const dLng = ((Number(w.lng) || originLng) - originLng) * 98;
              return { id: w.id, distSq: dLat * dLat + dLng * dLng };
            })
            .sort((a, b) => a.distSq - b.distSq);

          queuedWorkerIds = ranked.map((r) => r.id);
          targetWorkerIds = queuedWorkerIds.slice(0, fanoutCap);

          if (fcmServerKey && targetWorkerIds.length > 0) {
            const inFilter = targetWorkerIds
              .map((id) => encodeURIComponent(id))
              .join(',');
            const tokenRes = await fetch(
              `${cleanBaseUrl}/rest/v1/device_push_tokens?user_id=in.(${inFilter})&app_flavor=eq.pro&is_active=eq.true&select=user_id,fcm_token`,
              {
                headers: {
                  apikey: serviceRoleKey,
                  Authorization: `Bearer ${serviceRoleKey}`,
                },
              }
            );
            if (tokenRes.ok) {
              const tokens = (await tokenRes.json()) as Array<{
                user_id: string;
                fcm_token: string;
              }>;
              const sendResults = await Promise.allSettled(
                tokens.map((t) =>
                  fetch('https://fcm.googleapis.com/fcm/send', {
                    method: 'POST',
                    headers: {
                      'Content-Type': 'application/json',
                      Authorization: `key=${fcmServerKey}`,
                    },
                    body: JSON.stringify({
                      to: t.fcm_token,
                      priority: 'high',
                      notification: {
                        title: 'New Nearby Repair Request!',
                        body: `Offer: Rs. ${offerPricePkr ?? 'Open'} · Review & send your quote`,
                        android_channel_id: 'ustadplace_pro_ring_channel',
                      },
                      data: {
                        type: 'incoming_job_alert',
                        jobId: String(jobId),
                        trade,
                        fanout: true,
                      },
                    }),
                  })
                )
              );
              notifiedCount = sendResults.filter(
                (r) => r.status === 'fulfilled' && r.value.ok
              ).length;
            }
          }
        }
      } catch {
        // Non-fatal: client realtime streams also receive open jobs immediately.
      }
    }

    res.json({
      ok: true,
      mode: 'multi_tech_fanout',
      jobId: String(jobId),
      fanoutCap,
      targetWorkerIds,
      queuedWorkerIds,
      notifiedCount,
    });
  });

  const isProd = process.env.NODE_ENV === 'production';
  const distDir = path.resolve(__dirname, 'dist');

  if (!isProd) {
    const { createServer: createViteServer } = await import('vite');
    const vite = await createViteServer({
      server: { middlewareMode: true },
      appType: 'spa',
    });
    app.use(vite.middlewares);
  } else if (fs.existsSync(distDir)) {
    app.use(express.static(distDir));
    app.use((req, res, next) => {
      if (req.method !== 'GET' || req.path.startsWith('/api/')) {
        next();
        return;
      }
      res.sendFile(path.join(distDir, 'index.html'));
    });
  }

  const port = Number(process.env.PORT) || 3000;
  app.listen(port, '0.0.0.0', () => {
    console.log(`UstadPlace server listening on http://0.0.0.0:${port}`);
  });
}

createServer();
