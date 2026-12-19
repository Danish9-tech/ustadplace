class AdminWorker {
  final String id;
  final String fullName;
  final String fullNameUr;
  final String phone;
  final String trade;
  final int experienceYears;
  final String cnicNumber;
  final String kycStatus;
  final String? kycFrontUrl;
  final String? kycBackUrl;
  final String? kycSelfieUrl;
  final String? kycRejectionReason;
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
  final DateTime? passExpiresAt;
  final DateTime? updatedAt;
  final String bioEn;

  const AdminWorker({
    required this.id,
    required this.fullName,
    this.fullNameUr = '',
    required this.phone,
    required this.trade,
    required this.experienceYears,
    required this.cnicNumber,
    required this.kycStatus,
    this.kycFrontUrl,
    this.kycBackUrl,
    this.kycSelfieUrl,
    this.kycRejectionReason,
    required this.isOnline,
    this.isBusy = false,
    required this.isSuspended,
    this.suspensionReason,
    required this.rating,
    required this.reviewCount,
    required this.completedJobs,
    required this.startingRatePkr,
    required this.neighborhoodId,
    required this.lat,
    required this.lng,
    this.passExpiresAt,
    this.updatedAt,
    required this.bioEn,
  });

  int get passDaysRemaining {
    if (passExpiresAt == null) return 0;
    final diff = passExpiresAt!.difference(DateTime.now()).inHours / 24.0;
    if (diff <= 0) return 0;
    return diff.ceil();
  }

  bool get isPassExpired =>
      passExpiresAt == null || !passExpiresAt!.isAfter(DateTime.now());

  bool get isPassExpiringSoon {
    if (passExpiresAt == null) return false;
    final now = DateTime.now();
    return passExpiresAt!.isAfter(now) &&
        passExpiresAt!.difference(now).inHours <= 48;
  }

  AdminWorker copyWith({
    String? fullName,
    String? trade,
    int? experienceYears,
    String? kycStatus,
    String? kycRejectionReason,
    bool? isOnline,
    bool? isSuspended,
    String? suspensionReason,
    int? startingRatePkr,
    String? neighborhoodId,
    DateTime? passExpiresAt,
    DateTime? updatedAt,
    String? bioEn,
  }) {
    return AdminWorker(
      id: id,
      fullName: fullName ?? this.fullName,
      fullNameUr: fullNameUr,
      phone: phone,
      trade: trade ?? this.trade,
      experienceYears: experienceYears ?? this.experienceYears,
      cnicNumber: cnicNumber,
      kycStatus: kycStatus ?? this.kycStatus,
      kycFrontUrl: kycFrontUrl,
      kycBackUrl: kycBackUrl,
      kycSelfieUrl: kycSelfieUrl,
      kycRejectionReason: kycRejectionReason ?? this.kycRejectionReason,
      isOnline: isOnline ?? this.isOnline,
      isBusy: isBusy,
      isSuspended: isSuspended ?? this.isSuspended,
      suspensionReason: suspensionReason ?? this.suspensionReason,
      rating: rating,
      reviewCount: reviewCount,
      completedJobs: completedJobs,
      startingRatePkr: startingRatePkr ?? this.startingRatePkr,
      neighborhoodId: neighborhoodId ?? this.neighborhoodId,
      lat: lat,
      lng: lng,
      passExpiresAt: passExpiresAt ?? this.passExpiresAt,
      updatedAt: updatedAt ?? this.updatedAt,
      bioEn: bioEn ?? this.bioEn,
    );
  }
}

class AdminBid {
  final String id;
  final String jobId;
  final String workerId;
  final String workerName;
  final int amountPkr;
  final int etaMinutes;
  final String note;
  final String status;

  const AdminBid({
    required this.id,
    required this.jobId,
    required this.workerId,
    required this.workerName,
    required this.amountPkr,
    required this.etaMinutes,
    required this.note,
    required this.status,
  });
}

