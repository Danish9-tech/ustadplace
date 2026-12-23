import 'dart:math' as math;

/// Converts internal zone slugs (e.g. "johar-7") to readable labels.
String formatZoneLabel(String zoneId) {
  final cleaned = zoneId.trim();
  if (cleaned.isEmpty) return 'Gulistan-e-Johar';
  final joharMatch =
      RegExp(r'^johar[-_ ]?(\d+)$', caseSensitive: false).firstMatch(cleaned);
  if (joharMatch != null) {
    return 'Gulistan-e-Johar, Block ${joharMatch.group(1)}';
  }
  return cleaned
      .replaceAll(RegExp(r'[-_]+'), ' ')
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');
}

enum TradeCategory {
  plumber,
  sanitary,
  carpenter,
  electrician,
  acTech,
  painter;

  String get dbValue {
    switch (this) {
      case TradeCategory.acTech:
        return 'ac_tech';
      default:
        return name;
    }
  }

  String get labelEn {
    switch (this) {
      case TradeCategory.plumber:
        return 'Plumber';
      case TradeCategory.sanitary:
        return 'Sanitary';
      case TradeCategory.carpenter:
        return 'Carpenter';
      case TradeCategory.electrician:
        return 'Electrician';
      case TradeCategory.acTech:
        return 'AC Tech';
      case TradeCategory.painter:
        return 'Painter';
    }
  }

  String get labelUr {
    switch (this) {
      case TradeCategory.plumber:
        return 'پلمبر';
      case TradeCategory.sanitary:
        return 'سینیٹری';
      case TradeCategory.carpenter:
        return 'کارپینٹر';
      case TradeCategory.electrician:
        return 'الیکٹریشن';
      case TradeCategory.acTech:
        return 'اے سی ٹیکنیشن';
      case TradeCategory.painter:
        return 'پینٹر';
    }
  }

  static TradeCategory fromDb(String? raw) {
    switch (raw) {
      case 'sanitary':
        return TradeCategory.sanitary;
      case 'carpenter':
        return TradeCategory.carpenter;
      case 'electrician':
        return TradeCategory.electrician;
      case 'ac_tech':
        return TradeCategory.acTech;
      case 'painter':
        return TradeCategory.painter;
      default:
        return TradeCategory.plumber;
    }
  }
}

class NeighborhoodZone {
  final String id;
  final String nameEn;
  final String nameUr;
  final double lat;
  final double lng;

  const NeighborhoodZone({
    required this.id,
    required this.nameEn,
    required this.nameUr,
    required this.lat,
    required this.lng,
  });

  factory NeighborhoodZone.fromJson(Map<String, dynamic> json) {
    return NeighborhoodZone(
      id: (json['id'] ?? 'johar-7').toString(),
      nameEn: (json['name_en'] ?? 'Pilot Block').toString(),
      nameUr: (json['name_ur'] ?? 'پائلٹ بلاک').toString(),
      lat: (json['lat'] as num?)?.toDouble() ?? 24.9180,
      lng: (json['lng'] as num?)?.toDouble() ?? 67.1245,
    );
  }
}

class WorkerProfile {
  final String id;
  final String fullName;
  final String fullNameUr;
  final String phone;
  final TradeCategory trade;
  final int experienceYears;
  final String kycStatus;
  final bool isOnline;
  final bool isBusy;
  final double rating;
  final int reviewCount;
  final int completedJobs;
  final int startingRatePkr;
  final String neighborhoodId;
  final double lat;
  final double lng;
  final String bioEn;
  final String? avatarUrl;

  const WorkerProfile({
    required this.id,
    required this.fullName,
    required this.fullNameUr,
    required this.phone,
    required this.trade,
    required this.experienceYears,
    required this.kycStatus,
    required this.isOnline,
    required this.isBusy,
    required this.rating,
    required this.reviewCount,
    required this.completedJobs,
    required this.startingRatePkr,
    required this.neighborhoodId,
    required this.lat,
    required this.lng,
    required this.bioEn,
    this.avatarUrl,
  });

  factory WorkerProfile.fromJson(Map<String, dynamic> json) {
    final profile = json['profile'] as Map<String, dynamic>?;
    final rawName = (json['full_name'] ??
            profile?['full_name'] ??
            json['full_name_ur'] ??
            'Verified Ustad')
        .toString()
        .trim();
    final rawPhone = (json['phone'] ?? profile?['phone'] ?? '').toString();
    return WorkerProfile(
      id: json['id'].toString(),
      fullName: rawName.isEmpty ? 'Verified Ustad' : rawName,
      fullNameUr: (json['full_name_ur'] ??
              (rawName.isEmpty ? 'تصدیق شدہ استاد' : rawName))
          .toString(),
      phone: rawPhone,
      trade: TradeCategory.fromDb(json['trade']?.toString()),
      experienceYears: (json['experience_years'] as num?)?.toInt() ?? 1,
      kycStatus: (json['kyc_status'] ?? 'pending').toString(),
      isOnline: json['is_online'] == true,
      isBusy: json['is_busy'] == true,
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      reviewCount: (json['review_count'] as num?)?.toInt() ?? 0,
      completedJobs: (json['completed_jobs'] as num?)?.toInt() ?? 0,
      startingRatePkr: (json['starting_rate_pkr'] as num?)?.toInt() ?? 700,
      neighborhoodId: (json['neighborhood_id'] ?? 'johar-7').toString(),
      lat: (json['lat'] as num?)?.toDouble() ?? 24.9180,
      lng: (json['lng'] as num?)?.toDouble() ?? 67.1245,
      bioEn: (json['bio_en'] ?? 'Verified home repair specialist.').toString(),
      avatarUrl: json['avatar_url']?.toString(),
    );
  }
}

