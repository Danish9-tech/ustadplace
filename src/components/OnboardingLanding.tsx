import React, { useEffect, useState } from 'react';
import { AnimatePresence, motion } from 'motion/react';
import QRCode from 'qrcode';
import {
  ArrowRight,
  BadgeCheck,
  CheckCircle2,
  ChevronDown,
  Clock,
  Globe,
  HardHat,
  Layers,
  MapPin,
  Menu,
  Mic,
  Navigation,
  Phone,
  Radar,
  ShieldCheck,
  Smartphone,
  Sparkles,
  Star,
  User,
  Wallet,
  Wrench,
  X,
} from 'lucide-react';
import { useAuth } from '../lib/auth';
import { formatPkr, resolveAccountDisplayName } from '../lib/domain';
import { TRADE_LIST } from '../lib/i18n';
import { marketplaceStore, useMarketplaceStore } from '../lib/store';
import type { ResolvedTheme, ThemePreference } from '../lib/theme';
import type { Language, TradeCategory } from '../types';
import { ThemeModeToggle, TradeIcon } from './SharedUi';

interface OnboardingLandingProps {
  onSelectCustomer: (trade?: TradeCategory) => void;
  onSelectWorker: () => void;
  onNavigate: (path: string) => void;
  onOpenLogin: () => void;
  onOpenGetApp: () => void;
  themePreference?: ThemePreference;
  resolvedTheme?: ResolvedTheme;
  onCycleTheme?: () => void;
}

interface FaqItem {
  id: string;
  questionEn: string;
  questionUr: string;
  answerEn: string;
  answerUr: string;
}

const TRADE_TAGS: Record<TradeCategory, { en: string; ur: string }> = {
  plumber: { en: 'Pipes · Motors · Geysers', ur: 'پائپ · موٹر · گیزر' },
  sanitary: { en: 'Fixtures · Drains · Tiles', ur: 'سینیٹری · ڈرین · ٹائل' },
  carpenter: { en: 'Doors · Cabinets · Locks', ur: 'دروازے · کیبنٹ · تالے' },
  electrician: { en: 'UPS · Breakers · Wiring', ur: 'یو پی ایس · بریکر · وائرنگ' },
  ac_tech: { en: 'Split · Inverter · Gas', ur: 'سپلیٹ · انورٹر · گیس' },
  painter: { en: 'Interior · Exterior · Polish', ur: 'پینٹ · پالش · واٹر پروفنگ' },
};

const HOW_IT_WORKS_STEPS = [
  {
    id: 'step-voice',
    num: '01',
    titleEn: 'Speak in Urdu or Pick a Trade',
    titleUr: 'اردو میں بولیں یا کام منتخب کریں',
    descEn:
      'Hold the Voice Orb for 15 seconds in Urdu, Roman Urdu, or English — or attach a quick photo. AI structures the problem and estimates fair market PKR rates.',
    descUr:
      'صرف 15 سیکنڈ میں اردو یا رومن اردو میں مسئلہ بتائیں یا تصویر لگائیں — نظام خودکار خلاصہ اور مناسب PKR ریٹ تیار کرتا ہے۔',
    icon: Mic,
  },
  {
    id: 'step-bids',
    num: '02',
    titleEn: 'Compare Live PKR Bids',
    titleUr: 'لائیو PKR بولیاں دیکھیں',
    descEn:
      'Verified nearby technicians review your request and send transparent price quotes with arrival ETAs, ratings, and completed job counts.',
    descUr:
      'قریبی تصدیق شدہ استاد آپ کی درخواست دیکھ کر صاف ریٹ، پہنچنے کا وقت اور تجربہ بھیجتے ہیں۔',
    icon: Layers,
  },
  {
    id: 'step-track',
    num: '03',
    titleEn: 'Track Arrival & Family Safety Card',
    titleUr: 'لائیو آمد اور فیملی سیفٹی کارڈ',
    descEn:
      'Accept the best offer with 1 tap. Share the technician’s verified CNIC profile and live ETA card with your family on WhatsApp.',
    descUr:
      'ایک کلک میں بولی منظور کریں اور استاد کی تصدیق شدہ تفصیلات فیملی کو واٹس ایپ پر شیئر کریں۔',
    icon: ShieldCheck,
  },
  {
    id: 'step-cash',
    num: '04',
    titleEn: 'Pay Direct Cash — Zero Extra Fees',
    titleUr: 'کام کے بعد براہِ راست نقد ادائیگی',
    descEn:
      'Inspect the completed work, pay the agreed cash amount directly to the technician (0% cut), and submit an authentic review.',
    descUr:
      'تسلی بخش کام کے بعد طے شدہ رقم براہِ راست استاد کو نقد ادا کریں اور ریٹنگ دیں۔',
    icon: Wallet,
  },
];

const VOICE_DEMO_SCENARIOS: Array<{
  id: TradeCategory;
  labelEn: string;
  quoteUr: string;
  aiRate: string;
  bids: Array<{ name: string; eta: string; rating: string; pkr: number }>;
}> = [
  {
    id: 'plumber',
    labelEn: 'Plumber',
    quoteUr: 'کچن کے سنک کے نیچے پائپ سے پانی لیک ہو رہا ہے، فوری پلمبر چاہیے',
    aiRate: 'Rs. 1,100 – Rs. 1,600',
    bids: [
      { name: 'Tariq Mahmood', eta: '12 min', rating: '4.9', pkr: 1200 },
      { name: 'Saleem Raza', eta: '17 min', rating: '4.8', pkr: 1400 },
    ],
  },
  {
    id: 'electrician',
    labelEn: 'Electrician',
    quoteUr: 'لوڈشیڈنگ کے بعد UPS کا مین بریکر بار بار ٹرپ ہو رہا ہے',
    aiRate: 'Rs. 900 – Rs. 1,500',
    bids: [
      { name: 'Kamran Qureshi', eta: '10 min', rating: '4.9', pkr: 1000 },
      { name: 'Imran Siddiqui', eta: '15 min', rating: '4.8', pkr: 1250 },
    ],
  },
  {
    id: 'ac_tech',
    labelEn: 'AC Tech',
    quoteUr: 'ڈیڑھ ٹن انورٹر اے سی کولنگ کم کر رہا ہے، ماسٹر سروس کروانی ہے',
    aiRate: 'Rs. 1,800 – Rs. 2,500',
    bids: [
      { name: 'Waseem Akhtar', eta: '14 min', rating: '5.0', pkr: 2000 },
      { name: 'Zeeshan Baig', eta: '19 min', rating: '4.8', pkr: 2200 },
    ],
  },
];

const PAKISTAN_ROLLOUT_PHASES = [
  {
    phase: 'Phase 01',
    statusEn: 'Live Pilot Active',
    statusUr: 'پائلٹ سروس فعال',
    badgeClass:
      'bg-emerald-500/15 text-emerald-700 dark:text-emerald-300 border-emerald-500/35',
    titleEn: 'First Neighborhood Launch Zones',
    titleUr: 'ابتدائی رہائشی بلاکس',
    cities: ['Phase 1 Local Blocks (Active)'],
    descEn:
      'Testing 12–20 min dispatch, CNIC onboarding, and zero-commission payouts in focused launch blocks first.',
    descUr:
      'تیز ترین رسائی، شناختی کارڈ تصدیق اور زیرو کمیشن سسٹم کو مضبوط بنانے کے لیے منتخب رہائشی بلاکس سے آغاز۔',
  },
  {
    phase: 'Phase 02',
    statusEn: 'Expanding Next',
    statusUr: 'اگلے مرحلے میں توسیع',
    badgeClass:
      'bg-amber-500/15 text-amber-700 dark:text-amber-300 border-amber-500/35',
    titleEn: 'Surrounding Metro Clusters',
    titleUr: 'ملحقہ شہری زونز',
    cities: ['Adjacent Residential Sectors', 'Verified Trade Teams'],
    descEn:
      'Gradually onboarding verified neighborhood technician clusters block-by-block while maintaining fast arrival ETAs.',
    descUr:
      'تیز آمد کو برقرار رکھتے ہوئے ملحقہ رہائشی علاقوں میں بتدریج تصدیق شدہ کاریگروں کا نیٹ ورک شامل کرنا۔',
  },
  {
    phase: 'Phase 03',
    statusEn: 'Nationwide Network',
    statusUr: 'ملک گیر نیٹ ورک',
    badgeClass:
      'bg-sky-500/15 text-sky-700 dark:text-sky-300 border-sky-500/35',
    titleEn: 'All Across Pakistan',
    titleUr: 'پورے پاکستان میں',
    cities: ['National Rollout', 'Zero-Commission Network'],
    descEn:
      'Scaling trusted home maintenance and zero-commission dignity for craftsmen throughout Pakistan.',
    descUr:
      'پورے پاکستان میں قابلِ اعتماد گھریلو مرمت اور کاریگروں کے لیے باعزت زیرو کمیشن روزگار کا ملک گیر پھیلاؤ۔',
  },
];

