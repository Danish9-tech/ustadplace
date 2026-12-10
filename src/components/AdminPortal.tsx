import React, { useMemo, useState } from 'react';
import { toast } from 'sonner';
import {
  Activity,
  AlertTriangle,
  Ban,
  CheckCircle2,
  CreditCard,
  Download,
  Edit3,
  ExternalLink,
  Gavel,
  LayoutDashboard,
  Map as MapIcon,
  MapPin,
  Plus,
  RotateCcw,
  Search,
  ShieldAlert,
  Sliders,
  Star,
  Trash2,
  UserCheck,
  Users,
  X,
  XCircle,
} from 'lucide-react';
import type {
  JobRequest,
  PlatformSettings,
  TradeCategory,
  WorkerProfile,
} from '../types';
import {
  computeOpsMetrics,
  formatPkr,
  getPassDaysRemaining,
} from '../lib/domain';
import { getNeighborhoodById, t, TRADE_LIST, TRADES } from '../lib/i18n';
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
  | 'users_reviews'
  | 'dispatch'
  | 'zones_security';

const DEFAULT_PLATFORM_SETTINGS: PlatformSettings = {
  id: 'default',
  autoDispatchEnabled: true,
  dispatchTurnSeconds: 10,
  requireKycForBidding: true,
  requirePassForBidding: false,
  maintenanceMode: false,
  weeklyPassPricePkr: 499,
  monthlyPassPricePkr: 1499,
  trialPassDays: 30,
  pilotBannerText: 'Active in Karachi Pilot Blocks · 0% Commission',
  nayapayNumber: '03362377416',
  supportWhatsapp: '+92 336-2377416',
};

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
  const [editingWorker, setEditingWorker] = useState<WorkerProfile | null>(null);
  const [editName, setEditName] = useState('');
  const [editTrade, setEditTrade] = useState<TradeCategory>('electrician');
  const [editRate, setEditRate] = useState(700);
  const [editExp, setEditExp] = useState(1);
  const [editZoneId, setEditZoneId] = useState('johar-7');
  const [editOnline, setEditOnline] = useState(true);
  const [editBio, setEditBio] = useState('');

  const [userSearch, setUserSearch] = useState('');
  const [userRoleFilter, setUserRoleFilter] = useState<
    'all' | 'customer' | 'worker' | 'admin'
  >('all');

  const [jobStatusFilter, setJobStatusFilter] = useState<string>('all');
  const [inspectedJob, setInspectedJob] = useState<JobRequest | null>(null);
  const [reassignTargets, setReassignTargets] = useState<
    Record<string, string>
  >({});
  const [resolutionNotes, setResolutionNotes] = useState<
    Record<string, string>
  >({});

  // Add New Pilot Zone state
  const [newZoneId, setNewZoneId] = useState('');
  const [newZoneEn, setNewZoneEn] = useState('');
  const [newZoneUr, setNewZoneUr] = useState('');
  const [newZoneCity, setNewZoneCity] = useState('Karachi');
  const [newZoneLat, setNewZoneLat] = useState('24.9225');
  const [newZoneLng, setNewZoneLng] = useState('67.1294');

  const platformSettings: PlatformSettings =
    state.platformSettings ?? DEFAULT_PLATFORM_SETTINGS;
  const [draftSettings, setDraftSettings] = useState<PlatformSettings>(
    platformSettings
  );

  const activeSettings =
    state.platformSettings && draftSettings.updatedAt !== state.platformSettings.updatedAt
      ? state.platformSettings
      : draftSettings;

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

  const userAccounts = state.userAccounts ?? [];
  const filteredUsers = useMemo(() => {
    const q = userSearch.trim().toLowerCase();
    return userAccounts.filter((u) => {
      if (userRoleFilter !== 'all' && u.role !== userRoleFilter) return false;
      if (!q) return true;
      return (
        u.fullName.toLowerCase().includes(q) ||
        u.phone.toLowerCase().includes(q) ||
        u.id.toLowerCase().includes(q)
      );
    });
  }, [userAccounts, userSearch, userRoleFilter]);

  const filteredJobs = useMemo(() => {
    if (jobStatusFilter === 'all') return state.jobs;
    return state.jobs.filter((j) => j.status === jobStatusFilter);
  }, [state.jobs, jobStatusFilter]);

  const passTransactions = state.passTransactions ?? [];
  const supportTickets = state.supportTickets ?? [];
  const auditLogs = state.adminAuditLogs ?? [];
  const zones = state.neighborhoodZones ?? [];

  const openWorkerEditor = (w: WorkerProfile) => {
    setEditingWorker(w);
    setEditName(w.fullName);
    setEditTrade(w.trade);
    setEditRate(w.startingRatePkr);
    setEditExp(w.experienceYears);
    setEditZoneId(w.neighborhoodId);
    setEditOnline(w.isOnline);
    setEditBio(w.bioEn);
  };

  const handleToggleAutomation = (
    key: keyof Pick<
      PlatformSettings,
      | 'autoDispatchEnabled'
      | 'requireKycForBidding'
      | 'requirePassForBidding'
      | 'maintenanceMode'
    >
  ) => {
    const next: PlatformSettings = {
      ...activeSettings,
      [key]: !activeSettings[key],
      updatedAt: new Date().toISOString(),
    };
    setDraftSettings(next);
    marketplaceStore.adminUpdatePlatformSettings(next);
    setActionNotice(`Updated ${key} (${next[key] ? 'ON' : 'OFF'}).`);
  };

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
    setActionNotice('Exported Operations Jobs Ledger CSV.');
  };

  const tabs: Array<{
    id: AdminTab;
    label: string;
    icon: React.ComponentType<{ className?: string }>;
    badge?: number;
  }> = [
    { id: 'overview', label: 'Overview & Automation', icon: LayoutDashboard },
    { id: 'map', label: 'Live Fleet Radar', icon: MapIcon },
    {
      id: 'kyc',
      label: 'Photo Check & KYC',
      icon: UserCheck,
      badge: pendingKycCount || undefined,
    },
    {
      id: 'fleet',
      label: 'Technicians & Passes',
      icon: Users,
      badge: metrics.pendingPassTxCount || undefined,
    },
    {
      id: 'users_reviews',
      label: 'Customers & Reviews',
      icon: Star,
      badge: state.reviews.length || undefined,
    },
    {
      id: 'dispatch',
      label: 'Jobs, Bids & Support',
      icon: Gavel,
      badge: metrics.openTicketsCount || undefined,
    },
    { id: 'zones_security', label: 'Pakistan Zones & 2FA', icon: Sliders },
  ];

  const cardClass =
    'bg-white dark:bg-[#111827] border border-zinc-200/90 dark:border-white/10 rounded-[22px] shadow-xs';

  return (
    <div className="space-y-5">
      {/* Crisp Minimalist Command Header */}
      <header className={`${cardClass} p-5 flex flex-col md:flex-row md:items-center justify-between gap-4`}>
        <div>
          <div className="inline-flex items-center gap-2 px-2.5 py-1 rounded-full bg-emerald-50 dark:bg-emerald-500/15 border border-emerald-200 dark:border-emerald-500/30 text-[11px] font-bold text-emerald-700 dark:text-emerald-300">
            <span className="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-pulse" />
            <span>UstadPlace Admin · Customer + Pro App Control</span>
          </div>
          <h1 className="text-2xl lg:text-3xl font-extrabold tracking-tight text-zinc-950 dark:text-white mt-2">
            {copy.adminHeading}
          </h1>
        </div>

        <div className="flex flex-wrap items-center gap-2.5">
          <button
            type="button"
            onClick={handleExportCsv}
            className="min-h-[42px] px-4 rounded-xl border border-zinc-200 dark:border-white/15 bg-zinc-50 dark:bg-white/5 hover:bg-zinc-100 text-zinc-800 dark:text-slate-100 text-xs font-bold inline-flex items-center gap-2 cursor-pointer"
          >
            <Download className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
            <span>Export CSV</span>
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
            className="min-h-[42px] px-4 rounded-xl bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] text-xs font-extrabold inline-flex items-center gap-2 cursor-pointer"
          >
            <RotateCcw className="w-3.5 h-3.5" />
            <span>{isSupabaseConfigured() ? 'Sync Live DB' : 'Reset Demo'}</span>
          </button>
        </div>
      </header>

      {/* Executive KPI Strip */}
      <section
        aria-label="Live Operations Metrics"
        className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-6 gap-3"
      >
        {[
          {
            label: 'Online Ustads',
            value: metrics.onlineWorkers,
            sub: `${state.workers.length} total fleet`,
            tone: 'text-emerald-700 dark:text-emerald-400',
          },
          {
            label: 'Fill Rate',
            value: `${metrics.fillRatePct}%`,
            sub: `${metrics.arrivingJobs} active · ${metrics.openJobs} open`,
            tone: 'text-zinc-950 dark:text-white',
          },
          {
            label: 'Cash Volume',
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
            sub: `${state.kycApplications.length} apps`,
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
                ? `${metrics.criticalSosCount} CRITICAL`
                : 'Monitored',
            tone:
              metrics.criticalSosCount > 0
                ? 'text-rose-600 dark:text-rose-400'
                : 'text-zinc-950 dark:text-white',
          },
        ].map((item) => (
          <div key={item.label} className={`${cardClass} p-4 space-y-1`}>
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

      {syncMeta.status === 'error' && syncMeta.error && (
        <div
          role="alert"
          className="rounded-2xl bg-rose-500/15 border border-rose-500/40 px-4 py-3 text-sm font-semibold text-rose-900 dark:text-rose-200 flex items-center gap-2.5"
        >
          <AlertTriangle className="w-4 h-4 text-rose-600 dark:text-rose-400 shrink-0" />
          <span>Supabase sync warning: {syncMeta.error}</span>
        </div>
      )}

      {/* Main Responsive Workspace: Minimalist Left Sidebar (lg+) + Pill Nav (mobile) */}
      <div className="grid grid-cols-1 lg:grid-cols-[248px_1fr] gap-5 items-start">
        <aside className={`${cardClass} p-2.5 lg:sticky lg:top-20`}>
          <nav
            aria-label="Admin Command Center Tabs"
            className="flex lg:flex-col gap-1 overflow-x-auto no-scrollbar"
          >
            {tabs.map((tab) => {
              const Icon = tab.icon;
              const active = activeTab === tab.id;
              return (
                <button
                  key={tab.id}
                  type="button"
                  onClick={() => setActiveTab(tab.id)}
                  className={`min-h-[42px] px-3.5 py-2 rounded-xl text-xs font-bold inline-flex items-center justify-between gap-2 whitespace-nowrap shrink-0 cursor-pointer transition-colors ${
                    active
                      ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E]'
                      : 'text-zinc-700 dark:text-slate-300 hover:bg-zinc-100 dark:hover:bg-white/5'
                  }`}
                >
                  <span className="inline-flex items-center gap-2.5">
                    <Icon className="w-4 h-4 shrink-0" />
                    <span>{tab.label}</span>
                  </span>
                  {tab.badge !== undefined && (
                    <span
                      className={`px-2 py-0.5 rounded-full text-[10px] font-mono-num font-extrabold ${
                        active
                          ? 'bg-white/20 text-white dark:bg-black/20 dark:text-[#05140E]'
                          : 'bg-amber-100 text-amber-800 dark:bg-amber-500/20 dark:text-amber-300'
                      }`}
                    >
                      {tab.badge}
                    </span>
                  )}
                </button>
              );
            })}
          </nav>
        </aside>

        <main className="min-w-0 space-y-5">
          {/* TAB 1: OVERVIEW, CHECKLIST & AUTOMATION */}
          {activeTab === 'overview' && (
            <div className="space-y-5">
              <AdminAnalyticsView metrics={metrics} />

              <div className="grid grid-cols-1 xl:grid-cols-2 gap-5">
                {/* Checklist-style Operations Queue (matches Kindstep clarity) */}
                <section className={`${cardClass} p-5 space-y-3`}>
                  <div className="flex items-center justify-between">
                    <h2 className="text-base font-extrabold text-zinc-950 dark:text-white">
                      Operations Checklist
                    </h2>
                    <span className="text-xs font-mono-num font-bold text-emerald-700 dark:text-emerald-400">
                      {pendingKycCount + metrics.pendingPassTxCount + metrics.openTicketsCount} open items
                    </span>
                  </div>
                  <div className="divide-y divide-zinc-100 dark:divide-white/10">
                    {[
                      {
                        step: 1,
                        title: 'Technician CNIC & Selfie KYC Queue',
                        badge:
                          pendingKycCount > 0
                            ? `${pendingKycCount} Waiting`
                            : 'All Clear',
                        tone:
                          pendingKycCount > 0
                            ? 'bg-amber-50 text-amber-800 border-amber-200'
                            : 'bg-emerald-50 text-emerald-700 border-emerald-200',
                        cta: 'Review KYC',
                        target: 'kyc' as AdminTab,
                      },
                      {
                        step: 2,
                        title: 'Zero-Commission Pass Receipts',
                        badge:
                          metrics.pendingPassTxCount > 0
                            ? `${metrics.pendingPassTxCount} Pending`
                            : 'Verified',
                        tone:
                          metrics.pendingPassTxCount > 0
                            ? 'bg-amber-50 text-amber-800 border-amber-200'
                            : 'bg-emerald-50 text-emerald-700 border-emerald-200',
                        cta: 'Open Ledger',
                        target: 'fleet' as AdminTab,
                      },
                      {
                        step: 3,
                        title: 'Active Jobs, Bids & Customer Support',
                        badge: `${metrics.openJobs} Open · ${metrics.openTicketsCount} Tickets`,
                        tone: 'bg-zinc-100 text-zinc-800 border-zinc-200',
                        cta: 'Manage Jobs',
                        target: 'dispatch' as AdminTab,
                      },
                      {
                        step: 4,
                        title: 'Customers & Review Moderation',
                        badge: `${userAccounts.length} Accounts · ${state.reviews.length} Reviews`,
                        tone: 'bg-zinc-100 text-zinc-800 border-zinc-200',
                        cta: 'Open Users',
                        target: 'users_reviews' as AdminTab,
                      },
                    ].map((row) => (
                      <div
                        key={row.step}
                        className="py-3 flex items-center justify-between gap-3"
                      >
                        <div className="flex items-start gap-3 min-w-0">
                          <span className="w-6 h-6 rounded-full bg-zinc-100 dark:bg-white/10 text-zinc-700 dark:text-slate-200 text-xs font-extrabold flex items-center justify-center shrink-0 mt-0.5">
                            {row.step}
                          </span>
                          <div className="min-w-0">
                            <p className="text-sm font-bold text-zinc-900 dark:text-white truncate">
                              {row.title}
                            </p>
                            <span
                              className={`inline-block mt-1 px-2 py-0.5 rounded-md border text-[11px] font-bold ${row.tone}`}
                            >
                              {row.badge}
                            </span>
                          </div>
                        </div>
                        <button
                          type="button"
                          onClick={() => setActiveTab(row.target)}
                          className="min-h-[36px] px-3.5 rounded-xl border border-zinc-200 dark:border-white/15 bg-white dark:bg-white/5 hover:bg-zinc-50 text-xs font-bold text-zinc-900 dark:text-white shrink-0 cursor-pointer"
                        >
                          {row.cta}
                        </button>
                      </div>
                    ))}
                  </div>
                </section>

                {/* Automation Controls Card (1-Tap Toggles for Both Apps) */}
                <section className={`${cardClass} p-5 space-y-3`}>
                  <div className="flex items-center justify-between">
                    <h2 className="text-base font-extrabold text-zinc-950 dark:text-white">
                      App Automation Controls
                    </h2>
                    <button
                      type="button"
                      onClick={() => setActiveTab('zones_security')}
                      className="text-xs font-bold text-emerald-700 dark:text-emerald-400 hover:underline cursor-pointer"
                    >
                      Edit Prices &amp; Banners →
                    </button>
                  </div>
                  <div className="divide-y divide-zinc-100 dark:divide-white/10">
                    {[
                      {
                        key: 'autoDispatchEnabled' as const,
                        label: 'Sequential 10s Ring Auto-Dispatch across online Ustads',
                        on: activeSettings.autoDispatchEnabled,
                      },
                      {
                        key: 'requireKycForBidding' as const,
                        label: 'Require CNIC KYC approval before technician bidding',
                        on: activeSettings.requireKycForBidding,
                      },
                      {
                        key: 'requirePassForBidding' as const,
                        label: 'Require active Zero-Commission Pass to submit bids',
                        on: activeSettings.requirePassForBidding,
                      },
                      {
                        key: 'maintenanceMode' as const,
                        label: 'Enable Maintenance Notice across Customer & Pro apps',
                        on: activeSettings.maintenanceMode,
                      },
                    ].map((sw) => (
                      <div
                        key={sw.key}
                        className="py-3 flex items-center justify-between gap-3"
                      >
                        <span className="text-xs font-semibold text-zinc-700 dark:text-slate-200 leading-snug">
                          {sw.label}
                        </span>
                        <button
                          type="button"
                          onClick={() => handleToggleAutomation(sw.key)}
                          className={`px-3 py-1 rounded-lg border text-xs font-extrabold cursor-pointer shrink-0 ${
                            sw.on
                              ? 'bg-emerald-50 border-emerald-300 text-emerald-700 dark:bg-emerald-500/20 dark:border-emerald-500/40 dark:text-emerald-300'
                              : 'bg-zinc-100 border-zinc-200 text-zinc-600 dark:bg-white/5 dark:border-white/10 dark:text-slate-400'
                          }`}
                        >
                          {sw.on ? 'On' : 'Off'}
                        </button>
                      </div>
                    ))}
                  </div>
                </section>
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

          {/* TAB 3: KYC & PHOTO CHECK */}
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
                    className="w-full min-h-[42px] rounded-xl border border-zinc-200 dark:border-white/15 bg-white dark:bg-[#111827] pl-10 pr-4 text-xs text-zinc-950 dark:text-white"
                  />
                </div>

                <div className="flex items-center gap-1 p-1 rounded-xl border border-zinc-200 dark:border-white/15 bg-white dark:bg-[#111827]">
                  <button
                    type="button"
                    onClick={() => setQueueFilter('pending')}
                    className={`min-h-[34px] px-3.5 rounded-lg text-xs font-bold cursor-pointer ${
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
                    className={`min-h-[34px] px-3.5 rounded-lg text-xs font-bold cursor-pointer ${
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
                <div className={`${cardClass} p-8 text-center`}>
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
                      <article key={app.id} className={`${cardClass} p-5 space-y-5`}>
                        <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-4 border-b border-zinc-100 dark:border-white/10 pb-4">
                          <div>
                            <div className="flex flex-wrap items-center gap-2">
                              <h3 className="text-lg font-extrabold text-zinc-950 dark:text-white">
                                {app.fullName}
                              </h3>
                              <span
                                className={`text-[10px] font-extrabold uppercase px-2 py-0.5 rounded-full ${
                                  isUuid(app.id)
                                    ? 'bg-emerald-100 text-emerald-700'
                                    : 'bg-zinc-100 text-zinc-600'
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
                              <span>·</span>
                              <span className="font-mono-num font-semibold text-zinc-800 dark:text-slate-200">
                                CNIC {app.cnicNumber}
                              </span>
                              <span>·</span>
                              <span className="font-mono-num">{app.phone}</span>
                              <span>·</span>
                              <span>
                                {app.experienceYears} yrs · {area.nameEn}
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
                                placeholder="Rejection note (optional)"
                                className="min-h-[40px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 bg-zinc-50 dark:bg-white/5 text-xs w-48"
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
                                className="min-h-[40px] px-4 rounded-xl bg-rose-50 hover:bg-rose-100 border border-rose-200 text-rose-700 text-xs font-bold flex items-center gap-1.5 cursor-pointer"
                              >
                                <XCircle className="w-4 h-4" />
                                <span>{copy.rejectApp}</span>
                              </button>
                              <button
                                type="button"
                                onClick={() => {
                                  marketplaceStore.approveKyc(app.id);
                                  setActionNotice(
                                    `Approved ${app.fullName} — CNIC Verified + Pro Trial Pass granted.`
                                  );
                                }}
                                className="min-h-[40px] px-4 rounded-xl bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 text-white dark:text-[#05140E] text-xs font-extrabold flex items-center gap-1.5 cursor-pointer"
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
                            { label: 'CNIC Front', src: app.cnicFrontUrl, portrait: false },
                            { label: 'CNIC Back', src: app.cnicBackUrl, portrait: false },
                            { label: 'Live Selfie', src: app.selfieUrl, portrait: true },
                          ].map((doc) => (
                            <div key={doc.label} className="space-y-1.5">
                              <p className="text-xs font-bold text-zinc-600 dark:text-slate-400">
                                {doc.label}
                              </p>
                              <div className="aspect-[16/10] rounded-2xl overflow-hidden border border-zinc-200 dark:border-white/10">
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

          {/* TAB 4: TECHNICIANS, EDITING & PASSES */}
          {activeTab === 'fleet' && (
            <div className="space-y-5">
              {/* Pending Pass Transactions */}
              <section className={`${cardClass} overflow-hidden`}>
                <div className="px-5 py-4 border-b border-zinc-100 dark:border-white/10 flex items-center justify-between">
                  <div className="flex items-center gap-2">
                    <CreditCard className="w-4 h-4 text-amber-600 dark:text-amber-400" />
                    <h2 className="text-base font-extrabold text-zinc-950 dark:text-white">
                      Zero-Commission Pass Payment Ledger
                    </h2>
                  </div>
                  <span className="text-xs font-mono-num font-bold text-amber-700 dark:text-amber-400">
                    {metrics.pendingPassTxCount} pending
                  </span>
                </div>

                <div className="overflow-x-auto">
                  <table className="w-full text-left text-xs border-collapse">
                    <thead>
                      <tr className="border-b border-zinc-100 dark:border-white/10 text-zinc-500 dark:text-slate-400">
                        <th className="py-3 px-4 font-bold">Technician</th>
                        <th className="py-3 px-4 font-bold">Plan</th>
                        <th className="py-3 px-4 font-bold">Provider / TID</th>
                        <th className="py-3 px-4 font-bold">Receipt</th>
                        <th className="py-3 px-4 font-bold">Amount</th>
                        <th className="py-3 px-4 font-bold">Status</th>
                        <th className="py-3 px-4 font-bold text-right">Action</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-zinc-100 dark:divide-white/10">
                      {passTransactions.map((tx) => {
                        const w = state.workers.find((x) => x.id === tx.workerId);
                        return (
                          <tr key={tx.id}>
                            <td className="py-3 px-4 font-bold text-zinc-900 dark:text-slate-100">
                              {w?.fullName || tx.workerId.slice(0, 8)}
                            </td>
                            <td className="py-3 px-4 font-mono-num">{tx.planDays}d Pass</td>
                            <td className="py-3 px-4 font-mono-num text-zinc-600 dark:text-slate-300">
                              {tx.provider} · {tx.referenceCode || '—'}
                            </td>
                            <td className="py-3 px-4">
                              {tx.proofUrl ? (
                                <div className="w-10 h-10 rounded-lg overflow-hidden border border-zinc-200">
                                  <SafePhoto
                                    src={tx.proofUrl}
                                    alt={`Receipt ${tx.referenceCode || tx.id}`}
                                    className="w-full h-full object-cover"
                                  />
                                </div>
                              ) : (
                                '—'
                              )}
                            </td>
                            <td className="py-3 px-4 font-mono-num font-bold text-amber-700 dark:text-amber-400">
                              {formatPkr(tx.amountPkr)}
                            </td>
                            <td className="py-3 px-4 font-bold uppercase">{tx.status}</td>
                            <td className="py-3 px-4 text-right whitespace-nowrap">
                              {tx.status === 'pending' ? (
                                <div className="inline-flex gap-2">
                                  <button
                                    type="button"
                                    onClick={() => {
                                      marketplaceStore.adminVerifyPassTransaction(tx.id, true);
                                      setActionNotice(
                                        `Verified ${tx.planDays}d pass for ${w?.fullName || tx.workerId}.`
                                      );
                                    }}
                                    className="px-3 py-1.5 rounded-lg bg-emerald-500 text-[#05140E] font-extrabold cursor-pointer"
                                  >
                                    Verify
                                  </button>
                                  <button
                                    type="button"
                                    onClick={() => {
                                      marketplaceStore.adminVerifyPassTransaction(tx.id, false);
                                      setActionNotice(
                                        `Rejected pass transaction ${tx.referenceCode || tx.id}.`
                                      );
                                    }}
                                    className="px-3 py-1.5 rounded-lg bg-rose-500/15 text-rose-700 font-bold cursor-pointer"
                                  >
                                    Reject
                                  </button>
                                </div>
                              ) : (
                                <span className="text-zinc-500">Processed</span>
                              )}
                            </td>
                          </tr>
                        );
                      })}
                      {passTransactions.length === 0 && (
                        <tr>
                          <td colSpan={7} className="py-6 text-center text-zinc-500">
                            No pass payment transactions yet.
                          </td>
                        </tr>
                      )}
                    </tbody>
                  </table>
                </div>
              </section>

              {/* Edit Technician Inline Drawer/Panel */}
              {editingWorker && (
                <section className={`${cardClass} p-5 border-emerald-500/50 space-y-4`}>
                  <div className="flex items-center justify-between">
                    <h3 className="text-base font-extrabold text-zinc-950 dark:text-white">
                      Edit Technician: {editingWorker.fullName}
                    </h3>
                    <button
                      type="button"
                      onClick={() => setEditingWorker(null)}
                      className="p-1.5 rounded-lg hover:bg-zinc-100 dark:hover:bg-white/10 cursor-pointer"
                    >
                      <X className="w-4 h-4" />
                    </button>
                  </div>
                  <div className="grid grid-cols-1 md:grid-cols-3 gap-3">
                    <input
                      type="text"
                      value={editName}
                      onChange={(e) => setEditName(e.target.value)}
                      placeholder="Full Name"
                      className="min-h-[42px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 bg-zinc-50 dark:bg-white/5 text-xs"
                    />
                    <select
                      value={editTrade}
                      onChange={(e) => setEditTrade(e.target.value as TradeCategory)}
                      className="min-h-[42px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 bg-zinc-50 dark:bg-white/5 text-xs"
                    >
                      {TRADE_LIST.map((tr) => (
                        <option key={tr.id} value={tr.id}>
                          {tr.labelEn}
                        </option>
                      ))}
                    </select>
                    <select
                      value={editZoneId}
                      onChange={(e) => setEditZoneId(e.target.value)}
                      className="min-h-[42px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 bg-zinc-50 dark:bg-white/5 text-xs"
                    >
                      {zones.map((z) => (
                        <option key={z.id} value={z.id}>
                          {z.nameEn}
                        </option>
                      ))}
                    </select>
                    <input
                      type="number"
                      value={editRate}
                      onChange={(e) => setEditRate(Number(e.target.value) || 700)}
                      placeholder="Starting Rate PKR"
                      className="min-h-[42px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 bg-zinc-50 dark:bg-white/5 text-xs"
                    />
                    <input
                      type="number"
                      value={editExp}
                      onChange={(e) => setEditExp(Number(e.target.value) || 1)}
                      placeholder="Experience Years"
                      className="min-h-[42px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 bg-zinc-50 dark:bg-white/5 text-xs"
                    />
                    <label className="min-h-[42px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 bg-zinc-50 dark:bg-white/5 text-xs flex items-center justify-between cursor-pointer">
                      <span className="font-bold">Duty Online</span>
                      <input
                        type="checkbox"
                        checked={editOnline}
                        onChange={(e) => setEditOnline(e.target.checked)}
                      />
                    </label>
                  </div>
                  <input
                    type="text"
                    value={editBio}
                    onChange={(e) => setEditBio(e.target.value)}
                    placeholder="Bio & tools"
                    className="w-full min-h-[42px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 bg-zinc-50 dark:bg-white/5 text-xs"
                  />
                  <div className="flex justify-end gap-2">
                    <button
                      type="button"
                      onClick={() => setEditingWorker(null)}
                      className="min-h-[40px] px-4 rounded-xl border border-zinc-200 text-xs font-bold cursor-pointer"
                    >
                      Cancel
                    </button>
                    <button
                      type="button"
                      onClick={() => {
                        marketplaceStore.adminUpdateWorkerDetails(editingWorker.id, {
                          fullName: editName,
                          trade: editTrade,
                          startingRatePkr: editRate,
                          experienceYears: editExp,
                          neighborhoodId: editZoneId,
                          isOnline: editOnline,
                          bioEn: editBio,
                        });
                        setActionNotice(`Saved technician edits for ${editName}.`);
                        setEditingWorker(null);
                      }}
                      className="min-h-[40px] px-5 rounded-xl bg-emerald-600 text-white text-xs font-extrabold cursor-pointer"
                    >
                      Save Technician Changes
                    </button>
                  </div>
                </section>
              )}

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
                        placeholder="Search ustads, CNIC, trade..."
                        className="min-h-[42px] rounded-xl border border-zinc-200 dark:border-white/15 bg-white dark:bg-[#111827] pl-10 pr-4 text-xs"
                      />
                    </div>
                    <input
                      type="text"
                      value={suspendReason}
                      onChange={(e) => setSuspendReason(e.target.value)}
                      placeholder="Suspension reason (optional)"
                      className="min-h-[42px] rounded-xl border border-zinc-200 dark:border-white/15 bg-white dark:bg-[#111827] px-3.5 text-xs"
                    />
                  </div>

                  <div className="flex items-center gap-1 p-1 rounded-xl border border-zinc-200 dark:border-white/15 bg-white dark:bg-[#111827]">
                    {(
                      [
                        { id: 'all', label: 'All' },
                        { id: 'online', label: 'Online' },
                        { id: 'suspended', label: 'Suspended' },
                        { id: 'expired', label: 'Expired' },
                      ] as const
                    ).map((f) => (
                      <button
                        key={f.id}
                        type="button"
                        onClick={() => setFleetFilter(f.id)}
                        className={`min-h-[34px] px-3 rounded-lg text-xs font-bold cursor-pointer ${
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
                      <div key={w.id} className={`${cardClass} p-5 space-y-4`}>
                        <div className="flex items-start justify-between gap-3">
                          <div className="flex items-center gap-3 min-w-0">
                            <WorkerAvatar worker={w} size="md" showOnlineRing />
                            <div className="min-w-0">
                              <p className="text-sm font-extrabold text-zinc-950 dark:text-white truncate">
                                {w.fullName}
                              </p>
                              <p className="text-xs text-zinc-600 dark:text-slate-400 truncate">
                                {TRADES[w.trade].labelEn} · Rs.{w.startingRatePkr} · {area.nameEn}
                              </p>
                              <p className="text-[11px] font-mono-num text-zinc-500">
                                {w.phone} · CNIC {w.cnicNumber}
                              </p>
                            </div>
                          </div>

                          <button
                            type="button"
                            onClick={() => {
                              marketplaceStore.adminUpdateWorkerDetails(w.id, {
                                isOnline: !w.isOnline,
                              });
                              setActionNotice(
                                `${w.fullName} switched ${!w.isOnline ? 'ONLINE' : 'OFFLINE'}.`
                              );
                            }}
                            className={`text-[11px] font-extrabold px-2.5 py-1 rounded-full border cursor-pointer shrink-0 ${
                              w.isSuspended
                                ? 'bg-rose-50 border-rose-200 text-rose-700'
                                : w.isOnline
                                ? 'bg-emerald-50 border-emerald-200 text-emerald-700'
                                : 'bg-zinc-100 border-zinc-200 text-zinc-600'
                            }`}
                          >
                            {w.isSuspended
                              ? 'SUSPENDED'
                              : w.isOnline
                              ? 'ONLINE'
                              : 'OFFLINE'}
                          </button>
                        </div>

                        <div className="flex flex-wrap items-center justify-between gap-2 text-xs">
                          <span className="font-mono-num text-zinc-700 dark:text-slate-300">
                            ★ {w.rating.toFixed(1)} · {w.completedJobs} jobs ·{' '}
                            <strong
                              className={
                                daysLeft > 0 ? 'text-emerald-700' : 'text-rose-600'
                              }
                            >
                              {daysLeft}d pass
                            </strong>
                          </span>

                          <div className="flex flex-wrap gap-1.5">
                            <button
                              type="button"
                              onClick={() => openWorkerEditor(w)}
                              className="min-h-[34px] px-2.5 rounded-lg border border-zinc-200 dark:border-white/15 text-xs font-bold inline-flex items-center gap-1 cursor-pointer"
                            >
                              <Edit3 className="w-3 h-3" />
                              <span>Edit</span>
                            </button>
                            <button
                              type="button"
                              onClick={() => {
                                marketplaceStore.adminGrantWorkerPass(w.id, 7);
                                setActionNotice(`Granted +7d Pass to ${w.fullName}.`);
                              }}
                              className="min-h-[34px] px-2.5 rounded-lg bg-emerald-50 text-emerald-700 font-bold cursor-pointer"
                            >
                              +7d
                            </button>
                            <button
                              type="button"
                              onClick={() => {
                                marketplaceStore.adminGrantWorkerPass(w.id, 30);
                                setActionNotice(`Granted +30d Pass to ${w.fullName}.`);
                              }}
                              className="min-h-[34px] px-2.5 rounded-lg bg-amber-50 text-amber-800 font-bold cursor-pointer"
                            >
                              +30d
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
                                    ? `Suspended ${w.fullName}.`
                                    : `Reinstated ${w.fullName}.`
                                );
                              }}
                              className={`min-h-[34px] px-2.5 rounded-lg text-xs font-bold inline-flex items-center gap-1 cursor-pointer ${
                                w.isSuspended
                                  ? 'bg-emerald-500 text-[#05140E]'
                                  : 'bg-rose-50 text-rose-700'
                              }`}
                            >
                              <Ban className="w-3 h-3" />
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

          {/* TAB 5: CUSTOMERS, ACCOUNTS & REVIEWS */}
          {activeTab === 'users_reviews' && (
            <div className="space-y-5">
              {/* All Registered Customers & Accounts */}
              <section className={`${cardClass} overflow-hidden`}>
                <div className="px-5 py-4 border-b border-zinc-100 dark:border-white/10 flex flex-wrap items-center justify-between gap-3">
                  <div>
                    <h2 className="text-base font-extrabold text-zinc-950 dark:text-white">
                      Registered Customer &amp; Partner Accounts
                    </h2>
                    <p className="text-xs text-zinc-500">
                      Manage all Customer App &amp; Pro App users synced from Supabase profiles
                    </p>
                  </div>
                  <div className="flex flex-wrap items-center gap-2">
                    <input
                      type="text"
                      value={userSearch}
                      onChange={(e) => setUserSearch(e.target.value)}
                      placeholder="Search name or phone..."
                      className="min-h-[38px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 bg-zinc-50 dark:bg-white/5 text-xs"
                    />
                    {(['all', 'customer', 'worker', 'admin'] as const).map((r) => (
                      <button
                        key={r}
                        type="button"
                        onClick={() => setUserRoleFilter(r)}
                        className={`min-h-[34px] px-3 rounded-lg text-xs font-bold capitalize cursor-pointer ${
                          userRoleFilter === r
                            ? 'bg-[#09090B] text-white'
                            : 'bg-zinc-100 text-zinc-600'
                        }`}
                      >
                        {r}
                      </button>
                    ))}
                  </div>
                </div>
                <div className="overflow-x-auto">
                  <table className="w-full text-left text-xs border-collapse">
                    <thead>
                      <tr className="border-b border-zinc-100 dark:border-white/10 text-zinc-500">
                        <th className="py-3 px-4 font-bold">Name</th>
                        <th className="py-3 px-4 font-bold">Phone / Contact</th>
                        <th className="py-3 px-4 font-bold">Role</th>
                        <th className="py-3 px-4 font-bold">Language</th>
                        <th className="py-3 px-4 font-bold">Joined</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-zinc-100 dark:divide-white/10">
                      {filteredUsers.map((u) => (
                        <tr key={u.id}>
                          <td className="py-3 px-4 font-bold text-zinc-900 dark:text-white">
                            {u.fullName}
                          </td>
                          <td className="py-3 px-4 font-mono-num">{u.phone}</td>
                          <td className="py-3 px-4">
                            <span
                              className={`px-2 py-0.5 rounded-full text-[10px] font-extrabold uppercase ${
                                u.role === 'admin'
                                  ? 'bg-zinc-900 text-white'
                                  : u.role === 'worker'
                                  ? 'bg-emerald-100 text-emerald-700'
                                  : 'bg-blue-50 text-blue-700'
                              }`}
                            >
                              {u.role}
                            </span>
                          </td>
                          <td className="py-3 px-4 uppercase font-bold">
                            {u.preferredLanguage}
                          </td>
                          <td className="py-3 px-4 font-mono-num text-zinc-500">
                            {u.createdAt.slice(0, 10)}
                          </td>
                        </tr>
                      ))}
                      {filteredUsers.length === 0 && (
                        <tr>
                          <td colSpan={5} className="py-6 text-center text-zinc-500">
                            {isSupabaseConfigured()
                              ? 'No matching user profiles found.'
                              : 'Connect Supabase to view all registered accounts.'}
                          </td>
                        </tr>
                      )}
                    </tbody>
                  </table>
                </div>
              </section>

              {/* Customer Reviews Moderation */}
              <section className={`${cardClass} p-5 space-y-4`}>
                <div className="flex items-center justify-between">
                  <h2 className="text-base font-extrabold text-zinc-950 dark:text-white">
                    Customer Reviews &amp; Ratings Moderation ({state.reviews.length})
                  </h2>
                </div>
                <div className="space-y-3">
                  {state.reviews.map((rev) => {
                    const worker = state.workers.find((w) => w.id === rev.workerId);
                    return (
                      <div
                        key={rev.id}
                        className="rounded-2xl border border-zinc-200 dark:border-white/10 p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
                      >
                        <div className="space-y-1">
                          <div className="flex items-center gap-2 text-xs">
                            <span className="font-extrabold text-amber-600">
                              ★ {rev.rating}.0
                            </span>
                            <span className="font-bold text-zinc-900 dark:text-white">
                              {rev.customerName}
                            </span>
                            <span className="text-zinc-400">→</span>
                            <span className="font-bold text-emerald-700">
                              {worker?.fullName || rev.workerId.slice(0, 8)}
                            </span>
                          </div>
                          <p className="text-xs text-zinc-600 dark:text-slate-300">
                            {rev.comment || 'No comment text'}
                          </p>
                        </div>
                        <button
                          type="button"
                          onClick={() => {
                            marketplaceStore.adminDeleteReview(rev.id, 'Moderated by Admin');
                            setActionNotice('Removed review and recalculated rating.');
                          }}
                          className="min-h-[36px] px-3 rounded-xl bg-rose-50 hover:bg-rose-100 text-rose-700 text-xs font-bold inline-flex items-center gap-1.5 cursor-pointer shrink-0"
                        >
                          <Trash2 className="w-3.5 h-3.5" />
                          <span>Remove</span>
                        </button>
                      </div>
                    );
                  })}
                  {state.reviews.length === 0 && (
                    <p className="text-xs text-zinc-500">No customer reviews yet.</p>
                  )}
                </div>
              </section>
            </div>
          )}

          {/* TAB 6: JOBS, BIDS & SUPPORT DISPUTES */}
          {activeTab === 'dispatch' && (
            <div className="space-y-5">
              {/* Support Tickets */}
              <section className={`${cardClass} p-5 space-y-4`}>
                <div className="flex items-center justify-between">
                  <h2 className="text-base font-extrabold text-zinc-950 dark:text-white flex items-center gap-2">
                    <ShieldAlert className="w-4 h-4 text-rose-600" />
                    <span>Support Tickets &amp; SOS Incidents</span>
                  </h2>
                  <span className="text-xs font-mono-num font-bold text-zinc-500">
                    {metrics.openTicketsCount} active
                  </span>
                </div>

                <div className="space-y-3">
                  {supportTickets.map((tkt) => (
                    <div
                      key={tkt.id}
                      className="rounded-2xl border border-zinc-200 dark:border-white/10 p-4 flex flex-col md:flex-row md:items-center justify-between gap-4"
                    >
                      <div className="space-y-1">
                        <div className="flex flex-wrap items-center gap-2">
                          <span
                            className={`text-[10px] font-extrabold uppercase px-2 py-0.5 rounded-full ${
                              tkt.category === 'sos' || tkt.priority === 'critical'
                                ? 'bg-rose-500 text-white'
                                : 'bg-amber-100 text-amber-800'
                            }`}
                          >
                            {tkt.category} · {tkt.priority}
                          </span>
                          <span className="text-xs font-bold">{tkt.subject}</span>
                          <span className="text-[11px] font-mono-num text-zinc-500">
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
                            className="min-h-[38px] px-3 rounded-xl border border-zinc-200 text-xs w-44"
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
                            className="min-h-[38px] px-4 rounded-xl bg-emerald-500 text-[#05140E] text-xs font-extrabold cursor-pointer"
                          >
                            Mark Resolved
                          </button>
                        </div>
                      ) : (
                        <span className="text-xs font-bold text-emerald-700">
                          Resolved: {tkt.resolutionNote || 'Closed'}
                        </span>
                      )}
                    </div>
                  ))}
                  {supportTickets.length === 0 && (
                    <p className="text-xs text-zinc-500">
                      Zero open disputes or SOS incidents.
                    </p>
                  )}
                </div>
              </section>

              {/* Selected Job Checklist & Live Bids Drawer */}
              {inspectedJob && (
                <section className={`${cardClass} p-5 border-emerald-500/50 space-y-3`}>
                  <div className="flex items-center justify-between">
                    <h3 className="text-base font-extrabold">
                      Job Details &amp; Bids: {inspectedJob.titleEn}
                    </h3>
                    <button
                      type="button"
                      onClick={() => setInspectedJob(null)}
                      className="p-1.5 rounded-lg hover:bg-zinc-100 cursor-pointer"
                    >
                      <X className="w-4 h-4" />
                    </button>
                  </div>
                  <p className="text-xs text-zinc-600 dark:text-slate-300">
                    Customer: <strong>{inspectedJob.customerName}</strong> ({inspectedJob.customerPhone || '—'}) · Progress: <strong>{inspectedJob.workerProgressPct ?? 0}%</strong> · PIN Verified: <strong>{inspectedJob.pinVerifiedAt ? 'Yes' : 'Pending'}</strong>
                  </p>
                  <div className="space-y-2">
                    <p className="text-xs font-bold text-zinc-500">Submitted Bids:</p>
                    {state.bids
                      .filter((b) => b.jobId === inspectedJob.id)
                      .map((bid) => {
                        const w = state.workers.find((x) => x.id === bid.workerId);
                        return (
                          <div
                            key={bid.id}
                            className="rounded-xl border border-zinc-200 dark:border-white/10 px-3 py-2 flex items-center justify-between text-xs"
                          >
                            <span>
                              <strong>{w?.fullName || bid.workerId.slice(0, 8)}</strong> · {bid.etaMinutes} min ETA
                            </span>
                            <span className="font-mono-num font-bold text-amber-600">
                              {formatPkr(bid.amountPkr)} ({bid.status})
                            </span>
                          </div>
                        );
                      })}
                    {state.bids.filter((b) => b.jobId === inspectedJob.id).length === 0 && (
                      <p className="text-xs text-zinc-500">No bids on this job yet.</p>
                    )}
                  </div>
                </section>
              )}

              {/* Jobs Dispatch Ledger */}
              <section className={`${cardClass} overflow-hidden`}>
                <div className="px-5 py-4 border-b border-zinc-100 dark:border-white/10 flex flex-wrap items-center justify-between gap-3">
                  <div>
                    <h2 className="text-base font-extrabold text-zinc-950 dark:text-white">
                      Live Jobs Dispatch Ledger
                    </h2>
                    <p className="text-xs text-zinc-500">
                      Inspect bids, reassign technicians, force-complete, or cancel jobs
                    </p>
                  </div>
                  <div className="flex items-center gap-1 p-1 rounded-xl border border-zinc-200 dark:border-white/15">
                    {['all', 'open', 'arriving', 'completed', 'cancelled'].map((st) => (
                      <button
                        key={st}
                        type="button"
                        onClick={() => setJobStatusFilter(st)}
                        className={`min-h-[32px] px-3 rounded-lg text-xs font-bold capitalize cursor-pointer ${
                          jobStatusFilter === st
                            ? 'bg-[#09090B] text-white'
                            : 'text-zinc-600 dark:text-slate-400'
                        }`}
                      >
                        {st}
                      </button>
                    ))}
                  </div>
                </div>

                <div className="overflow-x-auto">
                  <table className="w-full text-left border-collapse text-xs">
                    <thead>
                      <tr className="border-b border-zinc-100 dark:border-white/10 text-zinc-500">
                        <th className="py-3 px-4 font-bold">Job Request</th>
                        <th className="py-3 px-4 font-bold">Area · Trade</th>
                        <th className="py-3 px-4 font-bold">Status</th>
                        <th className="py-3 px-4 font-bold">Offer</th>
                        <th className="py-3 px-4 font-bold">Overrides</th>
                        <th className="py-3 px-4 font-bold text-right">Inspect</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-zinc-100 dark:divide-white/10">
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
                            <td className="py-3 px-4 font-semibold max-w-[200px] truncate">
                              {job.titleEn}
                            </td>
                            <td className="py-3 px-4 whitespace-nowrap">
                              {area.nameEn} · {TRADES[job.trade].labelEn}
                            </td>
                            <td className="py-3 px-4 font-bold uppercase">{job.status}</td>
                            <td className="py-3 px-4 font-mono-num font-bold text-amber-600">
                              {formatPkr(job.offerPricePkr)}
                            </td>
                            <td className="py-3 px-4 whitespace-nowrap">
                              {job.status !== 'completed' && job.status !== 'cancelled' ? (
                                <div className="inline-flex items-center gap-1.5">
                                  {eligibleWorkers.length > 0 && (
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
                                        className="rounded-lg border border-zinc-200 px-2 py-1 text-[11px] max-w-[120px]"
                                      >
                                        {eligibleWorkers.map((ew) => (
                                          <option key={ew.id} value={ew.id}>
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
                                          setActionNotice(`Reassigned "${job.titleEn}".`);
                                        }}
                                        className="px-2 py-1 rounded-lg bg-emerald-50 text-emerald-700 font-bold cursor-pointer"
                                      >
                                        Assign
                                      </button>
                                    </>
                                  )}
                                  <button
                                    type="button"
                                    onClick={() => {
                                      marketplaceStore.adminOverrideJob(
                                        job.id,
                                        'force_complete'
                                      );
                                      setActionNotice(`Completed "${job.titleEn}".`);
                                    }}
                                    className="px-2 py-1 rounded-lg border border-zinc-200 font-bold cursor-pointer"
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
                                      setActionNotice(`Cancelled "${job.titleEn}".`);
                                    }}
                                    className="px-2 py-1 rounded-lg bg-rose-50 text-rose-700 font-bold cursor-pointer"
                                  >
                                    Cancel
                                  </button>
                                </div>
                              ) : (
                                '—'
                              )}
                            </td>
                            <td className="py-3 px-4 text-right whitespace-nowrap space-x-2">
                              <button
                                type="button"
                                onClick={() => setInspectedJob(job)}
                                className="text-xs font-bold text-zinc-700 dark:text-slate-300 hover:underline cursor-pointer"
                              >
                                Bids
                              </button>
                              {job.status !== 'cancelled' && (
                                <button
                                  type="button"
                                  onClick={() => onNavigate(targetPath)}
                                  className="text-xs font-bold text-emerald-700 hover:underline inline-flex items-center gap-1 cursor-pointer"
                                >
                                  <span>Page</span>
                                  <ExternalLink className="w-3 h-3" />
                                </button>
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

          {/* TAB 7: PAKISTAN EXPANSION ZONES, PRICING SETTINGS & 2FA */}
          {activeTab === 'zones_security' && (
            <div className="space-y-5">
              {/* App-Wide Pricing, Dispatch Timer & Banner Settings */}
              <section className={`${cardClass} p-5 space-y-4`}>
                <h2 className="text-base font-extrabold text-zinc-950 dark:text-white">
                  Platform Pricing, Dispatch &amp; Banner Config (Both Apps)
                </h2>
                <div className="grid grid-cols-1 md:grid-cols-3 gap-3">
                  <div>
                    <label className="text-[11px] font-bold text-zinc-500">
                      Weekly Pass Price (PKR)
                    </label>
                    <input
                      type="number"
                      value={activeSettings.weeklyPassPricePkr}
                      onChange={(e) =>
                        setDraftSettings({
                          ...activeSettings,
                          weeklyPassPricePkr: Number(e.target.value) || 499,
                        })
                      }
                      className="mt-1 w-full min-h-[40px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 text-xs"
                    />
                  </div>
                  <div>
                    <label className="text-[11px] font-bold text-zinc-500">
                      Monthly Pass Price (PKR)
                    </label>
                    <input
                      type="number"
                      value={activeSettings.monthlyPassPricePkr}
                      onChange={(e) =>
                        setDraftSettings({
                          ...activeSettings,
                          monthlyPassPricePkr: Number(e.target.value) || 1499,
                        })
                      }
                      className="mt-1 w-full min-h-[40px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 text-xs"
                    />
                  </div>
                  <div>
                    <label className="text-[11px] font-bold text-zinc-500">
                      10s Ring Timer (Seconds)
                    </label>
                    <input
                      type="number"
                      value={activeSettings.dispatchTurnSeconds}
                      onChange={(e) =>
                        setDraftSettings({
                          ...activeSettings,
                          dispatchTurnSeconds: Number(e.target.value) || 10,
                        })
                      }
                      className="mt-1 w-full min-h-[40px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 text-xs"
                    />
                  </div>
                  <div>
                    <label className="text-[11px] font-bold text-zinc-500">
                      NayaPay / JazzCash Wallet
                    </label>
                    <input
                      type="text"
                      value={activeSettings.nayapayNumber}
                      onChange={(e) =>
                        setDraftSettings({
                          ...activeSettings,
                          nayapayNumber: e.target.value,
                        })
                      }
                      className="mt-1 w-full min-h-[40px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 text-xs"
                    />
                  </div>
                  <div>
                    <label className="text-[11px] font-bold text-zinc-500">
                      Support WhatsApp
                    </label>
                    <input
                      type="text"
                      value={activeSettings.supportWhatsapp}
                      onChange={(e) =>
                        setDraftSettings({
                          ...activeSettings,
                          supportWhatsapp: e.target.value,
                        })
                      }
                      className="mt-1 w-full min-h-[40px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 text-xs"
                    />
                  </div>
                  <div>
                    <label className="text-[11px] font-bold text-zinc-500">
                      Free Trial Days on KYC Approval
                    </label>
                    <input
                      type="number"
                      value={activeSettings.trialPassDays}
                      onChange={(e) =>
                        setDraftSettings({
                          ...activeSettings,
                          trialPassDays: Number(e.target.value) || 30,
                        })
                      }
                      className="mt-1 w-full min-h-[40px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 text-xs"
                    />
                  </div>
                </div>
                <div>
                  <label className="text-[11px] font-bold text-zinc-500">
                    Global Pilot Announcement Banner
                  </label>
                  <input
                    type="text"
                    value={activeSettings.pilotBannerText}
                    onChange={(e) =>
                      setDraftSettings({
                        ...activeSettings,
                        pilotBannerText: e.target.value,
                      })
                    }
                    className="mt-1 w-full min-h-[40px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 text-xs"
                  />
                </div>
                <button
                  type="button"
                  onClick={() => {
                    marketplaceStore.adminUpdatePlatformSettings(activeSettings);
                    setActionNotice('Saved platform pricing & rules to live DB.');
                  }}
                  className="min-h-[42px] px-5 rounded-xl bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] text-xs font-extrabold cursor-pointer"
                >
                  Save Global Settings
                </button>
              </section>

              {/* Expand Service Areas Across Pakistan */}
              <section className={`${cardClass} p-5 space-y-4`}>
                <div>
                  <h2 className="text-base font-extrabold text-zinc-950 dark:text-white flex items-center gap-2">
                    <MapPin className="w-4 h-4 text-emerald-600" />
                    <span>Add New City / Pilot Neighborhood Zone</span>
                  </h2>
                  <p className="text-xs text-zinc-500">
                    Expand UstadPlace to new blocks or cities across Pakistan (e.g. DHA Lahore, F-10 Islamabad)
                  </p>
                </div>
                <div className="grid grid-cols-1 sm:grid-cols-3 gap-2.5">
                  <input
                    type="text"
                    value={newZoneId}
                    onChange={(e) => setNewZoneId(e.target.value)}
                    placeholder="Zone ID (e.g. lahore-dha-5)"
                    className="min-h-[40px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 text-xs"
                  />
                  <input
                    type="text"
                    value={newZoneEn}
                    onChange={(e) => setNewZoneEn(e.target.value)}
                    placeholder="English Name (e.g. DHA Phase 5)"
                    className="min-h-[40px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 text-xs"
                  />
                  <input
                    type="text"
                    value={newZoneUr}
                    onChange={(e) => setNewZoneUr(e.target.value)}
                    placeholder="Urdu Name (ڈی ایچ اے فیز 5)"
                    className="min-h-[40px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 text-xs"
                  />
                  <input
                    type="text"
                    value={newZoneCity}
                    onChange={(e) => setNewZoneCity(e.target.value)}
                    placeholder="City (e.g. Lahore)"
                    className="min-h-[40px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 text-xs"
                  />
                  <input
                    type="text"
                    value={newZoneLat}
                    onChange={(e) => setNewZoneLat(e.target.value)}
                    placeholder="Latitude"
                    className="min-h-[40px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 text-xs"
                  />
                  <input
                    type="text"
                    value={newZoneLng}
                    onChange={(e) => setNewZoneLng(e.target.value)}
                    placeholder="Longitude"
                    className="min-h-[40px] px-3 rounded-xl border border-zinc-200 dark:border-white/15 text-xs"
                  />
                </div>
                <button
                  type="button"
                  onClick={() => {
                    if (!newZoneId.trim() || !newZoneEn.trim()) return;
                    marketplaceStore.adminUpsertZone({
                      id: newZoneId.trim().toLowerCase().replace(/\s+/g, '-'),
                      nameEn: newZoneEn.trim(),
                      nameUr: newZoneUr.trim() || newZoneEn.trim(),
                      zone: newZoneCity.trim() || 'Pakistan',
                      lat: Number(newZoneLat) || 24.9225,
                      lng: Number(newZoneLng) || 67.1294,
                      isActive: true,
                      surgeMultiplier: 1.0,
                    });
                    setActionNotice(`Added new active zone: ${newZoneEn.trim()}`);
                    setNewZoneId('');
                    setNewZoneEn('');
                    setNewZoneUr('');
                  }}
                  className="min-h-[40px] px-4 rounded-xl bg-emerald-600 text-white text-xs font-extrabold inline-flex items-center gap-1.5 cursor-pointer"
                >
                  <Plus className="w-4 h-4" />
                  <span>Add &amp; Activate Zone</span>
                </button>

                <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-3 pt-2">
                  {zones.map((z) => (
                    <div
                      key={z.id}
                      className="rounded-2xl border border-zinc-200 dark:border-white/10 p-4 space-y-3"
                    >
                      <div className="flex items-start justify-between gap-2">
                        <div>
                          <p className="text-sm font-bold text-zinc-950 dark:text-white">
                            {z.nameEn}
                          </p>
                          <p className="text-[11px] text-zinc-500">{z.zone}</p>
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
                              : 'bg-zinc-200 text-zinc-600'
                          }`}
                        >
                          {z.isActive ? 'ACTIVE' : 'PAUSED'}
                        </button>
                      </div>

                      <div className="flex items-center justify-between gap-2 text-xs">
                        <span className="text-zinc-600">Surge</span>
                        <div className="flex items-center gap-1.5">
                          {[1.0, 1.25, 1.5].map((mult) => (
                            <button
                              key={mult}
                              type="button"
                              onClick={() => {
                                marketplaceStore.adminUpdateZoneConfig(z.id, {
                                  surgeMultiplier: mult,
                                });
                                setActionNotice(`${z.nameEn} surge set to ${mult}x.`);
                              }}
                              className={`px-2.5 py-1 rounded-lg font-mono-num font-bold cursor-pointer ${
                                Math.abs(z.surgeMultiplier - mult) < 0.05
                                  ? 'bg-amber-500 text-[#05140E]'
                                  : 'bg-zinc-100 text-zinc-700'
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
        </main>
      </div>
    </div>
  );
}
