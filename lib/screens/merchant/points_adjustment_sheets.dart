import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/theme.dart';
import '../../models/promotion.dart';

import '../../services/fidelity_service.dart';

// ============================================================================
// ACTION BUTTON (Reusable)
// ============================================================================

class ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const ActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// KEYPAD BUTTON (Reusable)
// ============================================================================

class KeypadButton extends StatefulWidget {
  final String value;
  final VoidCallback onTap;
  final bool isDelete;

  const KeypadButton({
    super.key,
    required this.value,
    required this.onTap,
    this.isDelete = false,
  });

  @override
  State<KeypadButton> createState() => _KeypadButtonState();
}

class _KeypadButtonState extends State<KeypadButton> {
  bool _isPressed = false;

  void _handleTapDown(TapDownDetails _) {
    setState(() => _isPressed = true);
    HapticFeedback.lightImpact();
  }

  void _handleTapUp(TapUpDetails _) async {
    await Future.delayed(const Duration(milliseconds: 80));
    if (mounted) setState(() => _isPressed = false);
  }

  void _handleTapCancel() async {
    await Future.delayed(const Duration(milliseconds: 80));
    if (mounted) setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final bool isSpecial = widget.isDelete;

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: _getBackgroundColor(),
          borderRadius: BorderRadius.circular(isSpecial ? 20 : 16),
        ),
        alignment: Alignment.center,
        child: _buildContent(),
      ),
    );
  }

  Color _getBackgroundColor() {
    if (widget.isDelete) return Colors.transparent;
    if (widget.value.isEmpty) return Colors.transparent;

    return _isPressed
        ? Colors.white.withValues(alpha: 0.35)
        : Colors.white.withValues(alpha: 0.25);
  }

  Widget _buildContent() {
    if (widget.isDelete) {
      return Icon(
        _isPressed ? Icons.backspace_rounded : Icons.backspace_outlined,
        color: AppTheme.textSecondary,
        size: 22,
      );
    }

    if (widget.value.isEmpty) {
      return const SizedBox.shrink();
    }

    return Text(
      widget.value,
      style: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w500,
        color: AppTheme.textPrimary,
      ),
    );
  }
}

// ============================================================================
// ADD POINTS SHEET
// ============================================================================

class AddPointsSheet extends ConsumerStatefulWidget {
  final MemberWithProfile member;
  final double euroConversionRate;
  final Function(int) onComplete;

  const AddPointsSheet({
    super.key,
    required this.member,
    required this.euroConversionRate,
    required this.onComplete,
  });

  @override
  ConsumerState<AddPointsSheet> createState() => _AddPointsSheetState();
}

class _AddPointsSheetState extends ConsumerState<AddPointsSheet> {
  String _inputPoints = '';
  bool _isLoading = false;
  bool _isEuroMode = true; // Default to Euro mode

  int get _computedPoints {
    if (_inputPoints.isEmpty) return 0;
    // Replace comma with dot for parsing
    final input = _inputPoints.replaceAll(',', '.');
    final value = double.tryParse(input) ?? 0.0;

    if (_isEuroMode) {
      return (value * widget.euroConversionRate).round();
    } else {
      return value.round();
    }
  }

  void _onKeypadTap(String value) {
    HapticFeedback.lightImpact();
    setState(() {
      if (value == '⌫') {
        if (_inputPoints.isNotEmpty) {
          _inputPoints = _inputPoints.substring(0, _inputPoints.length - 1);
        }
      } else {
        // Prevent multiple commas/dots
        if ((value == '.' || value == ',') &&
            (_inputPoints.contains('.') || _inputPoints.contains(','))) {
          return;
        }
        // Limit length
        if (_inputPoints.length < 8) {
          _inputPoints += value;
        }
      }
    });
  }

  void _toggleMode() {
    setState(() {
      _isEuroMode = !_isEuroMode;
      _inputPoints = '';
    });
  }