const FAQ_ITEMS: FaqItem[] = [
  {
    id: 'faq-fee',
    questionEn: 'Does UstadPlace charge homeowners any booking fee?',
    questionUr: 'کیا کسٹمر سے کوئی بکنگ فیس لی جاتی ہے؟',
    answerEn:
      'Rs. 0 fee for customers. You compare transparent PKR bids from nearby verified technicians, review their ratings, and pay exact cash after repair.',
    answerUr:
      'کسٹمرز کے لیے سروس بالکل مفت ہے۔ آپ قریبی استادوں کی بولیاں دیکھ کر انتخاب کریں اور کام مکمل ہونے پر نقد ادائیگی کریں۔',
  },
  {
    id: 'faq-rollout',
    questionEn: 'How is UstadPlace expanding across Pakistan?',
    questionUr: 'استاد پلیس پورے پاکستان میں کیسے پھیل رہا ہے؟',
    answerEn:
      'UstadPlace launches in compact pilot neighborhoods first to guarantee fast 15-minute arrivals and strictly verified technicians, then gradually expands block-by-block across Pakistan.',
    answerUr:
      'استاد پلیس تیز رفتار آمد اور مکمل تصدیق کو یقینی بنانے کے لیے پہلے چھوٹے رہائشی بلاکس سے شروع ہوتا ہے اور بتدریج پورے پاکستان میں پھیل رہا ہے۔',
  },
  {
    id: 'faq-safety',
    questionEn: 'How are technicians verified before appearing on the radar?',
    questionUr: 'استاد کی تصدیق کیسے کی جاتی ہے؟',
    answerEn:
      'Every technician submits their NADRA CNIC front/back and live selfie for verification before joining the radar. Active jobs also provide a 1-tap WhatsApp Family Safety Card.',
    answerUr:
      'ہر کاریگر کا نادرا شناختی کارڈ اور لائیو سیلفی چیک کی جاتی ہے۔ تصدیق کے بعد ہی وہ نقشے پر آتا ہے، اور لائیو کام پر فیملی سیفٹی کارڈ شیئر کیا جا سکتا ہے۔',
  },
  {
    id: 'faq-voice',
    questionEn: 'Do I have to type in English to request a repair?',
    questionUr: 'کیا کام پوسٹ کرنے کے لیے انگریزی لکھنا ضروری ہے؟',
    answerEn:
      'No. Hold the Emerald Voice Orb on the live radar to explain your issue in Urdu or Roman Urdu — AI summarizes the job, estimates fair PKR rates, and notifies nearby technicians.',
    answerUr:
      'ہرگز نہیں۔ بس مائیک بٹن دبا کر اردو میں مسئلہ بتائیں — سسٹم خودکار خلاصہ اور مناسب ریٹ تیار کر کے قریبی استادوں کو بھیج دیتا ہے۔',
  },
  {
    id: 'faq-ustad',
    questionEn: 'How do Ustads keep 100% of their cash earnings?',
    questionUr: 'استاد اپنی کمائی کا 100 فیصد خود کیسے رکھتے ہیں؟',
    answerEn:
      'Unlike platforms that take 20%–30% per job, UstadPlace charges zero commission. Technicians start with a free 30-day trial pass and keep 100% of every customer payment.',
    answerUr:
      'کمیشن لینے والی ایپس کے برعکس استاد پلیس فی کام کوئی کمیشن نہیں لیتا۔ کاریگر 30 دن فری ٹرائل کے ساتھ 100% کمائی خود رکھتے ہیں۔',
  },
  {
    id: 'faq-join',
    questionEn: 'Can skilled technicians outside pilot blocks register early?',
    questionUr: 'کیا دوسرے شہروں کے استاد ابھی سے رجسٹریشن کروا سکتے ہیں؟',
    answerEn:
      'Yes! Skilled electricians, plumbers, AC mechanics, carpenters, sanitary workers, and painters anywhere in Pakistan can submit their CNIC profile today to be priority-activated when their neighborhood launches.',
    answerUr:
      'جی ہاں! پورے پاکستان سے ماہر کاریگر ابھی سے اپنا پروفائل اور شناختی کارڈ جمع کروا سکتے ہیں تاکہ ان کے علاقے میں لانچ ہوتے ہی انہیں ترجیح دی جائے۔',
  },
];