class AdminJob {
  final String id;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String trade;
  final String titleEn;
  final String description;
  final String urgency;
  final String neighborhoodId;
  final String addressNote;
  final int offerPricePkr;
  final int? finalPricePkr;
  final String status;
  final String? assignedWorkerId;
  final String? acceptedBidId;
  final String? startPin;
  final String? cancelledReason;
  final bool zeroOnlineFlagged;
  final double? lat;
  final double? lng;
  final DateTime createdAt;
  final DateTime? completedAt;

  const AdminJob({
    this.customerId = '',
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.trade,
    required this.titleEn,
    required this.description,
    required this.urgency,
    required this.neighborhoodId,
    required this.addressNote,
    required this.offerPricePkr,
    this.finalPricePkr,
    required this.status,
    this.assignedWorkerId,
    this.acceptedBidId,
    this.startPin,
    this.cancelledReason,
    this.zeroOnlineFlagged = false,
    this.lat,
    this.lng,
    required this.createdAt,
    this.completedAt,
  });

  bool get isActive => status == 'assigned' || status == 'arriving';
  int get effectivePricePkr => finalPricePkr ?? offerPricePkr;

  AdminJob copyWith({
    String? status,
    String? assignedWorkerId,
    int? finalPricePkr,
    String? cancelledReason,
  }) {
    return AdminJob(
      id: id,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      trade: trade,
      titleEn: titleEn,
      description: description,
      urgency: urgency,
      neighborhoodId: neighborhoodId,
      addressNote: addressNote,
      offerPricePkr: offerPricePkr,
      finalPricePkr: finalPricePkr ?? this.finalPricePkr,
      status: status ?? this.status,
      assignedWorkerId: assignedWorkerId ?? this.assignedWorkerId,
      acceptedBidId: acceptedBidId,
      startPin: startPin,
      cancelledReason: cancelledReason ?? this.cancelledReason,
      zeroOnlineFlagged: zeroOnlineFlagged,
      lat: lat,
      lng: lng,
      createdAt: createdAt,
      completedAt: completedAt,
    );
  }
}

class AdminUserAccount {
  final String id;
  final String fullName;
  final String phone;
  final String role;
  final String preferredLanguage;
  final bool isBlocked;
  final String? blockedReason;
  final DateTime? blockedAt;
  final DateTime createdAt;

  const AdminUserAccount({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.role,
    required this.preferredLanguage,
    this.isBlocked = false,
    this.blockedReason,
    this.blockedAt,
    required this.createdAt,
  });

  AdminUserAccount copyWith({
    bool? isBlocked,
    String? blockedReason,
    DateTime? blockedAt,
  }) {
    return AdminUserAccount(
      id: id,
      fullName: fullName,
      phone: phone,
      role: role,
      preferredLanguage: preferredLanguage,
      isBlocked: isBlocked ?? this.isBlocked,
      blockedReason: blockedReason,
      blockedAt: blockedAt,
      createdAt: createdAt,
    );
  }
}

class AdminPassTx {
  final String id;
  final String workerId;
  final String workerName;
  final DateTime? workerPassExpiresAt;
  final int amountPkr;
  final int planDays;
  final String provider;
  final String walletPhone;
  final String referenceCode;
  final String? proofUrl;
  final String? note;
  final String status;
  final DateTime createdAt;
  final DateTime? verifiedAt;

  const AdminPassTx({
    required this.id,
    required this.workerId,
    required this.workerName,
    this.workerPassExpiresAt,
    required this.amountPkr,
    required this.planDays,
    required this.provider,
    this.walletPhone = '',
    required this.referenceCode,
    this.proofUrl,
    this.note,
    required this.status,
    required this.createdAt,
    this.verifiedAt,
  });

  AdminPassTx copyWith({String? status, String? note}) {
    return AdminPassTx(
      id: id,
      workerId: workerId,
      workerName: workerName,
      workerPassExpiresAt: workerPassExpiresAt,
      amountPkr: amountPkr,
      planDays: planDays,
      provider: provider,
      walletPhone: walletPhone,
      referenceCode: referenceCode,
      proofUrl: proofUrl,
      note: note ?? this.note,
      status: status ?? this.status,
      createdAt: createdAt,
      verifiedAt: verifiedAt,
    );
  }
}

