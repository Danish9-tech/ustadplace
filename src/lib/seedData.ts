import type { MarketplaceState } from '../types';
import { KARACHI_NEIGHBORHOODS } from './i18n';

function makeMockCnicSvg(side: 'FRONT' | 'BACK', name: string, cnic: string): string {
  const svg =
    side === 'FRONT'
      ? `<svg xmlns="http://www.w3.org/2000/svg" width="420" height="250" viewBox="0 0 420 250">
          <defs>
            <linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
              <stop offset="0%" stop-color="#0f2922"/>
              <stop offset="100%" stop-color="#172538"/>
            </linearGradient>
          </defs>
          <rect width="420" height="250" rx="16" fill="url(#g)" stroke="#10B981" stroke-opacity="0.45" stroke-width="2"/>
          <rect x="0" y="0" width="420" height="44" rx="16" fill="#064e3b" fill-opacity="0.65"/>
          <text x="20" y="28" fill="#A7F3D0" font-family="sans-serif" font-size="13" font-weight="700">ISLAMIC REPUBLIC OF PAKISTAN · CNIC SAMPLE</text>
          <rect x="20" y="64" width="84" height="104" rx="8" fill="#1e293b" stroke="#334155"/>
          <circle cx="62" cy="100" r="18" fill="#475569"/>
          <path d="M36 154 C36 132 88 132 88 154" fill="#475569"/>
          <text x="122" y="84" fill="#94A3B8" font-family="sans-serif" font-size="11">NAME</text>
          <text x="122" y="104" fill="#F8FAFC" font-family="sans-serif" font-size="16" font-weight="700">${name}</text>
          <text x="122" y="132" fill="#94A3B8" font-family="sans-serif" font-size="11">IDENTITY NUMBER</text>
          <text x="122" y="154" fill="#10B981" font-family="monospace" font-size="17" font-weight="700">${cnic}</text>
          <text x="20" y="204" fill="#94A3B8" font-family="sans-serif" font-size="11">CITY: KARACHI, SINDH</text>
          <text x="20" y="226" fill="#64748B" font-family="sans-serif" font-size="10">KYC DEMO PREVIEW DOCUMENT</text>
        </svg>`
      : `<svg xmlns="http://www.w3.org/2000/svg" width="420" height="250" viewBox="0 0 420 250">
          <rect width="420" height="250" rx="16" fill="#111827" stroke="#334155" stroke-width="2"/>
          <rect x="0" y="24" width="420" height="36" fill="#1e293b"/>
          <text x="20" y="86" fill="#94A3B8" font-family="sans-serif" font-size="11">PERMANENT ADDRESS</text>
          <text x="20" y="106" fill="#E2E8F0" font-family="sans-serif" font-size="13">Block 7, Gulistan-e-Johar, Karachi East</text>
          <text x="20" y="136" fill="#94A3B8" font-family="sans-serif" font-size="11">CNIC BACK BARCODE</text>
          <g fill="#CBD5E1" opacity="0.85">
            <rect x="20" y="150" width="4" height="44"/><rect x="28" y="150" width="2" height="44"/>
            <rect x="34" y="150" width="6" height="44"/><rect x="44" y="150" width="3" height="44"/>
            <rect x="52" y="150" width="5" height="44"/><rect x="61" y="150" width="2" height="44"/>
            <rect x="68" y="150" width="7" height="44"/><rect x="79" y="150" width="3" height="44"/>
            <rect x="86" y="150" width="5" height="44"/><rect x="96" y="150" width="2" height="44"/>
            <rect x="103" y="150" width="6" height="44"/><rect x="114" y="150" width="4" height="44"/>
            <rect x="122" y="150" width="3" height="44"/><rect x="130" y="150" width="6" height="44"/>
            <rect x="142" y="150" width="2" height="44"/><rect x="148" y="150" width="5" height="44"/>
          </g>
          <text x="20" y="220" fill="#10B981" font-family="monospace" font-size="13">${cnic}</text>
        </svg>`;
  return `data:image/svg+xml;charset=utf-8,${encodeURIComponent(svg)}`;
}

