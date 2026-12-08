import React from 'react';
import { motion } from 'motion/react';
import {
  ArrowLeft,
  ArrowRight,
  BadgeCheck,
  Briefcase,
  Camera,
  CheckCircle2,
  FileText,
  HardHat,
  Headphones,
  Info,
  Lock,
  MapPin,
  Mic,
  Radar,
  ShieldCheck,
  Smartphone,
  Users,
} from 'lucide-react';
import { useMarketplaceStore } from '../lib/store';
import type { Language } from '../types';

export type FooterPageSlug =
  | '/about'
  | '/safety'
  | '/partners'
  | '/careers'
  | '/support'
  | '/privacy'
  | '/terms'
  | '/app-permissions';

export const FOOTER_PAGE_SLUGS: ReadonlySet<string> = new Set<FooterPageSlug>([
  '/about',
  '/safety',
  '/partners',
  '/careers',
  '/support',
  '/privacy',
  '/terms',
  '/app-permissions',
]);

interface FooterInfoPageProps {
  slug: FooterPageSlug;
  onNavigate: (path: string) => void;
  onOpenGetApp: () => void;
}

interface PageMeta {
  slug: FooterPageSlug;
  tabLabelEn: string;
  tabLabelUr: string;
  badgeEn: string;
  badgeUr: string;
  titleEn: string;
  titleUr: string;
  subtitleEn: string;
  subtitleUr: string;
  icon: React.ComponentType<{ className?: string }>;
  sections: Array<{
    headingEn: string;
    headingUr: string;
    bodyEn: string;
    bodyUr: string;
    bulletsEn?: string[];
    bulletsUr?: string[];
  }>;
}