class AdminSupportTicket {
  final String id;
  final String reporterId;
  final String reporterName;
  final String reporterRole;
  final String priority;
  final String category;
  final String subject;
  final String description;
  final String status;
  final String? resolutionNote;
  final DateTime createdAt;
  final DateTime? resolvedAt;

  const AdminSupportTicket({
    required this.id,
    this.reporterId = '',
    required this.reporterName,
    required this.reporterRole,
    required this.priority,
    required this.category,
    required this.subject,
    required this.description,
    required this.status,
    this.resolutionNote,
    required this.createdAt,
    this.resolvedAt,
  });

  AdminSupportTicket copyWith({String? status, String? resolutionNote}) {
    return AdminSupportTicket(
      id: id,
      reporterId: reporterId,
      reporterName: reporterName,
      reporterRole: reporterRole,
      priority: priority,
      category: category,
      subject: subject,
      description: description,
      status: status ?? this.status,
      resolutionNote: resolutionNote ?? this.resolutionNote,
      createdAt: createdAt,
      resolvedAt: resolvedAt,
    );
  }
}

class AdminReview {
  final String id;
  final String jobId;
  final String workerId;
  final String customerId;
  final String customerName;
  final int rating;
  final String comment;
  final String moderationStatus;
  final String? moderationReason;
  final DateTime createdAt;

  const AdminReview({
    required this.id,
    this.jobId = '',
    required this.workerId,
    this.customerId = '',
    required this.customerName,
    required this.rating,
    required this.comment,
    this.moderationStatus = 'approved',
    this.moderationReason,
    required this.createdAt,
  });

  AdminReview copyWith({
    String? moderationStatus,
    String? moderationReason,
  }) {
    return AdminReview(
      id: id,
      jobId: jobId,
      workerId: workerId,
      customerId: customerId,
      customerName: customerName,
      rating: rating,
      comment: comment,
      moderationStatus: moderationStatus ?? this.moderationStatus,
      moderationReason: moderationReason ?? this.moderationReason,
      createdAt: createdAt,
    );
  }
}

class AdminNote {
  final String id;
  final String entityType;
  final String entityId;
  final String authorId;
  final String authorName;
  final String note;
  final DateTime createdAt;

  const AdminNote({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.authorId,
    required this.authorName,
    required this.note,
    required this.createdAt,
  });
}

class AdminBroadcast {
  final String id;
  final String title;
  final String body;
  final String audience;
  final String? zoneId;
  final String sentBy;
  final String senderName;
  final DateTime createdAt;

  const AdminBroadcast({
    required this.id,
    required this.title,
    required this.body,
    required this.audience,
    this.zoneId,
    required this.sentBy,
    required this.senderName,
    required this.createdAt,
  });
}

class AdminZone {
  final String id;
  final String nameEn;
  final String nameUr;
  final String zone;
  final double lat;
  final double lng;
  final bool isActive;
  final double surgeMultiplier;

  const AdminZone({
    required this.id,
    required this.nameEn,
    required this.nameUr,
    required this.zone,
    required this.lat,
    required this.lng,
    required this.isActive,
    required this.surgeMultiplier,
  });

  AdminZone copyWith({
    bool? isActive,
    double? surgeMultiplier,
  }) {
    return AdminZone(
      id: id,
      nameEn: nameEn,
      nameUr: nameUr,
      zone: zone,
      lat: lat,
      lng: lng,
      isActive: isActive ?? this.isActive,
      surgeMultiplier: surgeMultiplier ?? this.surgeMultiplier,
    );
  }
}