export function createInitialSeedState(nowMs: number = Date.now()): MarketplaceState {
  const daysFromNow = (d: number) =>
    new Date(nowMs + d * 24 * 60 * 60 * 1000).toISOString();
  const minsAgo = (m: number) => new Date(nowMs - m * 60 * 1000).toISOString();

  return {
    language: 'en',
    authUser: null,
    selectedNeighborhoodId: 'johar-7',
    activeWorkerId: 'wrk_zafar',
    workers: [
      {
        id: 'wrk_zafar',
        fullName: 'Ustad Zafar Khan',
        fullNameUr: 'استاد ظفر خان',
        phone: '+92 300-2849102',
        trade: 'plumber',
        experienceYears: 11,
        cnicNumber: '42201-4829103-5',
        kycStatus: 'verified',
        isOnline: true,
        rating: 4.9,
        reviewCount: 142,
        completedJobs: 318,
        startingRatePkr: 700,
        neighborhoodId: 'johar-14',
        lat: 24.9168,
        lng: 67.1208,
        avatarUrl: '/src/assets/images/worker_plumber_tariq_1796374516369.jpg',
        passExpiresAt: daysFromNow(5),
        bioEn: 'Master plumber near Johar Chowrangi specializing in concealed pipe leaks, water motors, and geyser lines.',
        bioUr: 'جوہر چورنگی کے قریب لیکج پائپ، واٹر موٹر اور گیزر فٹنگ کا 11 سالہ ماہر پلمبر۔',
      },
      {
        id: 'wrk_bilal',
        fullName: 'Ustad Bilal Khan',
        fullNameUr: 'استاد بلال خان',
        phone: '+92 312-9048215',
        trade: 'electrician',
        experienceYears: 8,
        cnicNumber: '42101-7392014-3',
        kycStatus: 'verified',
        isOnline: true,
        rating: 4.8,
        reviewCount: 98,
        completedJobs: 214,
        startingRatePkr: 800,
        neighborhoodId: 'johar-10',
        lat: 24.9169,
        lng: 67.1312,
        avatarUrl: '/src/assets/images/worker_electrician_kamran_1796374517796.jpg',
        passExpiresAt: daysFromNow(12),
        bioEn: 'UPS/Inverter wiring, DB breaker boxes & short-circuit tracing across Munawar Chowrangi & Block 10.',
        bioUr: 'منور چورنگی اور بلاک 10 میں یو پی ایس وائرنگ اور ڈی بی بریکر فالٹ کا ماہر الیکٹریشن۔',
      },
      {
        id: 'wrk_salman',
        fullName: 'Ustad Salman Ahmed',
        fullNameUr: 'استاد سلمان احمد',
        phone: '+92 333-2194850',
        trade: 'ac_tech',
        experienceYears: 10,
        cnicNumber: '42201-6183920-1',
        kycStatus: 'verified',
        isOnline: true,
        rating: 4.9,
        reviewCount: 164,
        completedJobs: 389,
        startingRatePkr: 1400,
        neighborhoodId: 'johar-7',
        lat: 24.9228,
        lng: 67.1292,
        avatarUrl: '/src/assets/images/worker_ac_salman_1796374517413.jpg',
        passExpiresAt: daysFromNow(19),
        bioEn: 'DC Inverter split AC master service, R32/R410A gas charging & PCB repair near Kamran Chowrangi.',
        bioUr: 'کامران چورنگی کے قریب ڈی سی انورٹر اے سی سروس اور گیس ری فلنگ کا ماہر۔',
      },
      {
        id: 'wrk_farhan',
        fullName: 'Ustad Farhan Siddiqui',
        fullNameUr: 'استاد فرحان صدیقی',
        phone: '+92 321-8241905',
        trade: 'carpenter',
        experienceYears: 14,
        cnicNumber: '42101-3948172-9',
        kycStatus: 'verified',
        isOnline: true,
        rating: 4.8,
        reviewCount: 115,
        completedJobs: 267,
        startingRatePkr: 1000,
        neighborhoodId: 'johar-16',
        lat: 24.9188,
        lng: 67.1142,
        avatarUrl: '/src/assets/images/worker_carpenter_farhan_1796374518875.jpg',
        passExpiresAt: daysFromNow(8),
        bioEn: 'Door locks, hydraulic wardrobe hinges & kitchen cabinets across Johar Blocks 15–17.',
        bioUr: 'بلاک 15 تا 17 میں دروازے کے لاک، الماری کے قبضے اور کچن کیبنٹ کا ماہر کارپینٹر۔',
      },
      {
        id: 'wrk_rashid',
        fullName: 'Ustad Rashid Mehmood',
        fullNameUr: 'استاد راشد محمود',
        phone: '+92 345-2910483',
        trade: 'sanitary',
        experienceYears: 9,
        cnicNumber: '42201-9120384-7',
        kycStatus: 'verified',
        isOnline: true,
        rating: 4.7,
        reviewCount: 74,
        completedJobs: 182,
        startingRatePkr: 900,
        neighborhoodId: 'johar-12',
        lat: 24.9126,
        lng: 67.1278,
        passExpiresAt: daysFromNow(6),
        bioEn: 'Commode installation, concealed flush tanks & drain clearing near Perfumes Chowk.',
        bioUr: 'پرفیوم چوک کے قریب کموڈ فٹنگ، فلش ٹینک اور سیوریج لائن صفائی۔',
      },
      {
        id: 'wrk_imran',
        fullName: 'Ustad Imran Qureshi',
        fullNameUr: 'استاد عمران قریشی',
        phone: '+92 301-4829510',
        trade: 'painter',
        experienceYears: 12,
        cnicNumber: '42301-5839201-3',
        kycStatus: 'verified',
        isOnline: true,
        rating: 4.8,
        reviewCount: 62,
        completedJobs: 146,
        startingRatePkr: 1600,
        neighborhoodId: 'johar-3',
        lat: 24.9245,
        lng: 67.1192,
        passExpiresAt: daysFromNow(24),
        bioEn: 'Weather-shield exterior, dampness wall treatment & matte emulsion in Johar Blocks 1–6.',
        bioUr: 'جوہر بلاک 1 تا 6 میں سم اور نمی کا علاج، ویدر شیلڈ اور اندرونی پینٹ۔',
      },
      {
        id: 'wrk_nadeem',
        fullName: 'Ustad Nadeem Abbas',
        fullNameUr: 'استاد ندیم عباس',
        phone: '+92 315-2049182',
        trade: 'plumber',
        experienceYears: 7,
        cnicNumber: '42201-6748291-1',
        kycStatus: 'verified',
        isOnline: true,
        rating: 4.7,
        reviewCount: 53,
        completedJobs: 129,
        startingRatePkr: 650,
        neighborhoodId: 'johar-8',
        lat: 24.9209,
        lng: 67.1338,
        passExpiresAt: daysFromNow(4),
        bioEn: 'Fast leak repairs, underground tank valves & PPR pipe welding near Pehlwan Goth.',
        bioUr: 'پہلوان گوٹھ اور بلاک 8 میں فوری پائپ لیکج مرمت اور پی پی آر ویلڈنگ۔',
      },
      {
        id: 'wrk_waqar',
        fullName: 'Ustad Waqar Ali',
        fullNameUr: 'استاد وقار علی',
        phone: '+92 334-8910247',
        trade: 'ac_tech',
        experienceYears: 6,
        cnicNumber: '42301-2918475-5',
        kycStatus: 'verified',
        isOnline: true,
        rating: 4.6,
        reviewCount: 41,
        completedJobs: 94,
        startingRatePkr: 1300,
        neighborhoodId: 'johar-18',
        lat: 24.9089,
        lng: 67.1188,
        passExpiresAt: daysFromNow(10),
        bioEn: 'Jet-pump master AC wash, indoor drain leak fix & stabilizer checks near Block 18 Samama.',
        bioUr: 'بلاک 18 سماما کے قریب جیٹ پمپ اے سی سروس اور انڈور لیکج مرمت۔',
      },
    ],
    jobs: [
      {
        id: 'job_gulshan_pipe',
        customerName: 'Saad Siddiqui',
        customerPhone: '+92 300-8219402',
        trade: 'plumber',
        titleEn: 'Kitchen sink brass P-trap pipe leaking under cabinet',
        titleUr: 'کچن سنک کے نیچے پیتل کا پائپ لیک ہو رہا ہے',
        description:
          'Under-sink PVC and brass drain joint is dripping continuously whenever tap runs. Need washer/joint replacement today.',
        aiSummaryEn:
          'Under-sink brass P-trap joint leak requiring sealant tape, gasket replacement, or clamp tightening.',
        aiSummaryUr: 'کچن سنک کے نیچے پائپ جوائنٹ سے پانی رس رہا ہے، گیسکٹ اور کلیمپ تبدیل کرنا ہے۔',
        urgency: 'emergency',
        neighborhoodId: 'johar-14',
        addressNote: 'Street 4, near Johar Chowrangi, Block 14',
        lat: 24.9162,
        lng: 67.1202,
        offerPricePkr: 800,
        estimatedMinPkr: 700,
        estimatedMaxPkr: 1200,
        photos: ['/src/assets/images/job_pipe_leak_1796374519308.jpg'],
        voiceNoteDurationSec: 9,
        voiceNoteTranscript:
          'Assalam-o-Alaikum, kitchen sink ke neeche pipe se pani tapak raha hai, Gulistan-e-Johar Block 14 mein foran plumber chahiye.',
        status: 'open',
        createdAt: minsAgo(6),
      },
      {
        id: 'job_johar_ac',
        customerName: 'Ayesha Kamran',
        customerPhone: '+92 321-2948104',
        trade: 'ac_tech',
        titleEn: 'Gree 1.5 Ton Inverter AC master service & cooling check',
        titleUr: 'گری 1.5 ٹن انورٹر اے سی ماسٹر سروس اور کولنگ چیک',
        description:
          'AC indoor coils are dusty and airflow has dropped. Need pressure wash service with cover bag and gas pressure check.',
        aiSummaryEn:
          '1.5T inverter split AC jet-wash service and refrigerant pressure inspection.',
        aiSummaryUr: '1.5 ٹن انورٹر اے سی کی جیٹ واش سروس اور گیس پریشر چیک کروانا ہے۔',
        urgency: 'same_day',
        neighborhoodId: 'johar-7',
        addressNote: 'Al-Noor Residency, near Kamran Chowrangi, Block 7',
        lat: 24.9225,
        lng: 67.1294,
        offerPricePkr: 1500,
        estimatedMinPkr: 1400,
        estimatedMaxPkr: 2200,
        photos: ['/src/assets/images/job_ac_unit_1796374518710.jpg'],
        voiceNoteDurationSec: 11,
        voiceNoteTranscript:
          'Gree inverter AC cooling kam kar raha hai, Gulistan-e-Johar Block 7 mein master service karwani hai.',
        status: 'open',
        createdAt: minsAgo(14),
      },
      {
        id: 'job_pechs_ups',
        customerName: 'Hamza Tariq',
        customerPhone: '+92 333-3819204',
        trade: 'electrician',
        titleEn: 'Main DB breaker tripping when UPS switches to K-Electric',
        titleUr: 'کے الیکٹرک آنے پر مین ڈی بی بریکر ٹرپ ہو رہا ہے',
        description:
          '32A main breaker trips during load-shedding changeover. Need electrician with clamp meter.',
        aiSummaryEn:
          'UPS changeover load fault causing 32A main breaker trip; inspect neutral wiring and breaker health.',
        aiSummaryUr: 'لوڈشیڈنگ چینج اوور پر مین بریکر ٹرپ ہو رہا ہے، وائرنگ اور بریکر چیک کرنا ہے۔',
        urgency: 'emergency',
        neighborhoodId: 'johar-10',
        addressNote: 'Near Munawar Chowrangi, Gulistan-e-Johar Block 10',
        lat: 24.9165,
        lng: 67.1318,
        offerPricePkr: 1200,
        estimatedMinPkr: 900,
        estimatedMaxPkr: 1600,
        photos: [],
        voiceNoteDurationSec: 8,
        voiceNoteTranscript:
          'Gulistan-e-Johar Block 10 mein light aate hi UPS wala main breaker trip kar jata hai.',
        status: 'open',
        createdAt: minsAgo(23),
      },
      {
        id: 'job_nn_carpenter',
        customerName: 'Nadia Hussain',
        customerPhone: '+92 312-4091823',
        trade: 'carpenter',
        titleEn: 'Bedroom wardrobe 3 hydraulic hinges & main lock alignment',
        titleUr: 'بیڈروم الماری کے 3 قبضے اور دروازے کا لاک درست کروانا ہے',
        description:
          'Wardrobe shutter dropped slightly and needs 3 soft-close hinges replaced plus front door handle tightening.',
        aiSummaryEn:
          'Replace 3 hydraulic wardrobe hinges and align bedroom door lock latch.',
        aiSummaryUr: 'الماری کے 3 ہائیڈرولک قبضے تبدیل کرنے اور دروازے کا لاک ٹھیک کرنا ہے۔',
        urgency: 'standard',
        neighborhoodId: 'johar-16',
        addressNote: 'Near Continental Bakery, Gulistan-e-Johar Block 16',
        lat: 24.9184,
        lng: 67.1135,
        offerPricePkr: 1000,
        estimatedMinPkr: 800,
        estimatedMaxPkr: 1500,
        photos: [],
        status: 'open',
        createdAt: minsAgo(38),
      },
    ],
    bids: [
      {
        id: 'bid_seed_1',
        jobId: 'job_gulshan_pipe',
        workerId: 'wrk_zafar',
        amountPkr: 800,
        etaMinutes: 15,
        note: 'I am right near NIPA, bringing Teflon tape & brass washers.',
        status: 'pending',
        createdAt: minsAgo(4),
      },
      {
        id: 'bid_seed_2',
        jobId: 'job_gulshan_pipe',
        workerId: 'wrk_nadeem',
        amountPkr: 950,
        etaMinutes: 25,
        note: 'Includes new PVC union joint if cracked.',
        status: 'pending',
        createdAt: minsAgo(2),
      },
      {
        id: 'bid_seed_3',
        jobId: 'job_johar_ac',
        workerId: 'wrk_salman',
        amountPkr: 1500,
        etaMinutes: 20,
        note: 'Full jet-pump cover service + R32 pressure gauge check.',
        status: 'pending',
        createdAt: minsAgo(9),
      },
    ],
    reviews: [
      {
        id: 'rev_seed_1',
        jobId: 'job_past_1',
        workerId: 'wrk_zafar',
        customerName: 'Omer Farooq',
        rating: 5,
        tags: ['On Time', 'Fair Price', 'Clean Work'],
        comment: 'Fixed the concealed bathroom mixer leak in 35 minutes without breaking tiles.',
        createdAt: minsAgo(1440),
      },
      {
        id: 'rev_seed_2',
        jobId: 'job_past_2',
        workerId: 'wrk_salman',
        customerName: 'Sana Raza',
        rating: 5,
        tags: ['Polite', 'Clean Work'],
        comment: 'Brought service jacket bag so zero water splashed on walls.',
        createdAt: minsAgo(2880),
      },
    ],
    kycApplications: [
      {
        id: 'kyc_pending_1',
        fullName: 'Muhammad Kashif',
        phone: '+92 311-2847591',
        trade: 'electrician',
        experienceYears: 6,
        cnicNumber: '42101-8472913-5',
        neighborhoodId: 'johar-14',
        cnicFrontUrl: makeMockCnicSvg('FRONT', 'MUHAMMAD KASHIF', '42101-8472913-5'),
        cnicBackUrl: makeMockCnicSvg('BACK', 'MUHAMMAD KASHIF', '42101-8472913-5'),
        selfieUrl: '/src/assets/images/worker_electrician_kamran_1796374517796.jpg',
        status: 'pending',
        submittedAt: minsAgo(42),
      },
      {
        id: 'kyc_pending_2',
        fullName: 'Asif Javed',
        phone: '+92 342-9183746',
        trade: 'sanitary',
        experienceYears: 9,
        cnicNumber: '42201-5938104-7',
        neighborhoodId: 'johar-11',
        cnicFrontUrl: makeMockCnicSvg('FRONT', 'ASIF JAVED', '42201-5938104-7'),
        cnicBackUrl: makeMockCnicSvg('BACK', 'ASIF JAVED', '42201-5938104-7'),
        selfieUrl: '/src/assets/images/worker_plumber_tariq_1796374516369.jpg',
        status: 'pending',
        submittedAt: minsAgo(18),
      },
    ],
    supportTickets: [
      {
        id: 'tkt_seed_1',
        jobId: 'job_seed_1',
        reporterName: 'Ayesha Siddiqui',
        reporterRole: 'customer',
        category: 'dispute',
        priority: 'normal',
        subject: 'Confirm plumber brings brass P-trap spare',
        description: 'Customer requested confirmation on spare part pricing before technician arrives in Gulistan-e-Johar Block 14.',
        status: 'open',
        createdAt: minsAgo(25),
      },
    ],
    passTransactions: [
      {
        id: 'tx_seed_1',
        workerId: 'wrk_zafar',
        planDays: 30,
        amountPkr: 1499,
        provider: 'NayaPay',
        walletPhone: '+92 300-2849102',
        referenceCode: 'NP-84920144',
        status: 'pending',
        createdAt: minsAgo(35),
      },
      {
        id: 'tx_seed_2',
        workerId: 'wrk_salman',
        planDays: 30,
        amountPkr: 1499,
        provider: 'NayaPay',
        walletPhone: '+92 333-2194850',
        referenceCode: 'NP-39201948',
        status: 'verified',
        createdAt: minsAgo(1440),
        verifiedAt: minsAgo(1420),
      },
    ],
    adminAuditLogs: [
      {
        id: 'aud_seed_1',
        actorId: 'system-ops',
        action: 'pass_tx_verified',
        targetType: 'pass_transaction',
        targetId: 'tx_seed_2',
        details: { worker: 'Ustad Salman Ahmed', days: 30, provider: 'NayaPay' },
        createdAt: minsAgo(1420),
      },
    ],
    neighborhoodZones: KARACHI_NEIGHBORHOODS.map((n) => ({
      ...n,
      isActive: true,
      surgeMultiplier: 1.0,
    })),
  };
}
