export type Language = 'en' | 'ur';
export type TradeId =
  | 'plumber'
  | 'sanitary'
  | 'carpenter'
  | 'electrician'
  | 'ac_tech'
  | 'painter';

export interface TradeCardItem {
  id: TradeId;
  labelEn: string;
  labelUr: string;
  tagsEn: string;
  tagsUr: string;
  accentBg: string;
  accentText: string;
}

export const PROMO_TRADES: TradeCardItem[] = [
  {
    id: 'plumber',
    labelEn: 'Plumber',
    labelUr: 'پلمبر',
    tagsEn: 'Pipes · Motors · Geysers',
    tagsUr: 'پائپ · موٹر · گیزر',
    accentBg: 'bg-emerald-500/15',
    accentText: 'text-emerald-600 dark:text-emerald-400',
  },
  {
    id: 'sanitary',
    labelEn: 'Sanitary',
    labelUr: 'سینیٹری',
    tagsEn: 'Fixtures · Drains · Tiles',
    tagsUr: 'سینیٹری · ڈرین · ٹائل',
    accentBg: 'bg-sky-500/15',
    accentText: 'text-sky-600 dark:text-sky-400',
  },
  {
    id: 'carpenter',
    labelEn: 'Carpenter',
    labelUr: 'کارپینٹر',
    tagsEn: 'Doors · Cabinets · Locks',
    tagsUr: 'دروازے · کیبنٹ · تالے',
    accentBg: 'bg-amber-500/15',
    accentText: 'text-amber-600 dark:text-amber-400',
  },
  {
    id: 'electrician',
    labelEn: 'Electrician',
    labelUr: 'الیکٹریشن',
    tagsEn: 'UPS · Breakers · Wiring',
    tagsUr: 'یو پی ایس · بریکر · وائرنگ',
    accentBg: 'bg-yellow-500/15',
    accentText: 'text-yellow-600 dark:text-yellow-400',
  },
  {
    id: 'ac_tech',
    labelEn: 'AC Tech',
    labelUr: 'اے سی ٹیکنیشن',
    tagsEn: 'Split · Inverter · Gas',
    tagsUr: 'سپلیٹ · انورٹر · گیس',
    accentBg: 'bg-cyan-500/15',
    accentText: 'text-cyan-600 dark:text-cyan-400',
  },
  {
    id: 'painter',
    labelEn: 'Painter',
    labelUr: 'پینٹر',
    tagsEn: 'Interior · Exterior · Polish',
    tagsUr: 'پینٹ · پالش · واٹر پروفنگ',
    accentBg: 'bg-rose-500/15',
    accentText: 'text-rose-600 dark:text-rose-400',
  },
];

export interface InfoPageDef {
  slug: string;
  tabEn: string;
  tabUr: string;
  badgeEn: string;
  badgeUr: string;
  titleEn: string;
  titleUr: string;
  subtitleEn: string;
  subtitleUr: string;
  sections: Array<{
    headingEn: string;
    headingUr: string;
    bodyEn: string;
    bodyUr: string;
    bulletsEn?: string[];
    bulletsUr?: string[];
  }>;
}