class JobRequest {
  final String id;
  final String customerId;
  final String customerName;
  final TradeCategory trade;
  final String titleEn;
  final String titleUr;
  final String description;
  final String urgency;
  final String neighborhoodId;
  final double lat;
  final double lng;
  final int? offerPricePkr;
  final String status;
  final String? assignedWorkerId;
  final String? acceptedBidId;
  final String? startPin;
  final int workerProgressPct;
  final String? voiceNoteUrl;
  final List<String> photoUrls;
  final bool zeroOnlineFlagged;
  final String paymentMethodExpected;
  final String paymentStatus;
  final DateTime createdAt;

  const JobRequest({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.trade,
    required this.titleEn,
    required this.titleUr,
    required this.description,
    required this.urgency,
    required this.neighborhoodId,
    required this.lat,
    required this.lng,
    required this.offerPricePkr,
    required this.status,
    this.assignedWorkerId,
    this.acceptedBidId,
    this.startPin,
    this.workerProgressPct = 0,
    this.voiceNoteUrl,
    this.photoUrls = const [],
    this.zeroOnlineFlagged = false,
    this.paymentMethodExpected = 'cash',
    this.paymentStatus = 'unpaid',
    required this.createdAt,
  });

  factory JobRequest.fromJson(Map<String, dynamic> json) {
    final rawPhotos = json['photo_urls'];
    final photos = rawPhotos is List
        ? rawPhotos.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
        : const <String>[];
    return JobRequest(
      id: json['id'].toString(),
      customerId: (json['customer_id'] ?? '').toString(),
      customerName: (json['customer_name'] ?? 'Homeowner').toString(),
      trade: TradeCategory.fromDb(json['trade']?.toString()),
      titleEn: (json['title_en'] ?? 'Home Repair').toString(),
      titleUr: (json['title_ur'] ?? 'گھریلو مرمت').toString(),
      description: (json['description'] ?? '').toString(),
      urgency: (json['urgency'] ?? 'same_day').toString(),
      neighborhoodId: (json['neighborhood_id'] ?? 'johar-7').toString(),
      lat: (json['lat'] as num?)?.toDouble() ?? 24.9180,
      lng: (json['lng'] as num?)?.toDouble() ?? 67.1245,
      offerPricePkr: (json['offer_price_pkr'] as num?)?.toInt(),
      status: (json['status'] ?? 'open').toString(),
      assignedWorkerId: json['assigned_worker_id']?.toString(),
      acceptedBidId: json['accepted_bid_id']?.toString(),
      startPin: json['start_pin']?.toString(),
      workerProgressPct: (json['worker_progress_pct'] as num?)?.toInt() ?? 0,
      voiceNoteUrl: json['voice_note_url']?.toString(),
      photoUrls: photos,
      zeroOnlineFlagged: json['zero_online_flagged'] == true,
      paymentMethodExpected:
          (json['payment_method_expected'] ?? 'cash').toString(),
      paymentStatus: (json['payment_status'] ?? 'unpaid').toString(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class CustomerProfileInfo {
  final String id;
  final String fullName;
  final String phone;
  final String homeAddress;
  final bool isBlocked;
  final String? blockedReason;

  const CustomerProfileInfo({
    required this.id,
    required this.fullName,
    required this.phone,
    this.homeAddress = '',
    this.isBlocked = false,
    this.blockedReason,
  });
}

class JobBid {
  final String id;
  final String jobId;
  final String workerId;
  final int amountPkr;
  final int etaMinutes;
  final String? note;
  final String status;

  const JobBid({
    required this.id,
    required this.jobId,
    required this.workerId,
    required this.amountPkr,
    required this.etaMinutes,
    this.note,
    required this.status,
  });

  factory JobBid.fromJson(Map<String, dynamic> json) {
    return JobBid(
      id: json['id'].toString(),
      jobId: json['job_id'].toString(),
      workerId: json['worker_id'].toString(),
      amountPkr: (json['amount_pkr'] as num?)?.toInt() ?? 500,
      etaMinutes: (json['eta_minutes'] as num?)?.toInt() ?? 15,
      note: json['note']?.toString(),
      status: (json['status'] ?? 'pending').toString(),
    );
  }
}

class ChatThread {
  final String id;
  final String jobId;
  final String customerId;
  final String technicianId;
  final String? technicianName;
  final DateTime createdAt;

  const ChatThread({
    required this.id,
    required this.jobId,
    required this.customerId,
    required this.technicianId,
    this.technicianName,
    required this.createdAt,
  });

  factory ChatThread.fromJson(Map<String, dynamic> json) {
    return ChatThread(
      id: json['id'].toString(),
      jobId: json['job_id'].toString(),
      customerId: json['customer_id'].toString(),
      technicianId: json['technician_id'].toString(),
      technicianName: json['technician_name']?.toString(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class ChatMessage {
  final String id;
  final String threadId;
  final String senderId;
  final String messageType; // text | voice | image | system
  final String? body;
  final String? voiceNoteUrl;
  final String? mediaUrl;
  final int? durationSec;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.threadId,
    required this.senderId,
    required this.messageType,
    this.body,
    this.voiceNoteUrl,
    this.mediaUrl,
    this.durationSec,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'].toString(),
      threadId: json['thread_id'].toString(),
      senderId: json['sender_id'].toString(),
      messageType: (json['message_type'] ?? 'text').toString(),
      body: json['body']?.toString(),
      voiceNoteUrl: json['voice_note_url']?.toString(),
      mediaUrl: json['media_url']?.toString(),
      durationSec: (json['duration_sec'] as num?)?.toInt(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class ExtraWorkRequest {
  final String id;
  final String jobId;
  final String technicianId;
  final String description;
  final int additionalPkr;
  final String status; // pending | approved | rejected
  final DateTime createdAt;

  const ExtraWorkRequest({
    required this.id,
    required this.jobId,
    required this.technicianId,
    required this.description,
    required this.additionalPkr,
    required this.status,
    required this.createdAt,
  });

  factory ExtraWorkRequest.fromJson(Map<String, dynamic> json) {
    return ExtraWorkRequest(
      id: json['id'].toString(),
      jobId: json['job_id'].toString(),
      technicianId: json['technician_id'].toString(),
      description: (json['description'] ?? '').toString(),
      additionalPkr: (json['additional_pkr'] as num?)?.toInt() ?? 0,
      status: (json['status'] ?? 'pending').toString(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class JobQuotation {
  final String id;
  final String jobId;
  final String technicianId;
  final int laborPkr;
  final int partsPkr;
  final int additionalPkr;
  final int totalPkr;
  final String workScope;
  final String? warrantyTerms;
  final String status;
  final String? technicianName;
  final double technicianRating;
  final int technicianCompletedJobs;
  final DateTime createdAt;

  const JobQuotation({
    required this.id,
    required this.jobId,
    required this.technicianId,
    required this.laborPkr,
    required this.partsPkr,
    required this.additionalPkr,
    required this.totalPkr,
    required this.workScope,
    this.warrantyTerms,
    required this.status,
    this.technicianName,
    this.technicianRating = 5.0,
    this.technicianCompletedJobs = 0,
    required this.createdAt,
  });

  factory JobQuotation.fromJson(Map<String, dynamic> json) {
    final labor = (json['labor_pkr'] as num?)?.toInt() ?? 0;
    final parts = (json['parts_pkr'] as num?)?.toInt() ?? 0;
    final additional = (json['additional_pkr'] as num?)?.toInt() ?? 0;
    final total =
        (json['total_pkr'] as num?)?.toInt() ?? (labor + parts + additional);
    return JobQuotation(
      id: json['id'].toString(),
      jobId: json['job_id'].toString(),
      technicianId: json['technician_id'].toString(),
      laborPkr: labor,
      partsPkr: parts,
      additionalPkr: additional,
      totalPkr: total,
      workScope: (json['work_scope'] ?? '').toString(),
      warrantyTerms: json['warranty_terms']?.toString(),
      status: (json['status'] ?? 'pending').toString(),
      technicianName: json['technician_name']?.toString(),
      technicianRating: (json['technician_rating'] as num?)?.toDouble() ?? 5.0,
      technicianCompletedJobs:
          (json['technician_completed_jobs'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

double haversineKm(double lat1, double lng1, double lat2, double lng2) {
  const double earthRadiusKm = 6371.0;
  final double dLat = (lat2 - lat1) * math.pi / 180.0;
  final double dLng = (lng2 - lng1) * math.pi / 180.0;
  final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1 * math.pi / 180.0) *
          math.cos(lat2 * math.pi / 180.0) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return double.parse((earthRadiusKm * c).toStringAsFixed(1));
}

int estimateEtaMinutes(double distanceKm) {
  return math.max(5, math.min(45, (distanceKm * 4.5 + 4).round()));
}

String formatPkr(int? value) {
  if (value == null) return 'Ask for Bids';
  return 'Rs. $value';
}
