import React, { useMemo, useState } from 'react';
import { toast } from 'sonner';
import {
  Activity,
  AlertTriangle,
  Ban,
  CheckCircle2,
  CreditCard,
  Download,
  ExternalLink,
  Gavel,
  LayoutDashboard,
  Map as MapIcon,
  RotateCcw,
  Search,
  ShieldAlert,
  ShieldCheck,
  Sliders,
  UserCheck,
  Users,
  XCircle,
} from 'lucide-react';
import {
  computeOpsMetrics,
  formatPkr,
  getPassDaysRemaining,
} from '../lib/domain';
import { getNeighborhoodById, t, TRADES } from '../lib/i18n';
import {
  marketplaceStore,
  useMarketplaceStore,
  useMarketplaceSyncMeta,
} from '../lib/store';
import { isSupabaseConfigured } from '../lib/supabase';
import { isUuid } from '../lib/supabaseMarketplace';
import {
  AdminAnalyticsView,
  AdminFleetRadarMap,
  AdminSecurity2faPanel,
} from './AdminCommandWidgets';
import { SafePhoto, WorkerAvatar } from './SharedUi';

interface AdminPortalProps {
  onNavigate: (path: string) => void;
}

type AdminTab =
  | 'overview'
  | 'map'
  | 'kyc'
  | 'fleet'
  | 'dispatch'
  | 'zones_security';

