import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../config/theme.dart';
import '../../services/store_service.dart';
import '../../services/fidelity_service.dart';

/// Shows the add card bottom sheet and returns true if a card was added
Future<bool?> showAddCardSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const _AddCardSheet(),
  );
}

class _AddCardSheet extends ConsumerStatefulWidget {
  const _AddCardSheet();

  @override
  ConsumerState<_AddCardSheet> createState() => _AddCardSheetState();
}

class _AddCardSheetState extends ConsumerState<_AddCardSheet> {
  MobileScannerController? _scannerController;
  bool _isLoading = false;
  bool _isInputSheetOpen = false;

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      detectionTimeoutMs: 1000,
      formats: [BarcodeFormat.qrCode],
    );
  }

  @override
  void dispose() {
    _scannerController?.dispose();
    super.dispose();
  }

  Future<void> _handleCodeSubmit(String code) async {
    final trimmedCode = code.trim().toUpperCase();
    if (trimmedCode.length != 6) return;

    setState(() => _isLoading = true);

    try {
      final storeService = ref.read(storeServiceProvider);
      final store = await storeService.findStoreByCode(trimmedCode);

      if (store == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Nessuna attività trovata'),
              backgroundColor: AppTheme.error,
            ),
          );
        }
        return;
      }

      final fidelityService = ref.read(fidelityServiceProvider);
      await fidelityService.joinStore(store.id);

      if (mounted) {
        ref.invalidate(myCardsProvider);
        HapticFeedback.heavyImpact();
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isLoading || _isInputSheetOpen) return;

    final barcodes = capture.barcodes;
    if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
      final code = barcodes.first.rawValue!;
      if (code.length == 6) {
        HapticFeedback.mediumImpact();
        _handleCodeSubmit(code);
      }
    }
  }

  void _showInputSheet() {
    setState(() => _isInputSheetOpen = true);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      barrierColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) => _ManualInputSheet(
        onSubmit: (code) {
          Navigator.pop(context);
          _handleCodeSubmit(code);
        },
      ),
    ).whenComplete(() {
      if (mounted) {
        setState(() => _isInputSheetOpen = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return AnimatedScale(
      scale: _isInputSheetOpen ? 0.92 : 1.0,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(_isInputSheetOpen ? 36 : 32),
          ),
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
                color: Colors.white.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  const SizedBox(width: 44),
                  const Expanded(
                    child: Text(
                      'Aggiungi carta',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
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

            // Camera View
            Container(
              margin: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              height: 320,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  // Camera
                  Positioned.fill(
                    child: MobileScanner(
                      controller: _scannerController,
                      onDetect: _onDetect,
                    ),
                  ),
                  // Scanner Frame
                  Positioned.fill(
                    child: CustomPaint(painter: _QRScannerFramePainter()),
                  ),
                  // Loading overlay
                  if (_isLoading)
                    Positioned.fill(
                      child: Container(
                        color: Colors.black.withOpacity(0.6),
                        child: const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                      ),
                    ),
                  // Instruction
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 16,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Inquadra il QR del negozio',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Manual Input Button
            GestureDetector(
              onTap: _showInputSheet,
              child: Container(
                margin: EdgeInsets.fromLTRB(20, 0, 20, bottomPadding + 20),
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(30),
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
      ),
    );
  }
}

/// Stacked input sheet - auto-closes when keyboard closes
class _ManualInputSheet extends StatefulWidget {
  final void Function(String code) onSubmit;

  const _ManualInputSheet({required this.onSubmit});

  @override
  State<_ManualInputSheet> createState() => _ManualInputSheetState();
}

class _ManualInputSheetState extends State<_ManualInputSheet>
    with SingleTickerProviderStateMixin {
  final _codeController = TextEditingController();
  final _focusNode = FocusNode();
  bool _wasKeyboardOpen = false;
  bool _canSubmit = false;

  // Cursor blinking
  late AnimationController _cursorController;
  late Animation<double> _cursorOpacity;

  @override
  void initState() {
    super.initState();
    // Cursor blink animation
    _cursorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _cursorOpacity = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(_cursorController);

    _cursorController.repeat(reverse: true);

    // Open keyboard immediately
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _codeController.dispose();
    _focusNode.dispose();
    _cursorController.dispose();
    super.dispose();
  }

  void _onCodeChanged(String value) {
    // Restart cursor animation on type
    _cursorController.forward(from: 0);

    final canSubmit = value.length == 6;
    if (_canSubmit != canSubmit) {
      setState(() => _canSubmit = canSubmit);
    } else {
      setState(() {}); // Rebuild for text update
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    final isKeyboardOpen = keyboardHeight > 0;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    // Auto-close when keyboard closes (after it was open)
    if (_wasKeyboardOpen && !isKeyboardOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Check mounted to avoid error if widget is already disposed
        if (mounted && Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      });
    }
    _wasKeyboardOpen = isKeyboardOpen;

    return Container(
      padding: EdgeInsets.only(
        bottom: keyboardHeight > 0 ? keyboardHeight : bottomPadding,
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
              color: Colors.white.withOpacity(0.3),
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
                      color: Colors.white.withOpacity(0.1),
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
                  'Inserisci codice negozio',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                // Submit button
                GestureDetector(
                  onTap: _canSubmit
                      ? () => widget.onSubmit(_codeController.text)
                      : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _canSubmit
                          ? AppTheme.accent
                          : Colors.white.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      color: _canSubmit
                          ? Colors.white
                          : Colors.white.withOpacity(0.3),
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Input Display Area
          Stack(
            alignment: Alignment.center,
            children: [
              // 1. Visual Display (Custom)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(
                  height: 60,
                  child: Center(
                    child: _codeController.text.isEmpty
                        ? _buildBarcodeBars()
                        : _buildTextWithCursor(),
                  ),
                ),
              ),

              // 2. Invisible TextField (Captures Input)
              Opacity(
                opacity: 0.0,
                child: TextField(
                  controller: _codeController,
                  focusNode: _focusNode,
                  onChanged: _onCodeChanged,
                  maxLength: 6,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                    UpperCaseTextFormatter(),
                  ],
                  onSubmitted: widget.onSubmit,
                  // Ensure it takes up space and is hittable
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(20),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildBarcodeBars() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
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
              color: Colors.white.withOpacity(0.25),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
      ],
    );
  }

  Widget _buildTextWithCursor() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          _codeController.text,
          style: const TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w700,
            color: Colors.white, // Explicit white for contrast
            letterSpacing: 4,
          ),
        ),
        // Cursor
        FadeTransition(
          opacity: _cursorOpacity,
          child: Container(
            margin: const EdgeInsets.only(left: 4),
            width: 3,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.accent,
              borderRadius: BorderRadius.circular(1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}

/// QR Scanner frame painter with corner markers
class _QRScannerFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final frameWidth = size.width;
    final frameHeight = size.height;
    const left = 0.0;
    const top = 0.0;

    final borderPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 5.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final lineLength = frameWidth * 0.12;
    const cornerRadius = 20.0;

    // Top-left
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
      3.14159,
      1.5708,
      false,
      borderPaint,
    );
    canvas.drawLine(
      Offset(left + cornerRadius, top),
      Offset(left + cornerRadius + lineLength, top),
      borderPaint,
    );

    // Top-right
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
      -1.5708,
      1.5708,
      false,
      borderPaint,
    );
    canvas.drawLine(
      Offset(left + frameWidth, top + cornerRadius),
      Offset(left + frameWidth, top + cornerRadius + lineLength),
      borderPaint,
    );

    // Bottom-left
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
      3.14159,
      -1.5708,
      false,
      borderPaint,
    );
    canvas.drawLine(
      Offset(left + cornerRadius, top + frameHeight),
      Offset(left + cornerRadius + lineLength, top + frameHeight),
      borderPaint,
    );

    // Bottom-right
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
      0,
      1.5708,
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