const PAGES: Record<FooterPageSlug, PageMeta> = {
  '/about': {
    slug: '/about',
    tabLabelEn: 'About Us',
    tabLabelUr: 'ہمارے بارے میں',
    badgeEn: 'Company · UstadPlace',
    badgeUr: 'کمپنی · استاد پلیس',
    titleEn: 'Built to bring trust, fair pricing, and dignity to Pakistani home services',
    titleUr: 'پاکستانی گھروں اور کاریگروں کے لیے اعتماد اور شفافیت کا نیا نظام',
    subtitleEn:
      'UstadPlace connects homeowners with CNIC-verified local plumbers, electricians, AC mechanics, carpenters, sanitary technicians, and painters — starting in focused launch neighborhoods and scaling across Pakistan.',
    subtitleUr:
      'استاد پلیس گھر مالکان کو شناختی کارڈ سے تصدیق شدہ مقامی پلمبر، الیکٹریشن، اے سی مکینک، کارپینٹر، سینیٹری اور پینٹرز سے براہِ راست جوڑتا ہے۔',
    icon: Info,
    sections: [
      {
        headingEn: 'Why We Created UstadPlace',
        headingUr: 'استاد پلیس کیوں بنایا گیا؟',
        bodyEn:
          'Finding a reliable technician often meant calling unverified numbers, guessing repair costs, and worrying about household safety. At the same time, skilled technicians lost 20%–30% of every job to middleman commissions. UstadPlace solves both sides with a transparent, direct-cash radar.',
        bodyUr:
          'قابلِ اعتماد کاریگر ڈھونڈنا اور مناسب کرایہ طے کرنا ہمیشہ مشکل رہا ہے، جبکہ ماہر کاریگروں کو ایپس پر بھاری کمیشن دینا پڑتا ہے۔ استاد پلیس دونوں مسائل کو براہِ راست شفاف نظام سے حل کرتا ہے۔',
        bulletsEn: [
          'Rs. 0 booking fee for homeowners comparing quotes',
          '100% of customer cash kept by technicians (0% per-job cut)',
          'Voice-first Urdu support so nobody struggles with long English forms',
        ],
        bulletsUr: [
          'کسٹمرز کے لیے بولیاں دیکھنا بالکل مفت',
          'استاد کی کمائی پر 0% کمیشن — پوری نقد رقم استاد کے پاس',
          'اردو وائس نوٹ کی سہولت تاکہ ہر شخص آسانی سے مسئلہ بتا سکے',
        ],
      },
      {
        headingEn: 'Gradual Rollout Philosophy',
        headingUr: 'مرحلہ وار توسیع کا طریقہ کار',
        bodyEn:
          'Instead of spreading thin across entire regions on day one, UstadPlace launches in compact neighborhood clusters first to guarantee 15-minute response times and personal verification before expanding nationwide.',
        bodyUr:
          'پہلے دن سے ہر جگہ بکھرنے کے بجائے ہم چھوٹے رہائشی بلاکس سے معیار اور تیز آمد کو یقینی بنا کر پورے پاکستان میں قدم بہ قدم پھیل رہے ہیں۔',
      },
    ],
  },

  '/safety': {
    slug: '/safety',
    tabLabelEn: 'Safety',
    tabLabelUr: 'حفاظت',
    badgeEn: 'Trust & Protection',
    badgeUr: 'اعتماد اور تحفظ',
    titleEn: 'Every doorstep visit protected by CNIC KYC & Family Safety Tools',
    titleUr: 'ہر وزٹ پر شناختی کارڈ تصدیق اور فیملی سیفٹی کا مکمل تحفظ',
    subtitleEn:
      'Home repairs happen inside your personal family space. Our multi-layer safety workflow ensures accountability before, during, and after every job.',
    subtitleUr:
      'گھریلو مرمت آپ کے اہلِ خانہ کی موجودگی میں ہوتی ہے۔ ہمارا حفاظتی نظام کام سے پہلے، دوران اور بعد میں مکمل تحفظ فراہم کرتا ہے۔',
    icon: ShieldCheck,
    sections: [
      {
        headingEn: 'Before Arrival: NADRA CNIC & Selfie KYC',
        headingUr: 'آمد سے پہلے: شناختی کارڈ اور سیلفی تصدیق',
        bodyEn:
          'Technicians cannot appear on the live customer radar or place bids until their front/back CNIC photos, live selfie, mobile number, and trade credentials pass manual verification.',
        bodyUr:
          'کوئی بھی کاریگر اس وقت تک نقشے پر ظاہر نہیں ہوتا اور بولی نہیں لگا سکتا جب تک اس کا شناختی کارڈ، سیلفی اور موبائل نمبر تصدیق نہ ہو جائے۔',
      },
      {
        headingEn: 'During Visit: 4-Digit Start PIN & WhatsApp Family Safety Card',
        headingUr: 'آمد پر: 4 ہندسوں کا پن اور فیملی سیفٹی کارڈ',
        bodyEn:
          'Once you accept a bid, UstadPlace generates a unique 4-digit job start code and a 1-tap WhatsApp Family Safety Card containing the technician’s verified name, trade, masked CNIC, and live ETA.',
        bodyUr:
          'بولی منظور ہوتے ہی 4 ہندسوں کا خصوصی کوڈ اور واٹس ایپ فیملی سیفٹی کارڈ تیار ہو جاتا ہے جسے آپ ایک کلک میں گھر والوں کو بھیج سکتے ہیں۔',
      },
    ],
  },

  '/partners': {
    slug: '/partners',
    tabLabelEn: 'Partners',
    tabLabelUr: 'شراکت داری',
    badgeEn: 'Earn With Us',
    badgeUr: 'ہمارے ساتھ کمائیں',
    titleEn: 'Partner with UstadPlace as an Independent Ustad or Service Fleet',
    titleUr: 'ماہر استاد یا سروس ورکشاپ کے طور پر استاد پلیس میں شامل ہوں',
    subtitleEn:
      'Keep 100% of your cash earnings with zero commission deductions. Start with a 30-day free trial pass upon CNIC verification.',
    subtitleUr:
      'بغیر کسی کمیشن کے اپنی پوری نقد کمائی خود رکھیں۔ شناختی کارڈ تصدیق کے بعد 30 دن کا مفت پاس حاصل کریں۔',
    icon: HardHat,
    sections: [
      {
        headingEn: 'For Independent Technicians (Ustads)',
        headingUr: 'انفرادی کاریگروں کے لیے',
        bodyEn:
          'Receive instant ring alerts for nearby repair jobs matching your exact skill. Name your own fair PKR price, talk directly with customers, and collect 100% cash upon completion.',
        bodyUr:
          'اپنے کام کے مطابق قریبی آرڈرز کی فوری گھنٹی وصول کریں، اپنی مناسب قیمت طے کریں اور کام کے فوراً بعد پورا کیش خود لیں۔',
        bulletsEn: [
          'Free 30-day starter pass on approval',
          'Keep 100% of every job payment — Rs. 0 commission cut',
          'Build a verified digital reputation with ratings & reviews',
        ],
        bulletsUr: [
          'منظوری پر 30 دن کا مفت ٹرائل پاس',
          'ہر کام کا 100% کیش آپ کا — زیرو کمیشن',
          'کسٹمر ریٹنگز کے ساتھ اپنی مستند ساکھ بنائیں',
        ],
      },
      {
        headingEn: 'Hardware Shops & Workshop Leads',
        headingUr: 'ہارڈویئر اسٹورز اور ورکشاپس',
        bodyEn:
          'Neighborhood sanitaryware stores, electrical suppliers, and HVAC workshops can onboard their trusted technical teams so local homeowners can book verified specialists seamlessly.',
        bodyUr:
          'مقامی ہارڈویئر، سینیٹری اور اے سی ورکشاپس اپنی تصدیق شدہ ٹیموں کو شامل کر کے قریبی گھروں تک اپنی سروس پہنچا سکتی ہیں۔',
      },
    ],
  },

  '/careers': {
    slug: '/careers',
    tabLabelEn: 'Careers',
    tabLabelUr: 'کیریئرز',
    badgeEn: 'Build With Us',
    badgeUr: 'ٹیم کا حصہ بنیں',
    titleEn: 'Help modernize Pakistan’s home repair & skilled labor economy',
    titleUr: 'پاکستان میں ہوم ریپیئر اور ہنرمند روزگار کا مستقبل بنائیں',
    subtitleEn:
      'We are an engineering, product, and field operations team focused on voice UX, real-time dispatch, and trust infrastructure.',
    subtitleUr:
      'ہم وائس ٹیکنالوجی، ریئل ٹائم ڈسپیچ اور اعتماد کے نظام پر کام کرنے والی ایک پرعزم ٹیم ہیں۔',
    icon: Briefcase,
    sections: [
      {
        headingEn: 'Key Areas We Hire In',
        headingUr: 'اہم شعبے',
        bodyEn:
          'As UstadPlace expands across neighborhoods and cities, we look for builders passionate about local Urdu AI UX, mobile performance, and on-ground technician verification.',
        bodyUr:
          'جیسے جیسے استاد پلیس نئے شہروں میں پھیل رہا ہے، ہمیں اردو AI، موبائل ایپ ڈویلپمنٹ اور فیلڈ ویریفکیشن کے ماہرین کی تلاش رہتی ہے۔',
        bulletsEn: [
          'Full-Stack TypeScript / React / Supabase Engineers',
          'Field KYC & Technician Onboarding Specialists',
          'Urdu Voice UX & Product Operations Analysts',
        ],
        bulletsUr: [
          'فل اسٹیک ری ایکٹ اور سوپابیس انجینئرز',
          'فیلڈ KYC اور استاد آن بورڈنگ ماہرین',
          'اردو وائس UX اور آپریشنز تجزیہ کار',
        ],
      },
    ],
  },

  '/support': {
    slug: '/support',
    tabLabelEn: 'Support',
    tabLabelUr: 'سپورٹ',
    badgeEn: 'Help Center',
    badgeUr: 'ہیلپ سینٹر',
    titleEn: 'Customer & Technician Support',
    titleUr: 'کسٹمر اور استاد سپورٹ سینٹر',
    subtitleEn:
      'Need help with an active booking, payment receipt verification, or technician onboarding? Here is how to reach our team quickly.',
    subtitleUr:
      'کسی جاری کام، پاس کی تصدیق یا اکاؤنٹ کے بارے میں مدد چاہیے؟ نیچے دیے گئے طریقوں سے فوری رابطہ کریں۔',
    icon: Headphones,
    sections: [
      {
        headingEn: 'Active Job & Safety Escalations',
        headingUr: 'جاری کام اور حفاظتی مدد',
        bodyEn:
          'Inside your Active Job view, you can directly call or message your assigned technician, share your WhatsApp Family Safety Card, or lodge a support/dispute ticket linked to that exact booking.',
        bodyUr:
          'اپنے فعال کام کی اسکرین پر آپ استاد کو براہِ راست کال یا میسج کر سکتے ہیں، فیملی سیفٹی کارڈ شیئر کر سکتے ہیں یا کسی مسئلے کی شکایت درج کروا سکتے ہیں۔',
      },
      {
        headingEn: 'Support Channels & Response Times',
        headingUr: 'رابطہ کے ذرائع',
        bodyEn:
          'Email: support@ustadplace.pk · Hours: 8:00 AM – 11:00 PM PKT (Daily). Urgent active-job safety tickets are prioritized immediately.',
        bodyUr:
          'ای میل: support@ustadplace.pk · اوقات کار: روزانہ صبح 8 تا رات 11 بجے۔ فوری حفاظتی معاملات کو ترجیحی بنیادوں پر حل کیا جاتا ہے۔',
      },
    ],
  },

  '/privacy': {
    slug: '/privacy',
    tabLabelEn: 'Privacy Policy',
    tabLabelUr: 'پرائیویسی پالیسی',
    badgeEn: 'Legal & Privacy',
    badgeUr: 'قانونی و پرائیویسی',
    titleEn: 'Privacy Policy & Data Protection',
    titleUr: 'پرائیویسی پالیسی اور ڈیٹا تحفظ',
    subtitleEn:
      'Your location, phone number, voice notes, and CNIC verification documents are protected with strict Row-Level Security and used exclusively to deliver repair services.',
    subtitleUr:
      'آپ کی لوکیشن، فون نمبر، وائس نوٹس اور شناختی دستاویزات سخت سیکیورٹی میں محفوظ رہتے ہیں اور صرف سروس کی فراہمی کے لیے استعمال ہوتے ہیں۔',
    icon: Lock,
    sections: [
      {
        headingEn: 'What Information We Collect',
        headingUr: 'ہم کون سا ڈیٹا محفوظ کرتے ہیں',
        bodyEn:
          'Homeowners provide a contact phone number, repair description/voice note, and optional photos/GPS coordinates for accurate arrival. Technicians additionally provide NADRA CNIC images and a verification selfie in private encrypted storage.',
        bodyUr:
          'کسٹمرز رابطہ نمبر، کام کی تفصیل/وائس نوٹ اور لوکیشن فراہم کرتے ہیں، جبکہ کاریگر تصدیق کے لیے شناختی کارڈ اور سیلفی نجی محفوظ اسٹوریج میں اپ لوڈ کرتے ہیں۔',
      },
      {
        headingEn: 'How We Protect Your Data',
        headingUr: 'ڈیٹا کی حفاظت کا نظام',
        bodyEn:
          'KYC documents are stored in private buckets with time-limited signed URL access, protected by Postgres Row-Level Security (RLS). We never sell user contact lists to third-party telemarketers.',
        bodyUr:
          'تمام شناختی دستاویزات نجی انکرپٹڈ بکیٹس میں محفوظ رہتی ہیں اور ہم کسی تیسرے فریق کو آپ کا نمبر یا ذاتی معلومات فروخت نہیں کرتے۔',
      },
    ],
  },

  '/terms': {
    slug: '/terms',
    tabLabelEn: 'Terms of Use',
    tabLabelUr: 'شرائط و ضوابط',
    badgeEn: 'Legal & Terms',
    badgeUr: 'قانونی شرائط',
    titleEn: 'Terms of Service & Marketplace Rules',
    titleUr: 'استعمال کی شرائط و ضوابط',
    subtitleEn:
      'Transparent guidelines governing homeowner requests, live PKR bidding, direct cash settlement, and technician conduct.',
    subtitleUr:
      'کام کی درخواست، لائیو بولی، براہِ راست نقد ادائیگی اور کاریگروں کے ضابطہ اخلاق سے متعلق صاف شرائط۔',
    icon: FileText,
    sections: [
      {
        headingEn: 'Direct Independent Service Relationship',
        headingUr: 'براہِ راست سروس معاہدہ',
        bodyEn:
          'UstadPlace is a technology platform connecting homeowners with independent CNIC-verified repair technicians. Technicians quote their own PKR pricing via bids and collect direct payment once work is completed to the homeowner’s satisfaction.',
        bodyUr:
          'استاد پلیس گھر مالکان اور آزاد تصدیق شدہ کاریگروں کو ملانے کا پلیٹ فارم ہے۔ کاریگر خود قیمت کی بولی لگاتے ہیں اور کام مکمل ہونے پر براہِ راست ادائیگی وصول کرتے ہیں۔',
      },
      {
        headingEn: 'Conduct, Fair Pricing & Cancellations',
        headingUr: 'ضابطہ اخلاق اور منصفانہ قیمت',
        bodyEn:
          'Both customers and technicians must communicate respectfully and honor accepted bid terms unless additional physical spare parts are transparently agreed upon before installation.',
        bodyUr:
          'کسٹمر اور استاد دونوں کو طے شدہ بولی کا احترام کرنا ہوگا، اور کسی بھی اضافی پرزے کی قیمت کام سے پہلے باہمی رضامندی سے طے کی جائے گی۔',
      },
    ],
  },

  '/app-permissions': {
    slug: '/app-permissions',
    tabLabelEn: 'App Permissions',
    tabLabelUr: 'ایپ کی اجازتیں',
    badgeEn: 'Device Transparency',
    badgeUr: 'ڈیوائس اجازتیں',
    titleEn: 'Why UstadPlace Requests Device Permissions',
    titleUr: 'استاد پلیس کن موبائل اجازتوں کو کس مقصد کے لیے استعمال کرتا ہے؟',
    subtitleEn:
      'You always stay in control. Permissions are requested only at the exact moment a feature needs them — never silently in the background.',
    subtitleUr:
      'آپ کا مکمل کنٹرول رہتا ہے — کوئی بھی اجازت صرف اسی وقت مانگی جاتی ہے جب آپ متعلقہ فیچر استعمال کرتے ہیں۔',
    icon: Smartphone,
    sections: [
      {
        headingEn: 'GPS Location (While Using the App)',
        headingUr: 'GPS لوکیشن',
        bodyEn:
          'Centers the live radar map on your neighborhood so distances and motorcycle arrival ETAs are accurate. If denied, you can still choose your area manually from the dropdown.',
        bodyUr:
          'قریبی استادوں کا فاصلہ اور پہنچنے کا وقت درست دکھانے کے لیے استعمال ہوتا ہے۔ اگر اجازت نہ ہو تو آپ خود علاقہ منتخب کر سکتے ہیں۔',
      },
      {
        headingEn: 'Microphone (Hold to Speak Voice Notes)',
        headingUr: 'مائیکروفون (وائس نوٹ کے لیے)',
        bodyEn:
          'Activated only while holding the Emerald Voice Orb or tapping Record Voice Note to explain your repair issue in Urdu or English.',
        bodyUr:
          'صرف اس وقت فعال ہوتا ہے جب آپ اردو میں کام بتانے کے لیے مائیک بٹن دباتے ہیں۔',
      },
      {
        headingEn: 'Camera & Photos',
        headingUr: 'کیمرہ اور تصاویر',
        bodyEn:
          'Used when homeowners attach problem photos (like a leaking pipe or tripped breaker) or when technicians submit CNIC and selfie verification.',
        bodyUr:
          'خرابی کی تصویر بھیجنے یا کاریگروں کی شناختی کارڈ اور سیلفی تصدیق کے لیے استعمال ہوتا ہے۔',
      },
    ],
  },
};