export function AdminPortal({ onNavigate }: AdminPortalProps) {
  const state = useMarketplaceStore();
  const syncMeta = useMarketplaceSyncMeta();
  const lang = state.language;
  const copy = t(lang);

  const [activeTab, setActiveTab] = useState<AdminTab>('overview');
  const [queueFilter, setQueueFilter] = useState<'pending' | 'all'>('pending');
  const [kycSearch, setKycSearch] = useState('');
  const [rejectReasons, setRejectReasons] = useState<Record<string, string>>(
    {}
  );

  const [fleetSearch, setFleetSearch] = useState('');
  const [fleetFilter, setFleetFilter] = useState<
    'all' | 'online' | 'suspended' | 'expired'
  >('all');
  const [suspendReason, setSuspendReason] = useState('');

  const [jobStatusFilter, setJobStatusFilter] = useState<string>('all');
  const [reassignTargets, setReassignTargets] = useState<
    Record<string, string>
  >({});
  const [resolutionNotes, setResolutionNotes] = useState<
    Record<string, string>
  >({});

  const setActionNotice = (msg: string | null) => {
    if (msg) toast.success(msg);
  };

  const metrics = useMemo(() => computeOpsMetrics(state), [state]);

  const pendingKycCount = state.kycApplications.filter(
    (a) => a.status === 'pending'
  ).length;

  const filteredApplications = useMemo(() => {
    const q = kycSearch.trim().toLowerCase();
    return state.kycApplications.filter((a) => {
      if (queueFilter === 'pending' && a.status !== 'pending') return false;
      if (!q) return true;
      return (
        a.fullName.toLowerCase().includes(q) ||
        a.cnicNumber.toLowerCase().includes(q) ||
        a.phone.toLowerCase().includes(q)
      );
    });
  }, [state.kycApplications, queueFilter, kycSearch]);

  const filteredWorkers = useMemo(() => {
    const q = fleetSearch.trim().toLowerCase();
    return state.workers.filter((w) => {
      if (fleetFilter === 'online' && (!w.isOnline || w.isSuspended))
        return false;
      if (fleetFilter === 'suspended' && !w.isSuspended) return false;
      if (
        fleetFilter === 'expired' &&
        getPassDaysRemaining(w.passExpiresAt) > 0
      )
        return false;
      if (!q) return true;
      return (
        w.fullName.toLowerCase().includes(q) ||
        w.cnicNumber.toLowerCase().includes(q) ||
        w.phone.toLowerCase().includes(q) ||
        TRADES[w.trade].labelEn.toLowerCase().includes(q)
      );
    });
  }, [state.workers, fleetSearch, fleetFilter]);

  const filteredJobs = useMemo(() => {
    if (jobStatusFilter === 'all') return state.jobs;
    return state.jobs.filter((j) => j.status === jobStatusFilter);
  }, [state.jobs, jobStatusFilter]);

  const passTransactions = state.passTransactions ?? [];
  const supportTickets = state.supportTickets ?? [];
  const auditLogs = state.adminAuditLogs ?? [];
  const zones = state.neighborhoodZones ?? [];

  const handleExportCsv = () => {
    const rows = [
      ['Job ID', 'Title', 'Trade', 'Area', 'Status', 'Offer PKR', 'Created At'],
      ...state.jobs.map((j) => [
        j.id,
        `"${j.titleEn.replace(/"/g, '""')}"`,
        j.trade,
        j.neighborhoodId,
        j.status,
        String(j.offerPricePkr ?? ''),
        j.createdAt,
      ]),
    ];
    const csv = rows.map((r) => r.join(',')).join('\n');
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `ustadplace-ops-ledger-${new Date().toISOString().slice(0, 10)}.csv`;
    a.click();
    URL.revokeObjectURL(url);
    setActionNotice('Exported Karachi Operations Jobs Ledger CSV.');
  };

  const tabs: Array<{
    id: AdminTab;
    label: string;
    icon: React.ComponentType<{ className?: string }>;
    badge?: number;
  }> = [
    { id: 'overview', label: 'Overview & BI', icon: LayoutDashboard },
    { id: 'map', label: 'Live Fleet Map', icon: MapIcon },
    {
      id: 'kyc',
      label: 'KYC & RQC',
      icon: UserCheck,
      badge: pendingKycCount || undefined,
    },
    {
      id: 'fleet',
      label: 'Fleet & Passes',
      icon: Users,
      badge: metrics.pendingPassTxCount || undefined,
    },
    {
      id: 'dispatch',
      label: 'Dispatch & Disputes',
      icon: Gavel,
      badge: metrics.openTicketsCount || undefined,
    },
    { id: 'zones_security', label: 'Zones & 2FA', icon: Sliders },
  ];

  return (
    <div className="space-y-6">
      {/* Command Center Header */}
      <div className="flex flex-col md:flex-row md:items-end justify-between gap-4">
        <div>
          <p className="text-xs font-bold text-emerald-700 dark:text-emerald-400">
            UstadPlace Fleetroom · Karachi Operations Command Center
          </p>
          <h1 className="text-2xl lg:text-3xl font-extrabold tracking-tight text-zinc-950 dark:text-white mt-0.5">
            {copy.adminHeading}
          </h1>
        </div>

        <div className="flex flex-wrap items-center gap-2.5">
          <button
            type="button"
            onClick={handleExportCsv}
            className="min-h-[44px] px-4 py-2 rounded-2xl bento-tile text-zinc-800 dark:text-slate-200 text-xs font-bold inline-flex items-center gap-2 cursor-pointer"
          >
            <Download className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
            <span>Export CSV Ledger</span>
          </button>

          <button
            type="button"
            onClick={() => {
              if (isSupabaseConfigured()) {
                void marketplaceStore.syncFromSupabase({
                  userId: state.authUser?.id,
                  role: state.authUser?.role,
                });
                setActionNotice('Synced live records from Supabase.');
              } else {
                marketplaceStore.resetDemoData();
                setActionNotice('Reset local demo seed state.');
              }
            }}
            className="min-h-[44px] px-4 py-2 rounded-2xl liquid-glass hover:scale-[1.02] text-zinc-800 dark:text-slate-200 text-xs font-bold inline-flex items-center gap-2 cursor-pointer transition-transform"
          >
            <RotateCcw className="w-3.5 h-3.5" />
            <span>{isSupabaseConfigured() ? 'Sync Live DB' : 'Reset Seed Data'}</span>
          </button>
        </div>
      </div>

      {/* Executive KPI Strip (6 Metrics) */}
      <section
        aria-label="Live Operations Metrics"
        className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-6 gap-3.5"
      >
        {[
          {
            label: 'Online Fleet',
            value: metrics.onlineWorkers,
            sub: `${metrics.suspendedWorkers} suspended`,
            tone: 'text-emerald-700 dark:text-emerald-400',
          },
          {
            label: 'Fill Rate',
            value: `${metrics.fillRatePct}%`,
            sub: `${metrics.arrivingJobs} active · ${metrics.openJobs} open`,
            tone: 'text-zinc-950 dark:text-white',
          },
          {
            label: 'Gross Volume',
            value: formatPkr(metrics.gmvPkr),
            sub: `${metrics.completedJobs} completed`,
            tone: 'text-amber-600 dark:text-amber-400',
          },
          {
            label: 'Pass Revenue',
            value: formatPkr(metrics.verifiedPassRevenuePkr),
            sub: `${metrics.activePasses} active passes`,
            tone: 'text-emerald-700 dark:text-emerald-400',
          },
          {
            label: 'Pending KYC',
            value: pendingKycCount,
            sub: `${state.kycApplications.length} total apps`,
            tone:
              pendingKycCount > 0
                ? 'text-amber-600 dark:text-amber-400'
                : 'text-zinc-950 dark:text-white',
          },
          {
            label: 'Disputes & SOS',
            value: metrics.openTicketsCount,
            sub:
              metrics.criticalSosCount > 0
                ? `${metrics.criticalSosCount} CRITICAL SOS`
                : 'Queue monitored',
            tone:
              metrics.criticalSosCount > 0
                ? 'text-rose-600 dark:text-rose-400'
                : 'text-zinc-950 dark:text-white',
          },
        ].map((item) => (
          <div
            key={item.label}
            className="liquid-glass-strong rounded-[24px] p-4 space-y-1"
          >
            <p className="text-[11px] font-semibold text-zinc-500 dark:text-slate-400">
              {item.label}
            </p>
            <p className={`text-2xl font-extrabold font-mono-num ${item.tone}`}>
              {item.value}
            </p>
            <p className="text-[11px] text-zinc-500 dark:text-slate-400 truncate">
              {item.sub}
            </p>
          </div>
        ))}
      </section>

      {/* Tab Navigation Bar */}
      <nav
        aria-label="Admin Command Center Tabs"
        className="flex items-center gap-1.5 overflow-x-auto no-scrollbar p-1.5 rounded-2xl liquid-glass-strong"
      >
        {tabs.map((tab) => {
          const Icon = tab.icon;
          const active = activeTab === tab.id;
          return (
            <button
              key={tab.id}
              type="button"
              onClick={() => setActiveTab(tab.id)}
              className={`min-h-[42px] px-4 rounded-xl text-xs font-bold inline-flex items-center gap-2 whitespace-nowrap shrink-0 cursor-pointer transition-all ${
                active
                  ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] shadow-sm'
                  : 'text-zinc-700 dark:text-slate-300 hover:bg-zinc-900/5 dark:hover:bg-white/5'
              }`}
            >
              <Icon className="w-4 h-4 shrink-0" />
              <span>{tab.label}</span>
              {tab.badge !== undefined && (
                <span
                  className={`px-1.5 py-0.5 rounded-full text-[10px] font-mono-num font-extrabold ${
                    active
                      ? 'bg-white/20 text-white dark:bg-black/20 dark:text-[#05140E]'
                      : 'bg-amber-500/20 text-amber-800 dark:text-amber-300'
                  }`}
                >
                  {tab.badge}
                </span>
              )}
            </button>
          );
        })}
      </nav>

      {syncMeta.status === 'error' && syncMeta.error && (
        <div
          role="alert"
          className="rounded-2xl bg-rose-500/15 border border-rose-500/40 px-4 py-3 text-sm font-semibold text-rose-900 dark:text-rose-200 flex items-center gap-2.5"
        >
          <AlertTriangle className="w-4 h-4 text-rose-600 dark:text-rose-400 shrink-0" />
          <span>Supabase sync warning: {syncMeta.error}</span>
        </div>
      )}

      {/* TAB 1: OVERVIEW & BI ANALYTICS */}
      {activeTab === 'overview' && (
        <div className="space-y-6">
          <AdminAnalyticsView metrics={metrics} />

          <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
            <div className="liquid-glass-strong rounded-[28px] p-5 space-y-3">
              <div className="flex items-center justify-between">
                <h3 className="text-base font-extrabold text-zinc-950 dark:text-white flex items-center gap-2">
                  <Activity className="w-4 h-4 text-emerald-600 dark:text-emerald-400" />
                  <span>Recent Operations Audit</span>
                </h3>
                <button
                  type="button"
                  onClick={() => setActiveTab('zones_security')}
                  className="text-xs font-bold text-emerald-700 dark:text-emerald-400 hover:underline cursor-pointer"
                >
                  View Full Log
                </button>
              </div>
              <div className="space-y-2">
                {auditLogs.slice(0, 5).map((log) => (
                  <div
                    key={log.id}
                    className="bento-tile rounded-xl px-3.5 py-2.5 flex items-center justify-between text-xs gap-3"
                  >
                    <span className="font-bold text-zinc-900 dark:text-slate-100">
                      {log.action}
                    </span>
                    <span className="font-mono-num text-zinc-500 dark:text-slate-400 truncate">
                      {log.targetType}:{log.targetId.slice(0, 8)}
                    </span>
                  </div>
                ))}
                {auditLogs.length === 0 && (
                  <p className="text-xs text-zinc-500 dark:text-slate-400">
                    No recent admin audit events.
                  </p>
                )}
              </div>
            </div>

            <div className="liquid-glass-strong rounded-[28px] p-5 space-y-3">
              <div className="flex items-center justify-between">
                <h3 className="text-base font-extrabold text-zinc-950 dark:text-white flex items-center gap-2">
                  <ShieldAlert className="w-4 h-4 text-amber-600 dark:text-amber-400" />
                  <span>Action Queue Summary</span>
                </h3>
              </div>
              <div className="grid grid-cols-3 gap-2.5">
                <button
                  type="button"
                  onClick={() => setActiveTab('kyc')}
                  className="bento-tile rounded-2xl p-3.5 text-left hover:ring-2 hover:ring-emerald-500/40 cursor-pointer"
                >
                  <p className="text-[11px] text-zinc-500 dark:text-slate-400">
                    Pending KYC
                  </p>
                  <p className="text-xl font-extrabold font-mono-num text-amber-600 dark:text-amber-400 mt-1">
                    {pendingKycCount}
                  </p>
                </button>
                <button
                  type="button"
                  onClick={() => setActiveTab('fleet')}
                  className="bento-tile rounded-2xl p-3.5 text-left hover:ring-2 hover:ring-emerald-500/40 cursor-pointer"
                >
                  <p className="text-[11px] text-zinc-500 dark:text-slate-400">
                    Pass Payments
                  </p>
                  <p className="text-xl font-extrabold font-mono-num text-emerald-700 dark:text-emerald-400 mt-1">
                    {metrics.pendingPassTxCount}
                  </p>
                </button>
                <button
                  type="button"
                  onClick={() => setActiveTab('dispatch')}
                  className="bento-tile rounded-2xl p-3.5 text-left hover:ring-2 hover:ring-emerald-500/40 cursor-pointer"
                >
                  <p className="text-[11px] text-zinc-500 dark:text-slate-400">
                    Open Disputes
                  </p>
                  <p className="text-xl font-extrabold font-mono-num text-rose-600 dark:text-rose-400 mt-1">
                    {metrics.openTicketsCount}
                  </p>
                </button>
              </div>
            </div>
          </div>
        </div>
      )}

      {/* TAB 2: LIVE FLEET & DEMAND RADAR */}
      {activeTab === 'map' && (
        <AdminFleetRadarMap
          workers={state.workers}
          jobs={state.jobs}
          onInspectJob={(jobId, status) =>
            onNavigate(
              status === 'open'
                ? `/customer/bids/${jobId}`
                : `/customer/active/${jobId}`
            )
          }
        />
      )}

      {/* TAB 3: KYC & RQC QUEUE */}
      {activeTab === 'kyc' && (
        <section className="space-y-4">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="relative flex-1 min-w-[220px] max-w-sm">
              <Search className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
              <input
                type="text"
                value={kycSearch}
                onChange={(e) => setKycSearch(e.target.value)}
                placeholder="Search name, CNIC, or phone..."
                className="w-full min-h-[44px] rounded-2xl bento-tile pl-10 pr-4 text-xs text-zinc-950 dark:text-white focus:outline-none focus:ring-2 focus:ring-emerald-500/40"
              />
            </div>

            <div className="flex items-center gap-1 p-1 rounded-full liquid-glass">
              <button
                type="button"
                onClick={() => setQueueFilter('pending')}
                className={`min-h-[38px] px-4 py-1.5 rounded-full text-xs font-bold transition-colors cursor-pointer ${
                  queueFilter === 'pending'
                    ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E]'
                    : 'text-zinc-600 dark:text-slate-400'
                }`}
              >
                Pending ({pendingKycCount})
              </button>
              <button
                type="button"
                onClick={() => setQueueFilter('all')}
                className={`min-h-[38px] px-4 py-1.5 rounded-full text-xs font-bold transition-colors cursor-pointer ${
                  queueFilter === 'all'
                    ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E]'
                    : 'text-zinc-600 dark:text-slate-400'
                }`}
              >
                All ({state.kycApplications.length})
              </button>
            </div>
          </div>

          {filteredApplications.length === 0 ? (
            <div className="liquid-glass-strong rounded-[28px] p-8 text-center space-y-3">
              <p className="text-sm font-bold text-zinc-900 dark:text-slate-100">
                No matching KYC applications in this queue.
              </p>
            </div>
          ) : (
            <div className="space-y-4">
              {filteredApplications.map((app) => {
                const area = getNeighborhoodById(app.neighborhoodId);
                const tradeMeta = TRADES[app.trade];
                return (
                  <article
                    key={app.id}
                    className="liquid-glass-strong rounded-[28px] p-5 space-y-5"
                  >
                    <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-4 border-b border-zinc-900/10 dark:border-white/10 pb-4">
                      <div>
                        <div className="flex flex-wrap items-center gap-2">
                          <h3 className="text-lg font-extrabold text-zinc-950 dark:text-white">
                            {app.fullName}
                          </h3>
                          <span
                            className={`text-[10px] font-extrabold uppercase px-2 py-0.5 rounded-full ${
                              isUuid(app.id)
                                ? 'bg-emerald-500/15 text-emerald-700 dark:text-emerald-300'
                                : 'bg-zinc-500/15 text-zinc-600 dark:text-slate-400'
                            }`}
                          >
                            {isUuid(app.id) ? 'LIVE' : 'DEMO'}
                          </span>
                          <span
                            className={`text-xs font-extrabold ${
                              app.status === 'verified'
                                ? 'text-emerald-700 dark:text-emerald-400'
                                : app.status === 'rejected'
                                ? 'text-rose-600 dark:text-rose-400'
                                : 'text-amber-700 dark:text-amber-400'
                            }`}
                          >
                            · {app.status.toUpperCase()}
                          </span>
                        </div>
                        <p className="text-xs text-zinc-600 dark:text-slate-400 mt-1 flex flex-wrap items-center gap-2">
                          <span className={`font-bold ${tradeMeta.accentText}`}>
                            {tradeMeta.labelEn}
                          </span>
                          <span aria-hidden="true">·</span>
                          <span className="font-mono-num font-semibold text-zinc-800 dark:text-slate-200">
                            CNIC {app.cnicNumber}
                          </span>
                          <span aria-hidden="true">·</span>
                          <span className="font-mono-num">{app.phone}</span>
                          <span aria-hidden="true">·</span>
                          <span>
                            {app.experienceYears} yrs exp · {area.nameEn}
                          </span>
                        </p>
                      </div>

                      {app.status === 'pending' ? (
                        <div className="flex flex-wrap items-center gap-2 shrink-0">
                          <input
                            type="text"
                            value={rejectReasons[app.id] || ''}
                            onChange={(e) =>
                              setRejectReasons((prev) => ({
                                ...prev,
                                [app.id]: e.target.value,
                              }))
                            }
                            placeholder="Rejection reason (optional)"
                            className="min-h-[44px] px-3 rounded-xl bento-tile text-xs w-48 text-zinc-950 dark:text-white"
                          />
                          <button
                            type="button"
                            onClick={() => {
                              marketplaceStore.rejectKyc(
                                app.id,
                                rejectReasons[app.id]
                              );
                              setActionNotice(
                                `Rejected KYC application for ${app.fullName}.`
                              );
                            }}
                            className="min-h-[44px] px-4 py-2 rounded-2xl bg-rose-500/12 hover:bg-rose-500/20 border border-rose-500/35 text-rose-700 dark:text-rose-300 text-xs font-bold flex items-center gap-1.5 cursor-pointer"
                          >
                            <XCircle className="w-4 h-4" />
                            <span>{copy.rejectApp}</span>
                          </button>
                          <button
                            type="button"
                            onClick={() => {
                              marketplaceStore.approveKyc(app.id);
                              setActionNotice(
                                `Approved ${app.fullName} — CNIC Verified + 30-Day Free Trial Pass granted.`
                              );
                            }}
                            className="min-h-[44px] px-4 py-2 rounded-2xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] text-xs font-extrabold flex items-center gap-1.5 cursor-pointer shadow-md"
                          >
                            <CheckCircle2 className="w-4 h-4" />
                            <span>{copy.approveTrial}</span>
                          </button>
                        </div>
                      ) : (
                        <p className="text-xs text-zinc-500 dark:text-slate-400">
                          {app.reviewNote || `Reviewed (${app.status})`}
                        </p>
                      )}
                    </div>

                    <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
                      {[
                        {
                          label: 'CNIC Front',
                          src: app.cnicFrontUrl,
                          portrait: false,
                        },
                        {
                          label: 'CNIC Back',
                          src: app.cnicBackUrl,
                          portrait: false,
                        },
                        {
                          label: 'Live Selfie',
                          src: app.selfieUrl,
                          portrait: true,
                        },
                      ].map((doc) => (
                        <div key={doc.label} className="space-y-1.5">
                          <p className="text-xs font-bold text-zinc-600 dark:text-slate-400">
                            {doc.label}
                          </p>
                          <div className="aspect-[16/10] rounded-2xl overflow-hidden border border-zinc-900/10 dark:border-white/10 bento-tile">
                            <SafePhoto
                              src={doc.src}
                              alt={`${app.fullName} ${doc.label}`}
                              className={`w-full h-full object-cover ${
                                doc.portrait ? 'object-top' : 'object-center'
                              }`}
                            />
                          </div>
                        </div>
                      ))}
                    </div>
                  </article>
                );
              })}
            </div>
          )}
        </section>
      )}

      {/* TAB 4: FLEET DIRECTORY & PASS TRANSACTIONS */}
      {activeTab === 'fleet' && (
        <div className="space-y-6">
          {/* Pending Pass Transactions */}
          <section className="liquid-glass-strong rounded-[28px] overflow-hidden">
            <div className="px-5 py-4 border-b border-zinc-900/10 dark:border-white/10 flex items-center justify-between">
              <div className="flex items-center gap-2">
                <CreditCard className="w-4 h-4 text-amber-600 dark:text-amber-400" />
                <h2 className="text-base font-extrabold text-zinc-950 dark:text-white">
                  Zero-Commission Pass Payment Ledger
                </h2>
              </div>
              <span className="text-xs font-mono-num font-bold text-amber-700 dark:text-amber-400">
                {metrics.pendingPassTxCount} pending verification
              </span>
            </div>

            <div className="overflow-x-auto">
              <table className="w-full text-left text-xs border-collapse">
                <thead>
                  <tr className="border-b border-zinc-900/10 dark:border-white/10 text-zinc-500 dark:text-slate-400">
                    <th className="py-3 px-4 font-bold">Technician</th>
                    <th className="py-3 px-4 font-bold">Plan</th>
                    <th className="py-3 px-4 font-bold">Provider / Ref</th>
                    <th className="py-3 px-4 font-bold">Receipt</th>
                    <th className="py-3 px-4 font-bold">Amount</th>
                    <th className="py-3 px-4 font-bold">Status</th>
                    <th className="py-3 px-4 font-bold text-right">Action</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-zinc-900/8 dark:divide-white/8">
                  {passTransactions.map((tx) => {
                    const w = state.workers.find((x) => x.id === tx.workerId);
                    return (
                      <tr key={tx.id}>
                        <td className="py-3 px-4 font-bold text-zinc-900 dark:text-slate-100">
                          {w?.fullName || tx.workerId.slice(0, 8)}
                        </td>
                        <td className="py-3 px-4 font-mono-num">
                          {tx.planDays}-Day Pass
                        </td>
                        <td className="py-3 px-4 font-mono-num text-zinc-600 dark:text-slate-300">
                          {tx.provider} · {tx.referenceCode || '—'}
                        </td>
                        <td className="py-3 px-4">
                          {tx.proofUrl ? (
                            <div className="w-12 h-12 rounded-lg overflow-hidden border border-zinc-900/10 dark:border-white/10">
                              <SafePhoto
                                src={tx.proofUrl}
                                alt={`Receipt ${tx.referenceCode || tx.id}`}
                                className="w-full h-full object-cover"
                              />
                            </div>
                          ) : (
                            <span className="text-[11px] text-zinc-400">—</span>
                          )}
                        </td>
                        <td className="py-3 px-4 font-mono-num font-bold text-amber-700 dark:text-amber-400">
                          {formatPkr(tx.amountPkr)}
                        </td>
                        <td className="py-3 px-4 font-bold uppercase">
                          {tx.status}
                        </td>
                        <td className="py-3 px-4 text-right whitespace-nowrap">
                          {tx.status === 'pending' ? (
                            <div className="inline-flex gap-2">
                              <button
                                type="button"
                                onClick={() => {
                                  marketplaceStore.adminVerifyPassTransaction(
                                    tx.id,
                                    true
                                  );
                                  setActionNotice(
                                    `Verified ${tx.provider} pass payment (${tx.planDays}d) for ${w?.fullName || tx.workerId}.`
                                  );
                                }}
                                className="px-3 py-1.5 rounded-xl bg-emerald-500 text-[#05140E] font-extrabold cursor-pointer"
                              >
                                Verify
                              </button>
                              <button
                                type="button"
                                onClick={() => {
                                  marketplaceStore.adminVerifyPassTransaction(
                                    tx.id,
                                    false
                                  );
                                  setActionNotice(
                                    `Rejected pass transaction ${tx.referenceCode || tx.id}.`
                                  );
                                }}
                                className="px-3 py-1.5 rounded-xl bg-rose-500/15 text-rose-700 dark:text-rose-300 font-bold cursor-pointer"
                              >
                                Reject
                              </button>
                            </div>
                          ) : (
                            <span className="text-zinc-500 dark:text-slate-400">
                              Processed
                            </span>
                          )}
                        </td>
                      </tr>
                    );
                  })}
                  {passTransactions.length === 0 && (
                    <tr>
                      <td
                        colSpan={7}
                        className="py-6 text-center text-zinc-500 dark:text-slate-400"
                      >
                        No pass payment transactions yet.
                      </td>
                    </tr>
                  )}
                </tbody>
              </table>
            </div>
          </section>

          {/* Technician Fleet Roster */}
          <section className="space-y-4">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div className="flex flex-wrap items-center gap-2">
                <div className="relative min-w-[220px]">
                  <Search className="w-4 h-4 text-zinc-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
                  <input
                    type="text"
                    value={fleetSearch}
                    onChange={(e) => setFleetSearch(e.target.value)}
                    placeholder="Filter ustads by name, CNIC, trade..."
                    className="min-h-[44px] rounded-2xl bento-tile pl-10 pr-4 text-xs text-zinc-950 dark:text-white"
                  />
                </div>
                <input
                  type="text"
                  value={suspendReason}
                  onChange={(e) => setSuspendReason(e.target.value)}
                  placeholder="Suspension note (if suspending)"
                  className="min-h-[44px] rounded-2xl bento-tile px-3.5 text-xs text-zinc-950 dark:text-white"
                />
              </div>

              <div className="flex items-center gap-1 p-1 rounded-full liquid-glass">
                {(
                  [
                    { id: 'all', label: 'All' },
                    { id: 'online', label: 'Online' },
                    { id: 'suspended', label: 'Suspended' },
                    { id: 'expired', label: 'Pass Expired' },
                  ] as const
                ).map((f) => (
                  <button
                    key={f.id}
                    type="button"
                    onClick={() => setFleetFilter(f.id)}
                    className={`min-h-[36px] px-3.5 rounded-full text-xs font-bold cursor-pointer ${
                      fleetFilter === f.id
                        ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E]'
                        : 'text-zinc-600 dark:text-slate-400'
                    }`}
                  >
                    {f.label}
                  </button>
                ))}
              </div>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
              {filteredWorkers.map((w) => {
                const daysLeft = getPassDaysRemaining(w.passExpiresAt);
                const area = getNeighborhoodById(w.neighborhoodId);
                return (
                  <div
                    key={w.id}
                    className="liquid-glass-strong rounded-[26px] p-5 space-y-4"
                  >
                    <div className="flex items-start justify-between gap-3">
                      <div className="flex items-center gap-3 min-w-0">
                        <WorkerAvatar worker={w} size="md" showOnlineRing />
                        <div className="min-w-0">
                          <p className="text-sm font-extrabold text-zinc-950 dark:text-white truncate flex items-center gap-1.5">
                            <span className="truncate">{w.fullName}</span>
                            <span
                              className={`text-[9px] font-extrabold uppercase px-1.5 py-0.5 rounded-full shrink-0 ${
                                isUuid(w.id)
                                  ? 'bg-emerald-500/15 text-emerald-700 dark:text-emerald-300'
                                  : 'bg-zinc-500/15 text-zinc-600 dark:text-slate-400'
                              }`}
                            >
                              {isUuid(w.id) ? 'LIVE' : 'DEMO'}
                            </span>
                          </p>
                          <p className="text-xs text-zinc-600 dark:text-slate-400 truncate">
                            {TRADES[w.trade].labelEn} · {area.nameEn}
                          </p>
                          <p className="text-[11px] font-mono-num text-zinc-500 dark:text-slate-400">
                            {w.phone} · CNIC {w.cnicNumber}
                          </p>
                        </div>
                      </div>

                      <span
                        className={`text-[11px] font-extrabold px-2.5 py-1 rounded-full border shrink-0 ${
                          w.isSuspended
                            ? 'bg-rose-500/15 border-rose-500/35 text-rose-700 dark:text-rose-300'
                            : w.isOnline
                            ? 'bg-emerald-500/15 border-emerald-500/35 text-emerald-700 dark:text-emerald-300'
                            : 'bg-zinc-500/10 border-zinc-500/20 text-zinc-600 dark:text-slate-400'
                        }`}
                      >
                        {w.isSuspended
                          ? 'SUSPENDED'
                          : w.isOnline
                          ? 'ONLINE'
                          : 'OFFLINE'}
                      </span>
                    </div>

                    <div className="flex flex-wrap items-center justify-between gap-2 text-xs">
                      <span className="font-mono-num text-zinc-700 dark:text-slate-300">
                        ★ {w.rating.toFixed(1)} · {w.completedJobs} jobs · Pass:{' '}
                        <strong
                          className={
                            daysLeft > 0
                              ? 'text-emerald-700 dark:text-emerald-400'
                              : 'text-rose-600 dark:text-rose-400'
                          }
                        >
                          {daysLeft}d left
                        </strong>
                      </span>

                      <div className="flex flex-wrap gap-2">
                        <button
                          type="button"
                          onClick={() => {
                            marketplaceStore.adminGrantWorkerPass(w.id, 7);
                            setActionNotice(
                              `Granted +7 Day Zero-Commission Pass to ${w.fullName}.`
                            );
                          }}
                          className="min-h-[36px] px-3 rounded-xl bento-tile text-xs font-bold text-emerald-700 dark:text-emerald-400 cursor-pointer"
                        >
                          +7d Pass
                        </button>
                        <button
                          type="button"
                          onClick={() => {
                            marketplaceStore.adminGrantWorkerPass(w.id, 30);
                            setActionNotice(
                              `Granted +30 Day Pro Pass to ${w.fullName}.`
                            );
                          }}
                          className="min-h-[36px] px-3 rounded-xl bento-tile text-xs font-bold text-amber-700 dark:text-amber-400 cursor-pointer"
                        >
                          +30d Pass
                        </button>
                        <button
                          type="button"
                          onClick={() => {
                            const nextState = !w.isSuspended;
                            marketplaceStore.adminSetWorkerSuspension(
                              w.id,
                              nextState,
                              suspendReason || 'Admin ops action'
                            );
                            setActionNotice(
                              nextState
                                ? `Suspended ${w.fullName} from bidding & discovery.`
                                : `Reinstated ${w.fullName}.`
                            );
                          }}
                          className={`min-h-[36px] px-3 rounded-xl text-xs font-bold inline-flex items-center gap-1 cursor-pointer ${
                            w.isSuspended
                              ? 'bg-emerald-500 text-[#05140E]'
                              : 'bg-rose-500/15 text-rose-700 dark:text-rose-300 border border-rose-500/35'
                          }`}
                        >
                          <Ban className="w-3.5 h-3.5" />
                          <span>{w.isSuspended ? 'Reinstate' : 'Suspend'}</span>
                        </button>
                      </div>
                    </div>
                  </div>
                );
              })}
            </div>
          </section>
        </div>
      )}

      {/* TAB 5: JOB DISPATCH OVERRIDES & SUPPORT DISPUTES */}
      {activeTab === 'dispatch' && (
        <div className="space-y-6">
          {/* Support Tickets & SOS Queue */}
          <section className="liquid-glass-strong rounded-[28px] p-5 space-y-4">
            <div className="flex items-center justify-between">
              <h2 className="text-base font-extrabold text-zinc-950 dark:text-white flex items-center gap-2">
                <ShieldAlert className="w-4 h-4 text-rose-600 dark:text-rose-400" />
                <span>Support Tickets &amp; SOS Incidents</span>
              </h2>
              <span className="text-xs font-mono-num font-bold text-zinc-500 dark:text-slate-400">
                {metrics.openTicketsCount} active
              </span>
            </div>

            <div className="space-y-3">
              {supportTickets.map((tkt) => (
                <div
                  key={tkt.id}
                  className="bento-tile rounded-2xl p-4 flex flex-col md:flex-row md:items-center justify-between gap-4"
                >
                  <div className="space-y-1">
                    <div className="flex flex-wrap items-center gap-2">
                      <span
                        className={`text-[10px] font-extrabold uppercase px-2 py-0.5 rounded-full ${
                          tkt.category === 'sos' || tkt.priority === 'critical'
                            ? 'bg-rose-500 text-white'
                            : 'bg-amber-500/20 text-amber-800 dark:text-amber-300'
                        }`}
                      >
                        {tkt.category} · {tkt.priority}
                      </span>
                      <span className="text-xs font-bold text-zinc-950 dark:text-white">
                        {tkt.subject}
                      </span>
                      <span className="text-[11px] font-mono-num text-zinc-500 dark:text-slate-400">
                        ({tkt.status})
                      </span>
                    </div>
                    <p className="text-xs text-zinc-600 dark:text-slate-300">
                      {tkt.description}
                    </p>
                  </div>

                  {tkt.status !== 'resolved' ? (
                    <div className="flex flex-wrap items-center gap-2 shrink-0">
                      <input
                        type="text"
                        value={resolutionNotes[tkt.id] || ''}
                        onChange={(e) =>
                          setResolutionNotes((prev) => ({
                            ...prev,
                            [tkt.id]: e.target.value,
                          }))
                        }
                        placeholder="Resolution note..."
                        className="min-h-[40px] px-3 rounded-xl bento-tile text-xs w-44"
                      />
                      <button
                        type="button"
                        onClick={() => {
                          marketplaceStore.adminResolveTicket(
                            tkt.id,
                            'resolved',
                            resolutionNotes[tkt.id] || 'Resolved by Ops Desk'
                          );
                          setActionNotice(`Resolved ticket: ${tkt.subject}`);
                        }}
                        className="min-h-[40px] px-4 rounded-xl bg-emerald-500 text-[#05140E] text-xs font-extrabold cursor-pointer"
                      >
                        Mark Resolved
                      </button>
                    </div>
                  ) : (
                    <span className="text-xs font-bold text-emerald-700 dark:text-emerald-400">
                      Resolved: {tkt.resolutionNote || 'Closed'}
                    </span>
                  )}
                </div>
              ))}
              {supportTickets.length === 0 && (
                <p className="text-xs text-zinc-500 dark:text-slate-400">
                  Zero open disputes or SOS incidents.
                </p>
              )}
            </div>
          </section>

          {/* Jobs Dispatch Control Table */}
          <section className="liquid-glass-strong rounded-[28px] overflow-hidden">
            <div className="px-5 py-4 border-b border-zinc-900/10 dark:border-white/10 flex flex-wrap items-center justify-between gap-3">
              <div>
                <h2 className="text-base font-extrabold text-zinc-950 dark:text-white">
                  Live Karachi Jobs Dispatch Ledger
                </h2>
                <p className="text-xs text-zinc-600 dark:text-slate-400">
                  Cancel, reassign technician, or force-complete stuck requests
                </p>
              </div>
              <div className="flex items-center gap-1 p-1 rounded-full liquid-glass">
                {['all', 'open', 'arriving', 'completed', 'cancelled'].map(
                  (st) => (
                    <button
                      key={st}
                      type="button"
                      onClick={() => setJobStatusFilter(st)}
                      className={`min-h-[34px] px-3 rounded-full text-xs font-bold capitalize cursor-pointer ${
                        jobStatusFilter === st
                          ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E]'
                          : 'text-zinc-600 dark:text-slate-400'
                      }`}
                    >
                      {st}
                    </button>
                  )
                )}
              </div>
            </div>

            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse text-xs">
                <thead>
                  <tr className="border-b border-zinc-900/10 dark:border-white/10 text-zinc-500 dark:text-slate-400">
                    <th className="py-3 px-4 font-bold">Job Request</th>
                    <th className="py-3 px-4 font-bold">Area · Trade</th>
                    <th className="py-3 px-4 font-bold">Status</th>
                    <th className="py-3 px-4 font-bold">Offer</th>
                    <th className="py-3 px-4 font-bold">Reassign / Override</th>
                    <th className="py-3 px-4 font-bold text-right">Inspect</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-zinc-900/8 dark:divide-white/8">
                  {filteredJobs.map((job) => {
                    const area = getNeighborhoodById(job.neighborhoodId);
                    const jobIsLive = isUuid(job.id);
                    const targetPath =
                      job.status === 'open'
                        ? `/customer/bids/${job.id}`
                        : `/customer/active/${job.id}`;
                    const eligibleWorkers = state.workers.filter(
                      (w) =>
                        w.kycStatus === 'verified' &&
                        !w.isSuspended &&
                        (!jobIsLive || isUuid(w.id))
                    );

                    return (
                      <tr key={job.id}>
                        <td className="py-3.5 px-4 font-semibold text-zinc-900 dark:text-slate-100 max-w-[220px]">
                          <div className="flex items-center gap-1.5 min-w-0">
                            <span className="truncate">{job.titleEn}</span>
                            <span
                              className={`text-[9px] font-extrabold uppercase px-1.5 py-0.5 rounded-full shrink-0 ${
                                jobIsLive
                                  ? 'bg-emerald-500/15 text-emerald-700 dark:text-emerald-300'
                                  : 'bg-zinc-500/15 text-zinc-600 dark:text-slate-400'
                              }`}
                            >
                              {jobIsLive ? 'LIVE' : 'DEMO'}
                            </span>
                          </div>
                        </td>
                        <td className="py-3.5 px-4 text-zinc-700 dark:text-slate-300 whitespace-nowrap">
                          {area.nameEn} · {TRADES[job.trade].labelEn}
                        </td>
                        <td className="py-3.5 px-4 font-bold uppercase whitespace-nowrap">
                          {job.status}
                        </td>
                        <td className="py-3.5 px-4 font-mono-num font-bold text-amber-600 dark:text-amber-400 whitespace-nowrap">
                          {formatPkr(job.offerPricePkr)}
                        </td>
                        <td className="py-3.5 px-4 whitespace-nowrap">
                          {job.status !== 'completed' &&
                          job.status !== 'cancelled' ? (
                            <div className="inline-flex items-center gap-1.5">
                              {eligibleWorkers.length > 0 ? (
                                <>
                                  <select
                                    value={
                                      reassignTargets[job.id] ??
                                      eligibleWorkers[0]?.id ??
                                      ''
                                    }
                                    onChange={(e) =>
                                      setReassignTargets((prev) => ({
                                        ...prev,
                                        [job.id]: e.target.value,
                                      }))
                                    }
                                    className="rounded-lg bento-tile px-2 py-1 text-[11px] bg-transparent max-w-[130px]"
                                  >
                                    {eligibleWorkers.map((ew) => (
                                      <option
                                        key={ew.id}
                                        value={ew.id}
                                        className="bg-white dark:bg-[#111827]"
                                      >
                                        {ew.fullName}
                                      </option>
                                    ))}
                                  </select>
                                  <button
                                    type="button"
                                    onClick={() => {
                                      const wId =
                                        reassignTargets[job.id] ??
                                        eligibleWorkers[0]?.id;
                                      if (!wId) return;
                                      marketplaceStore.adminOverrideJob(
                                        job.id,
                                        'reassign',
                                        { workerId: wId, reason: 'Ops dispatch' }
                                      );
                                      setActionNotice(
                                        `Reassigned "${job.titleEn}" via Ops Dispatch.`
                                      );
                                    }}
                                    className="px-2.5 py-1 rounded-lg bg-emerald-500/15 text-emerald-700 dark:text-emerald-300 font-bold cursor-pointer"
                                  >
                                    Assign
                                  </button>
                                </>
                              ) : (
                                <span
                                  title="Register and approve at least one real technician account in Supabase to reassign live jobs."
                                  className="px-2 py-1 rounded-lg bento-tile text-[10px] font-semibold text-zinc-500 dark:text-slate-400"
                                >
                                  No live verified tech
                                </span>
                              )}
                              <button
                                type="button"
                                onClick={() => {
                                  marketplaceStore.adminOverrideJob(
                                    job.id,
                                    'force_complete'
                                  );
                                  setActionNotice(
                                    `Marked "${job.titleEn}" completed.`
                                  );
                                }}
                                className="px-2.5 py-1 rounded-lg bento-tile font-bold cursor-pointer"
                              >
                                Complete
                              </button>
                              <button
                                type="button"
                                onClick={() => {
                                  marketplaceStore.adminOverrideJob(
                                    job.id,
                                    'cancel',
                                    { reason: 'Cancelled by Ops' }
                                  );
                                  setActionNotice(
                                    `Cancelled "${job.titleEn}".`
                                  );
                                }}
                                className="px-2.5 py-1 rounded-lg bg-rose-500/15 text-rose-700 dark:text-rose-300 font-bold cursor-pointer"
                              >
                                Cancel
                              </button>
                            </div>
                          ) : (
                            <span className="text-zinc-500">—</span>
                          )}
                        </td>
                        <td className="py-3.5 px-4 text-right whitespace-nowrap">
                          {job.status !== 'cancelled' ? (
                            <button
                              type="button"
                              onClick={() => onNavigate(targetPath)}
                              className="text-xs font-bold text-emerald-700 dark:text-emerald-400 hover:underline inline-flex items-center gap-1 cursor-pointer"
                            >
                              <span>Inspect</span>
                              <ExternalLink className="w-3.5 h-3.5" />
                            </button>
                          ) : (
                            <span className="text-[11px] text-zinc-400 dark:text-slate-500">
                              Archived
                            </span>
                          )}
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          </section>
        </div>
      )}

      {/* TAB 6: NEIGHBORHOOD ZONES, SURGE & ADMIN 2FA */}
      {activeTab === 'zones_security' && (
        <div className="space-y-6">
          <section className="liquid-glass-strong rounded-[28px] p-5 space-y-4">
            <div>
              <h2 className="text-base font-extrabold text-zinc-950 dark:text-white">
                Karachi Neighborhood Zones &amp; Surge Multipliers
              </h2>
              <p className="text-xs text-zinc-600 dark:text-slate-400">
                Activate service coverage and adjust peak demand multipliers by
                neighborhood
              </p>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-3.5">
              {zones.map((z) => (
                <div
                  key={z.id}
                  className="bento-tile rounded-2xl p-4 space-y-3"
                >
                  <div className="flex items-start justify-between gap-2">
                    <div>
                      <p className="text-sm font-bold text-zinc-950 dark:text-white">
                        {z.nameEn}
                      </p>
                      <p className="text-[11px] text-zinc-500 dark:text-slate-400">
                        {z.zone} Karachi
                      </p>
                    </div>
                    <button
                      type="button"
                      onClick={() => {
                        marketplaceStore.adminUpdateZoneConfig(z.id, {
                          isActive: !z.isActive,
                        });
                        setActionNotice(
                          `${z.nameEn} ${!z.isActive ? 'activated' : 'paused'}.`
                        );
                      }}
                      className={`px-3 py-1 rounded-full text-[11px] font-extrabold cursor-pointer ${
                        z.isActive
                          ? 'bg-emerald-500 text-[#05140E]'
                          : 'bg-zinc-500/20 text-zinc-600 dark:text-slate-300'
                      }`}
                    >
                      {z.isActive ? 'ACTIVE' : 'PAUSED'}
                    </button>
                  </div>

                  <div className="flex items-center justify-between gap-2 text-xs">
                    <span className="text-zinc-600 dark:text-slate-400">
                      Surge Multiplier
                    </span>
                    <div className="flex items-center gap-1.5">
                      {[1.0, 1.25, 1.5].map((mult) => (
                        <button
                          key={mult}
                          type="button"
                          onClick={() => {
                            marketplaceStore.adminUpdateZoneConfig(z.id, {
                              surgeMultiplier: mult,
                            });
                            setActionNotice(
                              `${z.nameEn} surge set to ${mult.toFixed(2)}x.`
                            );
                          }}
                          className={`px-2.5 py-1 rounded-lg font-mono-num font-bold cursor-pointer ${
                            Math.abs(z.surgeMultiplier - mult) < 0.05
                              ? 'bg-amber-500 text-[#05140E]'
                              : 'bento-tile text-zinc-700 dark:text-slate-300'
                          }`}
                        >
                          {mult}x
                        </button>
                      ))}
                    </div>
                  </div>
                </div>
              ))}
            </div>
          </section>

          <AdminSecurity2faPanel auditLogs={auditLogs} />
        </div>
      )}
    </div>
  );
}
