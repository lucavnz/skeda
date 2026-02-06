import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/supabase_config.dart';
import '../models/fidelity_member.dart';
import '../models/profile.dart';
import 'auth_service.dart';

final fidelityServiceProvider = Provider((ref) => FidelityService());

final myCardsProvider = FutureProvider<List<FidelityMember>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];

  final data = await SupabaseConfig.client
      .from('fidelity_members')
      .select()
      .eq('user_id', user.id);

  final List<FidelityMember> members = [];
  for (final item in data) {
    final storeResponse = await SupabaseConfig.client
        .from('stores')
        .select()
        .eq('id', item['store_id'])
        .maybeSingle();

    // Skip if store doesn't exist anymore
    if (storeResponse == null) continue;

    members.add(FidelityMember.fromJson({...item, 'stores': storeResponse}));
  }
  return members;
});

final storeMembersProvider =
    FutureProvider.family<List<MemberWithProfile>, String>((
      ref,
      storeId,
    ) async {
      // First get all members for this store
      final membersData = await SupabaseConfig.client
          .from('fidelity_members')
          .select()
          .eq('store_id', storeId);

      final List<MemberWithProfile> members = [];

      // Then fetch each profile separately
      for (final item in membersData) {
        final userId = item['user_id'] as String;

        final profileResponse = await SupabaseConfig.client
            .from('profiles')
            .select()
            .eq('id', userId)
            .maybeSingle();

        if (profileResponse == null) continue;

        members.add(
          MemberWithProfile(
            member: FidelityMember.fromJson(item),
            profile: Profile.fromJson(profileResponse),
          ),
        );
      }
      return members;
    });

class MemberWithProfile {
  final FidelityMember member;
  final Profile profile;

  MemberWithProfile({required this.member, required this.profile});
}

class FidelityService {
  final _client = SupabaseConfig.client;

  String _generateBarcodeString() {
    final random = Random();
    return List.generate(12, (_) => random.nextInt(10).toString()).join();
  }

  Future<FidelityMember> joinStore(String storeId) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    // Check if already a member
    final existing = await _client
        .from('fidelity_members')
        .select()
        .eq('user_id', user.id)
        .eq('store_id', storeId)
        .maybeSingle();

    if (existing != null) {
      throw Exception('Sei già membro di questa attività');
    }

    final barcodeString = _generateBarcodeString();

    final response = await _client
        .from('fidelity_members')
        .insert({
          'user_id': user.id,
          'store_id': storeId,
          'barcode_string': barcodeString,
          'points_balance': 0,
        })
        .select()
        .single();

    return FidelityMember.fromJson(response);
  }

  Future<FidelityMember?> findMemberByBarcode(String barcode) async {
    final response = await _client
        .from('fidelity_members')
        .select('*, stores(*)')
        .eq('barcode_string', barcode)
        .maybeSingle();

    if (response == null) return null;
    return FidelityMember.fromJson(response);
  }

  Future<void> updatePoints({
    required String memberId,
    required int delta,
    String? promotionName,
  }) async {
    // Get current balance and store_id
    final current = await _client
        .from('fidelity_members')
        .select('points_balance, store_id')
        .eq('id', memberId)
        .single();

    final newBalance = (current['points_balance'] as int) + delta;
    if (newBalance < 0) throw Exception('Punti insufficienti');

    // Perform database operations
    await _client
        .from('fidelity_members')
        .update({'points_balance': newBalance})
        .eq('id', memberId);

    // Record transaction
    await _client.from('transactions').insert({
      'store_id': current['store_id'],
      'fidelity_member_id': memberId,
      'points_delta': delta,
      'promotion_name': promotionName,
    });
  }

  Future<void> setPoints({
    required String memberId,
    required int points,
  }) async {
    if (points < 0) throw Exception('I punti non possono essere negativi');

    await _client
        .from('fidelity_members')
        .update({'points_balance': points})
        .eq('id', memberId);
  }
}
