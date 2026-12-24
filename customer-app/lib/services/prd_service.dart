import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/prd_models.dart';

class PrdResult<T> {
  final bool ok;
  final T? data;
  final String? error;

  const PrdResult.success([this.data])
      : ok = true,
        error = null;

  const PrdResult.failure(this.error)
      : ok = false,
        data = null;
}

class CustomerPrdService {
  CustomerPrdService._();
  static final CustomerPrdService instance = CustomerPrdService._();

  SupabaseClient get _client => Supabase.instance.client;

  Future<List<InterestedTechModel>> fetchInterestedTechnicians(
    String jobId,
  ) async {
    try {
      final rows = await _client
          .from('technician_responses')
          .select('technician_id, response, created_at')
          .eq('job_id', jobId)
          .eq('response', 'accepted')
          .order('created_at', ascending: true);

      final out = <InterestedTechModel>[];
      for (final raw in (rows as List)) {
        final r = Map<String, dynamic>.from(raw as Map);
        final techId = (r['technician_id'] ?? '').toString();
        if (techId.isEmpty) continue;

        final profile = await _client
            .from('profiles')
            .select('full_name')
            .eq('id', techId)
            .maybeSingle();
        final wp = await _client
            .from('worker_profiles')
            .select('trade, rating, completed_jobs')
            .eq('id', techId)
            .maybeSingle();

        out.add(
          InterestedTechModel(
            technicianId: techId,
            name: (profile?['full_name'] ?? 'Verified Ustad').toString(),
            trade: (wp?['trade'] ?? 'technician').toString(),
            rating: (wp?['rating'] as num?)?.toDouble() ?? 5.0,
            completedJobs: (wp?['completed_jobs'] as num?)?.toInt() ?? 0,
            respondedAt:
                DateTime.tryParse((r['created_at'] ?? '').toString()) ??
                    DateTime.now(),
          ),
        );
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<PrdResult<Map<String, dynamic>>> selectTechnicianForJob({
    required String jobId,
    required String technicianId,
  }) async {
    try {
      final res = await _client.rpc(
        'select_technician_for_job',
        params: {'p_job_id': jobId, 'p_technician_id': technicianId},
      );
      return PrdResult.success(
        res is Map ? Map<String, dynamic>.from(res) : null,
      );
    } on PostgrestException catch (e) {
      return PrdResult.failure(e.message);
    } catch (_) {
      return const PrdResult.failure('Could not select technician right now.');
    }
  }

  Future<List<PriceAgreementModel>> fetchPriceAgreements(String jobId) async {
    try {
      final rows = await _client
          .from('price_agreements')
          .select()
          .eq('job_id', jobId)
          .order('revision_number', ascending: false);
      return (rows as List)
          .map((e) => PriceAgreementModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<PrdResult<Map<String, dynamic>>> respondToPriceAgreement({
    required String agreementId,
    required bool accept,
  }) async {
    try {
      final res = await _client.rpc(
        'respond_to_price_agreement',
        params: {
          'p_agreement_id': agreementId,
          'p_decision': accept ? 'accepted' : 'rejected',
        },
      );
      return PrdResult.success(
        res is Map ? Map<String, dynamic>.from(res) : null,
      );
    } on PostgrestException catch (e) {
      return PrdResult.failure(e.message);
    } catch (_) {
      return const PrdResult.failure('Could not update agreement right now.');
    }
  }

  Future<JobReceiptModel?> fetchReceiptForJob(String jobId) async {
    try {
      final row = await _client
          .from('receipts')
          .select()
          .eq('job_id', jobId)
          .maybeSingle();
      if (row == null) return null;
      return JobReceiptModel.fromJson(Map<String, dynamic>.from(row));
    } catch (_) {
      return null;
    }
  }

  Future<JobPaymentModel?> fetchPaymentForJob(String jobId) async {
    try {
      final row = await _client
          .from('payments')
          .select()
          .eq('job_id', jobId)
          .maybeSingle();
      if (row == null) return null;
      return JobPaymentModel.fromJson(Map<String, dynamic>.from(row));
    } catch (_) {
      return null;
    }
  }

  Future<List<JobReceiptModel>> fetchMyReceipts() async {
    try {
      final uid = _client.auth.currentUser?.id;
      if (uid == null) return const [];
      final rows = await _client
          .from('receipts')
          .select()
          .eq('customer_id', uid)
          .order('issued_at', ascending: false);
      return (rows as List)
          .map((e) => JobReceiptModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<PrdResult<Map<String, dynamic>>> confirmJobCompletion({
    required String jobId,
    required bool confirmCashPaid,
  }) async {
    try {
      final res = await _client.rpc(
        'confirm_job_completion',
        params: {
          'p_job_id': jobId,
          'p_confirm_cash_paid': confirmCashPaid,
        },
      );
      return PrdResult.success(
        res is Map ? Map<String, dynamic>.from(res) : null,
      );
    } on PostgrestException catch (e) {
      return PrdResult.failure(e.message);
    } catch (_) {
      return const PrdResult.failure('Could not confirm completion.');
    }
  }

  Future<PrdResult<Map<String, dynamic>>> reportJobProblem({
    required String jobId,
    required String description,
    required bool paymentDispute,
  }) async {
    try {
      final res = await _client.rpc(
        'report_job_problem',
        params: {
          'p_job_id': jobId,
          'p_description': description.trim(),
          'p_payment_dispute': paymentDispute,
        },
      );
      return PrdResult.success(
        res is Map ? Map<String, dynamic>.from(res) : null,
      );
    } on PostgrestException catch (e) {
      return PrdResult.failure(e.message);
    } catch (_) {
      return const PrdResult.failure('Could not submit report.');
    }
  }
}
