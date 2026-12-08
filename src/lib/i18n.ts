import type { KarachiNeighborhood, Language, TradeCategory } from '../types';

export const DEFAULT_NEIGHBORHOOD_ID = 'johar-7';

export const JOHAR_RADAR_CENTER: KarachiNeighborhood = {
  id: 'johar-7',
  nameEn: 'Gulistan-e-Johar (All Blocks 1–20)',
  nameUr: 'گلستانِ جوہر کے تمام بلاکس (1 تا 20)',
  lat: 24.918,
  lng: 67.1245,
  zone: 'Gulistan-e-Johar',
};

export const KARACHI_NEIGHBORHOODS: KarachiNeighborhood[] = [
  { id: 'johar-1', nameEn: 'Gulistan-e-Johar Block 1', nameUr: 'گلستانِ جوہر بلاک 1', lat: 24.9292, lng: 67.1145, zone: 'Gulistan-e-Johar' },
  { id: 'johar-2', nameEn: 'Gulistan-e-Johar Block 2', nameUr: 'گلستانِ جوہر بلاک 2', lat: 24.9265, lng: 67.1178, zone: 'Gulistan-e-Johar' },
  { id: 'johar-3', nameEn: 'Gulistan-e-Johar Block 3', nameUr: 'گلستانِ جوہر بلاک 3', lat: 24.9242, lng: 67.1195, zone: 'Gulistan-e-Johar' },
  { id: 'johar-3a', nameEn: 'Gulistan-e-Johar Block 3-A', nameUr: 'گلستانِ جوہر بلاک 3-A', lat: 24.9228, lng: 67.121, zone: 'Gulistan-e-Johar' },
  { id: 'johar-4', nameEn: 'Gulistan-e-Johar Block 4', nameUr: 'گلستانِ جوہر بلاک 4', lat: 24.9212, lng: 67.1235, zone: 'Gulistan-e-Johar' },
  { id: 'johar-5', nameEn: 'Gulistan-e-Johar Block 5', nameUr: 'گلستانِ جوہر بلاک 5', lat: 24.9204, lng: 67.1268, zone: 'Gulistan-e-Johar' },
  { id: 'johar-6', nameEn: 'Gulistan-e-Johar Block 6', nameUr: 'گلستانِ جوہر بلاک 6', lat: 24.9248, lng: 67.1312, zone: 'Gulistan-e-Johar' },
  { id: 'johar-7', nameEn: 'Gulistan-e-Johar Block 7', nameUr: 'گلستانِ جوہر بلاک 7', lat: 24.9225, lng: 67.1294, zone: 'Gulistan-e-Johar' },
  { id: 'johar-8', nameEn: 'Gulistan-e-Johar Block 8', nameUr: 'گلستانِ جوہر بلاک 8', lat: 24.9208, lng: 67.1342, zone: 'Gulistan-e-Johar' },
  { id: 'johar-9', nameEn: 'Gulistan-e-Johar Block 9', nameUr: 'گلستانِ جوہر بلاک 9', lat: 24.9186, lng: 67.1368, zone: 'Gulistan-e-Johar' },
  { id: 'johar-10', nameEn: 'Gulistan-e-Johar Block 10', nameUr: 'گلستانِ جوہر بلاک 10', lat: 24.9165, lng: 67.1318, zone: 'Gulistan-e-Johar' },
  { id: 'johar-11', nameEn: 'Gulistan-e-Johar Block 11', nameUr: 'گلستانِ جوہر بلاک 11', lat: 24.9145, lng: 67.1365, zone: 'Gulistan-e-Johar' },
  { id: 'johar-12', nameEn: 'Gulistan-e-Johar Block 12', nameUr: 'گلستانِ جوہر بلاک 12', lat: 24.9122, lng: 67.1282, zone: 'Gulistan-e-Johar' },
  { id: 'johar-13', nameEn: 'Gulistan-e-Johar Block 13', nameUr: 'گلستانِ جوہر بلاک 13', lat: 24.9148, lng: 67.1245, zone: 'Gulistan-e-Johar' },
  { id: 'johar-14', nameEn: 'Gulistan-e-Johar Block 14', nameUr: 'گلستانِ جوہر بلاک 14', lat: 24.9162, lng: 67.1202, zone: 'Gulistan-e-Johar' },
  { id: 'johar-15', nameEn: 'Gulistan-e-Johar Block 15', nameUr: 'گلستانِ جوہر بلاک 15', lat: 24.9135, lng: 67.1165, zone: 'Gulistan-e-Johar' },
  { id: 'johar-16', nameEn: 'Gulistan-e-Johar Block 16', nameUr: 'گلستانِ جوہر بلاک 16', lat: 24.9184, lng: 67.1135, zone: 'Gulistan-e-Johar' },
  { id: 'johar-16a', nameEn: 'Gulistan-e-Johar Block 16-A', nameUr: 'گلستانِ جوہر بلاک 16-A', lat: 24.917, lng: 67.1105, zone: 'Gulistan-e-Johar' },
  { id: 'johar-17', nameEn: 'Gulistan-e-Johar Block 17', nameUr: 'گلستانِ جوہر بلاک 17', lat: 24.9108, lng: 67.1132, zone: 'Gulistan-e-Johar' },
  { id: 'johar-18', nameEn: 'Gulistan-e-Johar Block 18', nameUr: 'گلستانِ جوہر بلاک 18', lat: 24.9085, lng: 67.1185, zone: 'Gulistan-e-Johar' },
  { id: 'johar-19', nameEn: 'Gulistan-e-Johar Block 19', nameUr: 'گلستانِ جوہر بلاک 19', lat: 24.9072, lng: 67.1242, zone: 'Gulistan-e-Johar' },
  { id: 'johar-20', nameEn: 'Gulistan-e-Johar Block 20', nameUr: 'گلستانِ جوہر بلاک 20', lat: 24.9095, lng: 67.1315, zone: 'Gulistan-e-Johar' },
];

