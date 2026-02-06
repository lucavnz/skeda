import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/theme.dart';
import '../../services/auth_service.dart';
import '../../services/fidelity_service.dart';
import '../../services/store_service.dart';
import '../../widgets/fidelity_card_widget.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/progressive_refresh_indicator.dart';
import 'add_card_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cardsAsync = ref.watch(myCardsProvider);
    final myStoreAsync = ref.watch(myStoreProvider);
    final profileAsync = ref.watch(profileProvider);

    return Scaffold(
      body: ProgressiveRefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myCardsProvider);
          ref.invalidate(myStoreProvider);
          ref.invalidate(profileProvider);
          await Future.wait([
            ref.refresh(myCardsProvider.future),
            ref.refresh(myStoreProvider.future),
            ref.refresh(profileProvider.future),
          ]);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverSafeArea(
              bottom: false,
              sliver: SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 35, 24, 24),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ciao${profileAsync.whenOrNull(data: (p) => p?.fullName != null ? ', ${p!.fullName!.split(' ').first}' : '') ?? ''}  👋',
                            style: Theme.of(context).textTheme.displayMedium
                                ?.copyWith(letterSpacing: 0.2),
                          ),
                          Text(
                            'Le tue carte fedeltà',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () => context.push('/profile'),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppTheme.glassBg,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.person_outline_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Merchant section
            myStoreAsync.when(
              loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
              error: (_, __) =>
                  const SliverToBoxAdapter(child: SizedBox.shrink()),
              data: (store) => store != null
                  ? SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverToBoxAdapter(
                        child: GlassCard(
                          onTap: () => context.push('/merchant'),
                          backgroundColor: AppTheme.accent.withValues(
                            alpha: 0.15,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: AppTheme.accent.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.store_rounded,
                                  color: AppTheme.accent,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      store.name,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleLarge,
                                    ),
                                    Text(
                                      'Gestisci la tua attività',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 18,
                                color: AppTheme.textTertiary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : const SliverToBoxAdapter(child: SizedBox.shrink()),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 8)),

            // Cards
            cardsAsync.when(
              loading: () => const SliverToBoxAdapter(
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) =>
                  SliverToBoxAdapter(child: Center(child: Text('Errore: $e'))),
              data: (cards) => cards.isEmpty
                  ? SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildEmptyState(context),
                    )
                  : SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverList.separated(
                        itemCount: cards.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 28),
                        itemBuilder: (context, index) {
                          final card = cards[index];
                          return FidelityCardWidget(
                            member: card,
                            onTap: () => context.push('/card/${card.id}'),
                          );
                        },
                      ),
                    ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
      floatingActionButton: GestureDetector(
        onTap: () async {
          HapticFeedback.mediumImpact();
          final added = await showAddCardSheet(context);
          if (added == true) {
            ref.invalidate(myCardsProvider);
          }
        },
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppTheme.glassBg,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
        ),
      ),
      floatingActionButtonLocation: const _CustomBoxFabLocation(),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(48),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.credit_card_off_rounded,
            size: 80,
            color: AppTheme.textTertiary,
          ),
          const SizedBox(height: 24),
          Text(
            'Nessuna carta fedeltà',
            style: Theme.of(context).textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Aggiungi la tua prima carta inserendo il codice del negozio',
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _CustomBoxFabLocation extends FloatingActionButtonLocation {
  const _CustomBoxFabLocation();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final double x =
        (scaffoldGeometry.scaffoldSize.width -
            scaffoldGeometry.floatingActionButtonSize.width) /
        2;
    final double y =
        scaffoldGeometry.scaffoldSize.height -
        scaffoldGeometry.floatingActionButtonSize.height -
        32 - // Slightly lower than default centerFloat (16)
        scaffoldGeometry.minInsets.bottom;
    return Offset(x, y);
  }
}
