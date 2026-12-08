import React, { useEffect, useRef, useState } from 'react';
import L from 'leaflet';
import QRCode from 'qrcode';
import {
  AlertCircle,
  CheckCircle2,
  KeyRound,
  Lock,
  MapPin,
  ShieldCheck,
} from 'lucide-react';
import type {
  AdminAuditLog,
  JobRequest,
  WorkerProfile,
} from '../types';
import { formatPkr, type OpsMetricsSummary } from '../lib/domain';
import { getNeighborhoodById, TRADES } from '../lib/i18n';
import { useAuth } from '../lib/auth';
import { supabase } from '../lib/supabase';

export function AdminFleetRadarMap({
  workers,
  jobs,
  onInspectJob,
}: {
  workers: WorkerProfile[];
  jobs: JobRequest[];
  onInspectJob: (jobId: string, status: JobRequest['status']) => void;
}) {
  const containerRef = useRef<HTMLDivElement | null>(null);
  const mapRef = useRef<L.Map | null>(null);
  const layerRef = useRef<L.LayerGroup | null>(null);

  useEffect(() => {
    if (!containerRef.current || mapRef.current) return;
    const map = L.map(containerRef.current, {
      center: [24.88, 67.075],
      zoom: 12,
      zoomControl: true,
    });
    L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {
      attribution: '&copy; OpenStreetMap',
      maxZoom: 19,
    }).addTo(map);
    layerRef.current = L.layerGroup().addTo(map);
    mapRef.current = map;

    const timer = window.setTimeout(() => map.invalidateSize(), 180);
    return () => {
      window.clearTimeout(timer);
      map.remove();
      mapRef.current = null;
      layerRef.current = null;
    };
  }, []);

  useEffect(() => {
    const layer = layerRef.current;
    if (!layer) return;
    layer.clearLayers();

    for (const w of workers) {
      const color = w.isSuspended
        ? '#EF4444'
        : w.isOnline
        ? '#10B981'
        : '#64748B';
      const marker = L.circleMarker([w.lat, w.lng], {
        radius: w.isOnline ? 8 : 6,
        color: '#FFFFFF',
        weight: 2,
        fillColor: color,
        fillOpacity: 0.95,
      });
      const statusText = w.isSuspended
        ? 'SUSPENDED'
        : w.isOnline
        ? 'ONLINE'
        : 'OFFLINE';
      marker.bindTooltip(
        `${w.fullName} (${TRADES[w.trade].labelEn}) · ${statusText}`,
        { direction: 'top' }
      );
      marker.addTo(layer);
    }

    for (const j of jobs) {
      if (j.status === 'completed' || j.status === 'cancelled') continue;
      const color = j.status === 'open' ? '#F59E0B' : '#3B82F6';
      const marker = L.circleMarker([j.lat, j.lng], {
        radius: 9,
        color: '#09090B',
        weight: 2,
        fillColor: color,
        fillOpacity: 0.9,
      });
      marker.bindTooltip(
        `JOB (${j.status.toUpperCase()}): ${j.titleEn} · ${formatPkr(j.offerPricePkr)}`,
        { direction: 'top' }
      );
      marker.on('click', () => onInspectJob(j.id, j.status));
      marker.addTo(layer);
    }
  }, [workers, jobs, onInspectJob]);

  return (
    <div className="liquid-glass-strong rounded-[28px] overflow-hidden">
      <div className="px-5 py-3.5 border-b border-zinc-900/10 dark:border-white/10 flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center gap-2">
          <MapPin className="w-4 h-4 text-emerald-600 dark:text-emerald-400" />
          <span className="text-sm font-extrabold text-zinc-950 dark:text-white">
            Karachi Live Fleet &amp; Demand Radar
          </span>
        </div>
        <div className="flex flex-wrap items-center gap-3 text-[11px] font-bold">
          <span className="inline-flex items-center gap-1.5 text-emerald-700 dark:text-emerald-400">
            <span className="w-2.5 h-2.5 rounded-full bg-emerald-500" />
            Online ({workers.filter((w) => w.isOnline && !w.isSuspended).length})
          </span>
          <span className="inline-flex items-center gap-1.5 text-slate-600 dark:text-slate-400">
            <span className="w-2.5 h-2.5 rounded-full bg-slate-500" />
            Offline ({workers.filter((w) => !w.isOnline && !w.isSuspended).length})
          </span>
          <span className="inline-flex items-center gap-1.5 text-amber-700 dark:text-amber-400">
            <span className="w-2.5 h-2.5 rounded-full bg-amber-500" />
            Open Jobs ({jobs.filter((j) => j.status === 'open').length})
          </span>
          <span className="inline-flex items-center gap-1.5 text-blue-700 dark:text-blue-400">
            <span className="w-2.5 h-2.5 rounded-full bg-blue-500" />
            Arriving ({jobs.filter((j) => j.status === 'arriving').length})
          </span>
          <span className="inline-flex items-center gap-1.5 text-rose-700 dark:text-rose-400">
            <span className="w-2.5 h-2.5 rounded-full bg-rose-500" />
            Suspended ({workers.filter((w) => w.isSuspended).length})
          </span>
        </div>
      </div>

      <div ref={containerRef} className="w-full h-[460px] z-0" />
    </div>
  );
}