export function getNeighborhoodById(id: string): KarachiNeighborhood {
  return (
    KARACHI_NEIGHBORHOODS.find((n) => n.id === id) ??
    KARACHI_NEIGHBORHOODS.find((n) => n.id === DEFAULT_NEIGHBORHOOD_ID) ??
    JOHAR_RADAR_CENTER
  );
}

export interface TradeMeta {
  id: TradeCategory;
  labelEn: string;
  labelUr: string;
  pinColor: string;
  accentBg: string;
  accentText: string;
  avgRatePkr: number;
}

export const TRADES: Record<TradeCategory, TradeMeta> = {
  plumber: {
    id: 'plumber',
    labelEn: 'Plumber',
    labelUr: 'پلمبر',
    pinColor: '#10B981',
    accentBg: 'bg-emerald-500/15',
    accentText: 'text-emerald-700 dark:text-emerald-400',
    avgRatePkr: 800,
  },
  sanitary: {
    id: 'sanitary',
    labelEn: 'Sanitary',
    labelUr: 'سینیٹری',
    pinColor: '#0EA5E9',
    accentBg: 'bg-sky-500/15',
    accentText: 'text-sky-700 dark:text-sky-400',
    avgRatePkr: 1000,
  },
  carpenter: {
    id: 'carpenter',
    labelEn: 'Carpenter',
    labelUr: 'بڑھئی / کارپینٹر',
    pinColor: '#F59E0B',
    accentBg: 'bg-amber-500/15',
    accentText: 'text-amber-700 dark:text-amber-400',
    avgRatePkr: 1200,
  },
  electrician: {
    id: 'electrician',
    labelEn: 'Electrician',
    labelUr: 'الیکٹریشن',
    pinColor: '#EAB308',
    accentBg: 'bg-amber-500/15',
    accentText: 'text-amber-700 dark:text-amber-300',
    avgRatePkr: 900,
  },
  ac_tech: {
    id: 'ac_tech',
    labelEn: 'AC Technician',
    labelUr: 'اے سی مکینک',
    pinColor: '#10B981',
    accentBg: 'bg-emerald-500/15',
    accentText: 'text-emerald-700 dark:text-emerald-400',
    avgRatePkr: 1500,
  },
  painter: {
    id: 'painter',
    labelEn: 'Painter',
    labelUr: 'پینٹر',
    pinColor: '#F97316',
    accentBg: 'bg-orange-500/15',
    accentText: 'text-orange-700 dark:text-orange-400',
    avgRatePkr: 1800,
  },
};