export const INFO_PAGES: Record<string, InfoPageDef> = {
  about: {
    slug: 'about',
    tabEn: 'About Us',
    tabUr: 'ہمارے بارے میں',
    badgeEn: 'UstadPlace · Two Dedicated Mobile Apps',
    badgeUr: 'استاد پلیس · دو علیحدہ موبائل ایپس',
    titleEn: 'Built to bring trust, fair pricing, and dignity to Pakistani home services',
    titleUr: 'پاکستانی گھروں اور کاریگروں کے لیے اعتماد اور شفافیت کا نیا نظام',
    subtitleEn:
      'UstadPlace powers two specialized native apps: UstadPlace for Homeowners (Rs. 0 fee) and UstadPlace Pro for Technicians (0% commission), supported by ustadplace.com.',
    subtitleUr:
      'استاد پلیس دو علیحدہ موبائل ایپس پر مشتمل ہے: کسٹمرز کے لیے استاد پلیس اور کاریگروں کے لیے استاد پلیس پرو (0% کمیشن)۔',
    sections: [
      {
        headingEn: 'Why Separate Customer & Pro Apps',
        headingUr: 'کسٹمر اور استاد کے لیے علیحدہ ایپس کیوں؟',
        bodyEn:
          'Homeowners need instant voice posting, transparent PKR price comparisons, and doorstep safety tools. Technicians need lock-screen ring dispatch alerts, background GPS precision, and earnings management without battery drain.',
        bodyUr:
          'گھر مالکان کو تیز اردو وائس نوٹ اور محفوظ آمد درکار ہے، جبکہ کاریگروں کو لاک اسکرین پر فوری گھنٹی، لائیو GPS اور مکمل کمائی کنٹرول چاہیے۔',
      },
      {
        headingEn: 'Gradual Rollout Philosophy',
        headingUr: 'مرحلہ وار توسیع',
        bodyEn:
          'UstadPlace launches neighborhood-by-neighborhood first to ensure 15-minute arrivals and vetted technicians before expanding nationwide across Pakistan.',
        bodyUr:
          'ہم تیز رفتار آمد کو یقینی بنانے کے لیے پہلے منتخب بلاکس سے شروع ہو کر پورے پاکستان میں قدم بہ قدم پھیل رہے ہیں۔',
      },
    ],
  },
  safety: {
    slug: 'safety',
    tabEn: 'Safety',
    tabUr: 'حفاظت',
    badgeEn: 'Trust & Doorstep Protection',
    badgeUr: 'اعتماد اور تحفظ',
    titleEn: 'CNIC KYC, 4-Digit Start PIN & WhatsApp Family Safety Card',
    titleUr: 'شناختی کارڈ تصدیق، 4 ہندسوں کا پن اور فیملی سیفٹی کارڈ',
    subtitleEn:
      'Every technician inside UstadPlace Pro completes NADRA CNIC front/back and live selfie verification before receiving job dispatch alerts.',
    subtitleUr:
      'استاد پلیس پرو میں شامل ہونے سے پہلے ہر کاریگر کا نادرا شناختی کارڈ اور سیلفی تصدیق لازمی ہے۔',
    sections: [
      {
        headingEn: 'Verified Identity & 4-PIN Handshake',
        headingUr: 'تصدیق شدہ شناخت اور 4 ہندسوں کا کوڈ',
        bodyEn:
          'Accepting a bid issues a unique 4-digit start code on the homeowner app and enables 1-tap WhatsApp sharing of the technician’s verified profile and live route.',
        bodyUr:
          'بولی منظور ہوتے ہی کسٹمر ایپ پر 4 ہندسوں کا کوڈ اور فیملی سیفٹی کارڈ تیار ہو جاتا ہے جسے فوری واٹس ایپ کیا جا سکتا ہے۔',
      },
    ],
  },
  partners: {
    slug: 'partners',
    tabEn: 'For Partners',
    tabUr: 'شراکت داری',
    badgeEn: 'UstadPlace Pro · Earn 100% Cash',
    badgeUr: 'استاد پلیس پرو · 100% کمائی',
    titleEn: 'Download UstadPlace Pro and keep 100% of your cash earnings',
    titleUr: 'استاد پلیس پرو ڈاؤن لوڈ کریں اور پوری کمائی خود رکھیں',
    subtitleEn:
      'Stop losing 20%–30% per repair to middlemen. Get a free 30-day starter pass upon verification.',
    subtitleUr:
      'ہر کام پر کمیشن دینا بند کریں۔ تصدیق پر 30 دن کا مفت ٹرائل پاس حاصل کریں۔',
    sections: [
      {
        headingEn: 'Built for Independent Craftsmen & Workshops',
        headingUr: 'انفرادی کاریگروں اور ورکشاپس کے لیے',
        bodyEn:
          'Receive 10-second sequential ring alerts even with your phone screen locked, place 1-tap PKR bids, navigate directly to customers, and collect direct cash.',
        bodyUr:
          'فون لاک ہونے پر بھی 10 سیکنڈ کا فوری گھنٹی الرٹ پائیں، ایک کلک میں بولی لگائیں اور پورا کیش خود وصول کریں۔',
      },
    ],
  },
  careers: {
    slug: 'careers',
    tabEn: 'Careers',
    tabUr: 'کیریئرز',
    badgeEn: 'Engineering & Field Ops',
    badgeUr: 'ٹیم کا حصہ بنیں',
    titleEn: 'Build mobile & voice AI infrastructure for Pakistan',
    titleUr: 'پاکستان کے لیے جدید موبائل اور وائس ٹیکنالوجی بنائیں',
    subtitleEn:
      'We build Flutter mobile experiences, Next.js web platforms, and Supabase/Gemini real-time dispatch systems.',
    subtitleUr:
      'ہم فلٹر موبائل ایپس، نیکسٹ جے ایس ویب اور ریئل ٹائم ڈسپیچ سسٹم پر کام کرتے ہیں۔',
    sections: [
      {
        headingEn: 'Open Tracks',
        headingUr: 'دستیاب شعبے',
        bodyEn:
          'Flutter Mobile Engineers, Next.js / TypeScript Engineers, Supabase Postgres Architects, and Field KYC Onboarding Specialists.',
        bodyUr:
          'فلٹر موبائل ڈویلپرز، ٹائپ اسکرپٹ انجینئرز اور فیلڈ ویریفکیشن ماہرین۔',
      },
    ],
  },
  support: {
    slug: 'support',
    tabEn: 'Support',
    tabUr: 'سپورٹ',
    badgeEn: 'Help Center',
    badgeUr: 'ہیلپ سینٹر',
    titleEn: 'Customer & Ustad Support Desk',
    titleUr: 'کسٹمر اور استاد سپورٹ سینٹر',
    subtitleEn:
      'Reach us for booking assistance, KYC verification updates, or pass wallet receipt support.',
    subtitleUr:
      'بکنگ مدد، شناختی تصدیق یا پاس والٹ سے متعلق رہنمائی کے لیے رابطہ کریں۔',
    sections: [
      {
        headingEn: 'Direct Contact',
        headingUr: 'رابطہ',
        bodyEn:
          'Email: support@ustadplace.com · Hours: 8:00 AM – 11:00 PM PKT (Daily). Urgent active-job safety tickets inside the app are prioritized immediately.',
        bodyUr:
          'ای میل: support@ustadplace.com · روزانہ صبح 8 تا رات 11 بجے۔',
      },
    ],
  },
  privacy: {
    slug: 'privacy',
    tabEn: 'Privacy Policy',
    tabUr: 'پرائیویسی پالیسی',
    badgeEn: 'Legal & Privacy',
    badgeUr: 'قانونی و پرائیویسی',
    titleEn: 'Privacy Policy & Data Protection',
    titleUr: 'پرائیویسی پالیسی اور ڈیٹا تحفظ',
    subtitleEn:
      'Your location, phone number, voice notes, push tokens, and CNIC KYC images are protected with Row-Level Security.',
    subtitleUr:
      'آپ کی لوکیشن، نمبر، وائس نوٹس اور شناختی دستاویزات سخت سیکیورٹی میں محفوظ رہتے ہیں۔',
    sections: [
      {
        headingEn: 'Purpose-Bound Data Usage',
        headingUr: 'ڈیٹا کا محفوظ استعمال',
        bodyEn:
          'Location and push tokens are used strictly to match nearby requests and deliver live arrival alerts. KYC photos live in private encrypted storage and are never sold to third parties.',
        bodyUr:
          'لوکیشن اور نوٹیفیکیشن صرف قریبی کام ملانے کے لیے استعمال ہوتے ہیں اور آپ کی معلومات کسی تیسرے فریق کو فروخت نہیں کی جاتیں۔',
      },
    ],
  },
  terms: {
    slug: 'terms',
    tabEn: 'Terms of Use',
    tabUr: 'شرائط و ضوابط',
    badgeEn: 'Legal & Terms',
    badgeUr: 'شرائط',
    titleEn: 'Terms of Service',
    titleUr: 'استعمال کی شرائط و ضوابط',
    subtitleEn:
      'Guidelines governing customer requests, live PKR bidding, and direct cash settlements.',
    subtitleUr:
      'کام کی درخواست، لائیو بولی اور براہِ راست نقد ادائیگی کے قوانین۔',
    sections: [
      {
        headingEn: 'Direct Independent Services',
        headingUr: 'آزاد سروس تعلق',
        bodyEn:
          'UstadPlace provides the digital marketplace connecting homeowners and independent technicians. Technicians quote independent prices via bids and settle payments directly upon completion.',
        bodyUr:
          'استاد پلیس گھر مالکان اور آزاد کاریگروں کو ملانے کا پلیٹ فارم ہے جہاں قیمت اور ادائیگی براہِ راست طے ہوتی ہے۔',
      },
    ],
  },
  'app-permissions': {
    slug: 'app-permissions',
    tabEn: 'App Permissions',
    tabUr: 'ایپ اجازتیں',
    badgeEn: 'Transparency',
    badgeUr: 'شفافیت',
    titleEn: 'Mobile App Permissions Explained',
    titleUr: 'موبائل ایپ اجازتوں کی تفصیل',
    subtitleEn:
      'Clear explanation of why UstadPlace & UstadPlace Pro request GPS, Notifications, Microphone, and Camera.',
    subtitleUr:
      'استاد پلیس اور استاد پلیس پرو کن موبائل اجازتوں کو کس مقصد کے لیے استعمال کرتے ہیں۔',
    sections: [
      {
        headingEn: 'Background GPS & Push Notifications (UstadPlace Pro)',
        headingUr: 'لائیو GPS اور نوٹیفیکیشنز',
        bodyEn:
          'Required in UstadPlace Pro so active technicians receive 10-second job ring alerts even when the screen is locked and homeowners see accurate arrival ETAs.',
        bodyUr:
          'استاد پلیس پرو میں اس لیے ضروری ہے تاکہ فون لاک ہونے پر بھی کام کی گھنٹی سنائی دے اور کسٹمر کو درست فاصلہ نظر آئے۔',
      },
      {
        headingEn: 'Microphone & Camera',
        headingUr: 'مائیکروفون اور کیمرہ',
        bodyEn:
          'Used only when recording Urdu repair voice notes or capturing repair/CNIC verification photos.',
        bodyUr:
          'صرف اردو وائس نوٹ ریکارڈ کرنے یا خرابی اور شناختی کارڈ کی تصویر لینے کے لیے۔',
      },
    ],
  },
  download: {
    slug: 'download',
    tabEn: 'Get the Apps',
    tabUr: 'ایپس ڈاؤن لوڈ',
    badgeEn: 'Android · iOS · Pakistan',
    badgeUr: 'اینڈرائیڈ · آئی او ایس',
    titleEn: 'Get UstadPlace (Customers) & UstadPlace Pro (Technicians)',
    titleUr: 'کسٹمر اور استاد دونوں موبائل ایپس حاصل کریں',
    subtitleEn:
      'Choose the app built for your role: instant repair radar for homeowners or zero-commission earnings dispatch for skilled Ustads.',
    subtitleUr:
      'اپنی ضرورت کے مطابق ایپ منتخب کریں: گھر مالکان کے لیے استاد پلیس یا کاریگروں کے لیے استاد پلیس پرو۔',
    sections: [
      {
        headingEn: '1. UstadPlace — For Homeowners (Rs. 0 Booking Fee)',
        headingUr: '1. استاد پلیس — کسٹمر ایپ',
        bodyEn:
          'Bundle ID: pk.ustadplace.app · Voice-first Urdu job posting, live neighborhood map, transparent PKR bidding, 4-PIN verification & Family Safety Card.',
        bodyUr:
          'اردو وائس نوٹ میں مسئلہ بتائیں، لائیو PKR بولیاں موازنہ کریں اور تصدیق شدہ استاد گھر بلائیں۔',
      },
      {
        headingEn: '2. UstadPlace Pro — For Technicians (0% Commission)',
        headingUr: '2. استاد پلیس پرو — کاریگر ایپ',
        bodyEn:
          'Bundle ID: pk.ustadplace.pro · Bottom-left Active ON/OFF toggle, 10s lock-screen ring escalation, 1-tap bidding, background GPS, and Pass Wallet.',
        bodyUr:
          'اسمارٹ آن/آف بٹن، لاک اسکرین گھنٹی الرٹ، 1-ٹیپ بولی اور 100% کیش کمائی۔',
      },
    ],
  },
};
