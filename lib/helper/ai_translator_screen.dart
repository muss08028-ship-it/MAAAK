import 'package:flutter/material.dart';
import 'package:camera/camera.dart';

class AiTranslatorScreen extends StatefulWidget {
  const AiTranslatorScreen({super.key});

  @override
  State<AiTranslatorScreen> createState() => _AiTranslatorScreenState();
}

class _AiTranslatorScreenState extends State<AiTranslatorScreen> with WidgetsBindingObserver {
  CameraController? controller;
  List<CameraDescription>? cameras;
  int selectedCameraIndex = 0;
  bool isTyping = false; // لمتابعة إذا كان المستخدم بيكتب
  final TextEditingController _textController = TextEditingController(text: "I need help with...");

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // 👈 بنراقب الشاشة عشان نقفل الكاميرا لما يخرج
    _setupCamera();
  }

  // ==========================================
  // ✨ إعداد الكاميرا
  // ==========================================
  Future<void> _setupCamera() async {
    try {
      cameras = await availableCameras();
      if (cameras != null && cameras!.isNotEmpty) {
        // بنختار الكاميرا الأمامية كديفولت لو موجودة، لو لأ بنختار الخلفية
        selectedCameraIndex = cameras!.indexWhere((c) => c.lensDirection == CameraLensDirection.front);
        if (selectedCameraIndex == -1) selectedCameraIndex = 0;
        
        await _initCamera(cameras![selectedCameraIndex]);
      }
    } catch (e) {
      debugPrint("Error fetching cameras: $e");
    }
  }

  Future<void> _initCamera(CameraDescription cameraDescription) async {
    if (controller != null) {
      await controller!.dispose(); // بننضف القديمة قبل ما نفتح الجديدة
    }

    controller = CameraController(
      cameraDescription, 
      ResolutionPreset.high,
      enableAudio: false, // 👈 بنقفل المايك من الكاميرا عشان إحنا بنترجم إشارات بس
    );

    try {
      await controller!.initialize();
      if (!mounted) return;
      setState(() {});
    } catch (e) {
      debugPrint("Camera Error: $e");
    }
  }

  void _toggleCamera() {
    if (cameras == null || cameras!.length < 2) return;
    selectedCameraIndex = (selectedCameraIndex + 1) % cameras!.length;
    _initCamera(cameras![selectedCameraIndex]);
  }

  // ==========================================
  // ✨ تنظيف الكاميرا (مهم جداً جداً)
  // ==========================================
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller?.dispose(); // لازم نقفلها عشان البطارية
    _textController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final CameraController? cameraController = controller;
    if (cameraController == null || !cameraController.value.isInitialized) {
      return;
    }

    // لو اليوزر نزل الأبلكيشن تحت، بنقفل الكاميرا. ولما يرجع بنفتحها تاني
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      cameraController.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera(cameraController.description);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. الكاميرا والبرواز
          Center(
            child: Container(
              width: MediaQuery.of(context).size.width * 0.9,
              height: MediaQuery.of(context).size.height * 0.45,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF4A90B2), width: 2),
                borderRadius: BorderRadius.circular(30),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: (controller != null && controller!.value.isInitialized)
                    ? AspectRatio(
                        aspectRatio: controller!.value.aspectRatio,
                        child: CameraPreview(controller!),
                      )
                    : const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(color: Color(0xFF4A90B2)),
                            SizedBox(height: 10),
                            Text("Starting Camera...", style: TextStyle(color: Colors.white70)),
                          ],
                        ),
                      ),
              ),
            ),
          ),

          // 2. الجزء العلوي (العنوان والـ SOS)
          Positioned(
            top: 50,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const CircleAvatar(
                        backgroundColor: Colors.white24,
                        child: Icon(Icons.arrow_back_ios_new, size: 18, color: Colors.white),
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.translate, color: Color(0xFF4A90B2), size: 20),
                    const SizedBox(width: 5),
                    const Text(
                      "AI Translator",
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                  decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(20)),
                  child: const Text("SOS SOS", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),

          // 3. الـ Bottom Sheet المطور (الترجمة والكتابة)
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: MediaQuery.of(context).size.height * 0.45,
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: Column(
                children: [
                  Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)),
                  ),
                  const SizedBox(height: 15),

                  // Listening & Sound Icon
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.circle, color: Colors.blue, size: 10),
                          SizedBox(width: 8),
                          Text("Listening", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      IconButton(
                        icon: const CircleAvatar(
                          backgroundColor: Color(0xFF4A90B2),
                          child: Icon(Icons.volume_up, color: Colors.white, size: 20),
                        ),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Speaking..."), duration: Duration(seconds: 1)),
                          );
                        },
                      ),
                    ],
                  ),

                  // منطقة النص
                  isTyping
                      ? TextField(
                          controller: _textController,
                          autofocus: true,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1A4D7A)),
                          decoration: const InputDecoration(border: InputBorder.none),
                        )
                      : Text(
                          _textController.text,
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF1A4D7A)),
                        ),

                  const SizedBox(height: 20),

                  // زراير Clear و Save
                  Row(
                    children: [
                      Expanded(
                        child: _buildActionBtn(Icons.cancel_outlined, "Clear", () {
                          setState(() { _textController.text = ""; });
                        }),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildActionBtn(Icons.bookmark_outline, "Save", () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Saved to favorites!"), duration: Duration(seconds: 1)),
                          );
                        }),
                      ),
                    ],
                  ),

                  const Spacer(),

                  // التحكم: Type, Record, Flip
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildControlIcon(
                        isTyping ? Icons.keyboard_hide_outlined : Icons.keyboard_alt_outlined,
                        isTyping ? "Done" : "Type",
                        () => setState(() => isTyping = !isTyping),
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: const BoxDecoration(color: Color(0xFF1A4D7A), shape: BoxShape.circle),
                        child: const Icon(Icons.videocam, color: Colors.white, size: 35),
                      ),
                      _buildControlIcon(Icons.flip_camera_ios_outlined, "Flip", _toggleCamera),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBtn(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(12)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildControlIcon(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: Colors.grey[700], size: 30),
          const SizedBox(height: 5),
          Text(label, style: TextStyle(color: Colors.grey[700], fontSize: 12)),
        ],
      ),
    );
  }
}