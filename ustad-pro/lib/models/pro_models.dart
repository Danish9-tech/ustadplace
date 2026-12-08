import 'dart:math' as math;

class ProWorkerProfile {
  final String id;
  final String fullName;
  final String fullNameUr;
  final String phone;
  final String trade;
  final int experienceYears;
  final String kycStatus;
  final bool isOnline;
  final bool isBusy;
  final bool isSuspended;
  final double rating;
  final int reviewCount;
  final int completedJobs;
  final int startingRatePkr;
  final String neighborhoodId;
  final double lat;
  final double lng;
  final DateTime passExpiresAt;
  final String bioEn;

  const ProWorkerProfile({
    required this.id,
    required this.fullName,
    required this.fullNameUr,
    required this.phone,
    required this.trade,
    required this.experienceYears,
    required this.kycStatus,
    required this.isOnline,
    required this.isBusy,
    required this.isSuspended,
    required this.rating,
    required this.reviewCount,
    required this.completedJobs,
    required this.startingRatePkr,
    required this.neighborhoodId,
    required this.lat,
    required this.lng,
    required this.passExpiresAt,
    required this.bioEn,
  });

  int get passDaysLeft {
    final diff = passExpiresAt.difference(DateTime.now()).inHours;
    if (diff <= 0) return 0;
    return (diff / 24).ceil();
  }

  factory ProWorkerProfile.fromJson(Map<String, dynamic> json) {
    return ProWorkerProfile(
      id: json['id'].toString(),
      fullName: (json['full_name'] ?? 'Ustad').toString(),
      fullNameUr: (json['full_name_ur'] ?? json['full_name'] ?? 'استاد')
          .toString(),
      phone: (json['phone'] ?? '').toString(),
      trade: (json['trade'] ?? 'plumber').toString(),
      experienceYears: (json['experience_years'] as num?)?.toInt() ?? 1,
      kycStatus: (json['kyc_status'] ?? 'pending').toString(),
      isOnline: json['is_online'] == true,
      isBusy: json['is_busy'] == true,
      isSuspended: json['is_suspended'] == true,
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      reviewCount: (json['review_count'] as num?)?.toInt() ?? 0,
      completedJobs: (json['completed_jobs'] as num?)?.toInt() ?? 0,
      startingRatePkr: (json['starting_rate_pkr'] as num?)?.toInt() ?? 700,
      neighborhoodId: (json['neighborhood_id'] ?? 'johar-7').toString(),
      lat: (json['lat'] as num?)?.toDouble() ?? 24.9180,
      lng: (json['lng'] as num?)?.toDouble() ?? 67.1245,
      passExpiresAt: DateTime.tryParse((json['pass_expires_at'] ?? '').toString()) ??
          DateTime.now().add(const Duration(days: 30)),
      bioEn: (json['bio_en'] ?? 'Verified Technician').toString(),
    );
  }
}

class ProJobItem {
  final String id;
  final String customerName;
  final String customerPhone;
  final String trade;
  final String titleEn;
  final String titleUr;
  final String description;
  final String neighborhoodId;
  final String addressNote;
  final double lat;
  final double lng;
  final int? offerPricePkr;
  final String status;
  final String? assignedWorkerId;
  final String? directWorkerId;
  final DateTime? pinVerifiedAt;
  final DateTime createdAt;

  const ProJobItem({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.trade,
    required this.titleEn,
    required this.titleUr,
    required this.description,
    required this.neighborhoodId,
    required this.addressNote,
    required this.lat,
    required this.lng,
    required this.offerPricePkr,
    required this.status,
    this.assignedWorkerId,
    this.directWorkerId,
    this.pinVerifiedAt,
    required this.createdAt,
  });

  factory ProJobItem.fromJson(Map<String, dynamic> json) {
    return ProJobItem(
      id: json['id'].toString(),
      customerName: (json['customer_name'] ?? 'Homeowner').toString(),
      customerPhone: (json['customer_phone'] ?? '').toString(),
      trade: (json['trade'] ?? 'plumber').toString(),
      titleEn: (json['title_en'] ?? 'Repair Request').toString(),
      titleUr: (json['title_ur'] ?? 'مرمت کا کام').toString(),
      description: (json['description'] ?? '').toString(),
      neighborhoodId: (json['neighborhood_id'] ?? 'johar-7').toString(),
      addressNote: (json['address_note'] ?? 'Near main road').toString(),
      lat: (json['lat'] as num?)?.toDouble() ?? 24.9180,
      lng: (json['lng'] as num?)?.toDouble() ?? 67.1245,
      offerPricePkr: (json['offer_price_pkr'] as num?)?.toInt(),
      status: (json['status'] ?? 'open').toString(),
      assignedWorkerId: json['assigned_worker_id']?.toString(),
      directWorkerId: json['direct_worker_id']?.toString(),
      pinVerifiedAt: DateTime.tryParse((json['pin_verified_at'] ?? '').toString()),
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
