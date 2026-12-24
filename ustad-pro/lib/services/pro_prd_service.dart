import 'package:supabase_flutter/supabase_flutter.dart';

class ProPrdResult<T> {
  final bool ok;
  final T? data;
  final String? error;

  const ProPrdResult.success([this.data])
      : ok = true,
        error = null;

  const ProPrdResult.failure(this.error)
      : ok = false,
        data = null;
}

class ProPrdService {
  ProPrdService._();
  static final ProPrdService instance = ProPrdService._();

  SupabaseClient get _client => Supabase.instance.client;

  Future<ProPrdResult<Map<String, dynamic>>> respondToRequest({
    required String jobId,
    required bool accept,
  }) async {
    try {
      final res = await _client.rpc(
        'respond_to_request',
        params: {
          'p_job_id': jobId,
          'p_response': accept ? 'accepted' : 'declined',
        },
      );
      return ProPrdResult.success(
        res is Map ? Map<String, dynamic>.from(res) : null,
      );
    } on PostgrestException catch (e) {
      return ProPrdResult.failure(e.message);
    } catch (_) {
      return const ProPrdResult.failure('Could not respond to request.');
    }
  }

  Future<ProPrdResult<Map<String, dynamic>>> advanceVisitStatus({
    required String jobId,
    required String nextStatus,
    String? note,
  }) async {
    try {
      final res = await _client.rpc(
        'advance_job_visit_status',
        params: {
          'p_job_id': jobId,
          'p_next_status': nextStatus,
          if (note != null) 'p_note': note,
        },
      );
      return ProPrdResult.success(
        res is Map ? Map<String, dynamic>.from(res) : null,
      );
    } on PostgrestException catch (e) {
      return ProPrdResult.failure(e.message);
    } catch (_) {
      return const ProPrdResult.failure('Could not update job status.');
    }
  }

  Future<ProPrdResult<Map<String, dynamic>>> sendPriceAgreement({
    required String jobId,
    required int laborPkr,
    required int materialsPkr,
    required int otherPkr,
    required String scope,
    String? explanation,
  }) async {
    try {
      final res = await _client.rpc(
        'send_price_agreement',
        params: {
          'p_job_id': jobId,
          'p_labor_pkr': laborPkr,
          'p_materials_pkr': materialsPkr,
          'p_other_pkr': otherPkr,
          'p_scope': scope.trim(),
          if (explanation != null && explanation.trim().isNotEmpty)
            'p_explanation': explanation.trim(),
        },
      );
      return ProPrdResult.success(
        res is Map ? Map<String, dynamic>.from(res) : null,
      );
    } on PostgrestException catch (e) {
      return ProPrdResult.failure(e.message);
    } catch (_) {
      return const ProPrdResult.failure('Could not send price agreement.');
    }
  }

  Future<Map<String, dynamic>?> fetchAcceptedAgreement(String jobId) async {
    try {
      final row = await _client
          .from('price_agreements')
          .select()
          .eq('job_id', jobId)
          .eq('status', 'accepted')
          .maybeSingle();
      if (row == null) return null;
      return Map<String, dynamic>.from(row);
    } catch (_) {
      return null;
    }
  }

  Future<ProPrdResult<Map<String, dynamic>>> submitFinalBillAndReceipt({
    required String jobId,
    required List<Map<String, dynamic>> workItems,
    required List<Map<String, dynamic>> charges,
    required String workPerformed,
    required bool cashReportedPaid,
  }) async {
    try {
      final res = await _client.rpc(
        'submit_final_bill_and_generate_receipt',
        params: {
          'p_job_id': jobId,
          'p_work_items': workItems,
          'p_charges': charges,
          'p_work_performed': workPerformed.trim(),
          'p_cash_reported_paid': cashReportedPaid,
        },
      );
      return ProPrdResult.success(
        res is Map ? Map<String, dynamic>.from(res) : null,
      );
    } on PostgrestException catch (e) {
      return ProPrdResult.failure(e.message);
    } catch (_) {
      return const ProPrdResult.failure('Could not submit final bill.');
    }
  }
}
