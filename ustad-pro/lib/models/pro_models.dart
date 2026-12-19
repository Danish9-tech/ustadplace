import 'dart:math' as math;
import '../config/pro_config.dart';

class ProWorkerProfile {
  final String id;
  final String fullName;
  final String fullNameUr;
  final String phone;
  final String trade;
  final int experienceYears;
  final String cnicNumber;
  final String kycStatus; // pending | verified | rejected
  final bool isOnline;
  final bool isBusy;
  final bool isSuspended;
  final String? suspensionReason;
  final double rating;
  final int reviewCount;
  final int completedJobs;
  final int startingRatePkr;
  final String neighborhoodId;
  final double lat;
  final double lng;
  final DateTime passExpiresAt;
  final String bioEn;
  final String? avatarUrl;
  final String? cnicFrontUrl;
  final String? cnicBackUrl;
  final String? selfieUrl;

  const ProWorkerProfile({
    required this.id,
    required this.fullName,
    required this.fullNameUr,
    required this.phone,
    required this.trade,
    required this.experienceYears,
    this.cnicNumber = '',
    required this.kycStatus,
    required this.isOnline,
    required this.isBusy,
    required this.isSuspended,
    this.suspensionReason,
    required this.rating,
    required this.reviewCount,
    required this.completedJobs,
    required this.startingRatePkr,
    required this.neighborhoodId,
    required this.lat,
    required this.lng,
    required this.passExpiresAt,
    required this.bioEn,
    this.avatarUrl,
    this.cnicFrontUrl,
    this.cnicBackUrl,
    this.selfieUrl,
  });

  int get passDaysLeft {
    final diff = passExpiresAt.difference(DateTime.now()).inHours;
    if (diff <= 0) return 0;
    return (diff / 24).ceil();
  }

  int get priorityScore {
    var score = 45;
    if (kycStatus == 'verified') score += 25;
    if (passDaysLeft > 0) score += 15;
    if (rating >= 4.7) score += 10;
    if (completedJobs >= 5) score += 5;
    return score.clamp(10, 100);
  }

  bool get canAcceptOrders => !isSuspended && kycStatus == 'verified';

  ProWorkerProfile copyWith({
    String? fullName,
    String? fullNameUr,
    String? phone,
    String? trade,
    int? experienceYears,
    String? cnicNumber,
    String? kycStatus,
    bool? isOnline,
    bool? isBusy,
    bool? isSuspended,
    double? rating,
    int? reviewCount,
    int? completedJobs,
    int? startingRatePkr,
    String? neighborhoodId,
    double? lat,
    double? lng,
    DateTime? passExpiresAt,
    String? bioEn,
    String? avatarUrl,
    String? cnicFrontUrl,
    String? cnicBackUrl,
    String? selfieUrl,
  }) {
    return ProWorkerProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      fullNameUr: fullNameUr ?? this.fullNameUr,
      phone: phone ?? this.phone,
      trade: trade ?? this.trade,
      experienceYears: experienceYears ?? this.experienceYears,
      cnicNumber: cnicNumber ?? this.cnicNumber,
      kycStatus: kycStatus ?? this.kycStatus,
      isOnline: isOnline ?? this.isOnline,
      isBusy: isBusy ?? this.isBusy,
      isSuspended: isSuspended ?? this.isSuspended,
      suspensionReason: suspensionReason,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      completedJobs: completedJobs ?? this.completedJobs,
      startingRatePkr: startingRatePkr ?? this.startingRatePkr,
      neighborhoodId: neighborhoodId ?? this.neighborhoodId,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      passExpiresAt: passExpiresAt ?? this.passExpiresAt,
      bioEn: bioEn ?? this.bioEn,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      cnicFrontUrl: cnicFrontUrl ?? this.cnicFrontUrl,
      cnicBackUrl: cnicBackUrl ?? this.cnicBackUrl,
      selfieUrl: selfieUrl ?? this.selfieUrl,
    );
  }

  factory ProWorkerProfile.fromJson(Map<String, dynamic> json) {
    final profileMap = json['profile'] is Map<String, dynamic>
        ? json['profile'] as Map<String, dynamic>
        : (json['profile'] is List && (json['profile'] as List).isNotEmpty
            ? (json['profile'] as List).first as Map<String, dynamic>
            : null);

    final resolvedName = (profileMap?['full_name'] ??
            json['full_name'] ??
            json['full_name_ur'] ??
            'Karachi Ustad')
        .toString();

    final resolvedPhone =
        (profileMap?['phone'] ?? json['phone'] ?? '').toString();

    return ProWorkerProfile(
      id: json['id'].toString(),
      fullName: resolvedName,
      fullNameUr: (json['full_name_ur'] ?? resolvedName).toString(),
      phone: resolvedPhone,
      trade: (json['trade'] ?? 'electrician').toString(),
      experienceYears: (json['experience_years'] as num?)?.toInt() ?? 1,
      cnicNumber: (json['cnic_number'] ?? '').toString(),
      kycStatus: (json['kyc_status'] ?? 'pending').toString(),
      isOnline: json['is_online'] == true,
      isBusy: json['is_busy'] == true,
      isSuspended: json['is_suspended'] == true,
      suspensionReason: json['suspension_reason']?.toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      reviewCount: (json['review_count'] as num?)?.toInt() ?? 0,
      completedJobs: (json['completed_jobs'] as num?)?.toInt() ?? 0,
      startingRatePkr: (json['starting_rate_pkr'] as num?)?.toInt() ?? 700,
      neighborhoodId: (json['neighborhood_id'] ?? 'johar-7').toString(),
      lat: (json['lat'] as num?)?.toDouble() ?? 24.9225,
      lng: (json['lng'] as num?)?.toDouble() ?? 67.1294,
      passExpiresAt: DateTime.tryParse((json['pass_expires_at'] ?? '').toString()) ??
          DateTime.now().add(const Duration(days: 14)),
      bioEn: (json['bio_en'] ?? 'Verified home repair specialist.').toString(),
      avatarUrl: json['avatar_url']?.toString(),
      cnicFrontUrl: json['cnic_front_url']?.toString(),
      cnicBackUrl: json['cnic_back_url']?.toString(),
      selfieUrl: json['selfie_url']?.toString(),
    );
  }
}

