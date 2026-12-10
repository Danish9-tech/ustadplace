export type TradeCategory =
  | 'plumber'
  | 'sanitary'
  | 'carpenter'
  | 'electrician'
  | 'ac_tech'
  | 'painter';

export type UserRole = 'customer' | 'worker' | 'admin';

export type Language = 'en' | 'ur';

export type KycStatus = 'pending' | 'verified' | 'rejected';

export type JobStatus = 'open' | 'assigned' | 'arriving' | 'completed' | 'cancelled';

export type BidStatus = 'pending' | 'accepted' | 'rejected';

export type JobUrgency = 'emergency' | 'same_day' | 'standard';

export interface KarachiNeighborhood {
  id: string;
  nameEn: string;
  nameUr: string;
  lat: number;
  lng: number;
  zone: string;
}

export interface WorkerProfile {
  id: string;
  fullName: string;
  fullNameUr: string;
  phone: string;
  trade: TradeCategory;
  experienceYears: number;
  cnicNumber: string;
  kycStatus: KycStatus;
  isOnline: boolean;
  isBusy?: boolean;
  isSuspended?: boolean;
  suspensionReason?: string;
  lastRqcAt?: string;
  rating: number;
  reviewCount: number;
  completedJobs: number;
  startingRatePkr: number;
  neighborhoodId: string;
  lat: number;
  lng: number;
  avatarUrl?: string;
  passExpiresAt: string; // ISO timestamp
  bioEn: string;
  bioUr: string;
}

export interface KycApplication {
  id: string;
  workerId?: string;
  fullName: string;
  phone: string;
  trade: TradeCategory;
  experienceYears: number;
  cnicNumber: string;
  neighborhoodId: string;
  cnicFrontUrl: string;
  cnicBackUrl: string;
  selfieUrl: string;
  status: KycStatus;
  submittedAt: string;
  reviewedAt?: string;
  reviewNote?: string;
}

export interface JobRequest {
  id: string;
  customerName: string;
  customerPhone: string;
  trade: TradeCategory;
  titleEn: string;
  titleUr: string;
  description: string;
  aiSummaryEn?: string;
  aiSummaryUr?: string;
  urgency: JobUrgency;
  neighborhoodId: string;
  addressNote: string;
  lat: number;
  lng: number;
  offerPricePkr: number | null; // null = "Ask for Bids"
  estimatedMinPkr?: number;
  estimatedMaxPkr?: number;
  photos: string[];
  voiceNoteDataUrl?: string;
  voiceNoteDurationSec?: number;
  voiceNoteTranscript?: string;
  status: JobStatus;
  acceptedBidId?: string;
  assignedWorkerId?: string;
  directWorkerId?: string;
  workerProgressPct?: number;
  startPin?: string;
  pinVerifiedAt?: string;
  cancelledReason?: string;
  createdAt: string;
  completedAt?: string;
  reviewed?: boolean;
}

export interface JobBid {
  id: string;
  jobId: string;
  workerId: string;
  amountPkr: number;
  etaMinutes: number;
  note?: string;
  status: BidStatus;
  createdAt: string;
}

export interface Review {
  id: string;
  jobId: string;
  workerId: string;
  customerName: string;
  rating: number;
  tags: string[];
  comment: string;
  createdAt: string;
}

export interface AuthUser {
  id?: string;
  phone: string;
  email?: string;
  name: string;
  role: UserRole;
  verifiedAt: string;
  provider?: 'supabase' | 'demo';
  aal?: 'aal1' | 'aal2';
}

export interface AdminAuditLog {
  id: string;
  actorId: string;
  action: string;
  targetType: string;
  targetId: string;
  details: Record<string, unknown>;
  createdAt: string;
}

export interface SupportTicket {
  id: string;
  jobId?: string;
  reporterId?: string;
  reporterName?: string;
  reporterRole: UserRole;
  category: 'sos' | 'dispute' | 'payment' | 'kyc' | 'other';
  priority: 'critical' | 'high' | 'normal';
  subject: string;
  description: string;
  status: 'open' | 'investigating' | 'resolved';
  resolutionNote?: string;
  createdAt: string;
  resolvedAt?: string;
}

export interface PassTransaction {
  id: string;
  workerId: string;
  planDays: 7 | 14 | 30;
  amountPkr: number;
  provider: string;
  walletPhone?: string;
  referenceCode?: string;
  proofUrl?: string;
  status: 'pending' | 'verified' | 'rejected';
  note?: string;
  createdAt: string;
  verifiedAt?: string;
}

export interface NeighborhoodZoneConfig extends KarachiNeighborhood {
  isActive: boolean;
  surgeMultiplier: number;
  updatedAt?: string;
}

export interface PlatformSettings {
  id: string;
  autoDispatchEnabled: boolean;
  dispatchTurnSeconds: number;
  requireKycForBidding: boolean;
  requirePassForBidding: boolean;
  maintenanceMode: boolean;
  weeklyPassPricePkr: number;
  monthlyPassPricePkr: number;
  trialPassDays: number;
  pilotBannerText: string;
  nayapayNumber: string;
  supportWhatsapp: string;
  updatedAt?: string;
}

export interface AppUserAccount {
  id: string;
  fullName: string;
  phone: string;
  role: UserRole;
  preferredLanguage: Language;
  createdAt: string;
}

export interface MarketplaceState {
  language: Language;
  authUser: AuthUser | null;
  selectedNeighborhoodId: string;
  activeWorkerId: string;
  workers: WorkerProfile[];
  jobs: JobRequest[];
  bids: JobBid[];
  reviews: Review[];
  kycApplications: KycApplication[];
  supportTickets?: SupportTicket[];
  passTransactions?: PassTransaction[];
  adminAuditLogs?: AdminAuditLog[];
  neighborhoodZones?: NeighborhoodZoneConfig[];
  platformSettings?: PlatformSettings;
  userAccounts?: AppUserAccount[];
}

export interface AiJobAnalysisResult {
  transcript: string;
  titleEn: string;
  titleUr: string;
  trade: TradeCategory;
  urgency: JobUrgency;
  estimatedMinPkr: number;
  estimatedMaxPkr: number;
  suggestedOfferPkr: number;
  summaryEn: string;
  summaryUr: string;
}
