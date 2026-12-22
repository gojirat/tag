import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'widgets.dart';

/// Displays the live rear camera feed for AR gameplay, falling back cleanly
/// to a stylized dark neon arena backdrop when camera hardware/permissions
/// are unavailable (e.g., desktop or emulator without camera).
class CameraLayer extends StatefulWidget {
  const CameraLayer({super.key, this.yaw = 0, this.pitch = 0});

  final double yaw;
  final double pitch;

  @override
  State<CameraLayer> createState() => _CameraLayerState();
}

class _CameraLayerState extends State<CameraLayer> {
  CameraController? _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) return;
      final back = cams.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cams.first,
      );
      final ctrl = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _controller = ctrl;
        _ready = true;
      });
    } catch (_) {
      // Gracefully keep simulated AR backdrop.
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_ready && _controller != null && _controller!.value.isInitialized) {
      return SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: _controller!.value.previewSize?.height ?? 1,
            height: _controller!.value.previewSize?.width ?? 1,
            child: CameraPreview(_controller!),
          ),
        ),
      );
    }

    return CustomPaint(
      painter: _SimulatedArenaPainter(yaw: widget.yaw, pitch: widget.pitch),
      child: const SizedBox.expand(),
    );
  }
}

class _SimulatedArenaPainter extends CustomPainter {
  _SimulatedArenaPainter({required this.yaw, required this.pitch});

  final double yaw;
  final double pitch;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF05081A), Color(0xFF10193F), Color(0xFF19123B)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);

    final horizonY = size.height * (0.56 - pitch * 0.65);

    // Subtle arena skyline blocks shifted by yaw for parallax feel.
    final shift = (yaw * 220) % size.width;
    final wallPaint = Paint()..color = const Color(0xFF0A122E);
    final edgeCyan = Paint()
      ..color = LLColors.cyan.withValues(alpha: 0.22)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final edgePink = Paint()
      ..color = LLColors.pink.withValues(alpha: 0.2)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    for (var i = -1; i < 6; i++) {
      final bx = i * (size.width / 4) - shift;
      final bh = 55.0 + (i.abs() % 3) * 34;
      final rect = Rect.fromLTWH(bx, horizonY - bh, size.width / 5, bh);
      canvas.drawRect(rect, wallPaint);
      canvas.drawRect(rect, i.isEven ? edgeCyan : edgePink);
    }

    // Perspective floor grid.
    final gridPaint = Paint()
      ..color = LLColors.cyan.withValues(alpha: 0.16)
      ..strokeWidth = 1.0;

    for (var i = 1; i <= 8; i++) {
      final t = i / 8;
      final y = horizonY + (size.height - horizonY) * (t * t);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (var i = -6; i <= 6; i++) {
      final topX = size.width * 0.5 + i * 28 - (yaw * 40) % 28;
      final botX = size.width * 0.5 + i * 115 - (yaw * 160) % 115;
      canvas.drawLine(Offset(topX, horizonY), Offset(botX, size.height), gridPaint);
    }

    // Horizon glow line.
    canvas.drawLine(
      Offset(0, horizonY),
      Offset(size.width, horizonY),
      Paint()
        ..color = LLColors.pink.withValues(alpha: 0.45)
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant _SimulatedArenaPainter oldDelegate) =>
      oldDelegate.yaw != yaw || oldDelegate.pitch != pitch;
}