class ProJobItem {
  final String id;
  final String? customerId;
  final String customerName;
  final String customerPhone;
  final String trade;
  final String titleEn;
  final String titleUr;
  final String description;
  final String urgency;
  final String neighborhoodId;
  final String addressNote;
  final double lat;
  final double lng;
  final int? offerPricePkr;
  final int? estimatedMinPkr;
  final int? estimatedMaxPkr;
  final String status;
  final String? assignedWorkerId;
  final String? directWorkerId;
  final int workerProgressPct;
  final String? voiceNoteUrl;
  final List<String> photoUrls;
  final DateTime? pinVerifiedAt;
  final DateTime createdAt;
  final DateTime? completedAt;

  const ProJobItem({
    required this.id,
    this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.trade,
    required this.titleEn,
    required this.titleUr,
    required this.description,
    this.urgency = 'same_day',
    required this.neighborhoodId,
    required this.addressNote,
    required this.lat,
    required this.lng,
    required this.offerPricePkr,
    this.estimatedMinPkr,
    this.estimatedMaxPkr,
    required this.status,
    this.assignedWorkerId,
    this.directWorkerId,
    this.workerProgressPct = 0,
    this.voiceNoteUrl,
    this.photoUrls = const [],
    this.pinVerifiedAt,
    required this.createdAt,
    this.completedAt,
  });