  Future<void> _addPoints() async {
    final points = _computedPoints;
    if (points == 0) return;

    setState(() => _isLoading = true);

    try {
      final fidelityService = ref.read(fidelityServiceProvider);
      await fidelityService.updatePoints(
        memberId: widget.member.member.id,
        delta: points,
      );

      if (mounted) {
        HapticFeedback.heavyImpact();
        Navigator.pop(context);
        widget.onComplete(points);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Errore: ${e.toString().replaceAll('Exception: ', '')}',
            ),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPoints = widget.member.member.pointsBalance;
    final newPoints = currentPoints + _computedPoints;
    final hasChange = _computedPoints > 0;

    return Padding(
      padding: EdgeInsets.only(
        left: 8,
        right: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 50,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 6, bottom: 0),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Close Button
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

                // Center Column: Name + Balance
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.member.profile.fullName ?? 'Cliente',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      // Balance Row
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$currentPoints pt',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: hasChange
                                  ? AppTheme.textTertiary
                                  : AppTheme.textSecondary,
                              decoration: hasChange
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          if (hasChange) ...[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 12,
                              color: AppTheme.textTertiary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '$newPoints pt',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.success,
                              ),
                            ),
                            if (_isEuroMode) ...[
                              const SizedBox(width: 4),
                              Text(
                                '(+$_computedPoints)',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.success.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // Confirm Button
                _buildConfirmButton(),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Input Display with unit symbol
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              // Main input value with symbol
              Text(
                _isEuroMode
                    ? '${_inputPoints.isEmpty ? '0' : _inputPoints} €'
                    : hasChange
                    ? '+${_inputPoints} pt'
                    : '0 pt',
                style: TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w700,
                  color: hasChange ? AppTheme.success : AppTheme.textTertiary,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),

          const SizedBox(height: 50),

          // Ultra-Compact Keypad
          _buildKeypad(),
        ],
      ),
    );
  }

  Widget _buildKeypad() {
    return Column(
      children: [
        _buildKeypadRow(['1', '2', '3']),
        const SizedBox(height: 6),
        _buildKeypadRow(['4', '5', '6']),
        const SizedBox(height: 6),
        _buildKeypadRow(['7', '8', '9']),
        const SizedBox(height: 6),
        // Bottom row: Converter Toggle, 0, Delete
        _buildKeypadRow(['toggle', '0', '⌫']),
      ],
    );
  }

  Widget _buildKeypadRow(List<String> keys) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          for (int i = 0; i < keys.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(child: _buildKey(keys[i])),
          ],
        ],
      ),
    );
  }

  Widget _buildKey(String value) {
    if (value == 'toggle') {
      return GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          _toggleMode();
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.transparent, // "senza sfondo"
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'pt',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: !_isEuroMode
                      ? AppTheme.success
                      : AppTheme.textTertiary,
                ),
              ),
              const SizedBox(width: 4),
              Container(
                width: 1,
                height: 14,
                color: AppTheme.textTertiary.withValues(alpha: 0.3),
              ),
              const SizedBox(width: 4),
              Text(
                '€',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _isEuroMode ? AppTheme.success : AppTheme.textTertiary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (value.isEmpty) {
      return const SizedBox.shrink();
    }

    final isDelete = value == '⌫';
    return KeypadButton(
      value: value,
      isDelete: isDelete,
      onTap: () => _onKeypadTap(value),
    );
  }

  Widget _buildConfirmButton() {
    final canConfirm = _computedPoints > 0 && !_isLoading;

    return GestureDetector(
      onTap: canConfirm ? _addPoints : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: canConfirm
              ? AppTheme.success
              : Colors.white.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: _isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(
                Icons.check_rounded,
                color: canConfirm
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.3),
                size: 24,
              ),
      ),
    );
  }
}

// ============================================================================
// REMOVE POINTS SHEET
// ============================================================================

class RemovePointsSheet extends ConsumerStatefulWidget {
  final MemberWithProfile member;
  final List<Promotion> promotions;
  final Function(int) onComplete;

  const RemovePointsSheet({
    super.key,
    required this.member,
    required this.promotions,
    required this.onComplete,
  });

  @override
  ConsumerState<RemovePointsSheet> createState() => _RemovePointsSheetState();
}

class _RemovePointsSheetState extends ConsumerState<RemovePointsSheet> {
  String _inputPoints = '';
  bool _isLoading = false;
  Promotion? _selectedPromo;

  int get _pointsToRemove {
    if (_selectedPromo != null) {
      return _selectedPromo!.pointsRequired ?? 0;
    }
    return int.tryParse(_inputPoints) ?? 0;
  }

