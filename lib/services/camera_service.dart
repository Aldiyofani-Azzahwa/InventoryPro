import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../app/themes/app_theme.dart';
import 'web_camera_capture.dart';

class CameraService {
  final ImagePicker _picker = ImagePicker();

  /// Mengambil gambar dari Kamera atau Galeri dan mengembalikannya sebagai Base64
  /// agar kompatibel penuh di Android maupun Chrome (Web) tanpa ketergantungan dart:io.
  ///
  /// - Pada Chrome (Web) dengan [ImageSource.camera], membuka dialog Live Webcam (WebRTC).
  /// - Pada Android/iOS dengan [ImageSource.camera], membuka kamera native perangkat.
  /// - Untuk [ImageSource.gallery], membuka pemilih galeri/file.
  Future<String?> captureOrPickBase64(
    ImageSource source, {
    BuildContext? context,
  }) async {
    if (source == ImageSource.camera && kIsWeb) {
      if (context == null || !context.mounted) {
        throw Exception(
          'Context tampilan tidak tersedia untuk membuka kamera browser.',
        );
      }
      return capturePhotoFromWebCamera(context);
    }

    if (source == ImageSource.camera &&
        !kIsWeb &&
        defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      throw Exception(
        'Kamera langsung belum didukung pada target Windows Desktop oleh image_picker. '
        'Jalankan di Chrome (Web) atau perangkat Android, atau gunakan tombol Galeri.',
      );
    }

    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.rear,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 72,
      );
      if (picked == null) return null;

      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) return null;
      return base64Encode(bytes);
    } on PlatformException catch (e) {
      if (e.code == 'camera_access_denied') {
        throw Exception(
          'Izin kamera ditolak. Aktifkan izin Kamera di pengaturan perangkat lalu coba lagi.',
        );
      }
      if (e.code == 'photo_access_denied') {
        throw Exception(
          'Izin galeri/penyimpanan ditolak. Aktifkan izin di pengaturan perangkat.',
        );
      }
      throw Exception(e.message ?? 'Gagal mengakses kamera/galeri (${e.code}).');
    }
  }

  /// Menampilkan bottom sheet pemilihan sumber foto (Kamera langsung atau Galeri).
  Future<String?> showSourceSelectorAndCapture(BuildContext context) async {
    final ImageSource? selectedSource = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderStrong,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Ambil Foto Barang',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Gunakan kamera perangkat untuk memotret fisik barang di gudang atau pilih dari galeri.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 14),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  tileColor: AppColors.background,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryRedSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: AppColors.primaryRed,
                    ),
                  ),
                  title: const Text(
                    'Buka Kamera',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: const Text(
                    'Potret langsung kemasan / stok barang',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop(
                    ImageSource.camera,
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  tileColor: AppColors.background,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  title: const Text(
                    'Pilih dari Galeri / File',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: const Text(
                    'Ambil foto barang yang sudah tersimpan',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop(
                    ImageSource.gallery,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selectedSource == null) return null;
    if (!context.mounted) return null;
    return captureOrPickBase64(selectedSource, context: context);
  }
}
