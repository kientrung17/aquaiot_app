import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> with SingleTickerProviderStateMixin {
  final MobileScannerController controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );

  bool _isProcessing = false;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isNotEmpty) {
      final barcode = barcodes.first;
      if (barcode.rawValue != null && barcode.rawValue!.isNotEmpty) {
        setState(() => _isProcessing = true);
        HapticFeedback.heavyImpact();
        controller.stop();
        Navigator.pop(context, barcode.rawValue);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Camera View
          MobileScanner(
            controller: controller,
            onDetect: _onDetect,
          ),
          
          // 2. Custom Overlay Cutout
          CustomPaint(
            painter: ScannerOverlayPainter(),
            child: SizedBox(
              width: MediaQuery.of(context).size.width,
              height: MediaQuery.of(context).size.height,
            ),
          ),

          // 3. Animated Scan Line
          AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              final size = MediaQuery.of(context).size;
              final rectSize = size.width * 0.7;
              final topOffset = (size.height - rectSize) / 2;
              
              return Positioned(
                top: topOffset + (_animationController.value * rectSize),
                left: (size.width - rectSize) / 2,
                child: Container(
                  width: rectSize,
                  height: 3,
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.cyanAccent.withOpacity(0.5),
                        blurRadius: 10,
                        spreadRadius: 2,
                      )
                    ],
                  ),
                ),
              );
            },
          ),

          // 4. Header UI
          Positioned(
            top: 50,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                  onPressed: () => Navigator.pop(context, null),
                ),
                const Text(
                  'Quét thiết bị',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.flash_on, color: Colors.white),
                  onPressed: () => controller.toggleTorch(),
                ),
              ],
            ),
          ),
          
          // 5. Footer Text
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Column(
              children: const [
                Icon(Icons.qr_code_scanner, color: Colors.white70, size: 40),
                SizedBox(height: 16),
                Text(
                  'Di chuyển Camera vào vùng QR Code\nđể kết nối thiết bị',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rectSize = size.width * 0.7;
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: rectSize,
      height: rectSize,
    );

    final bgPaint = Paint()
      ..color = Colors.black.withOpacity(0.7)
      ..style = PaintingStyle.fill;

    // Draw background with a cutout
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
        Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(20))),
      ),
      bgPaint,
    );

    // Draw 4 corners
    final cornerPaint = Paint()
      ..color = Colors.cyanAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    final length = rectSize * 0.15;
    
    // Top-Left
    canvas.drawLine(rect.topLeft, rect.topLeft.translate(length, 0), cornerPaint);
    canvas.drawLine(rect.topLeft, rect.topLeft.translate(0, length), cornerPaint);
    // Top-Right
    canvas.drawLine(rect.topRight, rect.topRight.translate(-length, 0), cornerPaint);
    canvas.drawLine(rect.topRight, rect.topRight.translate(0, length), cornerPaint);
    // Bottom-Left
    canvas.drawLine(rect.bottomLeft, rect.bottomLeft.translate(length, 0), cornerPaint);
    canvas.drawLine(rect.bottomLeft, rect.bottomLeft.translate(0, -length), cornerPaint);
    // Bottom-Right
    canvas.drawLine(rect.bottomRight, rect.bottomRight.translate(-length, 0), cornerPaint);
    canvas.drawLine(rect.bottomRight, rect.bottomRight.translate(0, -length), cornerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
