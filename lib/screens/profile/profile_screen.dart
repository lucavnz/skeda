import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/theme.dart';
import '../../services/auth_service.dart';
import '../../services/store_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/glass_button.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileProvider);
    final myStoreAsync = ref.watch(myStoreProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profilo'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Profile info
            profileAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Errore: $e'),
              data: (profile) => GlassCard(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: AppTheme.accent.withValues(alpha: 0.2),
                      backgroundImage: profile?.avatarUrl != null
                          ? NetworkImage(profile!.avatarUrl!)
                          : null,
                      child: profile?.avatarUrl == null
                          ? Text(
                              profile?.fullName?.isNotEmpty == true
                                  ? profile!.fullName![0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.accent,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      profile?.fullName ?? 'Utente',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    if (profile?.email != null)
                      Text(
                        profile!.email!,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Create store section
            myStoreAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (store) => store == null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Per commercianti',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 16),
                        GlassCard(
                          onTap: () => context.push('/create-store'),
                          backgroundColor: AppTheme.accent.withValues(
                            alpha: 0.1,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: AppTheme.accent.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(
                                  Icons.add_business_rounded,
                                  color: AppTheme.accent,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Crea la tua attività',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleLarge,
                                    ),
                                    Text(
                                      'Inizia a fidelizzare i tuoi clienti',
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
                        const SizedBox(height: 32),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),

            // Settings
            Text(
              'Impostazioni',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),

            _buildSettingsItem(
              context,
              icon: Icons.notifications_outlined,
              title: 'Notifiche',
              onTap: () {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Coming soon!')));
              },
            ),
            const SizedBox(height: 12),

            _buildSettingsItem(
              context,
              icon: Icons.help_outline_rounded,
              title: 'Aiuto e supporto',
              onTap: () {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Coming soon!')));
              },
            ),
            const SizedBox(height: 12),

            _buildSettingsItem(
              context,
              icon: Icons.info_outline_rounded,
              title: 'Info app',
              onTap: () {
                showAboutDialog(
                  context: context,
                  applicationName: 'Fidelio',
                  applicationVersion: '1.0.0',
                  applicationIcon: const Icon(
                    Icons.loyalty_rounded,
                    size: 48,
                    color: AppTheme.accent,
                  ),
                );
              },
            ),

            const SizedBox(height: 32),

            // Logout
            GlassButton(
              text: 'Esci',
              icon: Icons.logout_rounded,
              isOutlined: true,
              color: AppTheme.error,
              onPressed: () async {
                HapticFeedback.mediumImpact();
                final authService = ref.read(authServiceProvider);
                await authService.signOut();
              },
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.textSecondary),
          const SizedBox(width: 16),
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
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
