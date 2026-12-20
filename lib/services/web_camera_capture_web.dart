import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import '../app/themes/app_theme.dart';

int _cameraViewCounter = 0;

/// Membuka dialog Live Webcam berbasis WebRTC (`getUserMedia`) pada Flutter Web
/// agar tombol Kamera benar-benar mengaktifkan kamera laptop/HP di browser.
/// Mengembalikan gambar dalam format Base64 (JPEG) atau null jika dibatalkan.
Future<String?> capturePhotoFromWebCamera(BuildContext context) {
  return showDialog<String?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _WebCameraCaptureDialog(),
  );
}

class _WebCameraCaptureDialog extends StatefulWidget {
  const _WebCameraCaptureDialog();

  @override
  State<_WebCameraCaptureDialog> createState() =>
      _WebCameraCaptureDialogState();
}

class _WebCameraCaptureDialogState extends State<_WebCameraCaptureDialog> {
  late final String _viewType;
  web.HTMLVideoElement? _videoElement;
  web.MediaStream? _mediaStream;

  List<web.MediaDeviceInfo> _videoDevices = const [];
  int _selectedDeviceIndex = 0;
  bool _isInitializing = true;
  bool _isTakingPhoto = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _cameraViewCounter++;
    _viewType = 'inventorypro-web-camera-$_cameraViewCounter';