export const TRADE_LIST: TradeMeta[] = Object.values(TRADES);

export const TRADE_SKILL_SUGGESTIONS: Record<TradeCategory, string[]> = {
  plumber: [
    'PPRC Concealed Piping',
    'Bathroom Mixer & Tap Repair',
    'Overhead Water Tank Motor',
    'Sink Brass P-Trap & Drain Unclogging',
    'Geyser / Instant Heater Fitting',
    'Pipe Pressure Testing Tools',
  ],
  sanitary: [
    'Commode & Flush Tank Installation',
    'Main Sewerage Line Jetting',
    'Basement Sump & Gutter Drainage',
    'Tile Waterproofing & Grouting',
    'Washbasin & Vanity Fitting',
    'Sewer Auger & Wrench Kit',
  ],
  carpenter: [
    'Hydraulic Wardrobe Hinges',
    'Main Door Lock & Latch Alignment',
    'Modular Kitchen Cabinet Repair',
    'Polishing & Laminate Fixing',
    'Custom Wood Shelving & Bed Assembly',
    'Cordless Drill & Router Kit',
  ],
  electrician: [
    'UPS & Solar Inverter Changeover Wiring',
    'Main DB Breaker & Short-Circuit Fault',
    '3-Phase / K-Electric Meter Load Balancing',
    'Concealed Ceiling Fan & LED Fitting',
    'Earthing & Surge Protector Installation',
    'Digital Clamp Meter & Megger Tester',
  ],
  ac_tech: [
    'Split & Inverter AC Master Jet-Wash',
    'R32 / R410A Refrigerant Gas Refill',
    'Inverter PCB Board Repair',
    'Copper Piping & Flare Nut Leak Fix',
    'Compressor & Capacitor Replacement',
    'Vacuum Pump & Manifold Gauge Set',
  ],
  painter: [
    'Exterior Weather-Shield Coating',
    'Interior Plastic Emulsion & Matte Finish',
    'Wall Putty, Skimming & Damp Treatment',
    'Door & Grill Enamel Spray Paint',
    'Wood Deco Polish & Varnish',
    'Texture Roller & Extension Pole Kit',
  ],
};

export const QUICK_REVIEW_TAGS: { id: string; en: string; ur: string }[] = [
  { id: 'on_time', en: 'On Time', ur: 'وقت پر پہنچے' },
  { id: 'fair_price', en: 'Fair Price', ur: 'مناسب کرایہ' },
  { id: 'clean_work', en: 'Clean Work', ur: 'صفائی سے کام' },
  { id: 'polite', en: 'Polite', ur: 'خوش اخلاق' },
];