  ProJobItem copyWith({
    String? status,
    String? assignedWorkerId,
    int? workerProgressPct,
    DateTime? pinVerifiedAt,
    DateTime? completedAt,
    int? offerPricePkr,
  }) {
    return ProJobItem(
      id: id,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      trade: trade,
      titleEn: titleEn,
      titleUr: titleUr,
      description: description,
      urgency: urgency,
      neighborhoodId: neighborhoodId,
      addressNote: addressNote,
      lat: lat,
      lng: lng,
      offerPricePkr: offerPricePkr ?? this.offerPricePkr,
      estimatedMinPkr: estimatedMinPkr,
      estimatedMaxPkr: estimatedMaxPkr,
      status: status ?? this.status,
      assignedWorkerId: assignedWorkerId ?? this.assignedWorkerId,
      directWorkerId: directWorkerId,
      workerProgressPct: workerProgressPct ?? this.workerProgressPct,
      voiceNoteUrl: voiceNoteUrl,
      photoUrls: photoUrls,
      pinVerifiedAt: pinVerifiedAt ?? this.pinVerifiedAt,
      createdAt: createdAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  factory ProJobItem.fromJson(Map<String, dynamic> json) {
    final rawPhotos = json['photo_urls'];
    final photos = rawPhotos is List
        ? rawPhotos.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
        : const <String>[];
    return ProJobItem(
      id: json['id'].toString(),
      customerId: json['customer_id']?.toString(),
      customerName: (json['customer_name'] ?? 'Homeowner').toString(),
      customerPhone: (json['customer_phone'] ?? '').toString(),
      trade: (json['trade'] ?? 'plumber').toString(),
      titleEn: (json['title_en'] ?? 'Repair Request').toString(),
      titleUr: (json['title_ur'] ?? 'مرمت کا کام').toString(),
      description: (json['description'] ?? '').toString(),
      urgency: (json['urgency'] ?? 'same_day').toString(),
      neighborhoodId: (json['neighborhood_id'] ?? 'johar-7').toString(),
      addressNote: (json['address_note'] ?? 'Near main road').toString(),
      lat: (json['lat'] as num?)?.toDouble() ?? 24.9225,
      lng: (json['lng'] as num?)?.toDouble() ?? 67.1294,
      offerPricePkr: (json['offer_price_pkr'] as num?)?.toInt(),
      estimatedMinPkr: (json['estimated_min_pkr'] as num?)?.toInt(),
      estimatedMaxPkr: (json['estimated_max_pkr'] as num?)?.toInt(),
      status: (json['status'] ?? 'open').toString(),
      assignedWorkerId: json['assigned_worker_id']?.toString(),
      directWorkerId: json['direct_worker_id']?.toString(),
      workerProgressPct: (json['worker_progress_pct'] as num?)?.toInt() ?? 0,
      voiceNoteUrl: json['voice_note_url']?.toString(),
      photoUrls: photos,
      pinVerifiedAt: DateTime.tryParse((json['pin_verified_at'] ?? '').toString()),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
      completedAt: DateTime.tryParse((json['completed_at'] ?? '').toString()),
    );
  }
}

class ProChatThread {
  final String id;
  final String jobId;
  final String customerId;
  final String technicianId;
  final DateTime createdAt;

  const ProChatThread({
    required this.id,
    required this.jobId,
    required this.customerId,
    required this.technicianId,
    required this.createdAt,
  });

  factory ProChatThread.fromJson(Map<String, dynamic> json) {
    return ProChatThread(
      id: json['id'].toString(),
      jobId: json['job_id'].toString(),
      customerId: json['customer_id'].toString(),
      technicianId: json['technician_id'].toString(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class ProChatMessage {
  final String id;
  final String threadId;
  final String senderId;
  final String messageType; // text | voice | image | system
  final String? body;
  final String? voiceNoteUrl;
  final String? mediaUrl;
  final int? durationSec;
  final DateTime createdAt;

  const ProChatMessage({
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

  factory ProChatMessage.fromJson(Map<String, dynamic> json) {
    return ProChatMessage(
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

class ProPassTransaction {
  final String id;
  final int planDays;
  final int amountPkr;
  final String provider;
  final String walletPhone;
  final String referenceCode;
  final String status; // pending | verified | rejected
  final DateTime createdAt;

  const ProPassTransaction({
    required this.id,
    required this.planDays,
    required this.amountPkr,
    required this.provider,
    required this.walletPhone,
    required this.referenceCode,
    required this.status,
    required this.createdAt,
  });

  factory ProPassTransaction.fromJson(Map<String, dynamic> json) {
    return ProPassTransaction(
      id: json['id'].toString(),
      planDays: (json['plan_days'] as num?)?.toInt() ?? 30,
      amountPkr: (json['amount_pkr'] as num?)?.toInt() ?? 1499,
      provider: (json['provider'] ?? 'NayaPay').toString(),
      walletPhone: (json['wallet_phone'] ?? '').toString(),
      referenceCode: (json['reference_code'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class ProDiagnosticIssue {
  final String id;
  final String titleEn;
  final String titleUr;
  final String detailEn;
  final String detailUr;
  final bool blocking;

  const ProDiagnosticIssue({
    required this.id,
    required this.titleEn,
    required this.titleUr,
    required this.detailEn,
    required this.detailUr,
    this.blocking = false,
  });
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

String zoneLabel(String zoneId, bool isUrdu) {
  final match = ProConfig.pilotZones.where((z) => z.id == zoneId).toList();
  if (match.isNotEmpty) {
    return isUrdu ? match.first.nameUr : match.first.nameEn;
  }
  return zoneId.replaceAll('-', ' ').toUpperCase();
}