export function AdminAnalyticsView({ metrics }: { metrics: OpsMetricsSummary }) {
  const maxTradeJobs = Math.max(
    1,
    ...metrics.tradeBreakdown.map((t) => Math.max(t.jobs, t.onlineWorkers))
  );

  return (
    <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
      {/* Trade Demand vs Supply */}
      <div className="liquid-glass-strong rounded-[28px] p-5 space-y-4">
        <div>
          <h3 className="text-base font-extrabold text-zinc-950 dark:text-white">
            Trade Supply vs. Job Volume
          </h3>
          <p className="text-xs text-zinc-600 dark:text-slate-400">
            Live technician coverage compared to customer requests by trade
          </p>
        </div>

        <div className="space-y-3">
          {metrics.tradeBreakdown.map((item) => {
            const meta = TRADES[item.trade];
            const jobPct = Math.round((item.jobs / maxTradeJobs) * 100);
            const supplyPct = Math.round(
              (item.onlineWorkers / maxTradeJobs) * 100
            );
            return (
              <div key={item.trade} className="space-y-1">
                <div className="flex items-center justify-between text-xs font-bold">
                  <span className={meta.accentText}>{meta.labelEn}</span>
                  <span className="font-mono-num text-zinc-600 dark:text-slate-300">
                    {item.onlineWorkers} online · {item.jobs} jobs
                  </span>
                </div>
                <div className="grid grid-cols-2 gap-2">
                  <div className="h-2 rounded-full bg-zinc-900/8 dark:bg-white/10 overflow-hidden">
                    <div
                      className="h-full bg-emerald-500 rounded-full"
                      style={{ width: `${Math.max(6, supplyPct)}%` }}
                    />
                  </div>
                  <div className="h-2 rounded-full bg-zinc-900/8 dark:bg-white/10 overflow-hidden">
                    <div
                      className="h-full bg-amber-500 rounded-full"
                      style={{ width: `${Math.max(6, jobPct)}%` }}
                    />
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      </div>

      {/* Karachi Zone Supply-Demand Matrix */}
      <div className="liquid-glass-strong rounded-[28px] p-5 space-y-4">
        <div>
          <h3 className="text-base font-extrabold text-zinc-950 dark:text-white">
            Karachi Zone Supply-Demand Gaps
          </h3>
          <p className="text-xs text-zinc-600 dark:text-slate-400">
            Identify neighborhoods with open requests exceeding online ustads
          </p>
        </div>

        <div className="space-y-2.5">
          {metrics.zoneBreakdown.map((z) => {
            const area = getNeighborhoodById(z.neighborhoodId);
            const badgeStyle =
              z.supplyRatio === 'shortage'
                ? 'bg-rose-500/15 text-rose-700 dark:text-rose-300 border-rose-500/35'
                : z.supplyRatio === 'surplus'
                ? 'bg-emerald-500/15 text-emerald-700 dark:text-emerald-300 border-emerald-500/35'
                : 'bg-amber-500/15 text-amber-700 dark:text-amber-300 border-amber-500/35';
            return (
              <div
                key={z.neighborhoodId}
                className="bento-tile rounded-2xl px-4 py-3 flex items-center justify-between gap-3"
              >
                <div className="min-w-0">
                  <p className="text-sm font-bold text-zinc-950 dark:text-white truncate">
                    {area.nameEn}
                  </p>
                  <p className="text-[11px] text-zinc-500 dark:text-slate-400 font-mono-num">
                    {z.onlineWorkers} online ustads · {z.openJobs} open jobs
                  </p>
                </div>
                <span
                  className={`text-[11px] font-extrabold uppercase px-2.5 py-1 rounded-full border shrink-0 ${badgeStyle}`}
                >
                  {z.supplyRatio}
                </span>
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
}

export function AdminSecurity2faPanel({
  auditLogs,
}: {
  auditLogs: AdminAuditLog[];
}) {
  const auth = useAuth();
  const [enrolling, setEnrolling] = useState(false);
  const [qrDataUrl, setQrDataUrl] = useState<string | null>(null);
  const [secretText, setSecretText] = useState<string | null>(null);
  const [factorId, setFactorId] = useState<string | null>(null);
  const [verifyCode, setVerifyCode] = useState('');
  const [mfaMessage, setMfaMessage] = useState<string | null>(null);
  const [mfaError, setMfaError] = useState<string | null>(null);

  const handleStartEnroll = async () => {
    setMfaError(null);
    setMfaMessage(null);
    if (!supabase || auth.mode !== 'supabase') {
      setMfaError('Sign in with live Supabase Auth to enroll TOTP 2FA.');
      return;
    }

    setEnrolling(true);
    const { data, error } = await supabase.auth.mfa.enroll({
      factorType: 'totp',
      friendlyName: 'UstadPlace Ops Authenticator',
    });
    setEnrolling(false);

    if (error || !data) {
      setMfaError(error?.message || 'Unable to initialize TOTP enrollment.');
      return;
    }

    setFactorId(data.id);
    setSecretText(data.totp.secret);
    try {
      // Generate QR strictly client-side so otpauth:// URI never leaves the browser
      const localQr = await QRCode.toDataURL(data.totp.uri, {
        width: 200,
        margin: 2,
      });
      setQrDataUrl(localQr);
    } catch {
      setMfaError('Could not render local QR code. Use manual secret key below.');
    }
  };

  const handleConfirmEnroll = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!supabase || !factorId) return;
    setMfaError(null);

    const clean = verifyCode.replace(/\D/g, '');
    if (clean.length !== 6) {
      setMfaError('Enter the 6-digit code from your authenticator app.');
      return;
    }

    const { error } = await supabase.auth.mfa.challengeAndVerify({
      factorId,
      code: clean,
    });
    if (error) {
      setMfaError(error.message);
      return;
    }

    setQrDataUrl(null);
    setSecretText(null);
    setFactorId(null);
    setVerifyCode('');
    setMfaMessage('Admin TOTP 2FA activated! AAL2 is now enforced on /admin.');
    await auth.refreshAuth();
  };

  return (
    <div className="space-y-6">
      <div className="liquid-glass-strong rounded-[28px] p-6 space-y-4">
        <div className="flex flex-wrap items-start justify-between gap-4">
          <div className="flex items-start gap-3">
            <div className="w-11 h-11 rounded-2xl bg-emerald-500/15 border border-emerald-500/35 flex items-center justify-center text-emerald-700 dark:text-emerald-400 shrink-0">
              <Lock className="w-5 h-5" />
            </div>
            <div>
              <h3 className="text-base font-extrabold text-zinc-950 dark:text-white">
                Admin Two-Factor Authentication (TOTP AAL2)
              </h3>
              <p className="text-xs text-zinc-600 dark:text-slate-400 mt-0.5">
                Current Assurance Level:{' '}
                <strong className="font-mono-num uppercase text-emerald-700 dark:text-emerald-400">
                  {auth.mfaStatus.currentLevel || auth.user?.aal || 'aal1'}
                </strong>{' '}
                · QR codes are generated locally in-browser (never sent externally).
              </p>
            </div>
          </div>

          {!qrDataUrl && (
            <button
              type="button"
              onClick={handleStartEnroll}
              disabled={enrolling}
              className="min-h-[46px] px-5 rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] text-xs font-extrabold inline-flex items-center gap-2 cursor-pointer"
            >
              <KeyRound className="w-4 h-4" />
              <span>{enrolling ? 'Generating...' : 'Enroll TOTP 2FA'}</span>
            </button>
          )}
        </div>

        {mfaMessage && (
          <div
            role="status"
            className="rounded-2xl bg-emerald-500/15 border border-emerald-500/35 px-4 py-3 text-xs font-bold text-emerald-800 dark:text-emerald-200 flex items-center gap-2"
          >
            <CheckCircle2 className="w-4 h-4 shrink-0" />
            <span>{mfaMessage}</span>
          </div>
        )}

        {mfaError && (
          <p
            role="alert"
            className="text-xs font-medium text-rose-700 dark:text-rose-300 flex items-center gap-1.5"
          >
            <AlertCircle className="w-4 h-4 shrink-0" />
            <span>{mfaError}</span>
          </p>
        )}

        {qrDataUrl && (
          <form
            onSubmit={handleConfirmEnroll}
            className="bento-tile rounded-2xl p-5 grid grid-cols-1 sm:grid-cols-[210px_1fr] gap-5 items-center"
          >
            <div className="bg-white p-2 rounded-2xl w-[200px] mx-auto">
              <img src={qrDataUrl} alt="TOTP Authenticator QR" className="w-full" />
            </div>
            <div className="space-y-3">
              <p className="text-xs text-zinc-700 dark:text-slate-300">
                1. Scan this QR code in Google Authenticator, 1Password, or Authy.
              </p>
              {secretText && (
                <p className="text-xs font-mono-num bg-zinc-900/5 dark:bg-white/5 px-3 py-2 rounded-xl break-all">
                  Manual Key: <strong>{secretText}</strong>
                </p>
              )}
              <p className="text-xs text-zinc-700 dark:text-slate-300">
                2. Enter the 6-digit verification code to activate 2FA:
              </p>
              <div className="flex gap-2">
                <input
                  type="text"
                  inputMode="numeric"
                  maxLength={6}
                  value={verifyCode}
                  onChange={(e) =>
                    setVerifyCode(e.target.value.replace(/\D/g, '').slice(0, 6))
                  }
                  placeholder="123456"
                  className="w-36 min-h-[46px] rounded-xl bento-tile px-3 text-center font-mono-num font-bold text-lg"
                />
                <button
                  type="submit"
                  className="min-h-[46px] px-5 rounded-xl bg-emerald-500 hover:bg-emerald-400 text-[#05140E] font-extrabold text-xs cursor-pointer"
                >
                  Verify &amp; Activate
                </button>
              </div>
            </div>
          </form>
        )}
      </div>

      {/* Immutable Audit Trail */}
      <div className="liquid-glass-strong rounded-[28px] overflow-hidden">
        <div className="px-5 py-4 border-b border-zinc-900/10 dark:border-white/10 flex items-center justify-between">
          <div className="flex items-center gap-2">
            <ShieldCheck className="w-4 h-4 text-emerald-600 dark:text-emerald-400" />
            <h3 className="text-base font-extrabold text-zinc-950 dark:text-white">
              Admin Audit Trail
            </h3>
          </div>
          <span className="text-xs font-mono-num text-zinc-500 dark:text-slate-400">
            {auditLogs.length} events
          </span>
        </div>

        <div className="overflow-x-auto">
          <table className="w-full text-left text-xs border-collapse">
            <thead>
              <tr className="border-b border-zinc-900/10 dark:border-white/10 text-zinc-500 dark:text-slate-400">
                <th className="py-3 px-4 font-bold">Time</th>
                <th className="py-3 px-4 font-bold">Action</th>
                <th className="py-3 px-4 font-bold">Target</th>
                <th className="py-3 px-4 font-bold">Details</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-zinc-900/8 dark:divide-white/8">
              {auditLogs.slice(0, 25).map((log) => (
                <tr key={log.id}>
                  <td className="py-3 px-4 font-mono-num text-zinc-500 dark:text-slate-400 whitespace-nowrap">
                    {new Date(log.createdAt).toLocaleString()}
                  </td>
                  <td className="py-3 px-4 font-bold text-emerald-700 dark:text-emerald-400 whitespace-nowrap">
                    {log.action}
                  </td>
                  <td className="py-3 px-4 font-mono-num text-zinc-700 dark:text-slate-300">
                    {log.targetType}: {log.targetId.slice(0, 12)}
                  </td>
                  <td className="py-3 px-4 text-zinc-600 dark:text-slate-400 max-w-[320px] truncate">
                    {JSON.stringify(log.details)}
                  </td>
                </tr>
              ))}
              {auditLogs.length === 0 && (
                <tr>
                  <td
                    colSpan={4}
                    className="py-6 text-center text-zinc-500 dark:text-slate-400"
                  >
                    No admin audit events recorded yet.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
