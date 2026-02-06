import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:barcode_widget/barcode_widget.dart' as barcode_lib;
import '../../config/theme.dart';
import '../../models/fidelity_member.dart';
import '../../services/fidelity_service.dart';
import '../../services/store_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/progressive_refresh_indicator.dart';
import '../../widgets/skeleton.dart';

final selectedCardProvider = FutureProvider.family<FidelityMember?, String>((
  ref,
  cardId,
) async {
  final cards = await ref.watch(myCardsProvider.future);
  return cards.cast<FidelityMember?>().firstWhere(
    (c) => c?.id == cardId,
    orElse: () => null,
  );
});

class CardDetailScreen extends ConsumerStatefulWidget {
  final String cardId;
  const CardDetailScreen({super.key, required this.cardId});

  @override
  ConsumerState<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends ConsumerState<CardDetailScreen> {
  FidelityMember? _cachedCard;

  @override
  Widget build(BuildContext context) {
    // Watch the provider
    final cardAsync = ref.watch(selectedCardProvider(widget.cardId));

    // Update cache if we have a valid value (even if loading)
    // This ensures that when the provider refreshes, we keep showing the old data
    if (cardAsync.value != null) {
      _cachedCard = cardAsync.value;
    }

    // Use cached data as primary source to prevent UI flicker/skeleton on refresh
    final card = _cachedCard;

    // Show skeletons only on initial load (no data at all)
    final isInitialLoading = card == null && cardAsync.isLoading;

    // If we have an error and no data
    if (cardAsync.hasError && card == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Errore')),
        body: Center(child: Text('Errore: ${cardAsync.error}')),
      );
    }

    if (isInitialLoading) {
      return const _SkeletonScreen();
    }

    if (card == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Carta non trovata')),
      );
    }

    // We have data! Show it.
    final store = card.store!;
    final promotionsAsync = ref.watch(storePromotionsProvider(store.id));

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: ProgressiveRefreshIndicator(
        onRefresh: () async {
          // Invalidate and wait for refresh
          // While waiting, _cachedCard keeps the UI populated
          ref.invalidate(myCardsProvider);
          final _ = await ref.refresh(myCardsProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverAppBar(
              expandedHeight: 120,
              backgroundColor: AppTheme.background,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              pinned: true,
              stretch: true, // Cool effect on pull down
              leading: IconButton(
                onPressed: () => context.pop(),
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.glassBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_back_rounded),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  store.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                centerTitle: true,
                stretchModes: const [
                  StretchMode.zoomBackground,
                  StretchMode.blurBackground,
                ],
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.all(24),
              sliver: SliverList.list(
                children: [
                  // Points display
                  // Points display
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.only(
                      top: 32,
                      bottom: 40,
                      left: 24,
                      right: 24,
                    ),
                    decoration: BoxDecoration(
                      color: store.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(32),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${card.pointsBalance}',
                          style: GoogleFonts.outfit(
                            fontSize: 80,
                            height: 1,
                            fontWeight: FontWeight.w600,
                            color: store.color,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'PUNTI SUL SALDO',
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: store.color.withValues(alpha: 0.8),
                                letterSpacing: 2,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Barcode
                  GlassCard(
                    child: Column(
                      children: [
                        Text(
                          'Mostra al cassa',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: barcode_lib.BarcodeWidget(
                            barcode: barcode_lib.Barcode.code128(),
                            data: card.barcodeString,
                            width: double.infinity,
                            height: 100,
                            drawText: true,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Store info
                  if (store.category != null) ...[
                    Text(
                      'Informazioni',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 16),
                    GlassCard(
                      child: Column(
                        children: [
                          _buildInfoRow(
                            context,
                            Icons.category_rounded,
                            'Categoria',
                            store.category!,
                          ),
                          const Divider(color: AppTheme.glassBorder),
                          _buildInfoRow(
                            context,
                            Icons.star_rate_rounded,
                            'Punti per €',
                            '${store.pointsPerEuro.toStringAsFixed(1)} pt/€',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],

                  // Promotions
                  Text(
                    'Promozioni',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 16),

                  promotionsAsync.when(
                    loading: () => const Column(
                      children: [
                        Skeleton(height: 80, width: double.infinity),
                        SizedBox(height: 12),
                        Skeleton(height: 80, width: double.infinity),
                      ],
                    ),
                    error: (e, _) => Text('Errore promozioni: $e'),
                    data: (promotions) => promotions.isEmpty
                        ? GlassCard(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.local_offer_outlined,
                                  size: 48,
                                  color: AppTheme.textTertiary,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Nessuna promozione attiva',
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                              ],
                            ),
                          )
                        : Column(
                            children: promotions
                                .map(
                                  (promo) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: GlassCard(
                                      backgroundColor: AppTheme.accentSecondary
                                          .withValues(alpha: 0.1),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 50,
                                            height: 50,
                                            decoration: BoxDecoration(
                                              color: AppTheme.accentSecondary
                                                  .withValues(alpha: 0.2),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Icon(
                                              Icons.card_giftcard_rounded,
                                              color: AppTheme.accentSecondary,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  promo.title,
                                                  style: Theme.of(
                                                    context,
                                                  ).textTheme.titleMedium,
                                                ),
                                                if (promo.description != null)
                                                  Text(
                                                    promo.description!,
                                                    style: Theme.of(
                                                      context,
                                                    ).textTheme.bodyMedium,
                                                  ),
                                              ],
                                            ),
                                          ),
                                          if (promo.pointsRequired != null)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 6,
                                                  ),
                                              decoration: BoxDecoration(
                                                color:
                                                    card.pointsBalance >=
                                                        promo.pointsRequired!
                                                    ? AppTheme.success
                                                          .withValues(
                                                            alpha: 0.2,
                                                          )
                                                    : AppTheme.glassBg,
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                '${promo.pointsRequired} pt',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  color:
                                                      card.pointsBalance >=
                                                          promo.pointsRequired!
                                                      ? AppTheme.success
                                                      : AppTheme.textSecondary,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.textTertiary, size: 22),
          const SizedBox(width: 12),
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const Spacer(),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _SkeletonScreen extends StatelessWidget {
  const _SkeletonScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        physics: const NeverScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 120,
            pinned: true,
            leading: IconButton(
              onPressed: () => context.pop(),
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.glassBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back_rounded),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              title: const Skeleton(width: 150, height: 20),
              centerTitle: true,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(24),
            sliver: SliverList.list(
              children: const [
                Skeleton(height: 180, width: double.infinity), // Points
                SizedBox(height: 24),
                Skeleton(height: 200, width: double.infinity), // Barcode
                SizedBox(height: 32),
                Skeleton(height: 150, width: double.infinity), // Info
              ],
            ),
          ),
        ],
      ),
    );
  }
}
