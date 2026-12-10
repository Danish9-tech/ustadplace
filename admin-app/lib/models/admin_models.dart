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
    required this.bioEn,
  });

  int get passDaysRemaining {
    if (passExpiresAt == null) return 0;
    final diff = passExpiresAt!.difference(DateTime.now()).inHours / 24.0;
    if (diff <= 0) return 0;
    return diff.ceil();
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
  final String? startPin;
  final DateTime createdAt;

  const AdminJob({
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
    this.startPin,
    required this.createdAt,
  });

  AdminJob copyWith({
    String? status,
    String? assignedWorkerId,
    int? finalPricePkr,
  }) {
    return AdminJob(
      id: id,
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
      startPin: startPin,
      createdAt: createdAt,
    );
  }
}

class AdminUserAccount {
  final String id;
  final String fullName;
  final String phone;
  final String role;
  final String neighborhoodId;
  final String language;
  final DateTime createdAt;

  const AdminUserAccount({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.role,
    required this.neighborhoodId,
    required this.language,
    required this.createdAt,
  });
}

class AdminPassTx {
  final String id;
  final String workerId;
  final String workerName;
  final int amountPkr;
  final int daysGranted;
  final String provider;
  final String referenceCode;
  final String? proofUrl;
  final String status;
  final DateTime createdAt;

  const AdminPassTx({
    required this.id,
    required this.workerId,
    required this.workerName,
    required this.amountPkr,
    required this.daysGranted,
    required this.provider,
    required this.referenceCode,
    this.proofUrl,
    required this.status,
    required this.createdAt,
  });

  AdminPassTx copyWith({String? status}) {
    return AdminPassTx(
      id: id,
      workerId: workerId,
      workerName: workerName,
      amountPkr: amountPkr,
      daysGranted: daysGranted,
      provider: provider,
      referenceCode: referenceCode,
      proofUrl: proofUrl,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}

class AdminSupportTicket {
  final String id;
  final String reporterName;
  final String reporterRole;
  final String priority;
  final String category;
  final String subject;
  final String description;
  final String status;
  final String? adminNote;
  final DateTime createdAt;

  const AdminSupportTicket({
    required this.id,
    required this.reporterName,
    required this.reporterRole,
    required this.priority,
    required this.category,
    required this.subject,
    required this.description,
    required this.status,
    this.adminNote,
    required this.createdAt,
  });

  AdminSupportTicket copyWith({String? status, String? adminNote}) {
    return AdminSupportTicket(
      id: id,
      reporterName: reporterName,
      reporterRole: reporterRole,
      priority: priority,
      category: category,
      subject: subject,
      description: description,
      status: status ?? this.status,
      adminNote: adminNote ?? this.adminNote,
      createdAt: createdAt,
    );
  }
}

class AdminReview {
  final String id;
  final String workerId;
  final String customerName;
  final int rating;
  final String comment;
  final DateTime createdAt;

  const AdminReview({
    required this.id,
    required this.workerId,
    required this.customerName,
    required this.rating,
    required this.comment,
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
  final String targetLabel;
  final String detail;
  final DateTime createdAt;

  const AdminAuditItem({
    required this.id,
    required this.actorName,
    required this.action,
    required this.targetLabel,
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