export function FooterInfoPage({
  slug,
  onNavigate,
  onOpenGetApp,
}: FooterInfoPageProps) {
  const state = useMarketplaceStore();
  const lang: Language = state.language;
  const page = PAGES[slug] ?? PAGES['/about'];
  const Icon = page.icon;

  return (
    <div className="max-w-5xl mx-auto space-y-6 pb-8">
      {/* Top Breadcrumb & Quick Switcher */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <button
          type="button"
          onClick={() => onNavigate('/')}
          className="min-h-[44px] px-4 rounded-full liquid-glass text-sm font-bold text-zinc-900 dark:text-slate-100 inline-flex items-center gap-2 cursor-pointer"
        >
          <ArrowLeft className="w-4 h-4" />
          <span>{lang === 'ur' ? 'واپس ہوم پیج' : 'Back to Home'}</span>
        </button>

        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={onOpenGetApp}
            className="min-h-[42px] px-4 rounded-full bento-tile text-xs font-extrabold text-zinc-900 dark:text-white cursor-pointer"
          >
            {lang === 'ur' ? 'ایپ انسٹال کریں' : 'Get the App'}
          </button>
          <button
            type="button"
            onClick={() => onNavigate('/customer/home')}
            className="min-h-[42px] px-4 rounded-full bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E] text-xs font-extrabold inline-flex items-center gap-1.5 cursor-pointer"
          >
            <Radar className="w-3.5 h-3.5" />
            <span>{lang === 'ur' ? 'لائیو ریڈار' : 'Open Live Radar'}</span>
          </button>
        </div>
      </div>

      {/* Horizontal Footer Page Tab Strip */}
      <nav
        aria-label="Company and Legal Pages"
        className="flex items-center gap-2 overflow-x-auto no-scrollbar py-1"
      >
        {(Object.values(PAGES) as PageMeta[]).map((item) => {
          const active = item.slug === page.slug;
          return (
            <button
              key={item.slug}
              type="button"
              onClick={() => onNavigate(item.slug)}
              className={`min-h-[38px] px-3.5 rounded-full text-xs font-bold whitespace-nowrap shrink-0 transition-all cursor-pointer ${
                active
                  ? 'bg-[#09090B] dark:bg-emerald-500 text-white dark:text-[#05140E]'
                  : 'bento-tile text-zinc-700 dark:text-slate-300 hover:text-zinc-950 dark:hover:text-white'
              }`}
            >
              {lang === 'ur' ? item.tabLabelUr : item.tabLabelEn}
            </button>
          );
        })}
      </nav>

      {/* Main Content Card */}
      <motion.article
        key={page.slug}
        initial={{ opacity: 0, y: 14 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.3 }}
        className="liquid-glass-strong rounded-[32px] p-6 sm:p-10 space-y-8"
      >
        <header className="space-y-4 border-b border-zinc-200/80 dark:border-white/10 pb-6">
          <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-emerald-500/15 border border-emerald-500/30 text-emerald-700 dark:text-emerald-300 text-xs font-extrabold">
            <Icon className="w-3.5 h-3.5" />
            <span>{lang === 'ur' ? page.badgeUr : page.badgeEn}</span>
          </div>

          <h1 className="text-2xl sm:text-4xl font-extrabold tracking-tight text-zinc-950 dark:text-white leading-tight">
            {lang === 'ur' ? page.titleUr : page.titleEn}
          </h1>

          <p className="text-sm sm:text-base text-zinc-600 dark:text-slate-300 leading-relaxed max-w-3xl">
            {lang === 'ur' ? page.subtitleUr : page.subtitleEn}
          </p>
        </header>

        {/* Permission Icon Strip on /app-permissions */}
        {page.slug === '/app-permissions' && (
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
            {[
              { icon: MapPin, label: 'Location / GPS', color: 'text-emerald-500' },
              { icon: Mic, label: 'Voice Orb Mic', color: 'text-amber-500' },
              { icon: Camera, label: 'Repair & KYC Camera', color: 'text-sky-500' },
            ].map((perm) => {
              const PermIcon = perm.icon;
              return (
                <div
                  key={perm.label}
                  className="bento-tile rounded-2xl p-4 flex items-center gap-3"
                >
                  <PermIcon className={`w-5 h-5 ${perm.color} shrink-0`} />
                  <span className="text-sm font-bold text-zinc-900 dark:text-white">
                    {perm.label}
                  </span>
                </div>
              );
            })}
          </div>
        )}

        <div className="space-y-6">
          {page.sections.map((sec) => (
            <section
              key={sec.headingEn}
              className="rounded-3xl bg-[#F8FAFC] dark:bg-white/5 border border-zinc-200/70 dark:border-white/10 p-5 sm:p-6 space-y-3"
            >
              <h2 className="text-lg font-extrabold text-zinc-950 dark:text-white">
                {lang === 'ur' ? sec.headingUr : sec.headingEn}
              </h2>
              <p className="text-sm text-zinc-700 dark:text-slate-300 leading-relaxed">
                {lang === 'ur' ? sec.bodyUr : sec.bodyEn}
              </p>

              {(lang === 'ur' ? sec.bulletsUr : sec.bulletsEn) && (
                <ul className="space-y-2 pt-1">
                  {(lang === 'ur' ? sec.bulletsUr : sec.bulletsEn)!.map((b) => (
                    <li
                      key={b}
                      className="flex items-start gap-2 text-sm font-medium text-zinc-800 dark:text-slate-200"
                    >
                      <CheckCircle2 className="w-4 h-4 text-emerald-600 dark:text-emerald-400 shrink-0 mt-0.5" />
                      <span>{b}</span>
                    </li>
                  ))}
                </ul>
              )}
            </section>
          ))}
        </div>

        {/* Bottom Cross-Action CTA */}
        <div className="rounded-3xl bg-[#09090B] text-white p-6 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div className="space-y-1">
            <p className="text-xs font-bold text-emerald-400 uppercase tracking-wider flex items-center gap-1.5">
              <Users className="w-3.5 h-3.5" />
              <span>UstadPlace</span>
            </p>
            <p className="text-base font-extrabold">
              {lang === 'ur'
                ? 'ابھی قریبی تصدیق شدہ استاد تلاش کریں یا بطور استاد شامل ہوں'
                : 'Ready to book a repair or earn with 0% commission?'}
            </p>
          </div>
          <div className="flex flex-wrap items-center gap-2.5 shrink-0">
            <button
              type="button"
              onClick={() => onNavigate('/customer/home')}
              className="min-h-[44px] px-5 rounded-full bg-emerald-500 hover:bg-emerald-400 text-[#05140E] text-xs font-extrabold inline-flex items-center gap-1.5 cursor-pointer"
            >
              <span>{lang === 'ur' ? 'لائیو ریڈار' : 'Open Live Radar'}</span>
              <ArrowRight className="w-3.5 h-3.5" />
            </button>
            <button
              type="button"
              onClick={() => onNavigate('/worker/dashboard')}
              className="min-h-[44px] px-5 rounded-full bg-white text-[#09090B] hover:bg-slate-100 text-xs font-extrabold inline-flex items-center gap-1.5 cursor-pointer"
            >
              <BadgeCheck className="w-3.5 h-3.5 text-emerald-600" />
              <span>{lang === 'ur' ? 'استاد بنیں' : 'Join as Ustad'}</span>
            </button>
          </div>
        </div>
      </motion.article>
    </div>
  );
}
