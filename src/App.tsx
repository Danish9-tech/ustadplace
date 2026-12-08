import React, { Suspense, useEffect, useMemo, useState } from 'react';
import { AnimatePresence } from 'motion/react';
import { Toaster } from 'sonner';
import {
  Download,
  Globe,
  MapPin,
  PlusCircle,
  ShieldCheck,
  Smartphone,
  User,
  Wrench,
} from 'lucide-react';
import type { TradeCategory, UserRole } from './types';
import { resolveAccountDisplayName } from './lib/domain';
import { t } from './lib/i18n';
import {
  applyResolvedThemeToDocument,
  cycleThemePreference,
  loadThemePreference,
  resolveThemeMode,
  saveThemePreference,
  type ThemePreference,
} from './lib/theme';
import { useAuth } from './lib/auth';
import {
  getDefaultHomeForRole,
  getRoutePolicy,
} from './lib/supabase';
import { marketplaceStore, useMarketplaceStore } from './lib/store';
import { OnboardingLanding } from './components/OnboardingLanding';
const CustomerHome = React.lazy(() =>
  import('./components/CustomerHome').then((m) => ({ default: m.CustomerHome }))
);
const PostJobComposer = React.lazy(() =>
  import('./components/PostJobComposer').then((m) => ({
    default: m.PostJobComposer,
  }))
);
const LiveBiddingRoom = React.lazy(() =>
  import('./components/LiveBiddingRoom').then((m) => ({
    default: m.LiveBiddingRoom,
  }))
);
const ActiveJobView = React.lazy(() =>
  import('./components/ActiveJobView').then((m) => ({
    default: m.ActiveJobView,
  }))
);
const WorkerDashboard = React.lazy(() =>
  import('./components/WorkerDashboard').then((m) => ({
    default: m.WorkerDashboard,
  }))
);
const WorkerActiveJob = React.lazy(() =>
  import('./components/WorkerActiveJob').then((m) => ({
    default: m.WorkerActiveJob,
  }))
);
const WorkerPassWallet = React.lazy(() =>
  import('./components/WorkerPassWallet').then((m) => ({
    default: m.WorkerPassWallet,
  }))
);
const WorkerKycOnboarding = React.lazy(() =>
  import('./components/WorkerKycOnboarding').then((m) => ({
    default: m.WorkerKycOnboarding,
  }))
);
const AdminPortal = React.lazy(() =>
  import('./components/AdminPortal').then((m) => ({ default: m.AdminPortal }))
);
const GetAppModal = React.lazy(() =>
  import('./components/GetAppModal').then((m) => ({ default: m.GetAppModal }))
);
const FooterInfoPage = React.lazy(() =>
  import('./components/FooterInfoPage').then((m) => ({
    default: m.FooterInfoPage,
  }))
);
import type { FooterPageSlug } from './components/FooterInfoPage';
const FOOTER_PAGE_SLUGS: ReadonlySet<string> = new Set<FooterPageSlug>([
  '/about',
  '/safety',
  '/partners',
  '/careers',
  '/support',
  '/privacy',
  '/terms',
  '/app-permissions',
]);
import { PhoneOtpModal } from './components/PhoneOtpModal';
import { ProtectedRoute } from './components/ProtectedRoute';
import { LiveActivityPill } from './components/LiveActivityPill';
import { ThemeModeToggle } from './components/SharedUi';

function getInitialRoute(): string {
  if (typeof window === 'undefined') return '/';
  const params = new URLSearchParams(window.location.search);
  if (params.get('autostart') === '1' && window.location.pathname === '/') {
    return '/customer/home';
  }
  return window.location.pathname || '/';
}

