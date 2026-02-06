import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/supabase_config.dart';
import '../../config/theme.dart';
import '../../services/store_service.dart';
import '../../services/fidelity_service.dart';
import '../../widgets/glass_card.dart';

import 'points_adjustment_sheets.dart';

class CustomersScreen extends ConsumerWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeAsync = ref.watch(myStoreProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Clienti iscritti'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: storeAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Errore: $e')),
        data: (store) {
          if (store == null) {
            return const Center(child: Text('Nessuna attività'));
          }

          final membersAsync = ref.watch(storeMembersProvider(store.id));

          return membersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Errore: $e')),
            data: (members) {
              if (members.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.people_outline_rounded,
                        size: 80,
                        color: AppTheme.textTertiary,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Nessun cliente iscritto',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Condividi il codice ${store.storeCode}',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(24),
                itemCount: members.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final member = members[index];
                  return _CustomerCard(
                    member: member,
                    onTap: () => _showMemberDialog(context, ref, member),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  void _showMemberDialog(
    BuildContext context,
    WidgetRef ref,
    MemberWithProfile member,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      // barrierColor: Colors.transparent, // Removed to restore dark overlay
      builder: (context) => _MemberDetailsSheet(member: member),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  final MemberWithProfile member;
  final VoidCallback onTap;

  const _CustomerCard({required this.member, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.profile.fullName ?? 'Cliente',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (member.profile.email != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    member.profile.email!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.arrow_forward_ios_rounded,
            size: 16,
            color: AppTheme.textTertiary,
          ),
        ],
      ),
    );
  }
}

class _MemberDetailsSheet extends ConsumerStatefulWidget {
  final MemberWithProfile member;

  const _MemberDetailsSheet({required this.member});

  @override
  ConsumerState<_MemberDetailsSheet> createState() =>
      _MemberDetailsSheetState();
}

class _MemberDetailsSheetState extends ConsumerState<_MemberDetailsSheet> {
  final _supabase = SupabaseConfig.client;
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  // Dual-controller pattern for proper scroll behavior
  ScrollController _contentScrollController = ScrollController();
  bool _gestureStartedAtTop = true;

  List<Map<String, dynamic>> _transactions = [];
  bool _isLoadingHistory = true;

  @override
  void initState() {
    super.initState();
    _fetchTransactions();
    // No need to listen manually if we use AnimatedBuilder or just rebuild on drag?
    // Actually AnimatedBuilder is best.
  }

  @override
  void dispose() {
    _sheetController.dispose();
    _contentScrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchTransactions() async {
    try {
      final data = await _supabase
          .from('transactions')
          .select()
          .eq('fidelity_member_id', widget.member.member.id)
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _transactions = List<Map<String, dynamic>>.from(data);
          _isLoadingHistory = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingHistory = false);
      }
    }
  }

  void _toggleHistory() {
    // If size is small (near min), animate to max
    // If size is large (near max), animate to min
    final screenHeight = MediaQuery.of(context).size.height;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final compactHeight = 260.0 + bottomPadding;
    final compactRatio = (compactHeight / screenHeight).clamp(0.2, 0.9);

    final currentSize = _sheetController.size;
    final target = currentSize > (compactRatio + 0.1) ? compactRatio : 0.92;
    _sheetController.animateTo(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _refresh() {
    ref.invalidate(storeMembersProvider(widget.member.member.storeId));
    _fetchTransactions();
  }

  void _showAddPointsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => AddPointsSheet(
        member: widget.member,
        euroConversionRate: widget.member.member.store?.pointsPerEuro ?? 1.0,
        onComplete: (points) {
          _refresh();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('+$points punti aggiunti!'),
                backgroundColor: AppTheme.success,
              ),
            );
          }
        },
      ),
    );
  }

  void _showRemovePointsSheet() {
    final promotionsAsync = ref.read(
      storePromotionsProvider(widget.member.member.storeId),
    );

    promotionsAsync.whenData((promotions) {
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppTheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (context) => RemovePointsSheet(
          member: widget.member,
          promotions: promotions,
          onComplete: (pointsRemoved) {
            _refresh();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('$pointsRemoved punti rimossi!'),
                  backgroundColor: AppTheme.success,
                ),
              );
            }
          },
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    // Estimate compact height (fixed value + safe area)
    final screenHeight = MediaQuery.of(context).size.height;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final compactHeight = 270.0 + bottomPadding;
    final compactRatio = (compactHeight / screenHeight).clamp(0.2, 0.9);
    final minChildSize = 0.0; // Allow closing by dragging down
    final maxChildSize = 0.92; // Almost full screen

    return DraggableScrollableSheet(
      controller: _sheetController,
      initialChildSize: compactRatio,
      minChildSize: minChildSize,
      maxChildSize: maxChildSize,
      snap: true,
      snapSizes: [compactRatio, maxChildSize],
      shouldCloseOnMinExtent: true,
      builder: (context, scrollController) {
        return AnimatedBuilder(
          animation: _sheetController,
          builder: (context, child) {
            // Calculate progress: 0.0 (compact) -> 1.0 (expanded)
            // Safety check for controller.size being available
            final currentSize = _sheetController.isAttached
                ? _sheetController.size
                : compactRatio;
            // Normalize progress
            final progress =
                ((currentSize - compactRatio) / (maxChildSize - compactRatio))
                    .clamp(0.0, 1.0);

            // CrossFade Opacity
            // 0.0 -> 0.3: Buttons visible
            // 0.3 -> 0.7: Crossfade
            // 0.7 -> 1.0: History visible
            // For simpler feel: Buttons Fade Out (0.0->0.5), History Fade In (0.5->1.0)
            final buttonsOpacity = (1.0 - (progress * 2)).clamp(0.0, 1.0);
            final historyOpacity = ((progress - 0.5) * 2).clamp(0.0, 1.0);

            // Determine if we're at the top of the scroll

            return Listener(
              onPointerDown: (_) {
                bool atTop = true;
                if (_gestureStartedAtTop) {
                  // Currently using sheet controller
                  // Check if we are really at top
                  if (scrollController.hasClients &&
                      scrollController.offset > 0) {
                    atTop = false;
                    // Switch to internal controller & sync offset
                    // We must preserve the current scroll position to avoid a jump
                    final currentOffset = scrollController.offset;
                    _contentScrollController.dispose();
                    _contentScrollController = ScrollController(
                      initialScrollOffset: currentOffset,
                    );
                  }
                } else {
                  // Currently using internal controller
                  if (_contentScrollController.hasClients &&
                      _contentScrollController.offset > 0) {
                    atTop = false;
                  }
                }

                setState(() {
                  _gestureStartedAtTop = atTop;
                });
              },
              child: Container(
                decoration: const BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: Stack(
                  children: [
                    // Parking for scrollController when not used by ListView
                    // This ensures the sheet doesn't lose track or throw errors
                    if (!_gestureStartedAtTop)
                      SizedBox(
                        height: 0,
                        child: SingleChildScrollView(
                          controller: scrollController,
                          child: const SizedBox(height: 1),
                        ),
                      ),
                    // Content List
                    ListView(
                      // Use sheet's controller only when gesture started at top
                      controller: _gestureStartedAtTop
                          ? scrollController
                          : _contentScrollController,
                      padding: const EdgeInsets.only(
                        left: 15,
                        right: 15,
                        top: 18, // Space for handle (6 + 4 + 8)
                      ),
                      children: [
                        // Header Row
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                widget.member.profile.fullName ?? 'Cliente',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            GestureDetector(
                              onTap: _toggleHistory,
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  // Animate color based on progress
                                  color: Color.lerp(
                                    Colors.white.withOpacity(0.1),
                                    Colors.white,
                                    progress,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.info_outline_rounded,
                                  // Animate icon color
                                  color: Color.lerp(
                                    Colors.white,
                                    Colors.black,
                                    progress,
                                  ),
                                  size: 24,
                                ),
                              ),
                            ),
                          ],
                        ),

                        // ... rest of the content continues below ...
                        const SizedBox(height: 17),

                        // Points Balance
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.glassBg,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${widget.member.member.pointsBalance} pt',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.success,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Content Stack (Buttons vs History)
                        // We stack them in the list. Buttons take space only when visible?
                        // No, we want smooth transition. Let's put them in a column,
                        // but manipulate height/opacity.
                        // BETTER: Use Stack logic but inside the list? No.
                        // Let's just put components in flow.

                        // Determine Layout:
                        // If progress < 0.5: Show Buttons Space.
                        // If progress > 0.5: Show History Lists.
                        // But smooth transition implies both might be partially visible?
                        // User said "al posto dei bottoni".
                        // Let's keep height fixed for that area? No history takes more space.

                        // Buttons Section
                        if (buttonsOpacity > 0) ...[
                          OpacifiedWrapper(
                            opacity: buttonsOpacity,
                            child: Row(
                              children: [
                                Expanded(
                                  child: ActionButton(
                                    icon: Icons.add_rounded,
                                    label: 'Aggiungi',
                                    color: AppTheme.success,
                                    onTap: _showAddPointsSheet,
                                  ),
                                ),
                                const SizedBox(width: 15),
                                Expanded(
                                  child: ActionButton(
                                    icon: Icons.remove_rounded,
                                    label: 'Togli',
                                    color: AppTheme.error,
                                    onTap: _showRemovePointsSheet,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Bottom padding (matching Copertina/Logo popup)
                          SizedBox(
                            height: MediaQuery.of(context).padding.bottom + 0,
                          ),
                        ],

                        // History Title (Fade in)
                        if (historyOpacity > 0) ...[
                          OpacifiedWrapper(
                            opacity: historyOpacity,
                            child: const Padding(
                              padding: EdgeInsets.only(bottom: 16),
                              child: Text(
                                'Storico Transazioni',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                          ),
                          // History List Items
                          _isLoadingHistory
                              ? const Center(child: CircularProgressIndicator())
                              : _transactions.isEmpty
                              ? OpacifiedWrapper(
                                  opacity: historyOpacity,
                                  child: const Center(
                                    child: Text(
                                      'Nessuna transazione',
                                      style: TextStyle(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                )
                              : OpacifiedWrapper(
                                  opacity: historyOpacity,
                                  child: GlassCard(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 16,
                                    ),
                                    child: Column(
                                      children: [
                                        for (
                                          int i = 0;
                                          i < _transactions.length;
                                          i++
                                        ) ...[
                                          if (i > 0) ...[
                                            const SizedBox(height: 16),
                                            Divider(
                                              height: 1,
                                              color: AppTheme.glassBorder,
                                              indent: 0,
                                            ),
                                            const SizedBox(height: 16),
                                          ],
                                          _TransactionRow(
                                            transaction: _transactions[i],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                          // Extra padding at bottom for safety
                          SizedBox(
                            height: MediaQuery.of(context).padding.bottom + 20,
                          ),
                        ],
                      ],
                    ),
                    // Handle (Fixed on top)
                    Positioned(
                      top: 6,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ); // Close Listener
          },
        );
      },
    );
  }
}

// Simple Helper for Opacity
class OpacifiedWrapper extends StatelessWidget {
  final double opacity;
  final Widget child;
  const OpacifiedWrapper({
    super.key,
    required this.opacity,
    required this.child,
  });
  @override
  Widget build(BuildContext context) {
    return Opacity(opacity: opacity, child: child);
  }
}

class _TransactionRow extends StatelessWidget {
  final Map<String, dynamic> transaction;

  const _TransactionRow({required this.transaction});

  @override
  Widget build(BuildContext context) {
    var delta = 0;
    // Handle specific case where supabase might return dynamic num
    if (transaction['points_delta'] is int) {
      delta = transaction['points_delta'] as int;
    } else if (transaction['points_delta'] is double) {
      delta = (transaction['points_delta'] as double).toInt();
    }

    final isPositive = delta > 0;
    final date = DateTime.parse(transaction['created_at']);
    final promoName = transaction['promotion_name'] as String?;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                promoName ?? (isPositive ? 'Punti Aggiunti' : 'Punti Rimossi'),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium // close to titleLarge but smaller for list
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2), // Tighter vertical spacing
              Text(
                '${date.day}/${date.month}/${date.year} • ${date.hour}:${date.minute.toString().padLeft(2, '0')}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppTheme.textTertiary),
              ),
            ],
          ),
        ),
        Text(
          '${isPositive ? '+' : ''}$delta pt',
          style: TextStyle(
            color: isPositive ? AppTheme.success : AppTheme.error,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}
