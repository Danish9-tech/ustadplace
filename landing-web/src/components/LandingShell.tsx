'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { AnimatePresence, motion } from 'motion/react';
import QRCode from 'qrcode';
import {
  ArrowRight,
  BadgeCheck,
  BellRing,
  CheckCircle2,
  ChevronDown,
  Clock,
  Droplets,
  Globe,
  Hammer,
  HardHat,
  Layers,
  MapPin,
  Menu,
  Mic,
  Moon,
  Navigation,
  Paintbrush,
  Phone,
  Radar,
  ShieldCheck,
  Smartphone,
  Sparkles,
  Sun,
  Wallet,
  Wind,
  Wrench,
  X,
  Zap,
} from 'lucide-react';
import { PROMO_TRADES, type Language, type TradeId } from '@/lib/promoData';
import {
  BorderBeamCard,
  FeatureMarquee,
  SpotlightCard,
} from './VengeancePrimitives';

function TradeIcon({ trade, className }: { trade: TradeId; className?: string }) {
  switch (trade) {
    case 'plumber':
      return <Wrench className={className} />;
    case 'sanitary':
      return <Droplets className={className} />;
    case 'carpenter':
      return <Hammer className={className} />;
    case 'electrician':
      return <Zap className={className} />;
    case 'ac_tech':
      return <Wind className={className} />;
    case 'painter':
      return <Paintbrush className={className} />;
  }
}

const MARQUEE_PILLARS = [
  { badge: '0%', label: 'Zero Commission For Technicians' },
  { badge: 'PKR', label: 'Transparent Live Bidding' },
  { badge: 'URDU', label: '15-Second Voice Request AI' },
  { badge: '10s', label: 'Lock-Screen Ring Escalation' },
  { badge: 'KYC', label: 'NADRA CNIC & Selfie Verified' },
  { badge: '4-PIN', label: 'Doorstep Start Verification' },
  { badge: 'GPS', label: 'Background Pro Radar Tracking' },
  { badge: 'RS. 0', label: 'Free For Homeowners' },
];