    final video = web.document.createElement('video') as web.HTMLVideoElement;
    video.autoplay = true;
    video.muted = true;
    video.playsInline = true;
    video.style.width = '100%';
    video.style.height = '100%';
    video.style.objectFit = 'cover';
    video.style.borderRadius = '10px';
    video.style.backgroundColor = '#111827';
    _videoElement = video;

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => video,
    );

    _startCamera();
  }

  @override
  void dispose() {
    _stopCurrentStream();
    _videoElement = null;
    super.dispose();
  }

  void _stopCurrentStream() {
    final stream = _mediaStream;
    if (stream != null) {
      for (final track in stream.getTracks().toDart) {
        track.stop();
      }
      _mediaStream = null;
    }
    _videoElement?.srcObject = null;
  }

  Future<void> _startCamera({String? deviceId}) async {
    if (mounted) {
      setState(() {
        _isInitializing = true;
        _errorMessage = null;
      });
    }

    _stopCurrentStream();

    try {
      final mediaDevices = web.window.navigator.mediaDevices;
      web.MediaStream stream;

      if (deviceId != null && deviceId.isNotEmpty) {
        stream = await mediaDevices
            .getUserMedia(
              web.MediaStreamConstraints(
                video: web.MediaTrackConstraints(deviceId: deviceId.toJS),
                audio: false.toJS,
              ),
            )
            .toDart;
      } else {
        try {
          stream = await mediaDevices
              .getUserMedia(
                web.MediaStreamConstraints(
                  video: web.MediaTrackConstraints(
                    facingMode: 'environment'.toJS,
                  ),
                  audio: false.toJS,
                ),
              )
              .toDart;
        } catch (_) {
          stream = await mediaDevices
              .getUserMedia(
                web.MediaStreamConstraints(
                  video: true.toJS,
                  audio: false.toJS,
                ),
              )
              .toDart;
        }
      }

      if (!mounted) {
        for (final track in stream.getTracks().toDart) {
          track.stop();
        }
        return;
      }

      _mediaStream = stream;
      final video = _videoElement;
      if (video != null) {
        video.srcObject = stream;
        await video.play().toDart;
      }

      try {
        final devices = await mediaDevices.enumerateDevices().toDart;
        final cameras = devices.toDart
            .where((d) => d.kind == 'videoinput')
            .toList();
        if (mounted && cameras.isNotEmpty) {
          _videoDevices = cameras;
          if (deviceId != null) {
            final idx = cameras.indexWhere((d) => d.deviceId == deviceId);
            if (idx != -1) _selectedDeviceIndex = idx;
          }
        }
      } catch (_) {
        // Abaikan jika browser membatasi enumerateDevices.
      }

      if (mounted) {
        setState(() {
          _isInitializing = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = _formatWebCameraError(e);
      });
    }
  }

  String _formatWebCameraError(Object error) {
    final msg = error.toString();
    if (msg.contains('NotAllowedError') || msg.contains('PermissionDenied')) {
      return 'Izin kamera ditolak oleh browser. Klik ikon kamera di address bar Chrome lalu izinkan akses kamera, kemudian tekan Coba Lagi.';
    }
    if (msg.contains('NotFoundError') || msg.contains('DevicesNotFound')) {
      return 'Perangkat kamera/webcam tidak ditemukan pada perangkat ini. Pastikan kamera terpasang atau gunakan tombol Galeri.';
    }
    if (msg.contains('NotReadableError') || msg.contains('TrackStartError')) {
      return 'Kamera sedang digunakan oleh aplikasi lain. Tutup aplikasi tersebut lalu tekan Coba Lagi.';
    }
    if (msg.contains('SecurityError') || !web.window.isSecureContext) {
      return 'Browser hanya mengizinkan akses kamera pada localhost atau HTTPS.';
    }
    return 'Tidak dapat membuka kamera browser: $msg';
  }

  Future<void> _switchCamera() async {
    if (_videoDevices.length < 2 || _isInitializing) return;
    final nextIndex = (_selectedDeviceIndex + 1) % _videoDevices.length;
    _selectedDeviceIndex = nextIndex;
    await _startCamera(deviceId: _videoDevices[nextIndex].deviceId);
  }

  void _captureFrame() {
    if (_isTakingPhoto || _isInitializing) return;
    final video = _videoElement;
    if (video == null || video.videoWidth <= 0 || video.videoHeight <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.warning,
          content: Text(
            'Kamera masih memuat gambar, tunggu sebentar lalu coba lagi.',
          ),
        ),
      );
      return;
    }

    setState(() => _isTakingPhoto = true);

    try {
      const maxDimension = 720;
      final srcW = video.videoWidth;
      final srcH = video.videoHeight;
      final scale = math.min(1.0, maxDimension / math.max(srcW, srcH));
      final targetW = math.max(1, (srcW * scale).round());
      final targetH = math.max(1, (srcH * scale).round());

      final canvas =
          web.document.createElement('canvas') as web.HTMLCanvasElement;
      canvas.width = targetW;
      canvas.height = targetH;

      final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
      if (ctx == null) {
        throw StateError('Canvas 2D context tidak tersedia.');
      }

      ctx.drawImage(video, 0, 0, targetW, targetH);
      final dataUrl = canvas.toDataURL('image/jpeg', 0.78.toJS);
      final commaIdx = dataUrl.indexOf(',');
      if (commaIdx == -1 || commaIdx + 1 >= dataUrl.length) {
        throw StateError('Gagal mengonversi hasil foto kamera.');
      }

      final base64Str = dataUrl.substring(commaIdx + 1);
      _stopCurrentStream();
      Navigator.of(context).pop(base64Str);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isTakingPhoto = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('Gagal memotret dari kamera: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryRedSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: AppColors.primaryRed,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kamera Langsung',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Arahkan kamera ke barang lalu tekan Jepret Foto',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_videoDevices.length > 1)
                    IconButton(
                      tooltip: 'Ganti Kamera',
                      onPressed: _isInitializing ? null : _switchCamera,
                      icon: const Icon(
                        Icons.cameraswitch_rounded,
                        color: AppColors.primaryRed,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () {
                      _stopCurrentStream();
                      Navigator.of(context).pop(null);
                    },
                    icon: const Icon(Icons.close, color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  height: 300,
                  color: const Color(0xFF111827),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_errorMessage == null)
                        HtmlElementView(viewType: _viewType),
                      if (_isInitializing && _errorMessage == null)
                        const ColoredBox(
                          color: Color(0xCC111827),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(
                                  color: AppColors.primaryRed,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'Mengaktifkan kamera perangkat...',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_errorMessage != null)
                        Container(
                          color: AppColors.background,
                          padding: const EdgeInsets.all(20),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.videocam_off_rounded,
                                  color: AppColors.danger,
                                  size: 38,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                OutlinedButton.icon(
                                  onPressed: () => _startCamera(),
                                  icon: const Icon(Icons.refresh, size: 18),
                                  label: const Text('Coba Lagi'),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        _stopCurrentStream();
                        Navigator.of(context).pop(null);
                      },
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed:
                          (_isInitializing ||
                              _isTakingPhoto ||
                              _errorMessage != null)
                          ? null
                          : _captureFrame,
                      icon: const Icon(Icons.camera_rounded, size: 20),
                      label: Text(
                        _isTakingPhoto ? 'Menyimpan...' : 'Jepret Foto',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
