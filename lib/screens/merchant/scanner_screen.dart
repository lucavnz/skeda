import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../config/theme.dart';
import '../../models/promotion.dart';
import '../../services/fidelity_service.dart';
import '../../services/store_service.dart';

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen>
    with SingleTickerProviderStateMixin {
  final _manualCodeController = TextEditingController();
  MobileScannerController? _scannerController;
  bool _isScanning = true;
  bool _isProcessing = false;
  bool _isCameraReady = false;

  // Stacking State
  MemberWithProfile? _selectedMember;
  List<Promotion> _memberPromotions = [];
  bool _isActionSheetOpen = false;
  bool _isBarcodeInputSheetOpen = false;

  // Drag State
  late AnimationController _sheetController;
  double _dragOffset = 0.0;
  final double _dismissThreshold = 150.0;
  VoidCallback? _currListener;

  // Notification State (Dynamic Island style)
  bool _isNotificationVisible = false;
  String _notificationMessage = '';
  IconData _notificationIcon = Icons.check_circle_rounded;
  Color _notificationIconColor = Colors.green;

  void _showNotification({
    required String message,
    required IconData icon,
    Color iconColor = Colors.green,
  }) {
    setState(() {
      _notificationMessage = message;
      _notificationIcon = icon;
      _notificationIconColor = iconColor;
      _isNotificationVisible = true;
    });

    // Auto-hide after 2 seconds
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) {
        setState(() => _isNotificationVisible = false);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    // Configure scanner with timeout to prevent rapid-fire duplicates
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      detectionTimeoutMs: 1000,
      formats: [BarcodeFormat.all],
    );

    // Listen for camera initialization
    _scannerController!.addListener(_checkCameraReady);

    _sheetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _scannerController?.removeListener(_checkCameraReady);
    _scannerController?.dispose();
    _manualCodeController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  void _checkCameraReady() {
    if (_scannerController?.value.isInitialized == true && !_isCameraReady) {
      setState(() {
        _isCameraReady = true;
      });
    }
  }

  void _resetScanner() {
    setState(() {
      _selectedMember = null;
      _memberPromotions = [];
      _isActionSheetOpen = false;
      _isScanning = true;
      _dragOffset = 0.0;
      _manualCodeController.clear();
    });
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (_isActionSheetOpen) return;
    setState(() {
      _dragOffset += details.delta.dy;
      if (_dragOffset < 0) _dragOffset = 0;
    });
  }

  void _handleDragEnd(DragEndDetails details) {
    if (_isActionSheetOpen) return;

    final velocity = details.primaryVelocity ?? 0;
    if (velocity > 700 || _dragOffset > _dismissThreshold) {
      _animateToDismiss();
    } else {
      _animateToOpen();
    }
  }

  void _removeListener() {
    if (_currListener != null) {
      _sheetController.removeListener(_currListener!);
      _currListener = null;
    }
  }

  void _animateToDismiss() {
    _removeListener();
    final screenHeight = MediaQuery.of(context).size.height;
    final startOffset = _dragOffset;

    _sheetController.reset();
    _sheetController.duration = const Duration(milliseconds: 200);

    _currListener = () {
      setState(() {
        _dragOffset = Tween<double>(
          begin: startOffset,
          end: screenHeight,
        ).evaluate(_sheetController);
      });
    };

    _sheetController.addListener(_currListener!);
    _sheetController.forward().whenComplete(() {
      _removeListener();
      _resetScanner();
    });
  }

  void _animateToOpen() {
    _removeListener();
    final startOffset = _dragOffset;

    _sheetController.reset();
    _sheetController.duration = const Duration(milliseconds: 300);

    _currListener = () {
      setState(() {
        _dragOffset = Tween<double>(
          begin: startOffset,
          end: 0.0,
        ).transform(Curves.easeOutCubic.transform(_sheetController.value));
      });
    };

    _sheetController.addListener(_currListener!);
    _sheetController.forward().whenComplete(() {
      _removeListener();
    });
  }

  Future<void> _searchByBarcode(String barcode) async {
    // Prevent if processing or if we already have a selected member
    if (_isProcessing || _selectedMember != null) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final fidelityService = ref.read(fidelityServiceProvider);
      final member = await fidelityService.findMemberByBarcode(barcode);

      if (member == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cliente non trovato'),
              backgroundColor: AppTheme.error,
            ),
          );
          setState(() {
            _isProcessing = false;
          });
        }
        return;
      }

      // Get profile info
      final members = await ref.read(
        storeMembersProvider(member.storeId).future,
      );
      final memberWithProfile = members.cast<MemberWithProfile?>().firstWhere(
        (m) => m?.member.id == member.id,
        orElse: () => null,
      );

      if (memberWithProfile != null && mounted) {
        // Dismiss keyboard immediately
        FocusScope.of(context).unfocus();

        HapticFeedback.heavyImpact();
        // Get promotions
        final promotions = await ref.read(
          storePromotionsProvider(member.storeId).future,
        );
        final activePromos = promotions
            .where((p) => p.isActive && p.pointsRequired != null)
            .toList();

        // Instead of showing modal immediately, update state to show persistent sheet
        if (mounted) {
          final screenHeight = MediaQuery.of(context).size.height;
          setState(() {
            _selectedMember = memberWithProfile;
            _memberPromotions = activePromos;
            _isProcessing = false;
            // Start off-screen for animation
            _dragOffset = screenHeight;
          });

          // Animate in after build
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _animateToOpen();
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Errore: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showAddPointsSheet() {
    setState(() => _isActionSheetOpen = true);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      // Use transparent barrier so we can see the scaled sheet behind?
      // Actually standard barrier is fine, it dims everything including the scaled sheet.
      // If we want the "behind" look to be clearer, we can reduce opacity.
      barrierColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) => _PointsAdjustmentSheet(
        member: _selectedMember!,
        promotions: _memberPromotions,
        onComplete: (delta) {
          ref.invalidate(storeMembersProvider(_selectedMember!.member.storeId));
          _showNotification(
            message: '+$delta pt',
            icon: Icons.add_circle_rounded,
            iconColor: AppTheme.success,
          );
        },
      ),
    ).whenComplete(() {
      if (mounted) {
        setState(() {
          _isActionSheetOpen = false;
          // Don't reset scanner yet, user might want to do more actions
        });
      }
    });
  }

  void _showRemovePointsSheet() {
    setState(() => _isActionSheetOpen = true);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      barrierColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) => _RemovePointsSheet(
        member: _selectedMember!,
        promotions: _memberPromotions,
        onComplete: (delta) {
          ref.invalidate(storeMembersProvider(_selectedMember!.member.storeId));
          _showNotification(
            message: '-${-delta} pt',
            icon: Icons.remove_circle_rounded,
            iconColor: AppTheme.error,
          );
        },
      ),
    ).whenComplete(() {
      if (mounted) {
        setState(() => _isActionSheetOpen = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Fullscreen Camera
          Positioned.fill(
            child: _isScanning
                ? AnimatedOpacity(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOut,
                    opacity: _isCameraReady ? 1.0 : 0.0,
                    child: MobileScanner(
                      controller: _scannerController,
                      onDetect: (capture) {
                        // Block detection if we already have a selected member
                        if (_selectedMember != null) return;

                        final barcodes = capture.barcodes;
                        if (barcodes.isNotEmpty &&
                            barcodes.first.rawValue != null) {
                          _searchByBarcode(barcodes.first.rawValue!);
                        }
                      },
                    ),
                  )
                : const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
          ),

          // 2. Scanner Frame Overlay
          if (_selectedMember == null && !_isBarcodeInputSheetOpen)
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Calculate frame position (same logic as _ScannerFramePainter)
                  // Use constraints to match the Painter's size (Modal Size)
                  final frameWidth = constraints.maxWidth * 0.75;
                  final frameHeight = frameWidth * 0.65;
                  final frameTop =
                      (constraints.maxHeight - frameHeight) / 2 - 40;

                  return Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(painter: _ScannerFramePainter()),
                      ),
                      // Title positioned above the scanner frame
                      Positioned(
                        left: 0,
                        right: 0,
                        top: frameTop - 60, // 60px above the frame
                        child: const Text(
                          'Scanner',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

          // 3. Bottom UI (Manual Input)
          if (_selectedMember == null && !_isBarcodeInputSheetOpen)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(child: _buildManualInputSection()),
            ),

          // 4. Dimmed Barrier when Customer Sheet or Barcode Input is open
          if (_selectedMember != null || _isBarcodeInputSheetOpen)
            Positioned.fill(
              child: GestureDetector(
                onTap: _isActionSheetOpen ? null : _resetScanner,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: 0.7,
                  child: Container(color: Colors.black),
                ),
              ),
            ),

          // 5. Customer Info Sheet
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _selectedMember != null
                ? AnimatedScale(
                    key: ValueKey(
                      'customer_sheet_${_selectedMember!.member.id}',
                    ),
                    scale: _isActionSheetOpen ? 0.92 : 1.0,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    child: Transform.translate(
                      offset: Offset(0, _dragOffset),
                      child: GestureDetector(
                        onVerticalDragUpdate: _handleDragUpdate,
                        onVerticalDragEnd: _handleDragEnd,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(32),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 20,
                                offset: const Offset(0, -5),
                              ),
                            ],
                          ),
                          child: SafeArea(
                            top: false,
                            child: _CustomerInfoSheet(
                              member: _selectedMember!,
                              promotions: _memberPromotions,
                              onAddPoints: _showAddPointsSheet,
                              onRemovePoints: _showRemovePointsSheet,
                              onClose: _resetScanner,
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // Custom visual Header (Handle + Close Button)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Column(
              children: [
                // Handle
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 0),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // Close button aligned to right
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      GestureDetector(
                        onTap: () => context.pop(),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 6. Dynamic Island Notification (on top of everything)
          Positioned(
            top: MediaQuery.of(context).padding.top + kToolbarHeight + 16,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: _isNotificationVisible ? 1.0 : 0.0,
                  child: Container(
                    width: 120,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _notificationIcon,
                          color: _notificationIconColor,
                          size: 44,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _notificationMessage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showBarcodeInputSheet() {
    setState(() => _isBarcodeInputSheetOpen = true);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      barrierColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) => _BarcodeInputSheet(
        onSubmit: (code) {
          Navigator.pop(context);
          _searchByBarcode(code);
        },
      ),
    ).whenComplete(() {
      if (mounted) {
        setState(() => _isBarcodeInputSheetOpen = false);
      }
    });
  }

  Widget _buildManualInputSection() {
    return Container(
      margin: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Oppure inserisci il codice',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () {
              HapticFeedback.mediumImpact();
              _showBarcodeInputSheet();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: Colors.white.withOpacity(0.1),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.keyboard_rounded,
                    color: Colors.white.withOpacity(0.7),
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Inserisci codice manualmente',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// BARCODE INPUT SHEET - Popup for manual barcode entry
// ============================================================================

class _BarcodeInputSheet extends StatefulWidget {
  final void Function(String code) onSubmit;

  const _BarcodeInputSheet({required this.onSubmit});

  @override
  State<_BarcodeInputSheet> createState() => _BarcodeInputSheetState();
}

class _BarcodeInputSheetState extends State<_BarcodeInputSheet> {
  final _codeController = TextEditingController();
  final _focusNode =
      FocusNode(); // Kept for consistency, but not used for system keyboard
  bool _canSubmit = false;

  @override
  void initState() {
    super.initState();
    // System keyboard is disabled, so no auto-focus request needed
  }

  @override
  void dispose() {
    _codeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onKeypadTap(String value) {
    HapticFeedback.lightImpact();

    setState(() {
      if (value == '⌫') {
        final text = _codeController.text;
        if (text.isNotEmpty) {
          _codeController.text = text.substring(0, text.length - 1);
        }
      } else {
        if (_codeController.text.length < 13) {
          // Reasonable barcode max length
          _codeController.text = _codeController.text + value;
        }
      }
      _canSubmit = _codeController.text.isNotEmpty;
    });
  }

  @override
  Widget build(BuildContext context) {
    // No system keyboard, so standard padding
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.only(bottom: bottomPadding + 20),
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

          // Header with Back Button and Submit Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
                const Text(
                  'Inserisci codice barcode',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                // Submit button (always visible, enabled when has input)
                GestureDetector(
                  onTap: _canSubmit
                      ? () => widget.onSubmit(_codeController.text)
                      : null,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _canSubmit
                          ? AppTheme.accent
                          : Colors.white.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      color: _canSubmit
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.3),
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Input Display (same style as points sheets)
          SizedBox(
            height: 48, // Fixed height to prevent layout shift
            child: Center(
              child: _codeController.text.isEmpty
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Simple barcode representation with bars
                        for (final width in [
                          4.0,
                          2.0,
                          6.0,
                          3.0,
                          4.0,
                          2.0,
                          5.0,
                          3.0,
                          6.0,
                          2.0,
                          4.0,
                          3.0,
                          5.0,
                          2.0,
                          6.0,
                          3.0,
                          4.0,
                          2.0,
                          5.0,
                          3.0,
                          6.0,
                          2.0,
                          4.0,
                        ])
                          Container(
                            width: width,
                            height: 32,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(
                              color: AppTheme.textTertiary.withValues(
                                alpha: 0.25,
                              ),
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                      ],
                    )
                  : Text(
                      _codeController.text,
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                        letterSpacing: 4,
                      ),
                    ),
            ),
          ),

          const SizedBox(height: 48),

          // Custom Keypad
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: _buildKeypad(),
          ),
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
        // Bottom row: Empty, 0, Delete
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
    return _KeypadButton(
      value: value,
      isDelete: isDelete,
      onTap: () => _onKeypadTap(value),
    );
  }
}

// ============================================================================
// SCANNER FRAME PAINTER - Modern Bold Frame
// ============================================================================

class _ScannerFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Frame dimensions
    final frameWidth = size.width * 0.75;
    final frameHeight = frameWidth * 0.65; // Landscape ratio for barcode
    final left = (size.width - frameWidth) / 2;
    final top = (size.height - frameHeight) / 2 - 40; // Slightly above center

    final frameRect = Rect.fromLTWH(left, top, frameWidth, frameHeight);

    // Darkened overlay outside frame
    final overlayPaint = Paint()
      ..color = Colors.black.withOpacity(0.7)
      ..style = PaintingStyle.fill;

    // Create path for overlay (full screen minus frame)
    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(frameRect, const Radius.circular(16)))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(overlayPath, overlayPaint);

    // Bold frame border (no corners, just the lines)
    final borderPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final lineLength = frameWidth * 0.15;
    final cornerRadius = 16.0;

    // Top-left corner
    canvas.drawLine(
      Offset(left, top + cornerRadius + lineLength),
      Offset(left, top + cornerRadius),
      borderPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(left + cornerRadius, top + cornerRadius),
        radius: cornerRadius,
      ),
      3.14159, // PI (180 degrees)
      1.5708, // PI/2 (90 degrees)
      false,
      borderPaint,
    );
    canvas.drawLine(
      Offset(left + cornerRadius, top),
      Offset(left + cornerRadius + lineLength, top),
      borderPaint,
    );

    // Top-right corner
    canvas.drawLine(
      Offset(left + frameWidth - cornerRadius - lineLength, top),
      Offset(left + frameWidth - cornerRadius, top),
      borderPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(left + frameWidth - cornerRadius, top + cornerRadius),
        radius: cornerRadius,
      ),
      -1.5708, // -PI/2 (-90 degrees)
      1.5708, // PI/2 (90 degrees)
      false,
      borderPaint,
    );
    canvas.drawLine(
      Offset(left + frameWidth, top + cornerRadius),
      Offset(left + frameWidth, top + cornerRadius + lineLength),
      borderPaint,
    );

    // Bottom-left corner
    canvas.drawLine(
      Offset(left, top + frameHeight - cornerRadius - lineLength),
      Offset(left, top + frameHeight - cornerRadius),
      borderPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(left + cornerRadius, top + frameHeight - cornerRadius),
        radius: cornerRadius,
      ),
      3.14159, // PI (180 degrees)
      -1.5708, // -PI/2 (-90 degrees)
      false,
      borderPaint,
    );
    canvas.drawLine(
      Offset(left + cornerRadius, top + frameHeight),
      Offset(left + cornerRadius + lineLength, top + frameHeight),
      borderPaint,
    );

    // Bottom-right corner
    canvas.drawLine(
      Offset(left + frameWidth - cornerRadius - lineLength, top + frameHeight),
      Offset(left + frameWidth - cornerRadius, top + frameHeight),
      borderPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(
          left + frameWidth - cornerRadius,
          top + frameHeight - cornerRadius,
        ),
        radius: cornerRadius,
      ),
      0, // 0 degrees
      1.5708, // PI/2 (90 degrees)
      false,
      borderPaint,
    );
    canvas.drawLine(
      Offset(left + frameWidth, top + frameHeight - cornerRadius),
      Offset(left + frameWidth, top + frameHeight - cornerRadius - lineLength),
      borderPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================================
// POINTS ADJUSTMENT BOTTOM SHEET
// ============================================================================

class _PointsAdjustmentSheet extends ConsumerStatefulWidget {
  final MemberWithProfile member;
  final List<Promotion> promotions;
  final Function(int) onComplete;

  const _PointsAdjustmentSheet({
    required this.member,
    required this.promotions,
    required this.onComplete,
  });

  @override
  ConsumerState<_PointsAdjustmentSheet> createState() =>
      _PointsAdjustmentSheetState();
}

class _PointsAdjustmentSheetState
    extends ConsumerState<_PointsAdjustmentSheet> {
  String _inputPoints = '';
  bool _isLoading = false;
  bool _isEuroMode = false;

  double get _pointsPerEuro => widget.member.member.store?.pointsPerEuro ?? 1.0;

  int get _inputValue => int.tryParse(_inputPoints) ?? 0;

  int get _computedPoints {
    if (_isEuroMode) {
      return (_inputValue * _pointsPerEuro).round();
    }
    return _inputValue;
  }

  void _onKeypadTap(String value) {
    HapticFeedback.lightImpact();
    setState(() {
      if (value == 'C') {
        _inputPoints = '';
      } else if (value == '⌫') {
        if (_inputPoints.isNotEmpty) {
          _inputPoints = _inputPoints.substring(0, _inputPoints.length - 1);
        }
      } else {
        if (_inputPoints.length < 5) {
          _inputPoints += value;
        }
      }
    });
  }

  void _toggleMode() {
    HapticFeedback.mediumImpact();
    setState(() {
      _isEuroMode = !_isEuroMode;
    });
  }

  Future<void> _updatePoints() async {
    if (_computedPoints == 0) return;

    setState(() => _isLoading = true);

    try {
      final fidelityService = ref.read(fidelityServiceProvider);
      await fidelityService.updatePoints(
        memberId: widget.member.member.id,
        delta: _computedPoints,
      );

      if (mounted) {
        HapticFeedback.heavyImpact();
        Navigator.pop(context);
        widget.onComplete(_computedPoints);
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

          const SizedBox(height: 24),

          const SizedBox(height: 24),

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
    return _KeypadButton(
      value: value,
      isDelete: isDelete,
      onTap: () => _onKeypadTap(value),
    );
  }

  Widget _buildConfirmButton() {
    final canConfirm = _computedPoints > 0 && !_isLoading;

    return GestureDetector(
      onTap: canConfirm ? _updatePoints : null,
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
// CUSTOMER INFO SHEET
// ============================================================================

class _CustomerInfoSheet extends StatelessWidget {
  final MemberWithProfile member;
  final List<Promotion> promotions;
  final VoidCallback onAddPoints;
  final VoidCallback onRemovePoints;
  final VoidCallback onClose;

  const _CustomerInfoSheet({
    required this.member,
    required this.promotions,
    required this.onAddPoints,
    required this.onRemovePoints,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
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
          const SizedBox(height: 24),

          // Customer Name
          Text(
            member.profile.fullName ?? 'Cliente',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 24),

          // Points Balance
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.glassBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${member.member.pointsBalance} pt',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.success,
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Action Buttons
          Row(
            children: [
              // Add Points
              Expanded(
                child: _ActionButton(
                  icon: Icons.add_rounded,
                  label: 'Aggiungi',
                  color: AppTheme.success,
                  onTap: onAddPoints,
                ),
              ),
              const SizedBox(width: 12),
              // Remove Points
              Expanded(
                child: _ActionButton(
                  icon: Icons.remove_rounded,
                  label: 'Togli',
                  color: AppTheme.error,
                  onTap: onRemovePoints,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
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
// REMOVE POINTS SHEET
// ============================================================================

class _RemovePointsSheet extends ConsumerStatefulWidget {
  final MemberWithProfile member;
  final List<Promotion> promotions;
  final Function(int) onComplete;

  const _RemovePointsSheet({
    required this.member,
    required this.promotions,
    required this.onComplete,
  });

  @override
  ConsumerState<_RemovePointsSheet> createState() => _RemovePointsSheetState();
}

class _RemovePointsSheetState extends ConsumerState<_RemovePointsSheet> {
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
    return _KeypadButton(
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

class _KeypadButton extends StatefulWidget {
  final String value;
  final VoidCallback onTap;
  final bool isDelete;

  const _KeypadButton({
    required this.value,
    required this.onTap,
    this.isDelete = false,
  });

  @override
  State<_KeypadButton> createState() => _KeypadButtonState();
}

class _KeypadButtonState extends State<_KeypadButton> {
  bool _isPressed = false;

  void _handleTapDown(TapDownDetails _) {
    setState(() => _isPressed = true);
    HapticFeedback.lightImpact();
  }

  void _handleTapUp(TapUpDetails _) async {
    // Minimum visual duration for press effect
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