export default function App() {
  const state = useMarketplaceStore();
  const auth = useAuth();
  const lang = state.language;
  const copy = t(lang);

  const [route, setRoute] = useState<string>(getInitialRoute);
  const [loginOpen, setLoginOpen] = useState(false);
  const [getAppOpen, setGetAppOpen] = useState(false);
  const [loginDefaultRole, setLoginDefaultRole] = useState<UserRole>('customer');
  const [returnTo, setReturnTo] = useState<string | null>(null);
  const [directRequestContext, setDirectRequestContext] = useState<{
    workerId?: string;
    trade?: TradeCategory;
  }>({});
  const [capturedVoice, setCapturedVoice] = useState<{
    dataUrl: string;
    base64: string;
    mimeType: string;
    durationSec: number;
  } | null>(null);

  const openLoginModal = (
    defaultRole: UserRole = 'customer',
    nextReturnTo?: string
  ) => {
    setLoginDefaultRole(defaultRole);
    setReturnTo(nextReturnTo ?? null);
    setLoginOpen(true);
  };

  // Adaptive Daylight Glass / Obsidian Glass Theme State
  const [themePreference, setThemePreference] = useState<ThemePreference>(
    loadThemePreference
  );
  const [systemPrefersDark, setSystemPrefersDark] = useState<boolean>(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return false;
    return window.matchMedia('(prefers-color-scheme: dark)').matches;
  });

  useEffect(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return;
    const mq = window.matchMedia('(prefers-color-scheme: dark)');
    const handler = (e: MediaQueryListEvent) => setSystemPrefersDark(e.matches);
    mq.addEventListener('change', handler);
    return () => mq.removeEventListener('change', handler);
  }, []);

  const resolvedTheme = useMemo(
    () => resolveThemeMode(themePreference, { systemPrefersDark }),
    [themePreference, systemPrefersDark]
  );

  useEffect(() => {
    applyResolvedThemeToDocument(resolvedTheme);
    saveThemePreference(themePreference);
  }, [resolvedTheme, themePreference]);

  const handleCycleTheme = () => {
    setThemePreference((prev) => cycleThemePreference(prev));
  };

  const [initialCustomerTrade, setInitialCustomerTrade] = useState<
    TradeCategory | 'all'
  >('all');

  const handleOpenLandingCustomer = (trade?: TradeCategory) => {
    setInitialCustomerTrade(trade ?? 'all');
    navigate('/customer/home');
  };

  const navigate = (nextPath: string) => {
    setRoute(nextPath);
    if (typeof window !== 'undefined' && window.location.pathname !== nextPath) {
      window.history.pushState({}, '', nextPath);
      window.scrollTo({ top: 0, behavior: 'smooth' });
    }
  };

  useEffect(() => {
    const onPopState = () => {
      setRoute(window.location.pathname || '/');
    };
    window.addEventListener('popstate', onPopState);
    return () => window.removeEventListener('popstate', onPopState);
  }, []);

  const routePolicy = useMemo(() => getRoutePolicy(route), [route]);
  const normalizedRoute = routePolicy.normalizedPath;
  const isFullBleedMapRoute = normalizedRoute === '/customer/home';

  const activeSection: 'home' | 'customer' | 'worker' | 'admin' =
    routePolicy.section === 'auth' ? 'home' : routePolicy.section;

  // Active job for global top Live Activity Pill (shown on non-map customer screens)
  const activeArrivingJob = useMemo(
    () =>
      state.jobs.find(
        (j) =>
          (j.status === 'arriving' || j.status === 'assigned') &&
          Boolean(j.assignedWorkerId)
      ),
    [state.jobs]
  );

  const activeArrivingWorker = activeArrivingJob?.assignedWorkerId
    ? state.workers.find((w) => w.id === activeArrivingJob.assignedWorkerId)
    : undefined;

  const activeAcceptedBid = activeArrivingJob?.acceptedBidId
    ? state.bids.find((b) => b.id === activeArrivingJob.acceptedBidId)
    : undefined;

  const handleVerifiedAuth = (verifiedRole: UserRole) => {
    if (returnTo) {
      const targetPolicy = getRoutePolicy(returnTo);
      const destination = targetPolicy.allowedRoles.includes(verifiedRole)
        ? targetPolicy.normalizedPath
        : getDefaultHomeForRole(verifiedRole);
      setReturnTo(null);
      navigate(destination);
      return;
    }
    if (verifiedRole === 'worker' || verifiedRole === 'admin') {
      navigate(getDefaultHomeForRole(verifiedRole));
      return;
    }
    if (normalizedRoute === '/' || normalizedRoute === '/login') {
      navigate(getDefaultHomeForRole(verifiedRole));
    }
  };

  useEffect(() => {
    if (auth.loading || !auth.user) return;
    if (
      auth.user.role === 'worker' &&
      (normalizedRoute === '/customer/home' || normalizedRoute === '/login')
    ) {
      navigate('/worker/dashboard');
    } else if (
      auth.user.role === 'admin' &&
      normalizedRoute === '/login'
    ) {
      navigate('/admin');
    }
  }, [auth.loading, auth.user, normalizedRoute]);

  const renderMainContent = () => {
    if (normalizedRoute === '/' || normalizedRoute === '') {
      return (
        <OnboardingLanding
          onSelectCustomer={handleOpenLandingCustomer}
          onSelectWorker={() => navigate('/worker/dashboard')}
          onNavigate={navigate}
          onOpenLogin={() => openLoginModal('customer')}
          onOpenGetApp={() => setGetAppOpen(true)}
          themePreference={themePreference}
          resolvedTheme={resolvedTheme}
          onCycleTheme={handleCycleTheme}
        />
      );
    }

    if (normalizedRoute === '/login') {
      return (
        <section className="max-w-lg mx-auto my-8 rounded-[32px] liquid-glass-strong p-8 text-center space-y-5">
          <p className="text-xs font-bold text-emerald-700 dark:text-emerald-400">
            UstadPlace Account Access
          </p>
          <h1 className="text-2xl font-extrabold text-zinc-950 dark:text-white">
            {auth.user
              ? `Signed in as ${auth.user.name}`
              : 'Sign in to your UstadPlace account'}
          </h1>
          <p className="text-sm text-zinc-600 dark:text-slate-300">
            {auth.user
              ? `Active role: ${auth.user.role.toUpperCase()}. Continue to your workspace or switch accounts.`
              : 'Choose +92 Phone OTP or Email & Password to access protected customer, technician, and admin routes.'}
          </p>
          <div className="flex flex-col sm:flex-row gap-3 justify-center">
            {auth.user ? (
              <button
                type="button"
                onClick={() => navigate(getDefaultHomeForRole(auth.user?.role))}
                className="min-h-[48px] px-6 rounded-2xl bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] font-extrabold text-sm cursor-pointer"
              >
                Continue to Workspace
              </button>
            ) : (
              <button
                type="button"
                onClick={() => openLoginModal('customer', '/customer/home')}
                className="min-h-[48px] px-6 rounded-2xl bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] font-extrabold text-sm cursor-pointer"
              >
                Open Sign In
              </button>
            )}
            <button
              type="button"
              onClick={() => openLoginModal(auth.user?.role ?? 'customer')}
              className="min-h-[48px] px-6 rounded-2xl bento-tile text-zinc-800 dark:text-slate-200 font-bold text-sm cursor-pointer"
            >
              {auth.user ? 'Manage Session / Sign Out' : 'Choose Role'}
            </button>
          </div>
        </section>
      );
    }

    if (normalizedRoute === '/customer/home') {
      return (
        <CustomerHome
          initialTrade={initialCustomerTrade}
          onNavigate={navigate}
          onStartDirectRequest={(workerId, trade) => {
            setDirectRequestContext({ workerId, trade });
            navigate('/customer/post-job');
          }}
          onOpenLogin={() => openLoginModal('customer')}
          themePreference={themePreference}
          resolvedTheme={resolvedTheme}
          onCycleTheme={handleCycleTheme}
          onVoiceQuickCaptured={(payload) => setCapturedVoice(payload)}
        />
      );
    }

    if (normalizedRoute === '/customer/post-job') {
      return (
        <ProtectedRoute
          policy={routePolicy}
          onOpenLogin={openLoginModal}
          onNavigate={navigate}
        >
          <PostJobComposer
            initialTrade={directRequestContext.trade ?? 'plumber'}
            directWorkerId={directRequestContext.workerId}
            initialVoiceCapture={capturedVoice ?? undefined}
            onBack={() => {
              setDirectRequestContext({});
              setCapturedVoice(null);
              navigate('/customer/home');
            }}
            onJobCreated={(jobId) => {
              setDirectRequestContext({});
              setCapturedVoice(null);
              navigate(`/customer/bids/${jobId}`);
            }}
          />
        </ProtectedRoute>
      );
    }

    if (normalizedRoute.startsWith('/customer/bids/')) {
      const jobId = normalizedRoute.replace('/customer/bids/', '').split('/')[0];
      return (
        <ProtectedRoute
          policy={routePolicy}
          onOpenLogin={openLoginModal}
          onNavigate={navigate}
        >
          <LiveBiddingRoom
            jobId={jobId}
            onBack={() => navigate('/customer/home')}
            onAccepted={(acceptedJobId) =>
              navigate(`/customer/active/${acceptedJobId}`)
            }
          />
        </ProtectedRoute>
      );
    }

    if (normalizedRoute.startsWith('/customer/active/')) {
      const jobId = normalizedRoute.replace('/customer/active/', '').split('/')[0];
      return (
        <ProtectedRoute
          policy={routePolicy}
          onOpenLogin={openLoginModal}
          onNavigate={navigate}
        >
          <ActiveJobView
            jobId={jobId}
            theme={resolvedTheme}
            onBack={() => navigate('/customer/home')}
          />
        </ProtectedRoute>
      );
    }

    if (
      normalizedRoute === '/worker/dashboard' ||
      normalizedRoute === '/worker/bid'
    ) {
      const firstOpenJob = state.jobs.find((j) => j.status === 'open');
      return (
        <ProtectedRoute
          policy={routePolicy}
          onOpenLogin={openLoginModal}
          onNavigate={navigate}
        >
          <WorkerDashboard
            initialBidJobId={
              normalizedRoute === '/worker/bid' ? firstOpenJob?.id ?? null : null
            }
            onNavigate={navigate}
          />
        </ProtectedRoute>
      );
    }

    if (normalizedRoute === '/worker/active') {
      return (
        <ProtectedRoute
          policy={routePolicy}
          onOpenLogin={openLoginModal}
          onNavigate={navigate}
        >
          <WorkerActiveJob onBack={() => navigate('/worker/dashboard')} />
        </ProtectedRoute>
      );
    }

    if (normalizedRoute === '/worker/wallet') {
      return (
        <ProtectedRoute
          policy={routePolicy}
          onOpenLogin={openLoginModal}
          onNavigate={navigate}
        >
          <WorkerPassWallet onBack={() => navigate('/worker/dashboard')} />
        </ProtectedRoute>
      );
    }

    if (normalizedRoute === '/worker/kyc') {
      return (
        <ProtectedRoute
          policy={routePolicy}
          onOpenLogin={openLoginModal}
          onNavigate={navigate}
        >
          <WorkerKycOnboarding
            onBack={() => navigate('/worker/dashboard')}
            onGoToAdmin={() => navigate('/admin')}
          />
        </ProtectedRoute>
      );
    }

    if (normalizedRoute === '/admin') {
      return (
        <ProtectedRoute
          policy={routePolicy}
          onOpenLogin={openLoginModal}
          onNavigate={navigate}
        >
          <AdminPortal onNavigate={navigate} />
        </ProtectedRoute>
      );
    }

    if (FOOTER_PAGE_SLUGS.has(normalizedRoute)) {
      return (
        <FooterInfoPage
          slug={normalizedRoute as FooterPageSlug}
          onNavigate={navigate}
          onOpenGetApp={() => setGetAppOpen(true)}
        />
      );
    }

    return (
      <OnboardingLanding
        onSelectCustomer={handleOpenLandingCustomer}
        onSelectWorker={() => navigate('/worker/dashboard')}
        onNavigate={navigate}
        onOpenLogin={() => openLoginModal('customer')}
        onOpenGetApp={() => setGetAppOpen(true)}
        themePreference={themePreference}
        resolvedTheme={resolvedTheme}
        onCycleTheme={handleCycleTheme}
      />
    );
  };

  // Full-bleed Standalone Shells (/ landing editorial & /customer/home spatial radar)
  const isStandaloneShell =
    isFullBleedMapRoute || normalizedRoute === '/' || normalizedRoute === '';

  if (isStandaloneShell) {
    return (
      <div
        dir={lang === 'ur' ? 'rtl' : 'ltr'}
        className="min-h-[100dvh] bg-[#F3F4F6] dark:bg-[#09090B] text-zinc-950 dark:text-slate-100"
      >
        <main>
          <Suspense
            fallback={
              <div className="min-h-[100dvh] flex items-center justify-center text-sm font-semibold text-zinc-500">
                Loading UstadPlace...
              </div>
            }
          >
            {renderMainContent()}
          </Suspense>
        </main>
        <Toaster
          position="top-center"
          richColors
          theme={resolvedTheme === 'obsidian' ? 'dark' : 'light'}
        />
        <PhoneOtpModal
          isOpen={loginOpen}
          defaultRole={loginDefaultRole}
          onClose={() => setLoginOpen(false)}
          onVerified={handleVerifiedAuth}
        />
        <Suspense fallback={null}>
          <GetAppModal isOpen={getAppOpen} onClose={() => setGetAppOpen(false)} />
        </Suspense>
      </div>
    );
  }

  return (
    <div
      dir={lang === 'ur' ? 'rtl' : 'ltr'}
      className="min-h-screen bg-[#F3F4F6] dark:bg-[#090D16] text-zinc-950 dark:text-slate-100 flex flex-col transition-colors"
    >
      {/* Floating Spatial Liquid Glass Top Bar */}
      <header className="sticky top-0 z-50 pt-safe px-3 sm:px-5 pt-2.5">
        <div className="max-w-7xl mx-auto liquid-glass-strong rounded-full h-14 sm:h-16 px-3.5 sm:px-5 flex items-center justify-between gap-3 sm:gap-6">
          {/* Zone 1: Single-line brand wordmark */}
          <button
            type="button"
            onClick={() => navigate('/')}
            className="text-base sm:text-lg font-extrabold tracking-tight text-zinc-950 dark:text-white hover:text-emerald-600 dark:hover:text-emerald-400 transition-colors whitespace-nowrap shrink-0 cursor-pointer"
          >
            {lang === 'ur' ? 'استاد پلیس' : 'UstadPlace'}
          </button>

          {/* Zone 2: Role-Scoped Navigation Links */}
          <nav
            aria-label="Primary Role Navigation"
            className="hidden md:flex items-center gap-1 p-1 rounded-full bg-zinc-900/5 dark:bg-white/5"
          >
            {(!auth.user || auth.user.role === 'customer') && (
              <button
                type="button"
                onClick={() => navigate('/customer/home')}
                className={`min-h-[38px] px-4 rounded-full text-xs sm:text-sm font-semibold transition-all whitespace-nowrap shrink-0 cursor-pointer ${
                  activeSection === 'customer'
                    ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] shadow-sm'
                    : 'text-zinc-600 dark:text-slate-400 hover:text-zinc-950 dark:hover:text-white'
                }`}
              >
                {copy.navCustomer}
              </button>
            )}

            {(!auth.user || auth.user.role === 'worker') && (
              <button
                type="button"
                onClick={() => navigate('/worker/dashboard')}
                className={`min-h-[38px] px-4 rounded-full text-xs sm:text-sm font-semibold transition-all whitespace-nowrap shrink-0 cursor-pointer ${
                  activeSection === 'worker'
                    ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] shadow-sm'
                    : 'text-zinc-600 dark:text-slate-400 hover:text-zinc-950 dark:hover:text-white'
                }`}
              >
                {copy.navWorker}
              </button>
            )}

            {auth.user?.role === 'admin' && (
              <button
                type="button"
                onClick={() => navigate('/admin')}
                className={`min-h-[38px] px-4 rounded-full text-xs sm:text-sm font-semibold transition-all whitespace-nowrap shrink-0 cursor-pointer ${
                  activeSection === 'admin'
                    ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] shadow-sm'
                    : 'text-zinc-600 dark:text-slate-400 hover:text-zinc-950 dark:hover:text-white'
                }`}
              >
                {copy.navAdmin}
              </button>
            )}
          </nav>

          {/* Zone 3: Adaptive Theme + Bilingual EN/UR Toggle + Get App + Account */}
          <div className="flex items-center gap-2 shrink-0">
            <button
              type="button"
              onClick={() => setGetAppOpen(true)}
              className="hidden sm:inline-flex min-h-[40px] px-3.5 py-1.5 rounded-full bg-rose-600 hover:bg-rose-500 text-white text-xs font-extrabold items-center gap-1.5 whitespace-nowrap shrink-0 cursor-pointer shadow-sm transition-all"
            >
              <Download className="w-3.5 h-3.5" />
              <span>{lang === 'ur' ? 'ایپ' : 'Get App'}</span>
            </button>

            <ThemeModeToggle
              preference={themePreference}
              resolved={resolvedTheme}
              onCycle={handleCycleTheme}
            />

            <button
              type="button"
              aria-label={
                lang === 'en' ? 'Switch language to Urdu' : 'Switch language to English'
              }
              onClick={() => marketplaceStore.toggleLanguage()}
              className="min-h-[40px] px-3 py-1.5 rounded-full liquid-glass hover:scale-[1.02] active:scale-[0.97] text-xs font-bold text-zinc-900 dark:text-slate-100 inline-flex items-center gap-1.5 whitespace-nowrap shrink-0 cursor-pointer transition-all"
            >
              <Globe className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
              <span>{lang === 'en' ? 'اردو' : 'English'}</span>
            </button>

            <button
              type="button"
              onClick={() => openLoginModal(auth.user?.role ?? 'customer')}
              className="min-h-[40px] px-3.5 py-1.5 rounded-full bg-[#09090B] hover:bg-zinc-800 dark:bg-emerald-500 dark:hover:bg-emerald-400 text-white dark:text-[#05140E] text-xs font-bold inline-flex items-center gap-1.5 whitespace-nowrap shrink-0 cursor-pointer transition-all"
            >
              {auth.user ? (
                <User className="w-3.5 h-3.5 shrink-0" />
              ) : (
                <Smartphone className="w-3.5 h-3.5 shrink-0" />
              )}
              <span className="max-w-[150px] truncate hidden sm:inline">
                {auth.user
                  ? resolveAccountDisplayName(
                      auth.user,
                      state.workers,
                      state.kycApplications
                    )
                  : copy.signIn}
              </span>
            </button>
          </div>
        </div>
      </header>

      {/* Global Top Live Activity Pill on Customer Sub-screens */}
      <AnimatePresence>
        {activeArrivingJob &&
          activeArrivingWorker &&
          (activeSection === 'customer' || activeSection === 'home') && (
            <div className="px-3 sm:px-5 pt-3 flex justify-center">
              <LiveActivityPill
                job={activeArrivingJob}
                worker={activeArrivingWorker}
                acceptedBid={activeAcceptedBid}
                lang={lang}
                onOpenActiveJob={(id) => navigate(`/customer/active/${id}`)}
              />
            </div>
          )}
      </AnimatePresence>

      {/* Main Content Container */}
      <main className="flex-1 max-w-7xl w-full mx-auto px-4 sm:px-6 py-6 main-pb-safe">
        <Suspense
          fallback={
            <div className="max-w-4xl mx-auto my-8 rounded-[32px] liquid-glass-strong p-8 text-sm font-semibold text-zinc-500">
              Loading workspace...
            </div>
          }
        >
          {renderMainContent()}
        </Suspense>
      </main>

      {/* Quiet Desktop Footer */}
      <footer className="hidden md:block border-t border-zinc-900/8 dark:border-white/8 py-5 px-6 text-xs text-zinc-500 dark:text-slate-500">
        <div className="max-w-7xl mx-auto flex items-center justify-between gap-4">
          <span>
            UstadPlace (استاد پلیس) · CNIC-Verified Technicians · 0% Worker
            Commission
          </span>
          <span>Serving Households Across Pakistan</span>
        </div>
      </footer>

      {/* Mobile Floating Liquid Glass Bottom Tab Bar (hidden on worker routes to keep Yango bottom-left switch unobstructed) */}
      {activeSection !== 'worker' && (
      <div className="md:hidden fixed bottom-0 inset-x-0 z-50 pb-safe px-3 pb-2.5 pointer-events-none">
        <nav
          aria-label="Mobile Navigation"
          className={`pointer-events-auto liquid-glass-strong rounded-full grid px-1.5 py-1.5 ${
            auth.user?.role === 'admin'
              ? 'grid-cols-1'
              : auth.user?.role === 'customer'
              ? 'grid-cols-2'
              : 'grid-cols-3'
          }`}
        >
          {(!auth.user || auth.user.role === 'customer') && (
            <>
              <button
                type="button"
                onClick={() => navigate('/customer/home')}
                className={`min-h-[48px] rounded-full flex flex-col items-center justify-center gap-0.5 text-[10px] font-bold cursor-pointer transition-colors ${
                  activeSection === 'customer' && normalizedRoute !== '/customer/post-job'
                    ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E]'
                    : 'text-zinc-600 dark:text-slate-400'
                }`}
              >
                <MapPin className="w-4 h-4" />
                <span>{copy.navCustomer}</span>
              </button>

              <button
                type="button"
                onClick={() => navigate('/customer/post-job')}
                className={`min-h-[48px] rounded-full flex flex-col items-center justify-center gap-0.5 text-[10px] font-bold cursor-pointer transition-colors ${
                  normalizedRoute === '/customer/post-job'
                    ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E]'
                    : 'text-zinc-600 dark:text-slate-400'
                }`}
              >
                <PlusCircle className="w-4 h-4" />
                <span>{lang === 'ur' ? 'پوسٹ' : 'Post Job'}</span>
              </button>
            </>
          )}

          {!auth.user && (
            <button
              type="button"
              onClick={() => navigate('/worker/dashboard')}
              className="min-h-[48px] rounded-full flex flex-col items-center justify-center gap-0.5 text-[10px] font-bold cursor-pointer transition-colors text-zinc-600 dark:text-slate-400"
            >
              <Wrench className="w-4 h-4" />
              <span>{copy.navWorker}</span>
            </button>
          )}

          {auth.user?.role === 'admin' && (
            <button
              type="button"
              onClick={() => navigate('/admin')}
              className={`min-h-[48px] rounded-full flex items-center justify-center gap-2 text-xs font-extrabold cursor-pointer transition-colors ${
                activeSection === 'admin'
                  ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E]'
                  : 'text-zinc-600 dark:text-slate-400'
              }`}
            >
              <ShieldCheck className="w-4 h-4" />
              <span>{copy.navAdmin}</span>
            </button>
          )}
        </nav>
      </div>
      )}

      {/* Auth, Toasts & Install App Modals */}
      <Toaster
        position="top-center"
        richColors
        theme={resolvedTheme === 'obsidian' ? 'dark' : 'light'}
      />
      <PhoneOtpModal
        isOpen={loginOpen}
        defaultRole={loginDefaultRole}
        onClose={() => setLoginOpen(false)}
        onVerified={handleVerifiedAuth}
      />
      <Suspense fallback={null}>
        <GetAppModal isOpen={getAppOpen} onClose={() => setGetAppOpen(false)} />
      </Suspense>
    </div>
  );
}