export const COPY = {
  en: {
    brand: 'UstadPlace',
    brandSub: 'استاد پلیس',
    navCustomer: 'Customer',
    navWorker: 'Technician',
    navAdmin: 'Fleetroom Ops',
    signIn: 'Phone Login',
    signedIn: 'Verified',
    langSwitch: 'اردو',
    heroHeadline: 'Trusted home repair across your neighborhood — expanding across Pakistan',
    heroSub:
      'Pick a CNIC-verified technician near you or post a 15-second Urdu voice note for live PKR bids. Launching first in neighborhood pilot zones and expanding city-by-city across Pakistan with zero commission.',
    needWorkerTitle: 'I Need a Worker',
    needWorkerUr: 'کام کروانا ہے',
    needWorkerDesc:
      'Find plumbers, electricians, AC mechanics, carpenters, sanitary workers & painters near your home with live PKR bidding.',
    needWorkerCta: 'Open Live Radar',
    amWorkerTitle: 'I Am a Technician',
    amWorkerUr: 'کام ڈھونڈنا ہے',
    amWorkerDesc:
      'Keep 100% of your cash earnings with a 30-day free trial. Receive nearby repair alerts and bid in 1 tap.',
    amWorkerCta: 'Join as Ustad',
    adminPortalBtn: 'Open Fleetroom Ops Portal',
    allTrades: 'All Trades',
    postProblem: 'Post Problem / کام پوسٹ کریں',
    cnicVerified: 'CNIC Verified',
    pendingKyc: 'KYC Pending',
    requestDirectly: 'Request Directly',
    postForBids: 'Post Job for Bids',
    completedJobs: 'Jobs Done',
    experience: 'Yrs Exp',
    away: 'km away',
    onlineTechnicians: 'Verified online nearby',
    yourArea: 'Neighborhood',
    postJobHeading: '30-Second Problem Composer',
    postJobSub: 'Record an Urdu/English voice note or type the issue — Gemini summarizes and estimates fair Karachi PKR rates.',
    recordVoice: 'Record Voice Note (15s)',
    stopRecording: 'Stop Recording',
    transcribeAi: 'Transcribe & Summarize with AI',
    analyzingAi: 'Analyzing Karachi market rate...',
    photosLabel: 'Problem Photos (Up to 3)',
    addPhoto: 'Add Photo',
    offerPriceLabel: 'Your Offer Price (PKR)',
    askForBids: 'Ask for Bids',
    broadcastJob: 'Broadcast to Nearby Technicians',
    biddingRoomHeading: 'Live Bidding Room',
    simulateBid: 'Simulate Incoming Worker Bid',
    acceptBid: 'Accept Bid',
    declineBid: 'Decline',
    etaMins: 'mins ETA',
    noBidsYet: 'Waiting for nearby ustads to bid...',
    activeJobHeading: 'Active Job & Direct Contact',
    callWorker: 'Direct Call',
    whatsappWorker: 'WhatsApp Chat',
    familySafetyShare: 'Family Safety Share (WhatsApp)',
    completeAndRate: 'Complete & Rate Job',
    submitReview: 'Confirm Completion & Submit Review',
    workerOnline: 'آن لائن / ONLINE',
    workerOffline: 'آف لائن / OFFLINE',
    activePass: 'Active Zero-Commission Pass',
    daysLeft: 'Days Left — 0% Commission',
    passExpired: 'Pass Expired — Renew to Bid',
    nearbyRequests: 'Nearby Job Requests',
    listenVoice: 'Listen Voice Note',
    quickBid: 'Place 1-Tap Bid',
    acceptOffer: 'Accept Offer',
    openGoogleMaps: 'Open in Google Maps',
    collectCash: 'Job Completed — Collect Cash (100% Yours)',
    passWallet: 'Zero-Commission Pass Wallet',
    kycOnboarding: 'CNIC Verification (KYC)',
    adminHeading: 'Fleetroom Ops & Live Control',
    approveTrial: 'Approve (Grant 30-Day Free Trial)',
    rejectApp: 'Reject',
  },
  ur: {
    brand: 'استاد پلیس',
    brandSub: 'UstadPlace',
    navCustomer: 'کسٹمر',
    navWorker: 'استاد / مستری',
    navAdmin: 'فلیٹ روم آپس',
    signIn: 'فون لاگ ان',
    signedIn: 'تصدیق شدہ',
    langSwitch: 'EN',
    heroHeadline: 'آپ کے محلے سے پورے پاکستان تک — بھروسہ مند استاد منٹوں میں',
    heroSub:
      'اپنے قریبی علاقے میں تصدیق شدہ مستری دیکھیں یا 15 سیکنڈ کا اردو وائس نوٹ بھیج کر لائیو کرایہ طے کریں۔ ابتدائی بلاکس سے شروع ہو کر پورے پاکستان میں پھیلتی سروس — زیرو کمیشن۔',
    needWorkerTitle: 'کام کروانا ہے',
    needWorkerUr: 'I Need a Worker',
    needWorkerDesc:
      'اپنے قریبی پلمبر، الیکٹریشن، اے سی مکینک، کارپینٹر، سینیٹری اور پینٹر سے براہ راست PKR بولیاں حاصل کریں۔',
    needWorkerCta: 'لائیو ریڈار کھولیں',
    amWorkerTitle: 'کام ڈھونڈنا ہے',
    amWorkerUr: 'I Am a Technician',
    amWorkerDesc:
      'اپنی پوری نقد کمائی 100% خود رکھیں (30 دن مفت ٹرائل)۔ اپنے قریبی علاقے کے کام پر ایک بٹن سے بولی لگائیں۔',
    amWorkerCta: 'استاد بنیں',
    adminPortalBtn: 'فلیٹ روم آپریشنز پورٹل کھولیں',
    allTrades: 'تمام کام',
    postProblem: 'کام پوسٹ کریں / Post Problem',
    cnicVerified: 'شناختی کارڈ تصدیق شدہ',
    pendingKyc: 'تصدیق زیر التوا',
    requestDirectly: 'براہ راست بلائیں',
    postForBids: 'بولیوں کے لیے پوسٹ کریں',
    completedJobs: 'مکمل کام',
    experience: 'سال تجربہ',
    away: 'کلومیٹر دور',
    onlineTechnicians: 'قریبی آن لائن استاد',
    yourArea: 'علاقہ منتخب کریں',
    postJobHeading: '30 سیکنڈ میں مسئلہ بتائیں',
    postJobSub: 'اردو یا انگلش میں وائس نوٹ ریکارڈ کریں یا لکھیں — AI کام کا خلاصہ اور کراچی کا مناسب ریٹ بتائے گا۔',
    recordVoice: 'وائس نوٹ ریکارڈ کریں (15s)',
    stopRecording: 'ریکارڈنگ روکیں',
    transcribeAi: 'AI سے خلاصہ اور ریٹ نکالیں',
    analyzingAi: 'کراچی مارکیٹ ریٹ نکالا جا رہا ہے...',
    photosLabel: 'مسئلے کی تصاویر (زیادہ سے زیادہ 3)',
    addPhoto: 'تصویر شامل کریں',
    offerPriceLabel: 'آپ کی آفر (روپے)',
    askForBids: 'بولیاں منگوائیں',
    broadcastJob: 'قریبی استادوں کو بھیجیں',
    biddingRoomHeading: 'لائیو بولی روم',
    simulateBid: 'ٹیسٹ بولی منگوائیں',
    acceptBid: 'بولی منظور کریں',
    declineBid: 'رد کریں',
    etaMins: 'منٹ میں آمد',
    noBidsYet: 'قریبی استادوں کی بولیوں کا انتظار...',
    activeJobHeading: 'جاری کام اور براہ راست رابطہ',
    callWorker: 'براہ راست کال',
    whatsappWorker: 'واٹس ایپ میسج',
    familySafetyShare: 'فیملی سیفٹی کارڈ شیئر کریں',
    completeAndRate: 'کام مکمل اور ریٹنگ دیں',
    submitReview: 'کام مکمل کریں اور ریٹنگ محفوظ کریں',
    workerOnline: 'آن لائن / ONLINE',
    workerOffline: 'آف لائن / OFFLINE',
    activePass: 'زیرو کمیشن پاس فعال ہے',
    daysLeft: 'دن باقی — 0% کمیشن',
    passExpired: 'پاس ختم — نیا پاس خریدیں',
    nearbyRequests: 'قریبی کام کی درخواستیں',
    listenVoice: 'وائس نوٹ سنیں',
    quickBid: '1-ٹیپ بولی لگائیں',
    acceptOffer: 'آفر منظور',
    openGoogleMaps: 'گوگل میپس میں راستہ کھولیں',
    collectCash: 'کام مکمل — پورا کیش وصول کریں (100% آپ کا)',
    passWallet: 'زیرو کمیشن پاس والٹ',
    kycOnboarding: 'شناختی کارڈ تصدیق (KYC)',
    adminHeading: 'فلیٹ روم اور لائیو آپریشنز',
    approveTrial: 'منظور کریں (30 دن مفت پاس)',
    rejectApp: 'مسترد کریں',
  },
} as const;

export function t(lang: Language) {
  return COPY[lang];
}
