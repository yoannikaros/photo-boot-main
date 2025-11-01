import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:async';
import 'camera_template_reverse_page.dart';

class DualCameraPage extends StatefulWidget {
  const DualCameraPage({super.key});

  @override
  State<DualCameraPage> createState() => _DualCameraPageState();
}

class _DualCameraPageState extends State<DualCameraPage> with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _floatingAnimation;
  CameraController? _cameraController1;
  CameraController? _cameraController2;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized2 = false;
  
  // Countdown variables
  Timer? _countdownTimer;
  int _countdownSeconds = 5;
  bool _isCountingDown = false;
  bool _showCountdown = false;

  @override
  void initState() {
    super.initState();
    
    _animationController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);
    
    _floatingAnimation = Tween<double>(
      begin: -10.0,
      end: 10.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    _initializeCameras();
  }

  Future<void> _initializeCameras() async {
    try {
      _cameras = await availableCameras();
      if (_cameras!.isNotEmpty) {
        // Find all front cameras
        List<CameraDescription> frontCameras = _cameras!
            .where((camera) => camera.lensDirection == CameraLensDirection.front)
            .toList();
        
        // If we have at least one front camera, use it for both controllers
        // If we have multiple front cameras, use different ones
        if (frontCameras.isNotEmpty) {
          CameraDescription frontCamera1 = frontCameras.first;
          CameraDescription frontCamera2 = frontCameras.length > 1 
              ? frontCameras[1] 
              : frontCameras.first;
          
          // Initialize first camera
          _cameraController1 = CameraController(
            frontCamera1,
            ResolutionPreset.medium,
            enableAudio: false,
          );
          
          // Initialize second camera
          _cameraController2 = CameraController(
            frontCamera2,
            ResolutionPreset.medium,
            enableAudio: false,
          );
          
          await _cameraController1!.initialize();
          await _cameraController2!.initialize();
          
          if (mounted) {
             setState(() {
               _isCameraInitialized2 = true;
             });
             
             // Auto-start countdown after a short delay to let UI stabilize
             Future.delayed(const Duration(milliseconds: 1000), () {
               if (mounted && !_isCountingDown) {
                 _startCountdown();
               }
             });
           }
        }
      }
    } catch (e) {
      debugPrint('Error initializing cameras: $e');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _cameraController1?.dispose();
    _cameraController2?.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    if (_isCountingDown) return;
    
    setState(() {
      _isCountingDown = true;
      _showCountdown = true;
      _countdownSeconds = 5;
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _countdownSeconds--;
      });

      if (_countdownSeconds <= 0) {
        timer.cancel();
        _captureAndNavigate();
      }
    });
  }

  Future<void> _captureAndNavigate() async {
    if (_cameraController2 == null || !_cameraController2!.value.isInitialized) {
      return;
    }

    try {
      // Capture photo from camera 2
      final image = await _cameraController2!.takePicture();
      final directory = await getApplicationDocumentsDirectory();
      final imagePath = '${directory.path}/dual_camera_${DateTime.now().millisecondsSinceEpoch}.jpg';
      
      // Copy the captured image to permanent location
      await File(image.path).copy(imagePath);

      setState(() {
        _isCountingDown = false;
        _showCountdown = false;
      });

      // Navigate to CameraTemplateReversePage with captured image
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CameraTemplateReversePage(
              capturedImagePath: imagePath,
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error capturing photo: $e');
      setState(() {
        _isCountingDown = false;
        _showCountdown = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              Colors.white,
              Color(0xFFDC143C), // Red
              Color(0xFF1E90FF), // Blue
              Color(0xFFFFD700), // Yellow
            ],
            stops: [0.0, 0.59, 0.75, 0.85, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top Navigation Bar
              _buildTopNavigation(),
              
              // Main Content
              Expanded(
                child: Row(
                  children: [
                    // Left side - Dual cameras
                    Expanded(
                      flex: 1,
                      child: _buildDualCameraSection(),
                    ),
                    
                    // Right side - Call to action
                    Expanded(
                      flex: 1,
                      child: _buildCallToActionSection(),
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

  Widget _buildTopNavigation() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Logo
          Row(
            children: [
              Image.asset(
                'assets/images/logo.png',
                width: 100,
              ),
            ],
          ),
          
          const Spacer(),
          
          // Navigation Menu
          Row(
            children: [
              _buildNavItem('Beranda', false),
              const SizedBox(width: 30),
              _buildNavItem('Dual Camera', true),
              const SizedBox(width: 30),
              _buildNavItem('Fitur', false),
              const SizedBox(width: 30),
              _buildNavItem('Blog', false),
              const SizedBox(width: 40),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC143C), // Red
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFDC143C).withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Text(
                  'Mulai',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(String title, bool isActive) {
    return Text(
      title,
      style: TextStyle(
        color: isActive ? const Color(0xFFDC143C) : Colors.grey[600],
        fontSize: 16,
        fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }

  Widget _buildDualCameraSection() {
    return AnimatedBuilder(
      animation: _floatingAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _floatingAnimation.value),
          child: Container(
            padding: const EdgeInsets.all(40),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [

                  // Second Camera
                  Container(
                    width: 450,
                    height: 500,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 30,
                          offset: const Offset(0, 15),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: _buildCameraPreview(
                        _cameraController2,
                        _isCameraInitialized2,
                        'Kamera Depan 1',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCameraPreview(CameraController? controller, bool isInitialized, String label) {
    if (isInitialized && controller != null) {
      return Stack(
        children: [
          // Camera Preview
          Positioned.fill(
            child: Transform.rotate(
              angle: 1.5708, // +90 degrees in radians to rotate clockwise
              child: Center(
                child: AspectRatio(
                  aspectRatio: controller.value.aspectRatio,
                  child: CameraPreview(controller),
                ),
              ),
            ),
          ),
          
          // Overlay with camera info
          Positioned(
            bottom: 10,
            left: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      );
    } else {
      return Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1E90FF), // Blue
              Color(0xFF4169E1), // Royal Blue
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
              const SizedBox(height: 12),
              Text(
                'Menginisialisasi $label...',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  Widget _buildCameraPreviewCropped(CameraController? controller, bool isInitialized, String label) {
    if (isInitialized && controller != null) {
      return Stack(
        children: [
          // Camera Preview with proper cropping
          Positioned.fill(
            child: Transform.rotate(
              angle: 1.5708, // +90 degrees in radians to rotate clockwise
              child: OverflowBox(
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: controller.value.previewSize!.height,
                    height: controller.value.previewSize!.width,
                    child: CameraPreview(controller),
                  ),
                ),
              ),
            ),
          ),
          
          // Overlay with camera info (optional, can be removed)
          // Positioned(
          //   bottom: 5,
          //   left: 5,
          //   right: 5,
          //   child: Container(
          //     padding: const EdgeInsets.symmetric(
          //       horizontal: 8,
          //       vertical: 4,
          //     ),
          //     decoration: BoxDecoration(
          //       color: Colors.black.withValues(alpha: 0.5),
          //       borderRadius: BorderRadius.circular(10),
          //     ),
          //     child: Text(
          //       label,
          //       style: const TextStyle(
          //         color: Colors.white,
          //         fontSize: 10,
          //         fontWeight: FontWeight.w500,
          //       ),
          //       textAlign: TextAlign.center,
          //     ),
          //   ),
          // ),
       
        ],
      );
    } else {
      return Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1E90FF), // Blue
              Color(0xFF4169E1), // Royal Blue
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
              const SizedBox(height: 8),
              Text(
                'Menginisialisasi $label...',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  Widget _buildCallToActionSection() {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            
            // Template with Camera 2 Preview
            Container(
              width: 350,
              height: 525, // Adjusted height to match template aspect ratio
              margin: const EdgeInsets.only(bottom: 30),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 25,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  children: [
                    // Camera 2 positioned within template shape (behind template)
                    Positioned(
                      // Calculate position based on template coordinates
                      // Original template: 945x1417, shape: x=41.125, y=242.125, w=890.75, h=950.25
                      // Container: 350x525
                      left: (41.125 / 945.0) * 350, // ~15.3
                      top: (242.125 / 1417.0) * 525, // ~89.7
                      width: (890.75 / 945.0) * 350, // ~330.0
                      height: (950.25 / 1417.0) * 525, // ~352.0
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: _buildCameraPreviewCropped(
                          _cameraController2,
                          _isCameraInitialized2,
                          '',
                        ),
                      ),
                    ),
                    
                    // Template image in front (overlay)
                    Positioned.fill(
                      child: Image.asset(
                        'assets/images/template.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                    
                    // Countdown overlay
                    if (_showCountdown)
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _countdownSeconds.toString(),
                                  style: const TextStyle(
                                    fontSize: 80,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                const Text(
                                  'Bersiap untuk foto!',
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.white,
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
            ),
            
            // Status text when not counting down
            if (!_isCountingDown && _isCameraInitialized2)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Text(
                  'Foto otomatis akan dimulai setelah kamera siap',
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF666666),
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }

}