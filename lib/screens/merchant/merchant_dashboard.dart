import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:appfedelta/screens/merchant/scanner_screen.dart';
import 'package:barcode_widget/barcode_widget.dart' as barcode_lib;
import '../../config/theme.dart';
import '../../services/store_service.dart';

import '../../models/store.dart';
import 'package:image_cropper/image_cropper.dart';
import '../../widgets/glass_card.dart';

class MerchantDashboard extends ConsumerWidget {
  const MerchantDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeAsync = ref.watch(myStoreProvider);

    return Scaffold(
      body: storeAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Errore: $e')),
        data: (store) {
          if (store == null) {
            return const Center(child: Text('Nessuna attività'));
          }

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 140,
                backgroundColor: AppTheme.background,
                pinned: true,
                surfaceTintColor: Colors.transparent,
                scrolledUnderElevation: 0,
                stretch: true,
                leadingWidth: 68,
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
                  title: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        store.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        'Dashboard',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  centerTitle: true,
                  stretchModes: const [
                    StretchMode.zoomBackground,
                    StretchMode.blurBackground,
                  ],
                ),
              ),

              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 24,
                ),
                sliver: SliverList.list(
                  children: [
                    // Scanner Card (New Design)
                    // Scanner Card (New Design)
                    // Scanner Card (New Design)
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          barrierColor: Colors.black.withValues(alpha: 0.5),
                          useSafeArea: true,
                          builder: (context) => Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Container(
                              clipBehavior: Clip.antiAlias,
                              decoration: const BoxDecoration(
                                color: Colors.black,
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(32),
                                ),
                              ),
                              child: const ScannerScreen(),
                            ),
                          ),
                        );
                      },
                      child: GlassCard(
                        splashColor: Colors.white.withValues(alpha: 0.1),
                        highlightColor: Colors.white.withValues(alpha: 0.05),
                        child: Column(
                          children: [
                            // Scanner Frame & Content
                            SizedBox(
                              width: double.infinity,
                              height: 200,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  barcode_lib.BarcodeWidget(
                                    barcode: barcode_lib.Barcode.code128(),
                                    data: '720095444013',
                                    width: 200,
                                    height: 80,
                                    drawText: false,
                                    color: Colors.white.withValues(alpha: 0.8),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Scansiona una Fidelity Card',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 1),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),
                    // Stats Section (Members & Promotions)
                    GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      child: Column(
                        children: [
                          // Clienti iscritti
                          GestureDetector(
                            onTap: () => context.push('/merchant/customers'),
                            behavior: HitTestBehavior.opaque,
                            child: Row(
                              children: [
                                // Apple-style icon
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.people_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    'Clienti iscritti',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w600),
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
                          ),

                          const SizedBox(height: 16),
                          Divider(
                            height: 1,
                            color: AppTheme.glassBorder,
                            indent: 48,
                          ),
                          const SizedBox(height: 16),

                          // Promozioni
                          GestureDetector(
                            onTap: () => context.push('/merchant/promotions'),
                            behavior: HitTestBehavior.opaque,
                            child: Row(
                              children: [
                                // Apple-style icon
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: Colors.purple,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.local_offer_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    'Promozioni',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w600),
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
                          ),

                          const SizedBox(height: 16),
                          Divider(
                            height: 1,
                            color: AppTheme.glassBorder,
                            indent: 48,
                          ),
                          const SizedBox(height: 16),

                          // Il tuo codice QR
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.mediumImpact();
                              _showQRCodePreview(context, store);
                            },
                            behavior: HitTestBehavior.opaque,
                            child: Row(
                              children: [
                                // Apple-style icon
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: Colors.orange,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.qr_code_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    'Il tuo codice QR',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 16,
                                  color: AppTheme.textTertiary,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Cover Image & Logo Section
                    GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      child: Column(
                        children: [
                          // Cover Image Row
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.mediumImpact();
                              _showImagePreview(
                                context,
                                ref,
                                store,
                                isCover: true,
                              );
                            },
                            behavior: HitTestBehavior.opaque,
                            child: Row(
                              children: [
                                // Apple-style icon
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: Colors.blue,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.image_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    'Copertina',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                                if (store.coverUrl != null)
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    clipBehavior: Clip.hardEdge,
                                    child: Image.network(
                                      store.coverUrl!,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                else
                                  const Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 16,
                                    color: AppTheme.textTertiary,
                                  ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),
                          Divider(
                            height: 1,
                            color: AppTheme.glassBorder,
                            indent: 48,
                          ),
                          const SizedBox(height: 16),

                          // Logo Row
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.mediumImpact();
                              _showImagePreview(
                                context,
                                ref,
                                store,
                                isCover: false,
                              );
                            },
                            behavior: HitTestBehavior.opaque,
                            child: Row(
                              children: [
                                // Apple-style icon
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.storefront_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    'Logo',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                                if (store.logoUrl != null)
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    clipBehavior: Clip.hardEdge,
                                    child: Image.network(
                                      store.logoUrl!,
                                      fit: BoxFit.contain,
                                    ),
                                  )
                                else
                                  const Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 16,
                                    color: AppTheme.textTertiary,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showQRCodePreview(BuildContext context, Store store) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      barrierColor: Colors.black.withValues(alpha: 0.8),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) => Column(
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
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(
              children: [
                const SizedBox(width: 44),
                Expanded(
                  child: Text(
                    'Il tuo codice QR',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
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

          // QR Code Preview
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: store.storeCode));
                HapticFeedback.mediumImpact();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Codice copiato!')),
                );
              },
              behavior: HitTestBehavior.opaque,
              child: Column(
                children: [
                  Text(
                    'Click to Copy',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: barcode_lib.BarcodeWidget(
                        barcode: barcode_lib.Barcode.qrCode(),
                        data: store.storeCode,
                        color: Colors.black,
                        drawText: false,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    store.storeCode,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 10,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showImagePreview(
    BuildContext context,
    WidgetRef ref,
    Store store, {
    required bool isCover,
  }) {
    final imageUrl = isCover ? store.coverUrl : store.logoUrl;
    final title = isCover ? 'Copertina' : 'Logo';
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      barrierColor: Colors.black.withValues(alpha: 0.8),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) => Column(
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
                Expanded(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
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

          // Image Preview
          // Image Preview
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: isCover
                ? Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: store.color.withValues(alpha: 0.15),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: imageUrl != null
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.contain,
                            width: double.infinity,
                          )
                        : Center(
                            child: Padding(
                              padding: const EdgeInsets.all(60),
                              child: Icon(
                                Icons.image_outlined,
                                size: 64,
                                color: store.color.withValues(alpha: 0.5),
                              ),
                            ),
                          ),
                  )
                : AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: store.color.withValues(alpha: 0.15),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: imageUrl != null
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.contain,
                              width: double.infinity,
                            )
                          : Center(
                              child: Padding(
                                padding: const EdgeInsets.all(60),
                                child: Icon(
                                  Icons.store_outlined,
                                  size: 64,
                                  color: store.color.withValues(alpha: 0.5),
                                ),
                              ),
                            ),
                    ),
                  ),
          ),

          // Action Buttons
          Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, bottomPadding + 20),
            child: Row(
              children: [
                // New Image Button
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      if (isCover) {
                        _pickAndUploadCover(context, ref, store);
                      } else {
                        _pickAndUploadLogo(context, ref, store);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate_outlined,
                            color: Colors.white,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            imageUrl == null
                                ? (isCover ? 'Nuova Copertina' : 'Nuovo Logo')
                                : (isCover ? 'Nuova' : 'Nuovo'),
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

                if (imageUrl != null) ...[
                  const SizedBox(width: 12),
                  // Crop Button
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        Navigator.pop(context);
                        await _cropExistingImage(
                          context,
                          ref,
                          store,
                          imageUrl,
                          isCover: isCover,
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.crop_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Ritaglia',
                              style: TextStyle(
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
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cropExistingImage(
    BuildContext context,
    WidgetRef ref,
    Store store,
    String imageUrl, {
    required bool isCover,
  }) async {
    // Download image to temp file
    try {
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode != 200) return;

      // Create temp file
      final tempDir = Directory.systemTemp;
      final tempFile = File(
        '${tempDir.path}/temp_crop_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await tempFile.writeAsBytes(response.bodyBytes);

      // Open cropper
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: tempFile.path,
        compressFormat: ImageCompressFormat.png,
        aspectRatio: isCover
            ? const CropAspectRatio(ratioX: 1, ratioY: 1)
            : null,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Ritaglia ${isCover ? "Copertina" : "Logo"}',
            toolbarColor: AppTheme.background,
            toolbarWidgetColor: AppTheme.textPrimary,
            backgroundColor: AppTheme.background,
            activeControlsWidgetColor: AppTheme.accent,
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: isCover,
          ),
          IOSUiSettings(
            title: 'Ritaglia ${isCover ? "Copertina" : "Logo"}',
            aspectRatioLockEnabled: isCover,
            resetAspectRatioEnabled: !isCover,
          ),
        ],
      );

      // Cleanup temp file
      if (await tempFile.exists()) {
        await tempFile.delete();
      }

      if (croppedFile == null) return;

      final file = File(croppedFile.path);
      final storeService = ref.read(storeServiceProvider);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Caricamento ${isCover ? "copertina" : "logo"}...'),
          ),
        );
      }

      if (isCover) {
        final publicUrl = await storeService.uploadCover(file);
        await storeService.updateStore(storeId: store.id, coverUrl: publicUrl);
      } else {
        final publicUrl = await storeService.uploadLogo(file);
        await storeService.updateStore(storeId: store.id, logoUrl: publicUrl);
      }

      ref.invalidate(myStoreProvider);
      if (context.mounted) {
        HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${isCover ? "Copertina" : "Logo"} aggiornato!'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Errore: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    }
  }

  Future<void> _pickAndUploadLogo(
    BuildContext context,
    WidgetRef ref,
    Store store,
  ) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile == null) return;

    final croppedFile = await ImageCropper().cropImage(
      sourcePath: pickedFile.path,
      compressFormat: ImageCompressFormat.png,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Ritaglia Logo',
          toolbarColor: AppTheme.background,
          toolbarWidgetColor: AppTheme.textPrimary,
          initAspectRatio: CropAspectRatioPreset.original,
          lockAspectRatio: false,
          activeControlsWidgetColor: AppTheme.accent,
        ),
        IOSUiSettings(
          title: 'Ritaglia Logo',
          doneButtonTitle: 'Fatto',
          cancelButtonTitle: 'Annulla',
          aspectRatioLockEnabled: false,
          resetAspectRatioEnabled: true,
        ),
      ],
    );

    if (croppedFile == null) return;

    try {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Caricamento logo...')));
      }

      final file = File(croppedFile.path);
      final publicUrl = await ref.read(storeServiceProvider).uploadLogo(file);

      await ref
          .read(storeServiceProvider)
          .updateStore(storeId: store.id, logoUrl: publicUrl);

      ref.invalidate(myStoreProvider);

      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Logo aggiornato!')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Errore: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    }
  }

  Future<void> _pickAndUploadCover(
    BuildContext context,
    WidgetRef ref,
    Store store,
  ) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile == null) return;

    final croppedFile = await ImageCropper().cropImage(
      sourcePath: pickedFile.path,
      compressFormat: ImageCompressFormat.png,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Ritaglia Immagine Card',
          toolbarColor: AppTheme.background,
          toolbarWidgetColor: AppTheme.textPrimary,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
          activeControlsWidgetColor: AppTheme.accent,
        ),
        IOSUiSettings(
          title: 'Ritaglia Immagine Card',
          doneButtonTitle: 'Fatto',
          cancelButtonTitle: 'Annulla',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
        ),
      ],
    );

    if (croppedFile == null) return;

    try {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Caricamento immagine...')),
        );
      }

      final file = File(croppedFile.path);
      final publicUrl = await ref.read(storeServiceProvider).uploadCover(file);

      await ref
          .read(storeServiceProvider)
          .updateStore(storeId: store.id, coverUrl: publicUrl);

      ref.invalidate(myStoreProvider);

      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Immagine aggiornata!')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Errore: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    }
  }
}
