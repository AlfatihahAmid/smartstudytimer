import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/qr_template.dart';
import 'qr_generator_screen.dart';

class QRScannerScreen extends StatefulWidget {
  final Function(QRStudyTemplate?)? onScanned;
  const QRScannerScreen({super.key, this.onScanned});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  final TextEditingController _qrController = TextEditingController();
  QRStudyTemplate? scannedTemplate;
  String _error = '';
  bool _isProcessing = false;
  bool _isCameraActive = true;
  MobileScannerController? _scannerController;
  bool _isScanning = false;
  bool _hasPermission = false;
  bool _isCameraReady = false;

  @override
  void initState() {
    super.initState();
    _initScanner();
  }

  Future<void> _initScanner() async {
    try {
      _scannerController = MobileScannerController(
        formats: [BarcodeFormat.qrCode],
        detectionSpeed: DetectionSpeed.normal,
      );

      await _scannerController?.start();
      setState(() {
        _hasPermission = true;
        _isCameraReady = true;
      });

      print('✅ Camera initialized successfully');
    } catch (e) {
      print('❌ Camera initialization error: $e');
      setState(() {
        _hasPermission = false;
        _isCameraReady = false;
        _error = 'Camera error: $e';
      });
    }
  }

  @override
  void dispose() {
    _qrController.dispose();
    _scannerController?.dispose();
    super.dispose();
  }

  void _processQRData(String data) {
    if (_isProcessing || _isScanning) return;

    setState(() {
      _isScanning = true;
    });

    print('🔍 QR Data detected: $data');

    if (data.isEmpty) {
      setState(() {
        _error = 'Invalid QR data';
        _isScanning = false;
      });
      return;
    }

    if (!data.startsWith('STUDY|')) {
      setState(() {
        _error = 'Invalid QR data. Must start with "STUDY|"';
        _isScanning = false;
      });
      HapticFeedback.heavyImpact();
      return;
    }

    try {
      final template = QRStudyTemplate.fromQRString(data);
      setState(() {
        scannedTemplate = template;
        _error = '';
        _isProcessing = true;
        _isScanning = false;
        _qrController.text = data;
      });

      _scannerController?.stop();
      HapticFeedback.mediumImpact();
      _processAndNavigate(template);

    } catch (e) {
      print('❌ QR Processing error: $e');
      setState(() {
        _error = 'Invalid QR data format';
        _isScanning = false;
      });
      HapticFeedback.heavyImpact();
    }
  }