const VOICE_SCENARIOS: Array<{
  id: TradeId;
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

const HOW_STEPS = [
  {
    id: 'voice',
    num: '01',
    icon: Mic,
    en: 'Speak in Urdu on UstadPlace',
    ur: 'اردو میں مسئلہ بتائیں',
    descEn:
      'Hold the Voice Orb for 15 seconds in Urdu, Roman Urdu, or English — AI structures the repair and guides fair PKR pricing.',
    descUr:
      'صرف 15 سیکنڈ میں اردو یا رومن اردو میں مسئلہ بتائیں — نظام خودکار خلاصہ اور مناسب ریٹ بتاتا ہے۔',
  },
  {
    id: 'ring',
    num: '02',
    icon: BellRing,
    en: 'UstadPlace Pro Rings Nearby Ustads',
    ur: 'قریبی استادوں کو 10s گھنٹی الرٹ',
    descEn:
      'Yango-style 10-second sequential dispatch rings verified nearby technicians even when their phone is locked.',
    descUr:
      'فون لاک ہونے پر بھی قریبی تصدیق شدہ استادوں کو 10 سیکنڈ کا فوری گھنٹی الرٹ جاتا ہے۔',
  },
  {
    id: 'pin',
    num: '03',
    icon: ShieldCheck,
    en: 'Track Arrival & 4-Digit Start PIN',
    ur: 'لائیو آمد اور 4 ہندسوں کا پن',
    descEn:
      'Compare live PKR quotes, inspect CNIC verification, share the WhatsApp Family Safety Card, and confirm the 4-PIN at the door.',
    descUr:
      'بولی منظور کر کے فیملی سیفٹی کارڈ شیئر کریں اور آمد پر 4 ہندسوں کے کوڈ سے تصدیق کریں۔',
  },
  {
    id: 'cash',
    num: '04',
    icon: Wallet,
    en: 'Direct Cash — 0% Commission',
    ur: 'براہِ راست کیش — 0% کمیشن',
    descEn:
      'Pay the technician directly in cash once repaired. Technicians on UstadPlace Pro keep 100% of their earnings.',
    descUr:
      'کام مکمل ہونے پر طے شدہ رقم براہِ راست استاد کو نقد دیں — پورا کیش استاد کے پاس۔',
  },
];

const HOUSEHOLD_STORIES = [
  {
    tag: 'Emergency Plumbing · 14 min ETA',
    titleEn: 'Under-Sink Concealed Leak Fixed Without Overcharging',
    descEn:
      'Homeowner posted a 10-second Urdu voice clip, received 3 PKR bids within 45 seconds, and verified the plumber with the 4-digit PIN.',
    cost: 'Rs. 1,200 Cash',
  },
  {
    tag: 'UPS & Breaker Fault · 11 min ETA',
    titleEn: 'Late-Evening Breaker Trip Restored Safely',
    descEn:
      'Nearby certified electrician arrived using live GPS navigation, shared WhatsApp Family Safety Card kept family assured.',
    cost: 'Rs. 1,000 Cash',
  },
  {
    tag: 'Inverter AC Service · 16 min ETA',
    titleEn: 'Master Jet-Wash & Gas Check With 0% Platform Cut',
    descEn:
      'AC specialist received the 10-second ring alert on UstadPlace Pro, accepted the bid in 1 tap, and kept 100% of the cash payment.',
    cost: 'Rs. 2,000 Cash',
  },
];

const FAQ_ITEMS = [
  {
    id: 'faq-two-apps',
    qEn: 'Why does UstadPlace have two separate apps (UstadPlace & UstadPlace Pro)?',
    qUr: 'کسٹمر اور استاد کے لیے دو علیحدہ ایپس کیوں بنائی گئی ہیں؟',
    aEn: 'Homeowners get an ultra-simple voice & bidding experience on UstadPlace, while technicians get Yango Pro mechanics on UstadPlace Pro: lock-screen job ringing, background GPS, and a bottom-left Active ON/OFF switch.',
    aUr: 'گھر مالکان کی آسانی کے لیے کسٹمر ایپ اور کاریگروں کے لیے استاد پلیس پرو الگ رکھی گئی ہیں تاکہ لاک اسکرین گھنٹی، بیک گراؤنڈ GPS اور کمائی کنٹرول بہترین کام کریں۔',
  },
  {
    id: 'faq-fee',
    qEn: 'Does UstadPlace charge homeowners any booking fee?',
    qUr: 'کیا کسٹمر سے کوئی بکنگ فیس لی جاتی ہے؟',
    aEn: 'Rs. 0 fee for customers. You review transparent PKR bids from nearby CNIC-verified technicians and pay direct cash after repair.',
    aUr: 'کسٹمرز کے لیے سروس بالکل مفت ہے۔ آپ بولیاں دیکھ کر انتخاب کریں اور کام کے بعد براہِ راست نقد ادائیگی کریں۔',
  },
  {
    id: 'faq-rollout',
    qEn: 'How is UstadPlace rolling out across Pakistan?',
    qUr: 'استاد پلیس پورے پاکستان میں کیسے پھیل رہا ہے؟',
    aEn: 'We launch in compact pilot neighborhoods first to guarantee fast 15-minute arrivals and vetted technicians, then gradually expand zone-by-zone across Pakistan.',
    aUr: 'پہلے منتخب محلوں میں معیار اور تیز آمد کو یقینی بنا کر بتدریج پورے پاکستان میں سروس پھیلائی جا رہی ہے۔',
  },
  {
    id: 'faq-ustad',
    qEn: 'How do technicians earn 100% on UstadPlace Pro?',
    qUr: 'استاد پلیس پرو پر کاریگر 100% کمائی کیسے رکھتے ہیں؟',
    aEn: 'Unlike commission-heavy apps taking 20%–30% per job, UstadPlace Pro grants a 30-day free pass on CNIC verification and lets technicians keep 100% of customer cash.',
    aUr: 'کمیشن لینے والی ایپس کے برعکس استاد پلیس پرو 30 دن مفت ٹرائل اور زیرو کمیشن کے ساتھ پوری نقد رقم استاد کے پاس رہنے دیتا ہے۔',
  },
  {
    id: 'faq-safety',
    qEn: 'How do I verify an Ustad at my doorstep?',
    qUr: 'دروازے پر آنے والے استاد کی تصدیق کیسے کروں؟',
    aEn: 'Check their CNIC verification badge inside the app, share the 1-tap WhatsApp Family Safety Card, and confirm the unique 4-digit Start PIN before work begins.',
    aUr: 'ایپ میں شناختی کارڈ بیج دیکھیں، فیملی سیفٹی کارڈ شیئر کریں اور کام شروع ہونے سے پہلے 4 ہندسوں کا پن چیک کریں۔',
  },
  {
    id: 'faq-github',
    qEn: 'Can I preview or test both mobile apps?',
    qUr: 'میں دونوں موبائل ایپس کیسے آزما سکتا ہوں؟',
    aEn: 'Yes — tap Get the App to view Customer (pk.ustadplace.app) and UstadPlace Pro (pk.ustadplace.pro) details, QR download codes, and Android APK builds.',
    aUr: 'جی ہاں، اوپر Get the App پر کلک کر کے کسٹمر اور استاد پلیس پرو ایپس کے QR کوڈز اور تفصیلات دیکھیں۔',
  },
];

export function LandingShell() {
  const [lang, setLang] = useState<Language>('en');
  const [dark, setDark] = useState(false);
  const [menuOpen, setMenuOpen] = useState(false);
  const [downloadOpen, setDownloadOpen] = useState(false);
  const [qrTargetApp, setQrTargetApp] = useState<'customer' | 'pro'>('customer');
  const [phonePreviewMode, setPhonePreviewMode] = useState<'customer' | 'pro'>('pro');
  const [proDutyActive, setProDutyActive] = useState(true);
  const [heroQrUrl, setHeroQrUrl] = useState('');
  const [modalCustomerQr, setModalCustomerQr] = useState('');
  const [modalProQr, setModalProQr] = useState('');
  const [activeStepIdx, setActiveStepIdx] = useState(0);
  const [demoScenarioId, setDemoScenarioId] = useState<TradeId>('plumber');
  const [openFaqId, setOpenFaqId] = useState<string | null>('faq-two-apps');

  const activeScenario =
    VOICE_SCENARIOS.find((s) => s.id === demoScenarioId) ?? VOICE_SCENARIOS[0];

  useEffect(() => {
    document.documentElement.classList.toggle('dark', dark);
  }, [dark]);

  useEffect(() => {
    let active = true;
    const customerUrl = 'https://ustadplace.com/download?app=customer';
    const proUrl = 'https://ustadplace.com/download?app=pro';

    QRCode.toDataURL(qrTargetApp === 'customer' ? customerUrl : proUrl, {
      width: 240,
      margin: 1,
      color: { dark: '#09090B', light: '#FFFFFF' },
    })
      .then((u) => active && setHeroQrUrl(u))
      .catch(() => {});

    QRCode.toDataURL(customerUrl, {
      width: 200,
      margin: 1,
      color: { dark: '#09090B', light: '#FFFFFF' },
    })
      .then((u) => active && setModalCustomerQr(u))
      .catch(() => {});

    QRCode.toDataURL(proUrl, {
      width: 200,
      margin: 1,
      color: { dark: '#09090B', light: '#FFFFFF' },
    })
      .then((u) => active && setModalProQr(u))
      .catch(() => {});

    return () => {
      active = false;
    };
  }, [qrTargetApp]);

  const scrollToSection = (id: string) => {
    setMenuOpen(false);
    document.getElementById(id)?.scrollIntoView({ behavior: 'smooth' });
  };

  return (
    <div
      dir={lang === 'ur' ? 'rtl' : 'ltr'}
      className="min-h-screen w-full bg-[#F8FAFC] dark:bg-[#09090B] text-zinc-950 dark:text-slate-100 overflow-x-clip"
    >
      {/* 1. Minimalist 3-Element Yango-Style Header */}
      <header className="sticky top-0 z-50 w-full bg-[#09090B]/92 backdrop-blur-2xl border-b border-white/10 text-white">
        <div className="w-full max-w-[1440px] mx-auto px-4 sm:px-8 h-16 sm:h-[72px] flex items-center justify-between gap-4">
          <button
            type="button"
            onClick={() => window.scrollTo({ top: 0, behavior: 'smooth' })}
            className="inline-flex items-center gap-2.5 text-left cursor-pointer"
          >
            <span className="w-9 h-9 rounded-2xl bg-gradient-to-br from-[#10B981] to-[#059669] flex items-center justify-center shadow-lg shadow-emerald-500/25">
              <Radar className="w-5 h-5 text-[#05140E]" />
            </span>
            <span className="flex items-baseline gap-2">
              <span className="text-lg sm:text-xl font-extrabold tracking-tight">
                UstadPlace
              </span>
              <span className="font-urdu text-sm sm:text-base font-bold text-emerald-400">
                استاد پلیس
              </span>
            </span>
          </button>

          <div className="flex items-center gap-2.5 sm:gap-3">
            <button
              type="button"
              onClick={() => setDownloadOpen(true)}
              className="min-h-[42px] px-4 sm:px-5 rounded-full bg-white hover:bg-emerald-50 text-[#09090B] text-xs sm:text-sm font-extrabold shadow-md transition-all active:scale-[0.97] cursor-pointer"
            >
              {lang === 'ur' ? 'ایپ ڈاؤن لوڈ' : 'Get the App'}
            </button>

            <button
              type="button"
              onClick={() => setMenuOpen(true)}
              aria-label="Open menu"
              className="min-h-[42px] min-w-[42px] px-2.5 rounded-full bg-white/10 hover:bg-white/20 border border-white/15 text-white inline-flex items-center justify-center cursor-pointer"
            >
              <Menu className="w-5 h-5" />
            </button>
          </div>
        </div>
      </header>

      {/* Slide-Over Navigation Drawer */}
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
              aria-label="Website Navigation"
              className="relative z-10 w-full max-w-md h-full bg-[#09090B] text-white border-l border-white/10 flex flex-col justify-between overflow-y-auto"
            >
              <div className="p-6 space-y-6">
                <div className="flex items-center justify-between border-b border-white/10 pb-5">
                  <div className="flex items-center gap-2.5">
                    <span className="w-9 h-9 rounded-2xl bg-emerald-500 text-[#05140E] flex items-center justify-center">
                      <Radar className="w-5 h-5" />
                    </span>
                    <div>
                      <p className="text-base font-extrabold">ustadplace.com</p>
                      <p className="text-xs text-emerald-400 font-semibold">
                        Customer App + UstadPlace Pro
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

                <div className="space-y-2.5">
                  <button
                    type="button"
                    onClick={() => {
                      setMenuOpen(false);
                      setQrTargetApp('customer');
                      setDownloadOpen(true);
                    }}
                    className="w-full p-4 rounded-2xl bg-gradient-to-r from-[#059669] to-[#10B981] text-[#05140E] flex items-center justify-between gap-3 text-left font-extrabold cursor-pointer"
                  >
                    <span className="flex items-center gap-3">
                      <Smartphone className="w-5 h-5" />
                      <span>
                        <span className="block text-sm">UstadPlace App (Customers)</span>
                        <span className="block text-xs font-semibold opacity-80">
                          Rs. 0 fee · Urdu voice &amp; live PKR bids
                        </span>
                      </span>
                    </span>
                    <ArrowRight className="w-4 h-4" />
                  </button>

                  <button
                    type="button"
                    onClick={() => {
                      setMenuOpen(false);
                      setQrTargetApp('pro');
                      setDownloadOpen(true);
                    }}
                    className="w-full p-4 rounded-2xl bg-white/5 hover:bg-white/10 border border-white/10 flex items-center justify-between gap-3 text-left cursor-pointer"
                  >
                    <span className="flex items-center gap-3">
                      <HardHat className="w-5 h-5 text-emerald-400" />
                      <span>
                        <span className="block text-sm font-extrabold">
                          UstadPlace Pro (Technicians)
                        </span>
                        <span className="block text-xs text-slate-400">
                          Keep 100% cash · 10s ring dispatch
                        </span>
                      </span>
                    </span>
                    <ArrowRight className="w-4 h-4 text-slate-400" />
                  </button>
                </div>

                <div className="space-y-1">
                  {[
                    { id: 'apps-preview', en: 'Interactive App Preview', ur: 'ایپ کا لائیو جائزہ' },
                    { id: 'services', en: 'Services & Trades', ur: 'سروسز' },
                    { id: 'how-it-works', en: 'How It Works', ur: 'طریقہ کار' },
                    { id: 'safety', en: 'Safety & CNIC KYC', ur: 'حفاظت' },
                    { id: 'ustad-pro', en: 'UstadPlace Pro App', ur: 'استاد پلیس پرو' },
                    { id: 'rollout', en: 'Pakistan Rollout', ur: 'پاکستان توسیع' },
                    { id: 'faq', en: 'FAQ', ur: 'سوالات' },
                  ].map((item) => (
                    <button
                      key={item.id}
                      type="button"
                      onClick={() => scrollToSection(item.id)}
                      className="w-full px-3 py-2.5 rounded-xl hover:bg-white/10 flex items-center justify-between text-sm font-semibold text-slate-200 cursor-pointer"
                    >
                      <span>{lang === 'ur' ? item.ur : item.en}</span>
                      <ArrowRight className="w-4 h-4 text-slate-500" />
                    </button>
                  ))}
                </div>
              </div>

              <div className="p-6 border-t border-white/10 flex items-center justify-between gap-2 bg-white/[0.02]">
                <button
                  type="button"
                  onClick={() => setLang((l) => (l === 'en' ? 'ur' : 'en'))}
                  className="min-h-[40px] px-4 rounded-full bg-white/10 hover:bg-white/20 text-xs font-bold inline-flex items-center gap-1.5 cursor-pointer"
                >
                  <Globe className="w-3.5 h-3.5 text-emerald-400" />
                  <span>{lang === 'en' ? 'اردو' : 'English'}</span>
                </button>
                <button
                  type="button"
                  onClick={() => setDark((d) => !d)}
                  className="min-h-[40px] px-4 rounded-full bg-white/10 hover:bg-white/20 text-xs font-bold inline-flex items-center gap-1.5 cursor-pointer"
                >
                  {dark ? (
                    <Sun className="w-3.5 h-3.5 text-amber-400" />
                  ) : (
                    <Moon className="w-3.5 h-3.5 text-emerald-400" />
                  )}
                  <span>{dark ? 'Daylight' : 'Obsidian'}</span>
                </button>
              </div>
            </motion.nav>
          </div>
        )}
      </AnimatePresence>

      {/* 2. Full-Bleed Editorial Photo Hero (Face Framing Fixed: object-top / 10% Y-Anchor) */}
      <section className="relative w-full min-h-[660px] lg:min-h-[760px] overflow-hidden bg-[#09090B] text-white flex items-center">
        <img
          src="/images/hero-ustadplace.jpg"
          alt="Homeowner and verified technician connected via UstadPlace"
          className="absolute inset-0 w-full h-full object-cover object-[65%_8%] lg:object-[78%_10%]"
        />
        <div
          aria-hidden="true"
          className="absolute inset-0 bg-gradient-to-r from-[#09090B]/95 via-[#09090B]/75 to-[#09090B]/15"
        />
        <div
          aria-hidden="true"
          className="absolute inset-x-0 bottom-0 h-32 bg-gradient-to-t from-[#09090B] to-transparent opacity-80"
        />

        <div className="relative w-full max-w-[1440px] mx-auto px-4 sm:px-8 py-16 sm:py-20 lg:py-24">
          <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 lg:gap-10 items-end">
            <motion.div
              initial={{ opacity: 0, y: 24 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.45 }}
              className="lg:col-span-7 space-y-6"
            >
              <span className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-emerald-500/20 backdrop-blur-md border border-emerald-400/40 text-emerald-300 text-xs sm:text-sm font-bold">
                <span className="w-2 h-2 rounded-full bg-emerald-400 animate-ping" />
                <span>
                  {lang === 'ur'
                    ? 'دو علیحدہ موبائل ایپس · پورے پاکستان میں بتدریج آغاز'
                    : 'Two Dedicated Mobile Apps · Expanding Across Pakistan'}
                </span>
              </span>

              <h1 className="text-4xl sm:text-5xl lg:text-6xl xl:text-7xl font-extrabold tracking-[-0.03em] leading-[1.06]">
                {lang === 'ur'
                  ? 'بھروسہ مند ہوم ریپیئر، دو تیز رفتار موبائل ایپس میں'
                  : 'Trusted home repair near you — built mobile-first for Pakistan'}
              </h1>

              <p className="text-base sm:text-xl text-slate-200 max-w-2xl leading-relaxed">
                {lang === 'ur'
                  ? 'کسٹمرز کے لیے استاد پلیس ایپ پر اردو میں مسئلہ بولیں اور لائیو PKR بولیاں پائیں — اور استاد پلیس پرو ایپ پر کاریگر 100% کیش کمائیں۔'
                  : 'Use the UstadPlace app to post Urdu voice requests and compare CNIC-verified PKR bids — or drive earnings on UstadPlace Pro with 10s lock-screen alerts and 0% commission.'}
              </p>

              <div className="flex flex-wrap items-center gap-3.5 pt-2">
                <motion.button
                  type="button"
                  whileHover={{ scale: 1.03 }}
                  whileTap={{ scale: 0.97 }}
                  onClick={() => {
                    setQrTargetApp('customer');
                    setDownloadOpen(true);
                  }}
                  className="min-h-[54px] px-7 sm:px-8 rounded-full bg-emerald-500 hover:bg-emerald-400 text-[#05140E] font-extrabold text-base inline-flex items-center gap-2.5 shadow-xl shadow-emerald-500/30 cursor-pointer"
                >
                  <Smartphone className="w-5 h-5" />
                  <span>{lang === 'ur' ? 'کسٹمر ایپ لیں' : 'Get UstadPlace App'}</span>
                  <ArrowRight className="w-5 h-5" />
                </motion.button>

                <motion.button
                  type="button"
                  whileHover={{ scale: 1.03 }}
                  whileTap={{ scale: 0.97 }}
                  onClick={() => {
                    setQrTargetApp('pro');
                    setDownloadOpen(true);
                  }}
                  className="min-h-[54px] px-7 sm:px-8 rounded-full bg-white hover:bg-slate-100 text-[#09090B] font-extrabold text-base inline-flex items-center gap-2.5 shadow-xl cursor-pointer"
                >
                  <HardHat className="w-5 h-5 text-emerald-700" />
                  <span>{lang === 'ur' ? 'استاد پلیس پرو' : 'Download UstadPlace Pro'}</span>
                </motion.button>
              </div>
            </motion.div>

            {/* Bottom-Right Floating Dual-App QR Switcher with BorderBeam */}
            <motion.div
              initial={{ opacity: 0, y: 26 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.5, delay: 0.15 }}
              className="lg:col-span-5 flex lg:justify-end"
            >
              <BorderBeamCard className="w-full sm:max-w-[385px] shadow-2xl">
                <div className="bg-gradient-to-br from-[#059669] to-[#10B981] text-[#05140E] p-4 sm:p-5 space-y-3 rounded-[30.5px]">
                  <div className="inline-flex rounded-full bg-[#05140E]/15 p-1 gap-1">
                    <button
                      type="button"
                      onClick={() => setQrTargetApp('customer')}
                      className={`px-3 py-1 rounded-full text-[11px] font-extrabold cursor-pointer transition-colors ${
                        qrTargetApp === 'customer'
                          ? 'bg-[#05140E] text-emerald-400'
                          : 'text-[#05140E]'
                      }`}
                    >
                      Customer App
                    </button>
                    <button
                      type="button"
                      onClick={() => setQrTargetApp('pro')}
                      className={`px-3 py-1 rounded-full text-[11px] font-extrabold cursor-pointer transition-colors ${
                        qrTargetApp === 'pro'
                          ? 'bg-[#05140E] text-emerald-400'
                          : 'text-[#05140E]'
                      }`}
                    >
                      UstadPlace Pro
                    </button>
                  </div>

                  <div className="flex items-center justify-between gap-4">
                    <div className="space-y-1.5">
                      <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full bg-[#05140E]/15 text-[10px] font-extrabold uppercase">
                        <Sparkles className="w-3 h-3" />
                        <span>
                          {qrTargetApp === 'customer'
                            ? 'Rs. 0 Customer Fee'
                            : '0% Commission'}
                        </span>
                      </span>
                      <p className="text-base font-extrabold leading-snug">
                        {qrTargetApp === 'customer'
                          ? 'Scan to get UstadPlace — Rs. 0 fee for customers'
                          : 'Scan for UstadPlace Pro — Keep 100% cash'}
                      </p>
                    </div>

                    <div className="shrink-0 w-24 h-24 rounded-2xl bg-white p-1.5 shadow-lg flex items-center justify-center">
                      {heroQrUrl ? (
                        <img
                          src={heroQrUrl}
                          alt="Scan QR to download app"
                          className="w-full h-full object-contain rounded-lg"
                        />
                      ) : (
                        <div className="w-full h-full rounded-lg bg-slate-200 animate-pulse" />
                      )}
                    </div>
                  </div>
                </div>
              </BorderBeamCard>
            </motion.div>
          </div>
        </div>
      </section>

      {/* VengeanceUI-Style Infinite Kinetic Marquee */}
      <FeatureMarquee items={MARQUEE_PILLARS} />

      {/* 3. Spotlight KPI Bento Strip */}
      <section className="w-full bg-white dark:bg-[#0D111A] border-b border-zinc-200/80 dark:border-white/10">
        <div className="max-w-[1440px] mx-auto px-4 sm:px-8 py-8 grid grid-cols-2 lg:grid-cols-4 gap-4 sm:gap-6">
          {[
            { v: 'Rs. 0', t: 'Customer Booking Fee', s: 'Compare PKR bids completely free' },
            { v: '100%', t: 'Cash Kept in Pro App', s: 'Zero per-job commission cut' },
            { v: '10 sec', t: 'Sequential Dispatch Ring', s: 'FCM lock-screen alerts' },
            { v: 'CNIC', t: 'Verified Craftsmen', s: 'ID + Selfie + 4-PIN Start' },
          ].map((item) => (
            <SpotlightCard
              key={item.t}
              className="rounded-3xl bg-[#F8FAFC] dark:bg-[#111827] border border-zinc-200/80 dark:border-white/10 p-5"
            >
              <p className="text-2xl sm:text-3xl font-extrabold font-mono-num text-emerald-700 dark:text-emerald-400">
                {item.v}
              </p>
              <p className="text-sm font-extrabold mt-1">{item.t}</p>
              <p className="text-xs text-zinc-500 dark:text-slate-400 mt-0.5">{item.s}</p>
            </SpotlightCard>
          ))}
        </div>
      </section>

      {/* 4. Interactive Dual-App Phone Preview (Customer App vs UstadPlace Pro) */}
      <section
        id="apps-preview"
        className="w-full max-w-[1440px] mx-auto px-4 sm:px-8 py-14 sm:py-20"
      >
        <BorderBeamCard className="bg-white dark:bg-[#111827] border border-zinc-200/80 dark:border-white/10 shadow-xl">
          <div className="bg-white dark:bg-[#111827] rounded-[30.5px] p-6 sm:p-10 lg:p-12 grid grid-cols-1 lg:grid-cols-12 gap-10 items-center">
            <div className="lg:col-span-6 space-y-6">
              <span className="inline-flex items-center gap-2 px-3.5 py-1 rounded-full bg-emerald-500/12 text-emerald-700 dark:text-emerald-400 text-xs font-extrabold uppercase">
                <Sparkles className="w-3.5 h-3.5" />
                <span>Interactive Two-App Experience</span>
              </span>
              <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight leading-tight">
                One ecosystem, two specialized Yango-grade mobile apps
              </h2>
              <p className="text-base text-zinc-600 dark:text-slate-300 leading-relaxed">
                Switch between the homeowner radar experience and the technician Pro cockpit below to inspect the exact buttons, voice orb, and bottom-left Active ON/OFF mechanics.
              </p>

              <div className="inline-flex rounded-2xl p-1.5 bg-zinc-100 dark:bg-white/5 border border-zinc-200/80 dark:border-white/10 gap-1.5">
                <button
                  type="button"
                  onClick={() => setPhonePreviewMode('customer')}
                  className={`min-h-[44px] px-5 rounded-xl text-xs font-extrabold cursor-pointer transition-all ${
                    phonePreviewMode === 'customer'
                      ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] shadow-sm'
                      : 'text-zinc-600 dark:text-slate-300'
                  }`}
                >
                  UstadPlace (Customer)
                </button>
                <button
                  type="button"
                  onClick={() => setPhonePreviewMode('pro')}
                  className={`min-h-[44px] px-5 rounded-xl text-xs font-extrabold cursor-pointer transition-all ${
                    phonePreviewMode === 'pro'
                      ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] shadow-sm'
                      : 'text-zinc-600 dark:text-slate-300'
                  }`}
                >
                  UstadPlace Pro (Technician)
                </button>
              </div>
            </div>

            <div className="lg:col-span-6 flex justify-center">
              <div className="w-full max-w-[360px] rounded-[40px] bg-[#09090B] text-white p-4 border-4 border-zinc-800 shadow-2xl relative overflow-hidden">
                <div className="w-20 h-1.5 bg-zinc-700 rounded-full mx-auto mb-4" />
                <AnimatePresence mode="wait">
                  {phonePreviewMode === 'customer' ? (
                    <motion.div
                      key="customer-phone"
                      initial={{ opacity: 0, y: 12 }}
                      animate={{ opacity: 1, y: 0 }}
                      exit={{ opacity: 0, y: -12 }}
                      className="space-y-3 min-h-[340px] flex flex-col justify-between"
                    >
                      <div className="rounded-2xl bg-white/8 border border-white/10 p-3 flex items-center justify-between text-xs">
                        <span className="font-extrabold">UstadPlace Radar</span>
                        <span className="text-emerald-400 font-bold">8 Ustads Live</span>
                      </div>

                      <div className="rounded-3xl bg-gradient-to-br from-emerald-950/90 to-zinc-900 border border-emerald-500/35 p-4 space-y-2.5 text-center">
                        <div className="w-12 h-12 mx-auto rounded-full bg-emerald-500 text-[#05140E] flex items-center justify-center">
                          <Mic className="w-6 h-6" />
                        </div>
                        <p className="text-sm font-extrabold">Hold to Speak / بول کر بتائیں</p>
                        <p className="text-[11px] text-slate-300">
                          Tap or hold to record Urdu repair voice note
                        </p>
                      </div>

                      <div className="rounded-2xl bg-white/5 border border-white/10 p-3.5 space-y-2">
                        <div className="flex items-center justify-between text-xs">
                          <span className="font-bold">Tariq Mahmood · Plumber</span>
                          <span className="font-mono-num text-emerald-400 font-extrabold">
                            Rs. 1,200
                          </span>
                        </div>
                        <p className="text-[11px] text-slate-400">
                          CNIC Verified · 12 min ETA · 4-PIN Arrival Start
                        </p>
                      </div>
                    </motion.div>
                  ) : (
                    <motion.div
                      key="pro-phone"
                      initial={{ opacity: 0, y: 12 }}
                      animate={{ opacity: 1, y: 0 }}
                      exit={{ opacity: 0, y: -12 }}
                      className="space-y-3 min-h-[340px] flex flex-col justify-between"
                    >
                      <div className="rounded-2xl bg-white/8 border border-white/10 p-3 flex items-center justify-between text-xs">
                        <span className="font-extrabold">UstadPlace Pro</span>
                        <span className="text-amber-400 font-mono-num font-bold">
                          30d 0% Pass
                        </span>
                      </div>

                      <div className="rounded-2xl bg-amber-500/15 border border-amber-500/50 p-3.5 space-y-1.5">
                        <p className="text-[10px] font-extrabold uppercase text-amber-300">
                          10s Sequential Ring Alert
                        </p>
                        <p className="text-sm font-extrabold">
                          Kitchen Sink Pipe Leak · 0.8 km
                        </p>
                        <div className="flex items-center justify-between pt-1">
                          <span className="font-mono-num font-extrabold text-amber-400">
                            Offer: Rs. 1,200
                          </span>
                          <span className="px-3 py-1 rounded-full bg-emerald-500 text-[#05140E] text-[11px] font-extrabold">
                            1-Tap Bid
                          </span>
                        </div>
                      </div>

                      {/* Signature Bottom-Left Interactive Active ON/OFF Switch */}
                      <div className="flex items-center justify-start pt-2">
                        <button
                          type="button"
                          onClick={() => setProDutyActive((v) => !v)}
                          className={`px-3.5 py-2 rounded-full border-2 inline-flex items-center gap-2.5 cursor-pointer transition-all ${
                            proDutyActive
                              ? 'bg-[#059669] border-emerald-300 text-white'
                              : 'bg-zinc-900 border-white/20 text-white'
                          }`}
                        >
                          <span
                            className={`w-2.5 h-2.5 rounded-full ${
                              proDutyActive ? 'bg-white animate-ping' : 'bg-rose-500'
                            }`}
                          />
                          <span className="text-xs font-extrabold">
                            {proDutyActive ? 'Active ON' : 'Offline'}
                          </span>
                          <span
                            className={`w-9 h-5 rounded-full bg-white/25 p-0.5 flex items-center ${
                              proDutyActive ? 'justify-end' : 'justify-start'
                            }`}
                          >
                            <span className="w-4 h-4 rounded-full bg-white" />
                          </span>
                        </button>
                      </div>
                    </motion.div>
                  )}
                </AnimatePresence>
              </div>
            </div>
          </div>
        </BorderBeamCard>
      </section>

      {/* 5. Spotlight 6-Trade Bento Grid */}
      <section
        id="services"
        className="w-full max-w-[1440px] mx-auto px-4 sm:px-8 pb-16 sm:pb-20 space-y-8"
      >
        <div className="space-y-2">
          <p className="text-xs font-extrabold uppercase tracking-widest text-emerald-700 dark:text-emerald-400">
            6 Essential Home Repair Trades
          </p>
          <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight">
            {lang === 'ur'
              ? 'ہر گھریلو کام کے لیے ماہر استاد'
              : 'Verified specialists inside the UstadPlace app'}
          </h2>
        </div>

        <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-6 gap-3.5 sm:gap-4">
          {PROMO_TRADES.map((trade) => (
            <motion.button
              key={trade.id}
              type="button"
              whileHover={{ y: -5, scale: 1.02 }}
              whileTap={{ scale: 0.98 }}
              onClick={() => {
                setQrTargetApp('customer');
                setDownloadOpen(true);
              }}
              className="text-left cursor-pointer"
            >
              <SpotlightCard className="h-full rounded-[28px] p-5 bg-white dark:bg-[#111827] border border-zinc-200/80 dark:border-white/10 hover:border-emerald-500/60 shadow-sm hover:shadow-xl">
                <div className="flex flex-col justify-between gap-5 h-full">
                  <span
                    className={`w-12 h-12 rounded-2xl flex items-center justify-center border border-zinc-200/70 dark:border-white/10 ${trade.accentBg}`}
                  >
                    <TradeIcon trade={trade.id} className={`w-6 h-6 ${trade.accentText}`} />
                  </span>
                  <div>
                    <h3 className="text-base sm:text-lg font-extrabold">{trade.labelEn}</h3>
                    <p className="font-urdu text-sm font-bold text-zinc-500 dark:text-slate-400">
                      {trade.labelUr}
                    </p>
                    <p className="text-[11px] text-zinc-500 dark:text-slate-400 mt-1.5">
                      {lang === 'ur' ? trade.tagsUr : trade.tagsEn}
                    </p>
                  </div>
                </div>
              </SpotlightCard>
            </motion.button>
          ))}
        </div>
      </section>

      {/* 6. Real-World Household Repair Scenarios Grid */}
      <section className="w-full max-w-[1440px] mx-auto px-4 sm:px-8 pb-16 sm:pb-20 space-y-8">
        <div className="space-y-2 max-w-2xl">
          <p className="text-xs font-extrabold uppercase tracking-widest text-emerald-700 dark:text-emerald-400">
            Real Daily Use Cases
          </p>
          <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight">
            Built for real household emergencies &amp; fair technician income
          </h2>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-5">
          {HOUSEHOLD_STORIES.map((story) => (
            <SpotlightCard
              key={story.titleEn}
              className="rounded-3xl bg-white dark:bg-[#111827] border border-zinc-200/80 dark:border-white/10 p-6 shadow-sm"
            >
              <div className="flex flex-col justify-between gap-5 h-full">
                <div className="space-y-3">
                  <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-emerald-500/12 text-emerald-700 dark:text-emerald-300 text-[11px] font-extrabold">
                    <Navigation className="w-3 h-3" />
                    {story.tag}
                  </span>
                  <h3 className="text-lg font-extrabold leading-snug">{story.titleEn}</h3>
                  <p className="text-xs sm:text-sm text-zinc-600 dark:text-slate-300 leading-relaxed">
                    {story.descEn}
                  </p>
                </div>
                <div className="pt-3 border-t border-zinc-200/70 dark:border-white/10 flex items-center justify-between text-xs font-extrabold">
                  <span className="text-zinc-500">Direct Payment</span>
                  <span className="font-mono-num text-emerald-700 dark:text-emerald-400">
                    {story.cost}
                  </span>
                </div>
              </div>
            </SpotlightCard>
          ))}
        </div>
      </section>

      {/* 7. Dual-App Dispatch Mechanics Walkthrough */}
      <section
        id="how-it-works"
        className="w-full max-w-[1440px] mx-auto px-4 sm:px-8 pb-16 sm:pb-24"
      >
        <div className="rounded-[36px] bg-white dark:bg-[#111827] border border-zinc-200/80 dark:border-white/10 p-6 sm:p-10 lg:p-12 shadow-sm space-y-8">
          <div className="space-y-2 max-w-2xl">
            <p className="text-xs font-extrabold uppercase tracking-widest text-emerald-700 dark:text-emerald-400">
              Dual-App Architecture
            </p>
            <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight">
              How UstadPlace &amp; UstadPlace Pro work together in real time
            </h2>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
            {HOW_STEPS.map((step, idx) => {
              const Icon = step.icon;
              const selected = activeStepIdx === idx;
              return (
                <button
                  key={step.id}
                  type="button"
                  onClick={() => setActiveStepIdx(idx)}
                  className={`rounded-3xl p-5 text-left border transition-all cursor-pointer flex flex-col justify-between gap-4 ${
                    selected
                      ? 'bg-[#09090B] text-white border-emerald-500 shadow-xl'
                      : 'bg-[#F8FAFC] dark:bg-white/5 border-zinc-200/80 dark:border-white/10'
                  }`}
                >
                  <div className="flex items-center justify-between">
                    <span
                      className={`w-11 h-11 rounded-2xl flex items-center justify-center ${
                        selected
                          ? 'bg-emerald-500 text-[#05140E]'
                          : 'bg-emerald-500/12 text-emerald-600 dark:text-emerald-400'
                      }`}
                    >
                      <Icon className="w-5 h-5" />
                    </span>
                    <span
                      className={`text-sm font-mono-num font-extrabold ${
                        selected ? 'text-emerald-400' : 'text-zinc-400'
                      }`}
                    >
                      {step.num}
                    </span>
                  </div>
                  <div>
                    <h3 className="text-base font-extrabold">
                      {lang === 'ur' ? step.ur : step.en}
                    </h3>
                    <p
                      className={`text-xs mt-1.5 leading-relaxed ${
                        selected ? 'text-slate-300' : 'text-zinc-600 dark:text-slate-400'
                      }`}
                    >
                      {lang === 'ur' ? step.descUr : step.descEn}
                    </p>
                  </div>
                </button>
              );
            })}
          </div>
        </div>
      </section>

      {/* 8. Feature Showcases With BorderBeam Simulator + Editorial Photography */}
      <section className="w-full max-w-[1440px] mx-auto px-4 sm:px-8 pb-16 sm:pb-24 space-y-12 sm:space-y-20">
        {/* Live Voice Bidding Simulator */}
        <BorderBeamCard className="bg-white dark:bg-[#111827] border border-zinc-200/80 dark:border-white/10 shadow-sm">
          <div className="bg-white dark:bg-[#111827] rounded-[30.5px] p-6 sm:p-10 lg:p-12 grid grid-cols-1 lg:grid-cols-12 gap-8 lg:gap-12 items-center">
            <div className="lg:col-span-6 space-y-5">
              <span className="inline-flex items-center gap-2 px-3.5 py-1 rounded-full bg-emerald-500/12 text-emerald-700 dark:text-emerald-400 text-xs font-extrabold uppercase">
                <Mic className="w-3.5 h-3.5" />
                <span>Voice-First Urdu Posting</span>
              </span>
              <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight leading-tight">
                Voice-First Urdu Posting &amp; Live PKR Bidding
              </h2>
              <p className="text-base text-zinc-600 dark:text-slate-300 leading-relaxed">
                Speak naturally in Urdu or Roman Urdu inside the UstadPlace app. Gemini AI extracts the repair scope and estimates fair PKR pricing while nearby technicians bid live.
              </p>
              <div className="flex flex-wrap gap-2">
                {VOICE_SCENARIOS.map((sc) => (
                  <button
                    key={sc.id}
                    type="button"
                    onClick={() => setDemoScenarioId(sc.id)}
                    className={`min-h-[38px] px-4 rounded-full text-xs font-bold cursor-pointer ${
                      demoScenarioId === sc.id
                        ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E]'
                        : 'bg-zinc-100 dark:bg-white/10 text-zinc-700 dark:text-slate-200'
                    }`}
                  >
                    Preview {sc.labelEn}
                  </button>
                ))}
              </div>
            </div>

            <div className="lg:col-span-6">
              <div className="rounded-[28px] bg-[#09090B] text-white p-6 space-y-5 border border-emerald-500/30 shadow-2xl">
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
                    <p className="font-urdu text-sm font-semibold">
                      &ldquo;{activeScenario.quoteUr}&rdquo;
                    </p>
                  </div>
                </div>

                <div className="h-8 rounded-2xl bg-white/5 px-4 flex items-center gap-1.5 overflow-hidden">
                  {[35, 75, 50, 95, 65, 85, 45, 90, 60, 100, 55, 80].map((h, i) => (
                    <motion.span
                      key={`${demoScenarioId}-${i}`}
                      animate={{
                        height: [`${Math.max(25, h * 0.45)}%`, `${h}%`, `${Math.max(25, h * 0.5)}%`],
                      }}
                      transition={{ duration: 1.3, repeat: Infinity, delay: i * 0.08 }}
                      className="flex-1 rounded-full bg-emerald-400/85"
                    />
                  ))}
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                  {activeScenario.bids.map((b, idx) => (
                    <div
                      key={b.name}
                      className="rounded-2xl bg-white/5 border border-white/10 p-4 space-y-1"
                    >
                      <div className="flex items-center justify-between text-xs">
                        <span className="font-bold text-slate-200">{b.name}</span>
                        <span className="text-amber-400 font-mono-num font-bold">★ {b.rating}</span>
                      </div>
                      <p
                        className={`text-xl font-extrabold font-mono-num ${
                          idx === 0 ? 'text-emerald-400' : 'text-amber-400'
                        }`}
                      >
                        Rs. {b.pkr.toLocaleString('en-PK')}
                      </p>
                      <p className="text-[11px] text-slate-400 flex items-center gap-1">
                        <Clock className="w-3 h-3 text-emerald-400" />
                        {b.eta} ETA · CNIC Verified
                      </p>
                    </div>
                  ))}
                </div>
              </div>
            </div>
          </div>
        </BorderBeamCard>

        {/* Safety Section Photo */}
        <div
          id="safety"
          className="grid grid-cols-1 lg:grid-cols-12 gap-8 lg:gap-12 items-center rounded-[36px] bg-white dark:bg-[#111827] border border-zinc-200/80 dark:border-white/10 p-6 sm:p-10 lg:p-12 shadow-sm"
        >
          <div className="lg:col-span-6 order-2 lg:order-1">
            <div className="relative rounded-[28px] overflow-hidden border border-zinc-200/80 dark:border-white/10 shadow-xl aspect-[4/3]">
              <img
                src="/images/feature-safety-trust.jpg"
                alt="CNIC verified technician greeting homeowner safely"
                className="w-full h-full object-cover object-top"
              />
              <div className="absolute inset-x-3 bottom-3 rounded-2xl bg-[#09090B]/90 backdrop-blur-xl border border-emerald-500/40 p-3.5 text-white flex items-center justify-between">
                <div className="flex items-center gap-2.5">
                  <span className="w-9 h-9 rounded-xl bg-emerald-500 text-[#05140E] flex items-center justify-center">
                    <ShieldCheck className="w-5 h-5" />
                  </span>
                  <div>
                    <p className="text-xs font-extrabold">NADRA CNIC &amp; Selfie Verified</p>
                    <p className="text-[11px] text-emerald-300">WhatsApp Family Safety Card</p>
                  </div>
                </div>
                <span className="px-2.5 py-1 rounded-full bg-emerald-500/20 text-emerald-300 text-[10px] font-mono-num font-bold">
                  4-PIN START
                </span>
              </div>
            </div>
          </div>

          <div className="lg:col-span-6 order-1 lg:order-2 space-y-5">
            <span className="inline-flex items-center gap-2 px-3.5 py-1 rounded-full bg-emerald-500/12 text-emerald-700 dark:text-emerald-400 text-xs font-extrabold uppercase">
              <ShieldCheck className="w-3.5 h-3.5" />
              <span>CNIC KYC + Family Safety</span>
            </span>
            <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight leading-tight">
              Doorstep Safety Built for Pakistani Families
            </h2>
            <p className="text-base text-zinc-600 dark:text-slate-300 leading-relaxed">
              Every technician inside UstadPlace Pro completes CNIC front/back and live selfie checks before entering the dispatch pool. Homeowners receive a 4-digit start code and 1-tap WhatsApp Family Safety Card.
            </p>
          </div>
        </div>

        {/* UstadPlace Pro Technician Section Photo */}
        <div
          id="ustad-pro"
          className="grid grid-cols-1 lg:grid-cols-12 gap-8 lg:gap-12 items-center rounded-[36px] bg-[#09090B] text-white border border-emerald-500/30 p-6 sm:p-10 lg:p-12 shadow-xl"
        >
          <div className="lg:col-span-6 space-y-5">
            <span className="inline-flex items-center gap-2 px-3.5 py-1 rounded-full bg-amber-500/20 text-amber-300 text-xs font-extrabold uppercase">
              <Wallet className="w-3.5 h-3.5" />
              <span>UstadPlace Pro · 0% Commission</span>
            </span>
            <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight leading-tight">
              For Ustads: Keep 100% Cash with Yango Pro Mechanics
            </h2>
            <p className="text-base text-slate-300 leading-relaxed">
              Dedicated mobile companion app with a persistent bottom-left Active ON/OFF switch, 10-second sequential ring escalation (even on lock screen), background GPS accuracy, and 0% per-job deductions.
            </p>
            <button
              type="button"
              onClick={() => {
                setQrTargetApp('pro');
                setDownloadOpen(true);
              }}
              className="min-h-[50px] px-7 rounded-full bg-emerald-500 hover:bg-emerald-400 text-[#05140E] text-sm font-extrabold inline-flex items-center gap-2 cursor-pointer"
            >
              <HardHat className="w-4 h-4" />
              <span>Download UstadPlace Pro</span>
              <ArrowRight className="w-4 h-4" />
            </button>
          </div>

          <div className="lg:col-span-6">
            <div className="relative rounded-[28px] overflow-hidden border border-white/15 shadow-2xl aspect-[4/3]">
              <img
                src="/images/feature-ustad-earnings.jpg"
                alt="Master technician keeping 100 percent cash earnings with UstadPlace Pro"
                className="w-full h-full object-cover object-top"
              />
              <div className="absolute top-3 left-3 rounded-2xl bg-[#09090B]/90 backdrop-blur-xl border border-emerald-400/40 px-3.5 py-2 flex items-center gap-2">
                <BadgeCheck className="w-4 h-4 text-emerald-400" />
                <span className="text-xs font-extrabold">
                  30-Day Free Trial · 100% Cash Yours
                </span>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* 9. Gradual Pakistan Rollout Stages (Zero Area Names Listed) */}
      <section
        id="rollout"
        className="w-full max-w-[1440px] mx-auto px-4 sm:px-8 pb-16 sm:pb-24"
      >
        <div className="rounded-[36px] bg-white dark:bg-[#111827] border border-zinc-200/80 dark:border-white/10 p-6 sm:p-10 lg:p-12 shadow-sm space-y-6">
          <div className="space-y-2 max-w-3xl">
            <span className="inline-flex items-center gap-2 px-3.5 py-1 rounded-full bg-emerald-500/12 text-emerald-700 dark:text-emerald-400 text-xs font-extrabold uppercase">
              <Layers className="w-3.5 h-3.5" />
              <span>Pakistan Rollout</span>
            </span>
            <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight">
              Starting focused in launch neighborhoods — expanding nationwide
            </h2>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-3 gap-5">
            {[
              {
                stage: 'Stage 01',
                status: 'Live Pilot Active',
                title: 'First Neighborhood Launch Zones',
                desc: 'Delivering 15-minute arrivals, CNIC verification, and 0% commission dispatch in initial focused blocks.',
              },
              {
                stage: 'Stage 02',
                status: 'Expanding Next',
                title: 'Surrounding Urban Clusters',
                desc: 'Onboarding verified trade clusters gradually across adjacent residential sectors.',
              },
              {
                stage: 'Stage 03',
                status: 'Nationwide Network',
                title: 'All Across Pakistan',
                desc: 'Scaling reliable household repairs and zero-commission dignity for Ustads nationwide.',
              },
            ].map((s) => (
              <SpotlightCard
                key={s.stage}
                className="rounded-3xl bg-[#F8FAFC] dark:bg-white/5 border border-zinc-200/80 dark:border-white/10 p-6"
              >
                <div className="space-y-2">
                  <div className="flex items-center justify-between text-xs font-extrabold">
                    <span className="font-mono-num text-zinc-500">{s.stage}</span>
                    <span className="text-emerald-600 dark:text-emerald-400">{s.status}</span>
                  </div>
                  <h3 className="text-lg font-extrabold">{s.title}</h3>
                  <p className="text-xs sm:text-sm text-zinc-600 dark:text-slate-300 leading-relaxed">
                    {s.desc}
                  </p>
                </div>
              </SpotlightCard>
            ))}
          </div>
        </div>
      </section>

      {/* 10. FAQ Accordion */}
      <section
        id="faq"
        className="w-full bg-white dark:bg-[#0D111A] border-t border-zinc-200 dark:border-white/10 py-16 sm:py-20"
      >
        <div className="max-w-[1440px] mx-auto px-4 sm:px-8 space-y-8">
          <h2 className="text-3xl sm:text-4xl font-extrabold tracking-tight">
            Frequently Asked Questions
          </h2>
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-4 items-start">
            {FAQ_ITEMS.map((item) => {
              const open = openFaqId === item.id;
              return (
                <div
                  key={item.id}
                  className="rounded-3xl bg-[#F8FAFC] dark:bg-[#111827] border border-zinc-200/90 dark:border-white/10 overflow-hidden"
                >
                  <button
                    type="button"
                    onClick={() => setOpenFaqId(open ? null : item.id)}
                    className="w-full p-5 sm:p-6 flex items-center justify-between gap-4 text-left cursor-pointer"
                  >
                    <span className="text-base font-extrabold">
                      {lang === 'ur' ? item.qUr : item.qEn}
                    </span>
                    <ChevronDown
                      className={`w-5 h-5 shrink-0 text-emerald-500 transition-transform ${
                        open ? 'rotate-180' : ''
                      }`}
                    />
                  </button>
                  {open && (
                    <p className="px-5 sm:px-6 pb-5 sm:pb-6 text-sm text-zinc-600 dark:text-slate-300 leading-relaxed">
                      {lang === 'ur' ? item.aUr : item.aEn}
                    </p>
                  )}
                </div>
              );
            })}
          </div>
        </div>
      </section>

      {/* 11. Yango-Style Black Multi-Column Footer (Zero Areas / Real Routes) */}
      <footer className="w-full bg-black text-slate-300 border-t border-white/10">
        <div className="max-w-[1440px] mx-auto px-4 sm:px-8 pt-12 pb-10 space-y-12">
          <div className="grid grid-cols-1 lg:grid-cols-12 gap-10 lg:gap-8">
            <div className="lg:col-span-3 space-y-5">
              <div className="inline-flex items-center gap-2.5">
                <span className="w-8 h-8 rounded-xl bg-emerald-500 text-[#05140E] flex items-center justify-center">
                  <Radar className="w-4 h-4" />
                </span>
                <span className="text-xl font-extrabold tracking-tight text-white">
                  USTADPLACE
                </span>
              </div>

              <div className="flex flex-col gap-2.5 max-w-[205px]">
                <button
                  type="button"
                  onClick={() => {
                    setQrTargetApp('customer');
                    setDownloadOpen(true);
                  }}
                  className="w-full px-3.5 py-2 rounded-xl bg-[#111215] hover:bg-zinc-900 border border-white/20 flex items-center gap-2.5 text-left cursor-pointer"
                >
                  <Smartphone className="w-5 h-5 text-white shrink-0" />
                  <span className="leading-tight">
                    <span className="block text-[9px] uppercase text-slate-400">
                      Customer App
                    </span>
                    <span className="block text-xs font-extrabold text-white">
                      UstadPlace
                    </span>
                  </span>
                </button>

                <button
                  type="button"
                  onClick={() => {
                    setQrTargetApp('pro');
                    setDownloadOpen(true);
                  }}
                  className="w-full px-3.5 py-2 rounded-xl bg-[#111215] hover:bg-zinc-900 border border-white/20 flex items-center gap-2.5 text-left cursor-pointer"
                >
                  <HardHat className="w-5 h-5 text-emerald-400 shrink-0" />
                  <span className="leading-tight">
                    <span className="block text-[9px] uppercase text-slate-400">
                      Technician App
                    </span>
                    <span className="block text-xs font-extrabold text-white">
                      UstadPlace Pro
                    </span>
                  </span>
                </button>
              </div>
            </div>

            <div className="lg:col-span-9 grid grid-cols-2 sm:grid-cols-3 md:grid-cols-5 gap-6 sm:gap-8 text-xs">
              <div className="space-y-3">
                <p className="font-extrabold text-white">Our services</p>
                <div className="flex flex-col items-start gap-2 text-slate-400">
                  {PROMO_TRADES.map((t) => (
                    <button
                      key={t.id}
                      type="button"
                      onClick={() => setDownloadOpen(true)}
                      className="hover:text-white cursor-pointer"
                    >
                      {lang === 'ur' ? t.labelUr : t.labelEn}
                    </button>
                  ))}
                </div>
              </div>

              <div className="space-y-3">
                <p className="font-extrabold text-white">For homeowners</p>
                <div className="flex flex-col items-start gap-2 text-slate-400">
                  <Link href="/download" className="hover:text-white">
                    UstadPlace App
                  </Link>
                  <button
                    type="button"
                    onClick={() => scrollToSection('how-it-works')}
                    className="hover:text-white cursor-pointer"
                  >
                    How It Works
                  </button>
                  <Link href="/safety" className="hover:text-white">
                    Family Safety Card
                  </Link>
                  <button
                    type="button"
                    onClick={() => scrollToSection('faq')}
                    className="hover:text-white cursor-pointer"
                  >
                    FAQ
                  </button>
                </div>
              </div>

              <div className="space-y-3">
                <p className="font-extrabold text-white">Earn with us</p>
                <div className="flex flex-col items-start gap-2 text-slate-400">
                  <Link href="/download" className="hover:text-white">
                    UstadPlace Pro App
                  </Link>
                  <Link href="/partners" className="hover:text-white">
                    0% Commission Pass
                  </Link>
                  <Link href="/partners" className="hover:text-white">
                    For Partners
                  </Link>
                  <Link href="/safety" className="hover:text-white">
                    CNIC Verification
                  </Link>
                </div>
              </div>

              <div className="space-y-3">
                <p className="font-extrabold text-white">Company</p>
                <div className="flex flex-col items-start gap-2 text-slate-400">
                  <Link href="/about" className="hover:text-white">
                    About us
                  </Link>
                  <Link href="/safety" className="hover:text-white">
                    Safety Guidelines
                  </Link>
                  <Link href="/careers" className="hover:text-white">
                    Careers
                  </Link>
                  <button
                    type="button"
                    onClick={() => scrollToSection('rollout')}
                    className="hover:text-white cursor-pointer"
                  >
                    Rollout Roadmap
                  </button>
                </div>
              </div>

              <div className="space-y-3">
                <p className="font-extrabold text-white">Support &amp; Legal</p>
                <div className="flex flex-col items-start gap-2 text-slate-400">
                  <Link href="/app-permissions" className="hover:text-white">
                    App Permissions
                  </Link>
                  <Link href="/privacy" className="hover:text-white">
                    Privacy Policy
                  </Link>
                  <Link href="/terms" className="hover:text-white">
                    Terms of Use
                  </Link>
                  <Link href="/support" className="hover:text-white">
                    Support
                  </Link>
                </div>
              </div>
            </div>
          </div>

          <div className="flex flex-wrap items-center justify-end gap-3 pt-4">
            <button
              type="button"
              onClick={() => setLang((l) => (l === 'en' ? 'ur' : 'en'))}
              className="min-h-[38px] px-4 rounded-full bg-white/10 hover:bg-white/15 border border-white/15 text-xs font-bold text-white inline-flex items-center gap-2 cursor-pointer"
            >
              <Globe className="w-3.5 h-3.5 text-emerald-400" />
              <span>{lang === 'en' ? 'English' : 'اردو'}</span>
              <ChevronDown className="w-3.5 h-3.5 text-slate-400" />
            </button>

            <Link
              href="/support"
              aria-label="Contact Support"
              className="w-9 h-9 rounded-full bg-white/10 hover:bg-emerald-500 hover:text-[#05140E] text-white inline-flex items-center justify-center"
            >
              <Phone className="w-4 h-4" />
            </Link>
          </div>

          <div className="pt-6 border-t border-white/10 space-y-2.5 text-[11px] text-slate-500 leading-relaxed">
            <p className="text-slate-400 font-semibold">
              © {new Date().getFullYear()} UstadPlace Technologies · ustadplace.com
            </p>
            <p className="max-w-5xl">
              UstadPlace is an informational marketplace connecting homeowners with independent CNIC-verified repair technicians. Repair services are performed directly by independent technicians and settled directly in cash with zero per-job commission.
            </p>
          </div>
        </div>
      </footer>

      {/* Dual-App QR Download Modal */}
      {downloadOpen && (
        <div
          role="dialog"
          aria-modal="true"
          aria-label="Download UstadPlace & UstadPlace Pro"
          className="fixed inset-0 z-[800] bg-black/75 backdrop-blur-md flex items-center justify-center p-4"
        >
          <div className="w-full max-w-2xl rounded-[32px] bg-[#09090B] text-white border border-white/15 p-6 sm:p-8 space-y-6 shadow-2xl">
            <div className="flex items-start justify-between gap-4">
              <div>
                <p className="text-xs font-extrabold uppercase tracking-wider text-emerald-400">
                  Mobile Applications · Flutter Android &amp; iOS
                </p>
                <h3 className="text-2xl font-extrabold mt-1">
                  Choose Your UstadPlace App
                </h3>
              </div>
              <button
                type="button"
                onClick={() => setDownloadOpen(false)}
                aria-label="Close download modal"
                className="w-10 h-10 rounded-full bg-white/10 hover:bg-white/20 flex items-center justify-center cursor-pointer"
              >
                <X className="w-5 h-5" />
              </button>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <div className="rounded-3xl bg-white/5 border border-emerald-500/35 p-5 space-y-4">
                <div className="flex items-center justify-between">
                  <span className="px-2.5 py-1 rounded-full bg-emerald-500/20 text-emerald-300 text-[11px] font-extrabold">
                    For Customers
                  </span>
                  <CheckCircle2 className="w-4 h-4 text-emerald-400" />
                </div>
                <div>
                  <h4 className="text-lg font-extrabold">UstadPlace</h4>
                  <p className="text-xs text-slate-400 mt-1">
                    Urdu voice posting, live radar map, transparent PKR bidding &amp; 4-PIN safety.
                  </p>
                </div>
                <div className="w-28 h-28 rounded-2xl bg-white p-2 mx-auto">
                  {modalCustomerQr && (
                    <img
                      src={modalCustomerQr}
                      alt="UstadPlace Customer App QR"
                      className="w-full h-full object-contain"
                    />
                  )}
                </div>
                <p className="text-center text-[11px] font-mono-num text-emerald-400">
                  pk.ustadplace.app
                </p>
              </div>

              <div className="rounded-3xl bg-white/5 border border-amber-500/35 p-5 space-y-4">
                <div className="flex items-center justify-between">
                  <span className="px-2.5 py-1 rounded-full bg-amber-500/20 text-amber-300 text-[11px] font-extrabold">
                    For Technicians
                  </span>
                  <HardHat className="w-4 h-4 text-amber-400" />
                </div>
                <div>
                  <h4 className="text-lg font-extrabold">UstadPlace Pro</h4>
                  <p className="text-xs text-slate-400 mt-1">
                    Bottom-left Active ON/OFF switch, 10s lock-screen ring dispatch &amp; 0% commission.
                  </p>
                </div>
                <div className="w-28 h-28 rounded-2xl bg-white p-2 mx-auto">
                  {modalProQr && (
                    <img
                      src={modalProQr}
                      alt="UstadPlace Pro App QR"
                      className="w-full h-full object-contain"
                    />
                  )}
                </div>
                <p className="text-center text-[11px] font-mono-num text-amber-400">
                  pk.ustadplace.pro
                </p>
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