export function OnboardingLanding({
  onSelectCustomer,
  onSelectWorker,
  onNavigate,
  onOpenLogin,
  onOpenGetApp,
  themePreference,
  resolvedTheme,
  onCycleTheme,
}: OnboardingLandingProps) {
  const state = useMarketplaceStore();
  const auth = useAuth();
  const lang: Language = state.language;

  const [menuOpen, setMenuOpen] = useState(false);
  const [openFaqId, setOpenFaqId] = useState<string | null>('faq-fee');
  const [activeStepIdx, setActiveStepIdx] = useState<number>(0);
  const [demoScenarioId, setDemoScenarioId] = useState<TradeCategory>('plumber');
  const [qrDataUrl, setQrDataUrl] = useState<string>('');

  const onlineWorkers = state.workers.filter(
    (w) => w.isOnline && !w.isSuspended && w.kycStatus === 'verified'
  );
  const activeScenario =
    VOICE_DEMO_SCENARIOS.find((s) => s.id === demoScenarioId) ??
    VOICE_DEMO_SCENARIOS[0];

  useEffect(() => {
    let active = true;
    const targetUrl =
      typeof window !== 'undefined'
        ? `${window.location.origin}/customer/home`
        : 'https://ustadplace.pk/customer/home';
    QRCode.toDataURL(targetUrl, {
      width: 240,
      margin: 1,
      color: { dark: '#09090B', light: '#FFFFFF' },
    })
      .then((url) => {
        if (active) setQrDataUrl(url);
      })
      .catch(() => {});
    return () => {
      active = false;
    };
  }, []);

  useEffect(() => {
    if (!menuOpen) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setMenuOpen(false);
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [menuOpen]);

  const scrollToSection = (sectionId: string) => {
    setMenuOpen(false);
    const el = document.getElementById(sectionId);
    if (el) {
      el.scrollIntoView({ behavior: 'smooth', block: 'start' });
    }
  };

  return (
    <div className="min-h-[100dvh] w-full bg-[#F8FAFC] dark:bg-[#09090B] text-zinc-950 dark:text-slate-100 overflow-x-clip">
      {/* 1. Minimalist 3-Element Top Header: Logo | Get the App + Hamburger */}
      <header className="sticky top-0 z-50 w-full pt-safe bg-[#09090B]/90 backdrop-blur-2xl border-b border-white/10 text-white">
        <div className="w-full max-w-[1440px] mx-auto px-4 sm:px-8 h-16 sm:h-[72px] flex items-center justify-between gap-4">
          <button
            type="button"
            onClick={() => window.scrollTo({ top: 0, behavior: 'smooth' })}
            className="inline-flex items-center gap-2.5 text-left cursor-pointer focus:outline-none"
          >
            <span className="w-9 h-9 rounded-2xl bg-gradient-to-br from-[#10B981] to-[#059669] flex items-center justify-center shadow-lg shadow-emerald-500/25 shrink-0">
              <Radar className="w-5 h-5 text-[#05140E]" />
            </span>
            <span className="flex items-baseline gap-2">
              <span className="text-lg sm:text-xl font-extrabold tracking-tight text-white">
                UstadPlace
              </span>
              <span className="font-urdu text-sm sm:text-base font-bold text-emerald-400">
                استاد پلیس
              </span>
            </span>
          </button>

          <div className="flex items-center gap-2.5 sm:gap-3 shrink-0">
            <button
              type="button"
              onClick={onOpenGetApp}
              className="min-h-[42px] px-4 sm:px-5 rounded-full bg-white hover:bg-emerald-50 text-[#09090B] text-xs sm:text-sm font-extrabold tracking-tight shadow-md transition-all active:scale-[0.97] cursor-pointer whitespace-nowrap"
            >
              {lang === 'ur' ? 'ایپ ڈاؤن لوڈ' : 'Get the App'}
            </button>

            <button
              type="button"
              onClick={() => setMenuOpen(true)}
              aria-label={
                lang === 'ur' ? 'مین مینو کھولیں' : 'Open navigation menu'
              }
              aria-expanded={menuOpen}
              className="min-h-[42px] min-w-[42px] px-2.5 rounded-full bg-white/10 hover:bg-white/20 border border-white/15 text-white inline-flex items-center justify-center transition-colors cursor-pointer"
            >
              <Menu className="w-5 h-5" />
            </button>
          </div>
        </div>
      </header>

      {/* Clean Modern Slide-Over Navigation Drawer (Essential Website Links Only — Zero Admin / Block Clutter) */}
      <AnimatePresence>
        {menuOpen && (
          <div className="fixed inset-0 z-[700] flex justify-end">
            <motion.div
              initial={{ opacity: 0 }}
              animate={{ opacity: 1 }}
              exit={{ opacity: 0 }}
              onClick={() => setMenuOpen(false)}
              className="fixed inset-0 bg-black/65 backdrop-blur-sm"
            />
            <motion.nav
              initial={{ x: '100%' }}
              animate={{ x: 0 }}
              exit={{ x: '100%' }}
              transition={{ type: 'spring', stiffness: 360, damping: 34 }}
              role="dialog"
              aria-modal="true"
              aria-label="Website Navigation"
              className="relative z-10 w-full max-w-md h-full bg-[#09090B] text-white border-l border-white/10 flex flex-col justify-between overflow-y-auto pt-safe pb-safe"
            >
              <div className="p-6 space-y-7">
                {/* Drawer Header */}
                <div className="flex items-center justify-between border-b border-white/10 pb-5">
                  <div className="flex items-center gap-2.5">
                    <span className="w-9 h-9 rounded-2xl bg-emerald-500 text-[#05140E] flex items-center justify-center">
                      <Radar className="w-5 h-5" />
                    </span>
                    <div>
                      <p className="text-base font-extrabold">UstadPlace</p>
                      <p className="text-xs text-emerald-400 font-semibold">
                        {lang === 'ur'
                          ? 'پاکستان ہوم سروسز نیٹ ورک'
                          : 'Pakistan Home Services Network'}
                      </p>
                    </div>
                  </div>
                  <button
                    type="button"
                    onClick={() => setMenuOpen(false)}
                    aria-label="Close menu"
                    className="min-h-[42px] min-w-[42px] rounded-full bg-white/10 hover:bg-white/20 flex items-center justify-center cursor-pointer"
                  >
                    <X className="w-5 h-5" />
                  </button>
                </div>

                {/* Primary Actions */}
                <div className="space-y-2.5">
                  <button
                    type="button"
                    onClick={() => {
                      setMenuOpen(false);
                      onSelectCustomer();
                    }}
                    className="w-full p-4 rounded-2xl bg-gradient-to-r from-[#059669] to-[#10B981] text-[#05140E] flex items-center justify-between gap-3 text-left font-extrabold cursor-pointer"
                  >
                    <span className="flex items-center gap-3">
                      <Radar className="w-5 h-5" />
                      <span>
                        <span className="block text-sm">
                          {lang === 'ur' ? 'لائیو ریڈار میپ' : 'Open Live Service Radar'}
                        </span>
                        <span className="block text-xs font-semibold opacity-80">
                          {onlineWorkers.length}{' '}
                          {lang === 'ur' ? 'تصدیق شدہ استاد آن لائن' : 'verified Ustads nearby'}
                        </span>
                      </span>
                    </span>
                    <ArrowRight className="w-4 h-4" />
                  </button>

                  <button
                    type="button"
                    onClick={() => {
                      setMenuOpen(false);
                      onSelectWorker();
                    }}
                    className="w-full p-4 rounded-2xl bg-white/5 hover:bg-white/10 border border-white/10 flex items-center justify-between gap-3 text-left transition-colors cursor-pointer"
                  >
                    <span className="flex items-center gap-3">
                      <HardHat className="w-5 h-5 text-emerald-400" />
                      <span>
                        <span className="block text-sm font-extrabold">
                          {lang === 'ur' ? 'استاد بنیں (0% کمیشن)' : 'Become a Verified Ustad'}
                        </span>
                        <span className="block text-xs text-slate-400">
                          {lang === 'ur' ? '100% کمائی خود رکھیں' : 'Keep 100% cash earnings'}
                        </span>
                      </span>
                    </span>
                    <ArrowRight className="w-4 h-4 text-slate-400" />
                  </button>
                </div>

                {/* Standard Website Section Links */}
                <div className="space-y-1">
                  <p className="text-[11px] font-bold uppercase tracking-widest text-slate-400 px-2 pb-1">
                    {lang === 'ur' ? 'معلومات' : 'Explore Platform'}
                  </p>
                  {[
                    {
                      id: 'services',
                      en: 'Repair Services & Trades',
                      ur: 'سروسز اور کیٹیگریز',
                    },
                    {
                      id: 'how-it-works',
                      en: 'How UstadPlace Works',
                      ur: 'یہ ایپ کیسے کام کرتی ہے',
                    },
                    {
                      id: 'safety',
                      en: 'Safety & CNIC Verification',
                      ur: 'حفاظت اور شناختی تصدیق',
                    },
                    {
                      id: 'pakistan-rollout',
                      en: 'Expansion Across Pakistan',
                      ur: 'پاکستان بھر میں توسیع',
                    },
                    { id: 'faq', en: 'Help & FAQ', ur: 'اکثر پوچھے گئے سوالات' },
                  ].map((item) => (
                    <button
                      key={item.id}
                      type="button"
                      onClick={() => scrollToSection(item.id)}
                      className="w-full px-3 py-2.5 rounded-xl hover:bg-white/8 flex items-center justify-between text-sm font-semibold text-slate-200 transition-colors cursor-pointer"
                    >
                      <span>{lang === 'ur' ? item.ur : item.en}</span>
                      <ArrowRight className="w-4 h-4 text-slate-500" />
                    </button>
                  ))}
                </div>
              </div>

              {/* Drawer Footer Controls: Language, Theme, Account */}
              <div className="p-6 border-t border-white/10 space-y-3 bg-white/[0.02]">
                <div className="flex flex-wrap items-center gap-2">
                  <button
                    type="button"
                    onClick={() => marketplaceStore.toggleLanguage()}
                    className="min-h-[40px] px-3.5 rounded-full bg-white/10 hover:bg-white/20 text-xs font-bold inline-flex items-center gap-1.5 cursor-pointer"
                  >
                    <Globe className="w-3.5 h-3.5 text-emerald-400" />
                    <span>{lang === 'en' ? 'اردو' : 'English'}</span>
                  </button>

                  {themePreference && resolvedTheme && onCycleTheme && (
                    <ThemeModeToggle
                      preference={themePreference}
                      resolved={resolvedTheme}
                      onCycle={onCycleTheme}
                      compact
                    />
                  )}
                </div>

                <button
                  type="button"
                  onClick={() => {
                    setMenuOpen(false);
                    onOpenLogin();
                  }}
                  className="w-full min-h-[46px] px-4 rounded-full bg-white text-[#09090B] hover:bg-emerald-50 text-sm font-extrabold inline-flex items-center justify-center gap-2 cursor-pointer"
                >
                  {auth.user ? (
                    <User className="w-4 h-4" />
                  ) : (
                    <Smartphone className="w-4 h-4" />
                  )}
                  <span>
                    {auth.user
                      ? resolveAccountDisplayName(
                          auth.user,
                          state.workers,
                          state.kycApplications
                        )
                      : lang === 'ur'
                        ? 'لاگ ان / اکاؤنٹ'
                        : 'Sign In / Create Account'}
                  </span>
                </button>
              </div>
            </motion.nav>
          </div>
        )}
      </AnimatePresence>

      {/* 2. Full-Bleed Editorial Photo Hero + Floating Corner Emerald QR Card */}
      <section className="relative w-full min-h-[560px] lg:min-h-[640px] overflow-hidden bg-[#09090B] text-white flex items-center">
        {/* Background Editorial Photo */}
        <img
          src="/images/hero-ustadplace.jpg"
          alt="Homeowner booking a verified technician with UstadPlace mobile app"
          className="absolute inset-0 w-full h-full object-cover object-center lg:object-right scale-[1.02]"
        />
        {/* High-contrast Left Gradient Scrim so White Editorial Typography Pops Crisp */}
        <div
          aria-hidden="true"
          className="absolute inset-0 bg-gradient-to-r from-[#09090B]/95 via-[#09090B]/80 to-[#09090B]/25 lg:to-[#09090B]/15"
        />
        <div
          aria-hidden="true"
          className="absolute inset-0 bg-gradient-to-t from-[#09090B] via-transparent to-transparent opacity-80"
        />

        <div className="relative w-full max-w-[1440px] mx-auto px-4 sm:px-8 py-12 sm:py-16 lg:py-20">
          <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 lg:gap-10 items-end">
            <motion.div
              initial={{ opacity: 0, y: 24 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.5, ease: [0.16, 1, 0.3, 1] }}
              className="lg:col-span-8 space-y-6"
            >
              <motion.div
                initial={{ opacity: 0, scale: 0.96 }}
                animate={{ opacity: 1, scale: 1 }}
                transition={{ delay: 0.1 }}
                className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-emerald-500/20 backdrop-blur-md border border-emerald-400/40 text-emerald-300 text-xs sm:text-sm font-bold"
              >
                <span className="relative flex h-2.5 w-2.5">
                  <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-75" />
                  <span className="relative inline-flex rounded-full h-2.5 w-2.5 bg-emerald-400" />
                </span>
                <span>
                  {lang === 'ur'
                    ? 'ابتدائی محلوں سے آغاز · پورے پاکستان میں توسیع'
                    : 'Launching First in Neighborhood Pilots · Expanding Across Pakistan'}
                </span>
              </motion.div>

              <h1 className="text-4xl sm:text-5xl lg:text-7xl font-extrabold tracking-[-0.03em] leading-[1.06] text-white">
                {lang === 'ur'
                  ? 'آپ کے محلے سے پورے پاکستان تک، بھروسہ مند ہوم ریپیئر'
                  : 'Trusted home repair near you — scaling across Pakistan'}
              </h1>

              <p className="text-base sm:text-xl text-slate-200 max-w-2xl leading-relaxed">
                {lang === 'ur'
                  ? 'اردو وائس نوٹ میں مسئلہ بتائیں، تصدیق شدہ استادوں سے لائیو PKR بولیاں حاصل کریں، اور کام مکمل ہونے پر نقد ادائیگی کریں — 0% کمیشن۔'
                  : 'Speak your repair problem in Urdu voice notes, compare transparent live PKR bids from CNIC-verified local technicians, and pay direct cash when finished.'}
              </p>

              <div className="flex flex-wrap items-center gap-3.5 pt-2">
                <motion.button
                  type="button"
                  whileHover={{ scale: 1.03 }}
                  whileTap={{ scale: 0.97 }}
                  onClick={() => onSelectCustomer()}
                  className="min-h-[54px] px-7 sm:px-8 rounded-full bg-emerald-500 hover:bg-emerald-400 text-[#05140E] font-extrabold text-base inline-flex items-center gap-2.5 shadow-xl shadow-emerald-500/30 transition-colors cursor-pointer"
                >
                  <Radar className="w-5 h-5" />
                  <span>{lang === 'ur' ? 'لائیو ریڈار کھولیں' : 'Open Live Radar'}</span>
                  <ArrowRight className="w-5 h-5" />
                </motion.button>

                <motion.button
                  type="button"
                  whileHover={{ scale: 1.03 }}
                  whileTap={{ scale: 0.97 }}
                  onClick={onSelectWorker}
                  className="min-h-[54px] px-7 sm:px-8 rounded-full bg-white hover:bg-slate-100 text-[#09090B] font-extrabold text-base inline-flex items-center gap-2.5 shadow-xl transition-colors cursor-pointer"
                >
                  <HardHat className="w-5 h-5 text-emerald-700" />
                  <span>{lang === 'ur' ? 'بطور استاد شامل ہوں' : 'Join as Ustad'}</span>
                </motion.button>
              </div>
            </motion.div>

            {/* Bottom-Right Floating Emerald QR Card */}
            <motion.div
              initial={{ opacity: 0, y: 28 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.55, delay: 0.18, ease: [0.16, 1, 0.3, 1] }}
              className="lg:col-span-4 flex lg:justify-end"
            >
              <div className="w-full sm:max-w-[360px] rounded-[28px] bg-gradient-to-br from-[#059669] to-[#10B981] text-[#05140E] p-4 sm:p-5 shadow-2xl shadow-black/50 border border-emerald-200/40 flex items-center justify-between gap-4">
                <div className="space-y-2 min-w-0">
                  <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full bg-[#05140E]/15 text-[#05140E] text-[11px] font-extrabold uppercase tracking-wider">
                    <Sparkles className="w-3 h-3" />
                    <span>Zero Fee</span>
                  </span>
                  <p className="text-base sm:text-lg font-extrabold leading-snug">
                    {lang === 'ur'
                      ? 'اسکین کریں — کسٹمرز کے لیے 0 روپے فیس'
                      : 'Scan to get UstadPlace — Rs. 0 fee for customers'}
                  </p>
                  <p className="text-xs font-bold text-[#05140E]/85">
                    {lang === 'ur'
                      ? 'فوری لائیو ریڈار اور اردو سپورٹ'
                      : 'Instant Live Radar · EN & اردو'}
                  </p>
                </div>

                <div className="shrink-0 w-24 h-24 rounded-2xl bg-white p-1.5 shadow-lg flex items-center justify-center">
                  {qrDataUrl ? (
                    <img
                      src={qrDataUrl}
                      alt="Scan QR code to open UstadPlace Live Radar"
                      className="w-full h-full object-contain rounded-lg"
                    />
                  ) : (
                    <div className="w-full h-full rounded-lg bg-slate-200 animate-pulse" />
                  )}
                </div>
              </div>
            </motion.div>
          </div>
        </div>
      </section>

      {/* 3. Key Platform Value Strip (Figma Bento Metrics) */}
      <section className="w-full bg-white dark:bg-[#0D111A] border-b border-zinc-200/80 dark:border-white/10">
        <div className="max-w-[1440px] mx-auto px-4 sm:px-8 py-8 grid grid-cols-2 lg:grid-cols-4 gap-4 sm:gap-6">
          {[
            {
              value: 'Rs. 0',
              labelEn: 'Customer Booking Fee',
              labelUr: 'کسٹمر کے لیے بکنگ فیس',
              subEn: 'Compare bids completely free',
              subUr: 'مفت بولیاں دیکھیں اور موازنہ کریں',
            },
            {
              value: '100%',
              labelEn: 'Cash Kept by Ustads',
              labelUr: 'استاد کی پوری نقد کمائی',
              subEn: 'Zero per-job commission cut',
              subUr: 'فی کام کوئی کمیشن نہیں',
            },
            {
              value: '15 sec',
              labelEn: 'Urdu Voice Posting',
              labelUr: 'اردو وائس نوٹ پوسٹنگ',
              subEn: 'AI pricing & instant dispatch',
              subUr: 'فوری ریٹ کا اندازہ اور ڈسپیچ',
            },
            {
              value: 'CNIC',
              labelEn: 'Verified Technicians',
              labelUr: 'تصدیق شدہ کاریگر',
              subEn: 'ID + live selfie + safety card',
              subUr: 'شناختی کارڈ، سیلفی اور سیفٹی کارڈ',
            },
          ].map((stat, idx) => (
            <motion.div
              key={stat.labelEn}
              initial={{ opacity: 0, y: 16 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true, amount: 0.2 }}
              transition={{ duration: 0.35, delay: idx * 0.06 }}
              className="rounded-3xl p-4 sm:p-5 bg-[#F8FAFC] dark:bg-[#111827] border border-zinc-200/70 dark:border-white/10"
            >
              <p className="text-2xl sm:text-3xl font-extrabold font-mono-num text-emerald-700 dark:text-emerald-400">
                {stat.value}
              </p>
              <p className="text-sm font-extrabold text-zinc-950 dark:text-white mt-1">
                {lang === 'ur' ? stat.labelUr : stat.labelEn}
              </p>
              <p className="text-xs text-zinc-500 dark:text-slate-400 mt-0.5">
                {lang === 'ur' ? stat.subUr : stat.subEn}
              </p>
            </motion.div>
          ))}
        </div>
      </section>

      {/* 4. Clean Bento Trade Grid (6 Trades — Motion Cards Jumping Straight to Radar) */}
      <section
        id="services"
        className="w-full max-w-[1440px] mx-auto px-4 sm:px-8 py-14 sm:py-20 space-y-8"
      >
        <div className="flex flex-col sm:flex-row sm:items-end justify-between gap-4">
          <div className="space-y-2">
            <p className="text-xs font-extrabold uppercase tracking-widest text-emerald-700 dark:text-emerald-400">
              {lang === 'ur' ? 'مستند ہوم سروسز' : '6 Essential Home Repair Trades'}
            </p>
            <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight text-zinc-950 dark:text-white">
              {lang === 'ur'
                ? 'آج آپ کو کس استاد کی ضرورت ہے؟'
                : 'Pick a trade to open the live radar'}
            </h2>
          </div>

          <button
            type="button"
            onClick={() => onSelectCustomer()}
            className="self-start sm:self-auto inline-flex items-center gap-2 text-sm font-extrabold text-emerald-700 dark:text-emerald-400 hover:underline cursor-pointer"
          >
            <span>
              {lang === 'ur' ? 'تمام سروسز نقشے پر دیکھیں' : 'View all trades on map'}
            </span>
            <ArrowRight className="w-4 h-4" />
          </button>
        </div>

        <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-6 gap-3.5 sm:gap-4">
          {TRADE_LIST.map((trade, idx) => {
            const count = onlineWorkers.filter((w) => w.trade === trade.id).length;
            const tags = TRADE_TAGS[trade.id];
            return (
              <motion.button
                key={trade.id}
                type="button"
                initial={{ opacity: 0, y: 18 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true, amount: 0.2 }}
                transition={{ duration: 0.35, delay: idx * 0.05 }}
                whileHover={{ y: -5, scale: 1.02 }}
                whileTap={{ scale: 0.98 }}
                onClick={() => onSelectCustomer(trade.id)}
                className="group relative rounded-[28px] p-5 bg-white dark:bg-[#111827] border border-zinc-200/80 dark:border-white/10 hover:border-emerald-500/60 shadow-sm hover:shadow-xl text-left transition-colors cursor-pointer flex flex-col justify-between gap-5"
              >
                <div className="flex items-center justify-between gap-2">
                  <span
                    className={`w-12 h-12 rounded-2xl flex items-center justify-center border border-zinc-200/70 dark:border-white/10 ${trade.accentBg}`}
                  >
                    <TradeIcon
                      trade={trade.id}
                      className={`w-6 h-6 ${trade.accentText}`}
                    />
                  </span>
                  <span className="text-[11px] font-mono-num font-extrabold px-2.5 py-1 rounded-full bg-emerald-500/12 text-emerald-700 dark:text-emerald-300">
                    {count > 0 ? `${count} live` : 'Ready'}
                  </span>
                </div>

                <div>
                  <h3 className="text-base sm:text-lg font-extrabold text-zinc-950 dark:text-white group-hover:text-emerald-600 dark:group-hover:text-emerald-400 transition-colors">
                    {trade.labelEn}
                  </h3>
                  <p className="font-urdu text-sm font-bold text-zinc-500 dark:text-slate-400 mt-0.5">
                    {trade.labelUr}
                  </p>
                  <p className="text-[11px] text-zinc-500 dark:text-slate-400 mt-2">
                    {lang === 'ur' ? tags.ur : tags.en}
                  </p>
                </div>
              </motion.button>
            );
          })}
        </div>
      </section>

      {/* 5. Interactive "How UstadPlace Works" Visual Walkthrough */}
      <section
        id="how-it-works"
        className="w-full max-w-[1440px] mx-auto px-4 sm:px-8 pb-16 sm:pb-24"
      >
        <div className="rounded-[36px] bg-white dark:bg-[#111827] border border-zinc-200/80 dark:border-white/10 p-6 sm:p-10 lg:p-12 shadow-sm space-y-8">
          <div className="flex flex-col md:flex-row md:items-end justify-between gap-4">
            <div className="space-y-2">
              <p className="text-xs font-extrabold uppercase tracking-widest text-emerald-700 dark:text-emerald-400">
                {lang === 'ur' ? 'طریقہ کار' : 'Built for Pakistani Households'}
              </p>
              <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight text-zinc-950 dark:text-white">
                {lang === 'ur'
                  ? 'صرف 4 آسان مراحل میں قابلِ اعتماد استاد گھر بلائیں'
                  : 'From Urdu voice note to verified arrival in 4 steps'}
              </h2>
            </div>
            <button
              type="button"
              onClick={() => onSelectCustomer()}
              className="self-start min-h-[44px] px-5 rounded-full bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] text-xs font-extrabold inline-flex items-center gap-2 cursor-pointer"
            >
              <span>{lang === 'ur' ? 'لائیو ڈیمو دیکھیں' : 'Launch Radar Now'}</span>
              <ArrowRight className="w-4 h-4" />
            </button>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
            {HOW_IT_WORKS_STEPS.map((step, idx) => {
              const Icon = step.icon;
              const isSelected = activeStepIdx === idx;
              return (
                <motion.button
                  key={step.id}
                  type="button"
                  onClick={() => setActiveStepIdx(idx)}
                  whileHover={{ y: -3 }}
                  className={`rounded-3xl p-5 text-left border transition-all cursor-pointer flex flex-col justify-between gap-4 ${
                    isSelected
                      ? 'bg-[#09090B] text-white border-emerald-500 shadow-xl'
                      : 'bg-[#F8FAFC] dark:bg-white/5 text-zinc-950 dark:text-white border-zinc-200/80 dark:border-white/10 hover:border-emerald-500/40'
                  }`}
                >
                  <div className="flex items-center justify-between">
                    <span
                      className={`w-11 h-11 rounded-2xl flex items-center justify-center ${
                        isSelected
                          ? 'bg-emerald-500 text-[#05140E]'
                          : 'bg-emerald-500/12 text-emerald-700 dark:text-emerald-400'
                      }`}
                    >
                      <Icon className="w-5 h-5" />
                    </span>
                    <span
                      className={`text-sm font-mono-num font-extrabold ${
                        isSelected ? 'text-emerald-400' : 'text-zinc-400'
                      }`}
                    >
                      {step.num}
                    </span>
                  </div>

                  <div className="space-y-1.5">
                    <h3 className="text-base font-extrabold leading-snug">
                      {lang === 'ur' ? step.titleUr : step.titleEn}
                    </h3>
                    <p
                      className={`text-xs leading-relaxed ${
                        isSelected
                          ? 'text-slate-300'
                          : 'text-zinc-600 dark:text-slate-400'
                      }`}
                    >
                      {lang === 'ur' ? step.descUr : step.descEn}
                    </p>
                  </div>
                </motion.button>
              );
            })}
          </div>
        </div>
      </section>

      {/* 6. Alternating 50/50 Feature Blocks With Real Editorial Pictures & Motion Simulators */}
      <section className="w-full max-w-[1440px] mx-auto px-4 sm:px-8 pb-16 sm:pb-24 space-y-12 sm:space-y-20">
        {/* Feature 1: Interactive Live Motion Voice & Bid Simulator */}
        <motion.div
          initial={{ opacity: 0, y: 24 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.2 }}
          transition={{ duration: 0.45 }}
          className="grid grid-cols-1 lg:grid-cols-12 gap-8 lg:gap-12 items-center rounded-[36px] bg-white dark:bg-[#111827] border border-zinc-200/80 dark:border-white/10 p-6 sm:p-10 lg:p-12 shadow-sm"
        >
          <div className="lg:col-span-6 space-y-5">
            <span className="inline-flex items-center gap-2 px-3.5 py-1 rounded-full bg-emerald-500/12 text-emerald-700 dark:text-emerald-400 text-xs font-extrabold uppercase tracking-wider">
              <Mic className="w-3.5 h-3.5" />
              <span>Voice-First Urdu &amp; Live PKR Bidding</span>
            </span>
            <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight text-zinc-950 dark:text-white leading-tight">
              {lang === 'ur'
                ? 'اردو میں بول کر کام بتائیں، لائیو PKR بولیاں پائیں'
                : 'Voice-First Urdu Posting & Live PKR Bidding'}
            </h2>
            <p className="text-base sm:text-lg text-zinc-600 dark:text-slate-300 leading-relaxed">
              {lang === 'ur'
                ? 'لمبے فارم بھرنے کی ضرورت نہیں۔ بس وائس آرب دبائیں، اپنا مسئلہ بتائیں اور منٹوں میں قریبی استادوں سے ریٹ اور پہنچنے کا وقت موازنہ کریں۔'
                : 'Skip complicated forms. Record a quick Urdu voice note, get instant AI cost guidance in PKR, and compare verified technician bids side-by-side.'}
            </p>
            <div className="flex flex-wrap items-center gap-2 pt-1">
              {VOICE_DEMO_SCENARIOS.map((sc) => (
                <button
                  key={sc.id}
                  type="button"
                  onClick={() => setDemoScenarioId(sc.id)}
                  className={`min-h-[38px] px-4 rounded-full text-xs font-bold transition-all cursor-pointer ${
                    demoScenarioId === sc.id
                      ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E]'
                      : 'bg-zinc-100 dark:bg-white/10 text-zinc-700 dark:text-slate-200 hover:bg-emerald-500/15'
                  }`}
                >
                  Preview {sc.labelEn}
                </button>
              ))}
            </div>
          </div>

          <div className="lg:col-span-6">
            <div className="rounded-[28px] bg-[#09090B] text-white p-6 space-y-5 border border-emerald-500/30 shadow-2xl">
              {/* Animated Voice Waveform Pill */}
              <div className="flex items-start justify-between gap-3">
                <div className="flex items-start gap-3">
                  <span className="w-11 h-11 rounded-full bg-emerald-500 text-[#05140E] flex items-center justify-center shrink-0">
                    <Mic className="w-5 h-5" />
                  </span>
                  <div className="space-y-1">
                    <div className="flex items-center gap-2">
                      <span className="text-xs font-bold text-emerald-400">
                        Voice Request · {activeScenario.labelEn}
                      </span>
                      <span className="px-2 py-0.5 rounded-full bg-emerald-500/20 text-emerald-300 text-[10px] font-mono-num font-bold">
                        AI Est: {activeScenario.aiRate}
                      </span>
                    </div>
                    <p className="font-urdu text-sm font-semibold text-slate-100">
                      &ldquo;{activeScenario.quoteUr}&rdquo;
                    </p>
                  </div>
                </div>
              </div>

              {/* Animated Equalizer Bars */}
              <div className="h-8 rounded-2xl bg-white/5 px-4 flex items-center gap-1.5 overflow-hidden">
                {[35, 75, 50, 95, 65, 85, 45, 90, 60, 100, 55, 80, 40, 70].map(
                  (h, i) => (
                    <motion.span
                      key={`${demoScenarioId}-${i}`}
                      animate={{
                        height: [`${Math.max(22, h * 0.45)}%`, `${h}%`, `${Math.max(25, h * 0.55)}%`],
                      }}
                      transition={{
                        duration: 1.4,
                        repeat: Infinity,
                        delay: i * 0.08,
                        ease: 'easeInOut',
                      }}
                      className="flex-1 rounded-full bg-emerald-400/80"
                    />
                  )
                )}
              </div>

              {/* Live Animated Bids */}
              <AnimatePresence mode="wait">
                <motion.div
                  key={demoScenarioId}
                  initial={{ opacity: 0, y: 10 }}
                  animate={{ opacity: 1, y: 0 }}
                  exit={{ opacity: 0, y: -10 }}
                  transition={{ duration: 0.25 }}
                  className="grid grid-cols-1 sm:grid-cols-2 gap-3"
                >
                  {activeScenario.bids.map((bid, bIdx) => (
                    <div
                      key={bid.name}
                      className="rounded-2xl bg-white/5 border border-white/10 p-4 flex flex-col justify-between gap-2"
                    >
                      <div className="flex items-center justify-between">
                        <p className="text-xs font-bold text-slate-300">{bid.name}</p>
                        <span className="inline-flex items-center gap-1 text-[11px] font-mono-num text-amber-400 font-bold">
                          <Star className="w-3 h-3 fill-amber-400" />
                          {bid.rating}
                        </span>
                      </div>
                      <p
                        className={`text-xl font-extrabold font-mono-num ${
                          bIdx === 0 ? 'text-emerald-400' : 'text-amber-400'
                        }`}
                      >
                        {formatPkr(bid.pkr)}
                      </p>
                      <div className="flex items-center justify-between text-[11px] text-slate-400">
                        <span className="inline-flex items-center gap-1">
                          <Clock className="w-3 h-3 text-emerald-400" />
                          {bid.eta} ETA
                        </span>
                        <span className="text-emerald-400 font-bold">CNIC Verified</span>
                      </div>
                    </div>
                  ))}
                </motion.div>
              </AnimatePresence>
            </div>
          </div>
        </motion.div>

        {/* Feature 2: Safety & Trust With Real Editorial Photograph */}
        <motion.div
          id="safety"
          initial={{ opacity: 0, y: 24 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.2 }}
          transition={{ duration: 0.45 }}
          className="grid grid-cols-1 lg:grid-cols-12 gap-8 lg:gap-12 items-center rounded-[36px] bg-white dark:bg-[#111827] border border-zinc-200/80 dark:border-white/10 p-6 sm:p-10 lg:p-12 shadow-sm"
        >
          <div className="lg:col-span-6 order-2 lg:order-1 relative">
            <div className="relative rounded-[28px] overflow-hidden border border-zinc-200/80 dark:border-white/10 shadow-xl aspect-[4/3]">
              <img
                src="/images/feature-safety-trust.jpg"
                alt="CNIC-verified UstadPlace technician arriving cleanly at a Pakistani family doorstep"
                className="w-full h-full object-cover"
              />
              <div className="absolute inset-x-3 bottom-3 rounded-2xl bg-[#09090B]/90 backdrop-blur-xl border border-emerald-500/40 p-3.5 text-white flex items-center justify-between gap-3">
                <div className="flex items-center gap-2.5 min-w-0">
                  <span className="w-9 h-9 rounded-xl bg-emerald-500 text-[#05140E] flex items-center justify-center shrink-0">
                    <ShieldCheck className="w-5 h-5" />
                  </span>
                  <div className="min-w-0">
                    <p className="text-xs font-extrabold truncate">
                      NADRA CNIC &amp; Live Selfie Verified
                    </p>
                    <p className="text-[11px] text-emerald-300 truncate">
                      1-Tap WhatsApp Family Safety Card Included
                    </p>
                  </div>
                </div>
                <span className="px-2.5 py-1 rounded-full bg-emerald-500/20 text-emerald-300 text-[10px] font-mono-num font-bold shrink-0">
                  4-PIN START
                </span>
              </div>
            </div>
          </div>

          <div className="lg:col-span-6 order-1 lg:order-2 space-y-5">
            <span className="inline-flex items-center gap-2 px-3.5 py-1 rounded-full bg-emerald-500/12 text-emerald-700 dark:text-emerald-400 text-xs font-extrabold uppercase tracking-wider">
              <ShieldCheck className="w-3.5 h-3.5" />
              <span>CNIC Verification &amp; Family Safety</span>
            </span>
            <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight text-zinc-950 dark:text-white leading-tight">
              {lang === 'ur'
                ? 'شناختی کارڈ تصدیق اور واٹس ایپ فیملی سیفٹی کارڈ'
                : 'Doorstep Safety Built for Pakistani Families'}
            </h2>
            <p className="text-base sm:text-lg text-zinc-600 dark:text-slate-300 leading-relaxed">
              {lang === 'ur'
                ? 'گھر میں بلانے سے پہلے استاد کا تصدیق شدہ شناختی ریکارڈ اور کسٹمر ریٹنگ دیکھیں، اور ایک کلک میں استاد کی تفصیلات فیملی کو واٹس ایپ کریں۔'
                : 'Know exactly who enters your home. Every Ustad completes NADRA CNIC front/back & live selfie verification, carries a 4-digit job start PIN, and generates an instant WhatsApp Family Safety Card.'}
            </p>
            <ul className="space-y-2.5 text-sm font-semibold text-zinc-700 dark:text-slate-300">
              <li className="flex items-center gap-2.5">
                <CheckCircle2 className="w-4 h-4 text-emerald-600 dark:text-emerald-400 shrink-0" />
                <span>Verified CNIC identity &amp; real homeowner ratings</span>
              </li>
              <li className="flex items-center gap-2.5">
                <CheckCircle2 className="w-4 h-4 text-emerald-600 dark:text-emerald-400 shrink-0" />
                <span>Live GPS arrival tracking before unlocking your gate</span>
              </li>
              <li className="flex items-center gap-2.5">
                <Phone className="w-4 h-4 text-emerald-600 dark:text-emerald-400 shrink-0" />
                <span>Direct phone call &amp; WhatsApp Family Safety Share</span>
              </li>
            </ul>
          </div>
        </motion.div>

        {/* Feature 3: For Ustads With Real Editorial Portrait */}
        <motion.div
          id="for-ustads"
          initial={{ opacity: 0, y: 24 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.2 }}
          transition={{ duration: 0.45 }}
          className="grid grid-cols-1 lg:grid-cols-12 gap-8 lg:gap-12 items-center rounded-[36px] bg-[#09090B] text-white border border-emerald-500/30 p-6 sm:p-10 lg:p-12 shadow-xl"
        >
          <div className="lg:col-span-6 space-y-5">
            <span className="inline-flex items-center gap-2 px-3.5 py-1 rounded-full bg-amber-500/20 text-amber-300 text-xs font-extrabold uppercase tracking-wider">
              <Wallet className="w-3.5 h-3.5" />
              <span>Zero Commission · Keep 100% Cash</span>
            </span>
            <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight text-white leading-tight">
              {lang === 'ur'
                ? 'استادوں کے لیے: 0% کمیشن — پوری کمائی آپ کی'
                : 'For Ustads: Keep 100% Cash with Zero Commission'}
            </h2>
            <p className="text-base sm:text-lg text-slate-300 leading-relaxed">
              {lang === 'ur'
                ? 'ہر کام پر 25% کمیشن دینا بند کریں۔ 30 دن مفت ٹرائل حاصل کریں اور پھر آسان ماہانہ پاس کے ساتھ تمام کمائی براہِ راست اپنے پاس رکھیں۔'
                : 'Stop giving 20%–30% of every hard-earned repair to middleman apps. Start with a free 30-day starter pass on verification and receive direct cash from customers.'}
            </p>

            <div className="grid grid-cols-2 gap-3 pt-1">
              <div className="rounded-2xl bg-white/5 border border-white/10 p-4">
                <p className="text-[11px] font-bold uppercase text-slate-400">
                  Other Apps
                </p>
                <p className="text-2xl font-extrabold font-mono-num text-rose-400 mt-1">
                  -25% Cut
                </p>
                <p className="text-xs text-slate-400 mt-0.5">
                  Per-job deductions forever
                </p>
              </div>
              <div className="rounded-2xl bg-gradient-to-br from-[#059669] to-[#10B981] text-[#05140E] p-4">
                <p className="text-[11px] font-extrabold uppercase">
                  UstadPlace Pass
                </p>
                <p className="text-2xl font-extrabold font-mono-num mt-1">
                  100% Yours
                </p>
                <p className="text-xs font-bold opacity-90 mt-0.5">
                  30-day free trial included
                </p>
              </div>
            </div>

            <motion.button
              type="button"
              whileHover={{ scale: 1.03 }}
              whileTap={{ scale: 0.97 }}
              onClick={onSelectWorker}
              className="min-h-[50px] px-7 rounded-full bg-emerald-500 hover:bg-emerald-400 text-[#05140E] text-sm font-extrabold inline-flex items-center gap-2 cursor-pointer transition-colors"
            >
              <Wrench className="w-4 h-4" />
              <span>{lang === 'ur' ? 'استاد رجسٹریشن شروع کریں' : 'Join as Verified Ustad'}</span>
              <ArrowRight className="w-4 h-4" />
            </motion.button>
          </div>

          <div className="lg:col-span-6">
            <div className="relative rounded-[28px] overflow-hidden border border-white/15 shadow-2xl aspect-[4/3]">
              <img
                src="/images/feature-ustad-earnings.jpg"
                alt="Pakistani master technician keeping 100% cash earnings with UstadPlace"
                className="w-full h-full object-cover"
              />
              <div className="absolute top-3 left-3 rounded-2xl bg-[#09090B]/90 backdrop-blur-xl border border-emerald-400/40 px-3.5 py-2 flex items-center gap-2">
                <BadgeCheck className="w-4 h-4 text-emerald-400" />
                <span className="text-xs font-extrabold text-white">
                  30-Day Free Trial Pass · 0% Commission
                </span>
              </div>
            </div>
          </div>
        </motion.div>
      </section>

      {/* 7. Gradual Pakistan Rollout Roadmap (Small Neighborhood Launch -> Nationwide) */}
      <section
        id="pakistan-rollout"
        className="w-full max-w-[1440px] mx-auto px-4 sm:px-8 pb-16 sm:pb-24"
      >
        <div className="rounded-[36px] bg-white dark:bg-[#111827] border border-zinc-200/80 dark:border-white/10 p-6 sm:p-10 lg:p-12 shadow-sm space-y-8">
          <div className="max-w-3xl space-y-2">
            <span className="inline-flex items-center gap-2 px-3.5 py-1 rounded-full bg-emerald-500/12 text-emerald-700 dark:text-emerald-400 text-xs font-extrabold uppercase tracking-wider">
              <Navigation className="w-3.5 h-3.5" />
              <span>Pakistan Rollout Strategy</span>
            </span>
            <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight text-zinc-950 dark:text-white">
              {lang === 'ur'
                ? 'پہلے قریبی محلوں سے آغاز، پھر پورے پاکستان میں پھیلاؤ'
                : 'Starting focused in first neighborhoods — scaling across Pakistan'}
            </h2>
            <p className="text-sm sm:text-base text-zinc-600 dark:text-slate-300 leading-relaxed">
              {lang === 'ur'
                ? 'ہم معیار اور 15 منٹ میں آمد کو یقینی بنانے کے لیے چھوٹے رہائشی بلاکس سے شروع کر رہے ہیں، اور بتدریج پورے کراچی، لاہور، اسلام آباد اور پاکستان کے دیگر شہروں تک سروس پھیلائیں گے۔'
                : 'To guarantee fast 15-minute arrivals and strictly vetted technicians, UstadPlace launches zone-by-zone in focused neighborhoods first and gradually rolls out across cities nationwide.'}
            </p>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-3 gap-5">
            {PAKISTAN_ROLLOUT_PHASES.map((p, idx) => (
              <motion.div
                key={p.phase}
                initial={{ opacity: 0, y: 18 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true, amount: 0.2 }}
                transition={{ duration: 0.35, delay: idx * 0.08 }}
                className="rounded-3xl bg-[#F8FAFC] dark:bg-white/5 border border-zinc-200/80 dark:border-white/10 p-6 flex flex-col justify-between gap-4"
              >
                <div className="space-y-3">
                  <div className="flex items-center justify-between gap-2">
                    <span className="text-xs font-mono-num font-extrabold text-zinc-500 dark:text-slate-400">
                      {p.phase}
                    </span>
                    <span
                      className={`px-2.5 py-1 rounded-full border text-[11px] font-extrabold ${p.badgeClass}`}
                    >
                      {lang === 'ur' ? p.statusUr : p.statusEn}
                    </span>
                  </div>
                  <h3 className="text-lg font-extrabold text-zinc-950 dark:text-white">
                    {lang === 'ur' ? p.titleUr : p.titleEn}
                  </h3>
                  <p className="text-xs sm:text-sm text-zinc-600 dark:text-slate-300 leading-relaxed">
                    {lang === 'ur' ? p.descUr : p.descEn}
                  </p>
                </div>

                <div className="flex flex-wrap gap-1.5 pt-2 border-t border-zinc-200/70 dark:border-white/10">
                  {p.cities.map((city) => (
                    <span
                      key={city}
                      className="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-white dark:bg-[#09090B] border border-zinc-200 dark:border-white/15 text-[11px] font-bold text-zinc-800 dark:text-slate-200"
                    >
                      <MapPin className="w-3 h-3 text-emerald-600 dark:text-emerald-400" />
                      {city}
                    </span>
                  ))}
                </div>
              </motion.div>
            ))}
          </div>
        </div>
      </section>

      {/* 8. 2-Column Collapsible FAQ Accordion */}
      <section
        id="faq"
        className="w-full bg-white dark:bg-[#0D111A] border-t border-zinc-200 dark:border-white/10 py-16 sm:py-20"
      >
        <div className="max-w-[1440px] mx-auto px-4 sm:px-8 space-y-8">
          <div className="max-w-2xl space-y-2">
            <p className="text-xs font-extrabold uppercase tracking-widest text-emerald-700 dark:text-emerald-400">
              {lang === 'ur' ? 'اکثر پوچھے گئے سوالات' : 'Frequently Asked Questions'}
            </p>
            <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight text-zinc-950 dark:text-white">
              {lang === 'ur'
                ? 'استاد پلیس کے بارے میں سب جانیں'
                : 'Everything you need to know about UstadPlace'}
            </h2>
          </div>

          <div className="grid grid-cols-1 lg:grid-cols-2 gap-4 items-start">
            {FAQ_ITEMS.map((item) => {
              const isOpen = openFaqId === item.id;
              return (
                <div
                  key={item.id}
                  className="rounded-3xl bg-[#F8FAFC] dark:bg-[#111827] border border-zinc-200/90 dark:border-white/10 overflow-hidden"
                >
                  <button
                    type="button"
                    aria-expanded={isOpen}
                    onClick={() => setOpenFaqId(isOpen ? null : item.id)}
                    className="w-full p-5 sm:p-6 flex items-center justify-between gap-4 text-left cursor-pointer"
                  >
                    <span className="text-base font-extrabold text-zinc-950 dark:text-white leading-snug">
                      {lang === 'ur' ? item.questionUr : item.questionEn}
                    </span>
                    <ChevronDown
                      className={`w-5 h-5 shrink-0 text-emerald-600 dark:text-emerald-400 transition-transform duration-200 ${
                        isOpen ? 'rotate-180' : ''
                      }`}
                    />
                  </button>
                  <AnimatePresence initial={false}>
                    {isOpen && (
                      <motion.div
                        initial={{ height: 0, opacity: 0 }}
                        animate={{ height: 'auto', opacity: 1 }}
                        exit={{ height: 0, opacity: 0 }}
                        transition={{ duration: 0.2 }}
                        className="overflow-hidden"
                      >
                        <p className="px-5 sm:px-6 pb-5 sm:pb-6 text-sm text-zinc-600 dark:text-slate-300 leading-relaxed">
                          {lang === 'ur' ? item.answerUr : item.answerEn}
                        </p>
                      </motion.div>
                    )}
                  </AnimatePresence>
                </div>
              );
            })}
          </div>
        </div>
      </section>

      {/* 9. Yango-Style Black Multi-Column Footer (Zero Areas / Real Info Pages) */}
      <footer className="w-full bg-black text-slate-300 border-t border-white/10 pb-safe">
        <div className="max-w-[1440px] mx-auto px-4 sm:px-8 pt-12 pb-10 space-y-12">
          {/* Top Multi-Column Grid: Brand + App Badges on Left | 5 Link Columns on Right */}
          <div className="grid grid-cols-1 lg:grid-cols-12 gap-10 lg:gap-8">
            {/* Left Brand + App Download Store Badges */}
            <div className="lg:col-span-3 space-y-5">
              <button
                type="button"
                onClick={() => window.scrollTo({ top: 0, behavior: 'smooth' })}
                className="inline-flex items-center gap-2.5 text-left cursor-pointer"
              >
                <span className="w-8 h-8 rounded-xl bg-emerald-500 text-[#05140E] flex items-center justify-center shrink-0">
                  <Radar className="w-4 h-4" />
                </span>
                <span className="text-xl font-extrabold tracking-tight text-white">
                  USTADPLACE
                </span>
              </button>

              <div className="flex flex-col gap-2.5 max-w-[190px]">
                <button
                  type="button"
                  onClick={onOpenGetApp}
                  className="w-full px-3.5 py-2 rounded-xl bg-[#111215] hover:bg-zinc-900 border border-white/20 flex items-center gap-2.5 text-left transition-colors cursor-pointer"
                >
                  <Smartphone className="w-5 h-5 text-white shrink-0" />
                  <span className="leading-tight">
                    <span className="block text-[9px] uppercase tracking-wider text-slate-400">
                      Install iOS &amp; Web
                    </span>
                    <span className="block text-xs font-extrabold text-white">
                      App Store PWA
                    </span>
                  </span>
                </button>

                <button
                  type="button"
                  onClick={onOpenGetApp}
                  className="w-full px-3.5 py-2 rounded-xl bg-[#111215] hover:bg-zinc-900 border border-white/20 flex items-center gap-2.5 text-left transition-colors cursor-pointer"
                >
                  <Radar className="w-5 h-5 text-emerald-400 shrink-0" />
                  <span className="leading-tight">
                    <span className="block text-[9px] uppercase tracking-wider text-slate-400">
                      Get Android App
                    </span>
                    <span className="block text-xs font-extrabold text-white">
                      Google Play / APK
                    </span>
                  </span>
                </button>
              </div>
            </div>

            {/* Right Structured Navigation Columns (No Area Names) */}
            <div className="lg:col-span-9 grid grid-cols-2 sm:grid-cols-3 md:grid-cols-5 gap-6 sm:gap-8 text-xs">
              {/* Column 1: Our services */}
              <div className="space-y-3">
                <p className="font-extrabold text-white">
                  {lang === 'ur' ? 'ہماری سروسز' : 'Our services'}
                </p>
                <div className="flex flex-col items-start gap-2 text-slate-400">
                  {TRADE_LIST.map((trade) => (
                    <button
                      key={trade.id}
                      type="button"
                      onClick={() => onSelectCustomer(trade.id)}
                      className="hover:text-white transition-colors cursor-pointer"
                    >
                      {lang === 'ur' ? trade.labelUr : trade.labelEn}
                    </button>
                  ))}
                </div>
              </div>

              {/* Column 2: For homeowners */}
              <div className="space-y-3">
                <p className="font-extrabold text-white">
                  {lang === 'ur' ? 'کسٹمرز کے لیے' : 'For homeowners'}
                </p>
                <div className="flex flex-col items-start gap-2 text-slate-400">
                  <button
                    type="button"
                    onClick={() => onSelectCustomer()}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'لائیو ریڈار' : 'Live Radar'}
                  </button>
                  <button
                    type="button"
                    onClick={() => onNavigate('/customer/post-job')}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'کام پوسٹ کریں' : 'Post a Repair'}
                  </button>
                  <button
                    type="button"
                    onClick={() => scrollToSection('how-it-works')}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'طریقہ کار' : 'How It Works'}
                  </button>
                  <button
                    type="button"
                    onClick={() => scrollToSection('faq')}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'سوالات' : 'FAQ'}
                  </button>
                </div>
              </div>

              {/* Column 3: Earn with us */}
              <div className="space-y-3">
                <p className="font-extrabold text-white">
                  {lang === 'ur' ? 'ہمارے ساتھ کمائیں' : 'Earn with us'}
                </p>
                <div className="flex flex-col items-start gap-2 text-slate-400">
                  <button
                    type="button"
                    onClick={onSelectWorker}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'استاد بنیں' : 'Become an Ustad'}
                  </button>
                  <button
                    type="button"
                    onClick={() => onNavigate('/partners')}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'زیرو کمیشن پاس' : 'Zero-Commission Pass'}
                  </button>
                  <button
                    type="button"
                    onClick={() => onNavigate('/partners')}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'شراکت داری' : 'For Partners'}
                  </button>
                  <button
                    type="button"
                    onClick={() => onNavigate('/safety')}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'شناختی تصدیق' : 'CNIC Verification'}
                  </button>
                </div>
              </div>

              {/* Column 4: Company */}
              <div className="space-y-3">
                <p className="font-extrabold text-white">
                  {lang === 'ur' ? 'کمپنی' : 'Company'}
                </p>
                <div className="flex flex-col items-start gap-2 text-slate-400">
                  <button
                    type="button"
                    onClick={() => onNavigate('/about')}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'ہمارے بارے میں' : 'About us'}
                  </button>
                  <button
                    type="button"
                    onClick={() => onNavigate('/safety')}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'حفاظت اور اعتماد' : 'Safety Guidelines'}
                  </button>
                  <button
                    type="button"
                    onClick={() => onNavigate('/careers')}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'کیریئرز' : 'Careers'}
                  </button>
                  <button
                    type="button"
                    onClick={() => scrollToSection('pakistan-rollout')}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'پاکستان توسیع' : 'Rollout Roadmap'}
                  </button>
                </div>
              </div>

              {/* Column 5: Legal & App */}
              <div className="space-y-3">
                <p className="font-extrabold text-white">
                  {lang === 'ur' ? 'مدد اور قوانین' : 'Support & Legal'}
                </p>
                <div className="flex flex-col items-start gap-2 text-slate-400">
                  <button
                    type="button"
                    onClick={() => onNavigate('/app-permissions')}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'ایپ اجازتیں' : 'App Permissions'}
                  </button>
                  <button
                    type="button"
                    onClick={() => onNavigate('/privacy')}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'پرائیویسی پالیسی' : 'Privacy Policy'}
                  </button>
                  <button
                    type="button"
                    onClick={() => onNavigate('/terms')}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'شرائط و ضوابط' : 'Terms of Use'}
                  </button>
                  <button
                    type="button"
                    onClick={() => onNavigate('/support')}
                    className="hover:text-white transition-colors cursor-pointer"
                  >
                    {lang === 'ur' ? 'ہیلپ سینٹر' : 'Support'}
                  </button>
                </div>
              </div>
            </div>
          </div>

          {/* Language Toggle Pill & Social Links Row (Right-aligned like Yango) */}
          <div className="flex flex-wrap items-center justify-end gap-3 pt-4">
            <button
              type="button"
              onClick={() => marketplaceStore.toggleLanguage()}
              className="min-h-[38px] px-4 rounded-full bg-white/10 hover:bg-white/15 border border-white/15 text-xs font-bold text-white inline-flex items-center gap-2 cursor-pointer transition-colors"
            >
              <Globe className="w-3.5 h-3.5 text-emerald-400" />
              <span>{lang === 'en' ? 'English' : 'اردو'}</span>
              <ChevronDown className="w-3.5 h-3.5 text-slate-400" />
            </button>

            <button
              type="button"
              onClick={() => onNavigate('/support')}
              aria-label="Contact Support"
              className="w-9 h-9 rounded-full bg-white/10 hover:bg-emerald-500 hover:text-[#05140E] text-white inline-flex items-center justify-center transition-colors cursor-pointer"
            >
              <Phone className="w-4 h-4" />
            </button>
            <button
              type="button"
              onClick={onOpenLogin}
              aria-label="Account Access"
              className="w-9 h-9 rounded-full bg-white/10 hover:bg-emerald-500 hover:text-[#05140E] text-white inline-flex items-center justify-center transition-colors cursor-pointer"
            >
              <User className="w-4 h-4" />
            </button>
          </div>

          {/* Bottom Legal Copyright & Informational Disclosure */}
          <div className="pt-6 border-t border-white/10 space-y-2.5 text-[11px] text-slate-500 leading-relaxed">
            <p className="text-slate-400 font-semibold">
              © {new Date().getFullYear()} UstadPlace Technologies
            </p>
            <p className="max-w-5xl">
              {lang === 'ur'
                ? 'استاد پلیس ایک ڈیجیٹل معلوماتی پلیٹ فارم ہے جو گھر مالکان کو آزاد اور تصدیق شدہ مرمتی کاریگروں سے جوڑتا ہے۔ تمام مرمتی خدمات آزاد کاریگر فراہم کرتے ہیں اور ادائیگی براہِ راست کسٹمر اور کاریگر کے درمیان طے پاتی ہے۔'
                : 'UstadPlace is an informational marketplace and technology platform connecting homeowners with independent CNIC-verified home-repair technicians. Repair services are performed directly by independent technicians and settled directly in cash with zero per-job commission.'}
            </p>
          </div>
        </div>
      </footer>
    </div>
  );
}