class AdminPlatformSettings {
  final bool autoDispatchEnabled;
  final int dispatchTurnSeconds;
  final bool requireKycForBidding;
  final bool requirePassForBidding;
  final bool maintenanceMode;
  final int weeklyPassPricePkr;
  final int monthlyPassPricePkr;
  final int trialPassDays;
  final String pilotBannerText;
  final String nayapayNumber;
  final String supportWhatsapp;

  const AdminPlatformSettings({
    required this.autoDispatchEnabled,
    required this.dispatchTurnSeconds,
    required this.requireKycForBidding,
    required this.requirePassForBidding,
    required this.maintenanceMode,
    required this.weeklyPassPricePkr,
    required this.monthlyPassPricePkr,
    required this.trialPassDays,
    required this.pilotBannerText,
    required this.nayapayNumber,
    required this.supportWhatsapp,
  });

  factory AdminPlatformSettings.defaults() => const AdminPlatformSettings(
        autoDispatchEnabled: true,
        dispatchTurnSeconds: 10,
        requireKycForBidding: true,
        requirePassForBidding: true,
        maintenanceMode: false,
        weeklyPassPricePkr: 250,
        monthlyPassPricePkr: 800,
        trialPassDays: 30,
        pilotBannerText: 'UstadPlace Pilot Launch • 0% Commission for Verified Ustads',
        nayapayNumber: '0336-2377416',
        supportWhatsapp: '+92 336 2377416',
      );

  AdminPlatformSettings copyWith({
    bool? autoDispatchEnabled,
    int? dispatchTurnSeconds,
    bool? requireKycForBidding,
    bool? requirePassForBidding,
    bool? maintenanceMode,
    int? weeklyPassPricePkr,
    int? monthlyPassPricePkr,
    int? trialPassDays,
    String? pilotBannerText,
    String? nayapayNumber,
    String? supportWhatsapp,
  }) {
    return AdminPlatformSettings(
      autoDispatchEnabled: autoDispatchEnabled ?? this.autoDispatchEnabled,
      dispatchTurnSeconds: dispatchTurnSeconds ?? this.dispatchTurnSeconds,
      requireKycForBidding: requireKycForBidding ?? this.requireKycForBidding,
      requirePassForBidding: requirePassForBidding ?? this.requirePassForBidding,
      maintenanceMode: maintenanceMode ?? this.maintenanceMode,
      weeklyPassPricePkr: weeklyPassPricePkr ?? this.weeklyPassPricePkr,
      monthlyPassPricePkr: monthlyPassPricePkr ?? this.monthlyPassPricePkr,
      trialPassDays: trialPassDays ?? this.trialPassDays,
      pilotBannerText: pilotBannerText ?? this.pilotBannerText,
      nayapayNumber: nayapayNumber ?? this.nayapayNumber,
      supportWhatsapp: supportWhatsapp ?? this.supportWhatsapp,
    );
  }
}

class AdminAuditItem {
  final String id;
  final String actorName;
  final String action;
  final String targetType;
  final String targetId;
  final String reason;
  final String detail;
  final DateTime createdAt;

  const AdminAuditItem({
    required this.id,
    required this.actorName,
    required this.action,
    required this.targetType,
    required this.targetId,
    this.reason = '',
    required this.detail,
    required this.createdAt,
  });
}

String formatPkr(int amount) {
  final raw = amount.toString();
  final buffer = StringBuffer();
  int count = 0;
  for (int i = raw.length - 1; i >= 0; i--) {
    buffer.write(raw[i]);
    count++;
    if (count % 3 == 0 && i != 0) {
      buffer.write(',');
    }
  }
  return 'PKR ${buffer.toString().split('').reversed.join()}';
}

String maskCnic(String cnic) {
  if (cnic.length < 7) return cnic;
  final prefix = cnic.substring(0, 5);
  final suffix = cnic.substring(cnic.length - 1);
  return '$prefix-*******-$suffix';
}

String formatShortDate(DateTime dt) {
  final local = dt.toLocal();
  final y = local.year.toString();
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '$y-$m-$d $hh:$mm';
}