  void _processAndNavigate(QRStudyTemplate template) {
    if (widget.onScanned != null) {
      widget.onScanned!(template);
    }

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        Navigator.of(context).pop();
      }
    });
  }

  void _pasteFromClipboard() async {
    final clipboard = await Clipboard.getData(Clipboard.kTextPlain);
    if (clipboard?.text != null) {
      setState(() {
        _qrController.text = clipboard!.text!;
        _error = '';
        _isCameraActive = false;
      });
      _scannerController?.stop();
      _processQRData(_qrController.text);
    }
  }

  void _switchToManualInput() {
    setState(() {
      _isCameraActive = false;
    });
    _scannerController?.stop();
  }

  void _switchToCamera() async {
    setState(() {
      _isCameraActive = true;
      _error = '';
    });
    try {
      await _scannerController?.start();
      setState(() {
        _isCameraReady = true;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to start camera: $e';
        _isCameraReady = false;
      });
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing || _isScanning) return;

    print('📷 Barcode detected: ${capture.barcodes.length} barcodes');

    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final String? data = barcode.rawValue;
      if (data != null) {
        print('✅ QR Code: $data');
        _processQRData(data);
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEDDEF3),
      appBar: AppBar(
        title: const Text(
          'Scan QR Code',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
            color: Colors.deepPurple,
          ),
        ),
        backgroundColor: const Color(0xFFEDDEF3),
        foregroundColor: Colors.deepPurple,
        centerTitle: true,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF5B3C6A)),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code, color: Color(0xFF5B3C6A)),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => QRGeneratorScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              // Toggle Buttons
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: _switchToCamera,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _isCameraActive
                                ? const Color(0xFF5B3C6A)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.camera_alt,
                                color: _isCameraActive
                                    ? Colors.white
                                    : const Color(0xFF5B3C6A),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Camera',
                                style: TextStyle(
                                  color: _isCameraActive
                                      ? Colors.white
                                      : const Color(0xFF5B3C6A),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: _switchToManualInput,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: !_isCameraActive
                                ? const Color(0xFF5B3C6A)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.keyboard,
                                color: !_isCameraActive
                                    ? Colors.white
                                    : const Color(0xFF5B3C6A),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Manual',
                                style: TextStyle(
                                  color: !_isCameraActive
                                      ? Colors.white
                                      : const Color(0xFF5B3C6A),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // QR Scanner Camera
              if (_isCameraActive)
                Container(
                  height: 350,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      children: [
                        if (_scannerController != null && _isCameraReady)
                          MobileScanner(
                            controller: _scannerController!,
                            onDetect: _onDetect,
                            errorBuilder: (context, error, child) {
                              print('❌ MobileScanner error: $error');
                              return Container(
                                color: Colors.black,
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.error_outline,
                                        color: Colors.red.shade300,
                                        size: 50,
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'Camera Error',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Please check camera permission',
                                        style: TextStyle(
                                          color: Colors.grey.shade400,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      ElevatedButton(
                                        onPressed: () {
                                          _initScanner();
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF5B3C6A),
                                          foregroundColor: Colors.white,
                                        ),
                                        child: const Text('Retry'),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          )
                        else
                          Container(
                            color: Colors.black,
                            child: const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                  SizedBox(height: 16),
                                  Text(
                                    'Starting camera...',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        // Corner indicators
                        Positioned(
                          top: 20,
                          left: 20,
                          child: _buildCornerIndicator(const Color(0xFF5B3C6A), true, true),
                        ),
                        Positioned(
                          top: 20,
                          right: 20,
                          child: _buildCornerIndicator(const Color(0xFF5B3C6A), false, true),
                        ),
                        Positioned(
                          bottom: 20,
                          left: 20,
                          child: _buildCornerIndicator(const Color(0xFF5B3C6A), true, false),
                        ),
                        Positioned(
                          bottom: 20,
                          right: 20,
                          child: _buildCornerIndicator(const Color(0xFF5B3C6A), false, false),
                        ),
                        // Center instruction
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.qr_code_scanner,
                                color: Colors.white.withOpacity(0.3),
                                size: 80,
                              ),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.6),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  _isScanning ? 'Processing...' : 'Scan QR Code',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Error message overlay
                        if (_error.isNotEmpty)
                          Positioned(
                            bottom: 60,
                            left: 20,
                            right: 20,
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _error,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _error = '';
                                      });
                                    },
                                    child: const Icon(
                                      Icons.close,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

              // Manual Input Section
              if (!_isCameraActive) ...[
                const SizedBox(height: 8),
                Text(
                  'Enter QR Data Manually',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF5B3C6A),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _qrController,
                    maxLines: 4,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Paste QR Data Here',
                      hintStyle: TextStyle(
                        fontSize: 15,
                        color: Colors.grey.shade400,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.all(16),
                      prefixIcon: const Icon(
                        Icons.qr_code,
                        color: Color(0xFF5B3C6A),
                        size: 28,
                      ),
                      errorText: _error.isNotEmpty ? _error : null,
                      errorStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.paste, color: Color(0xFF686292)),
                        onPressed: _pasteFromClipboard,
                        tooltip: 'Paste from clipboard',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isProcessing ? null : () => _processQRData(_qrController.text),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5B3C6A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 4,
                      shadowColor: const Color(0xFF5B3C6A).withOpacity(0.3),
                    ),
                    child: _isProcessing
                        ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Text(
                      'Scan QR Data',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Scanned Result Card
              if (scannedTemplate != null && !_isProcessing)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.green.shade300,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '✅ Scanned Successfully!',
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              '${scannedTemplate!.subject} • ${scannedTemplate!.durationMinutes}min',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF5B3C6A),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'OK',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              if (_isProcessing && !_isScanning)
                const Center(
                  child: Column(
                    children: [
                      SizedBox(height: 20),
                      CircularProgressIndicator(
                        color: Color(0xFF5B3C6A),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Processing...',
                        style: TextStyle(
                          color: Color(0xFF5B3C6A),
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCornerIndicator(Color color, bool isLeft, bool isTop) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        border: Border(
          top: isTop ? BorderSide(color: color, width: 4) : BorderSide.none,
          bottom: !isTop ? BorderSide(color: color, width: 4) : BorderSide.none,
          left: isLeft ? BorderSide(color: color, width: 4) : BorderSide.none,
          right: !isLeft ? BorderSide(color: color, width: 4) : BorderSide.none,
        ),
      ),
    );
  }
}