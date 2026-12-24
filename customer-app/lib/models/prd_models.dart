class PriceAgreementModel {
  final String id;
  final String jobId;
  final String technicianId;
  final int revisionNumber;
  final int laborPkr;
  final int materialsPkr;
  final int otherPkr;
  final int totalPkr;
  final String scope;
  final String? explanation;
  final String status; // pending | accepted | rejected | revised
  final DateTime createdAt;
  final DateTime? respondedAt;

  const PriceAgreementModel({
    required this.id,
    required this.jobId,
    required this.technicianId,
    required this.revisionNumber,
    required this.laborPkr,
    required this.materialsPkr,
    required this.otherPkr,
    required this.totalPkr,
    required this.scope,
    this.explanation,
    required this.status,
    required this.createdAt,
    this.respondedAt,
  });

  factory PriceAgreementModel.fromJson(Map<String, dynamic> j) =>
      PriceAgreementModel(
        id: (j['id'] ?? '').toString(),
        jobId: (j['job_id'] ?? '').toString(),
        technicianId: (j['technician_id'] ?? '').toString(),
        revisionNumber: (j['revision_number'] as num?)?.toInt() ?? 1,
        laborPkr: (j['labor_pkr'] as num?)?.toInt() ?? 0,
        materialsPkr: (j['materials_pkr'] as num?)?.toInt() ?? 0,
        otherPkr: (j['other_pkr'] as num?)?.toInt() ?? 0,
        totalPkr: (j['total_pkr'] as num?)?.toInt() ?? 0,
        scope: (j['scope'] ?? '').toString(),
        explanation: j['explanation']?.toString(),
        status: (j['status'] ?? 'pending').toString(),
        createdAt: DateTime.tryParse((j['created_at'] ?? '').toString()) ??
            DateTime.now(),
        respondedAt: j['responded_at'] == null
            ? null
            : DateTime.tryParse(j['responded_at'].toString()),
      );
}

class JobReceiptModel {
  final String id;
  final String jobId;
  final String receiptNumber;
  final String customerId;
  final String technicianId;
  final String category;
  final String originalProblem;
  final String workPerformed;
  final int laborTotalPkr;
  final int materialsTotalPkr;
  final int otherTotalPkr;
  final int totalPkr;
  final String paymentMethod; // always 'cash'
  final String receiptStatus; // generated | disputed | finalized
  final DateTime issuedAt;
  final DateTime? confirmedAt;

  const JobReceiptModel({
    required this.id,
    required this.jobId,
    required this.receiptNumber,
    required this.customerId,
    required this.technicianId,
    required this.category,
    required this.originalProblem,
    required this.workPerformed,
    required this.laborTotalPkr,
    required this.materialsTotalPkr,
    required this.otherTotalPkr,
    required this.totalPkr,
    required this.paymentMethod,
    required this.receiptStatus,
    required this.issuedAt,
    this.confirmedAt,
  });

  factory JobReceiptModel.fromJson(Map<String, dynamic> j) => JobReceiptModel(
        id: (j['id'] ?? '').toString(),
        jobId: (j['job_id'] ?? '').toString(),
        receiptNumber: (j['receipt_number'] ?? '').toString(),
        customerId: (j['customer_id'] ?? '').toString(),
        technicianId: (j['technician_id'] ?? '').toString(),
        category: (j['category'] ?? '').toString(),
        originalProblem: (j['original_problem'] ?? '').toString(),
        workPerformed: (j['work_performed'] ?? '').toString(),
        laborTotalPkr: (j['labor_total_pkr'] as num?)?.toInt() ?? 0,
        materialsTotalPkr: (j['materials_total_pkr'] as num?)?.toInt() ?? 0,
        otherTotalPkr: (j['other_total_pkr'] as num?)?.toInt() ?? 0,
        totalPkr: (j['total_pkr'] as num?)?.toInt() ?? 0,
        paymentMethod: (j['payment_method'] ?? 'cash').toString(),
        receiptStatus: (j['receipt_status'] ?? 'generated').toString(),
        issuedAt: DateTime.tryParse((j['issued_at'] ?? '').toString()) ??
            DateTime.now(),
        confirmedAt: j['confirmed_at'] == null
            ? null
            : DateTime.tryParse(j['confirmed_at'].toString()),
      );

  String toShareText() => [
        'UstadPlace Digital Receipt',
        'Receipt #: $receiptNumber',
        'Category: $category',
        'Problem: $originalProblem',
        'Work done: $workPerformed',
        'Labor: PKR $laborTotalPkr',
        'Materials: PKR $materialsTotalPkr',
        if (otherTotalPkr > 0) 'Other: PKR $otherTotalPkr',
        'Total: PKR $totalPkr',
        'Payment: Cash',
        'Status: ${receiptStatus.toUpperCase()}',
        'Issued: ${issuedAt.toLocal()}',
      ].join('\n');
}

class JobPaymentModel {
  final String id;
  final String jobId;
  final String? receiptId;
  final String method; // cash
  final int amountPkr;
  final String paymentStatus; // awaiting_payment | reported_paid | customer_confirmed | disputed

  const JobPaymentModel({
    required this.id,
    required this.jobId,
    this.receiptId,
    required this.method,
    required this.amountPkr,
    required this.paymentStatus,
  });

  factory JobPaymentModel.fromJson(Map<String, dynamic> j) => JobPaymentModel(
        id: (j['id'] ?? '').toString(),
        jobId: (j['job_id'] ?? '').toString(),
        receiptId: j['receipt_id']?.toString(),
        method: (j['method'] ?? 'cash').toString(),
        amountPkr: (j['amount_pkr'] as num?)?.toInt() ?? 0,
        paymentStatus: (j['payment_status'] ?? 'awaiting_payment').toString(),
      );

  String get readableLabel {
    switch (paymentStatus) {
      case 'reported_paid':
        return 'Reported paid (cash)';
      case 'customer_confirmed':
        return 'Cash confirmed';
      case 'disputed':
        return 'Payment disputed';
      default:
        return 'Awaiting cash';
    }
  }
}

class InterestedTechModel {
  final String technicianId;
  final String name;
  final String trade;
  final double rating;
  final int completedJobs;
  final DateTime respondedAt;

  const InterestedTechModel({
    required this.technicianId,
    required this.name,
    required this.trade,
    required this.rating,
    required this.completedJobs,
    required this.respondedAt,
  });
}
