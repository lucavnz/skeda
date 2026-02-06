import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../config/theme.dart';
import '../../services/store_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/glass_button.dart';

class CreateStoreScreen extends ConsumerStatefulWidget {
  const CreateStoreScreen({super.key});

  @override
  ConsumerState<CreateStoreScreen> createState() => _CreateStoreScreenState();
}

class _CreateStoreScreenState extends ConsumerState<CreateStoreScreen> {
  final _nameController = TextEditingController();
  final _categoryController = TextEditingController();
  String _selectedColor = '#8B5CF6';
  double _pointsPerEuro = 1.0;
  bool _isLoading = false;
  String? _error;

  final List<String> _colors = [
    '#8B5CF6', // Purple
    '#EC4899', // Pink
    '#EF4444', // Red
    '#F97316', // Orange
    '#EAB308', // Yellow
    '#22C55E', // Green
    '#06B6D4', // Cyan
    '#3B82F6', // Blue
  ];

  final List<String> _categories = [
    'Ristorante',
    'Pizzeria',
    'Bar/Caffetteria',
    'Gelateria',
    'Panetteria',
    'Supermercato',
    'Abbigliamento',
    'Parrucchiere',
    'Palestra',
    'Altro',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _createStore() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() => _error = 'Inserisci il nome dell\'attività');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final storeService = ref.read(storeServiceProvider);
      final store = await storeService.createStore(
        name: _nameController.text.trim(),
        category: _categoryController.text.trim().isEmpty
            ? null
            : _categoryController.text.trim(),
        primaryColor: _selectedColor,
        pointsPerEuro: _pointsPerEuro,
      );

      if (mounted) {
        HapticFeedback.heavyImpact();
        ref.invalidate(myStoreProvider);
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            backgroundColor: AppTheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Row(
              children: [
                Icon(Icons.celebration_rounded, color: AppTheme.success),
                const SizedBox(width: 12),
                const Text('Attività creata!'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Il tuo codice negozio è:',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.accent),
                  ),
                  child: Text(
                    store.storeCode,
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                      color: AppTheme.accent,
                      letterSpacing: 8,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'I clienti useranno questo codice per aggiungere la tua carta fedeltà',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: store.storeCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Codice copiato!')),
                  );
                },
                child: const Text('Copia codice'),
              ),
              ElevatedButton(
                onPressed: () {
                  context.pop(); // Close dialog
                  context.pop(); // Go back
                },
                child: const Text('Vai al dashboard'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crea la tua attività'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.close_rounded),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Informazioni',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 24),

                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      hintText: 'Nome attività',
                      prefixIcon: Icon(Icons.store_rounded),
                    ),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 16),

                  DropdownButtonFormField<String>(
                    initialValue: _categoryController.text.isEmpty
                        ? null
                        : _categoryController.text,
                    decoration: const InputDecoration(
                      hintText: 'Categoria',
                      prefixIcon: Icon(Icons.category_rounded),
                    ),
                    items: _categories
                        .map(
                          (cat) =>
                              DropdownMenuItem(value: cat, child: Text(cat)),
                        )
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _categoryController.text = value ?? '';
                      });
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Colore brand',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 16),

                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: _colors.map((color) {
                      final colorValue = Color(
                        int.parse(color.replaceFirst('#', '0xFF')),
                      );
                      final isSelected = _selectedColor == color;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          setState(() => _selectedColor = color);
                        },
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: colorValue,
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(color: Colors.white, width: 3)
                                : null,
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Punti per Euro',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.accent.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_pointsPerEuro.toStringAsFixed(1)} pt/€',
                          style: TextStyle(
                            color: AppTheme.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Slider(
                    value: _pointsPerEuro,
                    min: 0.1,
                    max: 5.0,
                    divisions: 49,
                    activeColor: AppTheme.accent,
                    inactiveColor: AppTheme.glassBg,
                    onChanged: (value) {
                      setState(() => _pointsPerEuro = value);
                    },
                  ),

                  Text(
                    'Es: Con 1 pt/€, un acquisto da 10€ = 10 punti',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _error!,
                  style: TextStyle(color: AppTheme.error),
                  textAlign: TextAlign.center,
                ),
              ),
            ],

            const SizedBox(height: 32),

            GlassButton(
              text: 'Crea attività',
              icon: Icons.rocket_launch_rounded,
              isLoading: _isLoading,
              onPressed: _createStore,
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
