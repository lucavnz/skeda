import 'dart:io';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/store.dart';
import '../models/promotion.dart';
import 'auth_service.dart';

final storeServiceProvider = Provider((ref) => StoreService());

final myStoreProvider = FutureProvider<Store?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;

  final response = await SupabaseConfig.client
      .from('stores')
      .select()
      .eq('owner_id', user.id)
      .maybeSingle();

  if (response == null) return null;
  return Store.fromJson(response);
});

final storePromotionsProvider = FutureProvider.family<List<Promotion>, String>((
  ref,
  storeId,
) async {
  final response = await SupabaseConfig.client
      .from('store_promotions')
      .select()
      .eq('store_id', storeId)
      .eq('is_active', true)
      .order('created_at', ascending: false);

  return (response as List).map((e) => Promotion.fromJson(e)).toList();
});

class StoreService {
  final _client = SupabaseConfig.client;

  String _generateStoreCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return List.generate(6, (_) => chars[random.nextInt(chars.length)]).join();
  }

  /// Upload a logo image and return the public URL
  Future<String> uploadLogo(File imageFile) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final fileExt = imageFile.path.split('.').last;
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
    final filePath = '${user.id}/$fileName';

    await _client.storage
        .from('store-logos')
        .upload(
          filePath,
          imageFile,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
        );

    final publicUrl = _client.storage
        .from('store-logos')
        .getPublicUrl(filePath);
    return publicUrl;
  }

  /// Upload a cover image and return the public URL
  Future<String> uploadCover(File imageFile) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final fileExt = imageFile.path.split('.').last;
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
    final filePath = '${user.id}/$fileName';

    await _client.storage
        .from('store-covers')
        .upload(
          filePath,
          imageFile,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
        );

    final publicUrl = _client.storage
        .from('store-covers')
        .getPublicUrl(filePath);
    return publicUrl;
  }

  Future<Store> createStore({
    required String name,
    String? category,
    String? logoUrl,
    String? primaryColor,
    double pointsPerEuro = 1.0,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    String storeCode = _generateStoreCode();
    int attempts = 0;

    while (attempts < 10) {
      final existing = await _client
          .from('stores')
          .select('id')
          .eq('store_code', storeCode)
          .maybeSingle();

      if (existing == null) break;
      storeCode = _generateStoreCode();
      attempts++;
    }

    final response = await _client
        .from('stores')
        .insert({
          'owner_id': user.id,
          'name': name,
          'category': category,
          'logo_url': logoUrl,
          'store_code': storeCode,
          'primary_color': primaryColor ?? '#8B5CF6',
          'points_per_euro': pointsPerEuro,
        })
        .select()
        .single();

    return Store.fromJson(response);
  }

  Future<Store?> findStoreByCode(String code) async {
    final response = await _client
        .from('stores')
        .select()
        .eq('store_code', code.toUpperCase())
        .maybeSingle();

    if (response == null) return null;
    return Store.fromJson(response);
  }

  Future<void> updateStore({
    required String storeId,
    String? name,
    String? category,
    String? logoUrl,
    String? coverUrl,
    String? primaryColor,
    double? pointsPerEuro,
  }) async {
    await _client
        .from('stores')
        .update({
          if (name != null) 'name': name,
          if (category != null) 'category': category,
          if (logoUrl != null) 'logo_url': logoUrl,
          if (coverUrl != null) 'cover_url': coverUrl,
          if (primaryColor != null) 'primary_color': primaryColor,
          if (pointsPerEuro != null) 'points_per_euro': pointsPerEuro,
        })
        .eq('id', storeId);
  }

  // Promotions
  Future<Promotion> createPromotion({
    required String storeId,
    required String title,
    String? description,
    int? pointsRequired,
  }) async {
    final response = await _client
        .from('store_promotions')
        .insert({
          'store_id': storeId,
          'title': title,
          'description': description,
          'points_required': pointsRequired,
        })
        .select()
        .single();

    return Promotion.fromJson(response);
  }

  Future<void> deletePromotion(String promotionId) async {
    await _client.from('store_promotions').delete().eq('id', promotionId);
  }

  Future<void> togglePromotion(String promotionId, bool isActive) async {
    await _client
        .from('store_promotions')
        .update({'is_active': isActive})
        .eq('id', promotionId);
  }
}