  void _onKeypadTap(String value) {
    HapticFeedback.lightImpact();
    setState(() {
      if (value == '⌫') {
        if (_inputPoints.isNotEmpty) {
          _inputPoints = _inputPoints.substring(0, _inputPoints.length - 1);
        }
      } else {
        if (_inputPoints.length < 5) {
          _inputPoints += value;
        }
      }
      _selectedPromo = null; // Clear promo when typing
    });
  }

  void _selectPromotion(Promotion promo) {
    HapticFeedback.mediumImpact();
    setState(() {
      if (_selectedPromo?.id == promo.id) {
        // Deselect if tapping same promo
        _selectedPromo = null;
      } else {
        _selectedPromo = promo;
        _inputPoints = '';
      }
    });
  }

  Future<void> _removePoints() async {
    if (_pointsToRemove == 0) return;

    setState(() => _isLoading = true);

    try {
      final fidelityService = ref.read(fidelityServiceProvider);
      await fidelityService.updatePoints(
        memberId: widget.member.member.id,
        delta: -_pointsToRemove,
        promotionName: _selectedPromo?.title,
      );

      if (mounted) {
        HapticFeedback.heavyImpact();
        Navigator.pop(context);
        widget.onComplete(-_pointsToRemove);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Errore: ${e.toString().replaceAll('Exception: ', '')}',
            ),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPoints = widget.member.member.pointsBalance;
    final newPoints = currentPoints - _pointsToRemove;
    final hasChange = _pointsToRemove > 0;

    return Padding(
      padding: EdgeInsets.only(
        left: 8,
        right: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 50,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 6, bottom: 0),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Close Button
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

                // Center Column: Name + Balance
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.member.profile.fullName ?? 'Cliente',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      // Balance Row
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$currentPoints pt',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: hasChange
                                  ? AppTheme.textTertiary
                                  : AppTheme.textSecondary,
                              decoration: hasChange
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          if (hasChange) ...[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 12,
                              color: AppTheme.textTertiary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '$newPoints pt',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.error,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // Confirm Button
                _buildConfirmButton(),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Promotions List
          if (widget.promotions.isNotEmpty) ...[
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.promotions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final promo = widget.promotions[index];
                  final isSelected = _selectedPromo?.id == promo.id;
                  return GestureDetector(
                    onTap: () => _selectPromotion(promo),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? AppTheme.error : AppTheme.glassBg,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Text(
                        '${promo.title} (-${promo.pointsRequired})',
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Input Display
          Text(
            hasChange ? '-$_pointsToRemove pt' : '0 pt',
            style: TextStyle(
              fontSize: 44,
              fontWeight: FontWeight.w700,
              color: hasChange ? AppTheme.error : AppTheme.textTertiary,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 50),

          // Keypad (always visible, with ⌫ and ✓)
          _buildKeypad(),
        ],
      ),
    );
  }

  Widget _buildKeypad() {
    return Column(
      children: [
        _buildKeypadRow(['1', '2', '3']),
        const SizedBox(height: 6),
        _buildKeypadRow(['4', '5', '6']),
        const SizedBox(height: 6),
        _buildKeypadRow(['7', '8', '9']),
        const SizedBox(height: 6),
        _buildKeypadRow(['', '0', '⌫']),
      ],
    );
  }

  Widget _buildKeypadRow(List<String> keys) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          for (int i = 0; i < keys.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(child: _buildKey(keys[i])),
          ],
        ],
      ),
    );
  }

  Widget _buildKey(String value) {
    if (value.isEmpty) {
      return const SizedBox.shrink();
    }

    final isDelete = value == '⌫';
    return KeypadButton(
      value: value,
      isDelete: isDelete,
      onTap: () => _onKeypadTap(value),
    );
  }

  Widget _buildConfirmButton() {
    final canConfirm = _pointsToRemove > 0 && !_isLoading;

    return GestureDetector(
      onTap: canConfirm ? _removePoints : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: canConfirm
              ? AppTheme.error
              : Colors.white.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: _isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(
                Icons.check_rounded,
                color: canConfirm
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.3),
                size: 24,
              ),
      ),
    );
  }
}
