import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class LauncherScreen extends StatefulWidget {
  const LauncherScreen({Key? key}) : super(key: key);

  @override
  State<LauncherScreen> createState() => _LauncherScreenState();
}

class _LauncherScreenState extends State<LauncherScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isAnalyzing = false;

  void _launchApp(String appName, String expectedAge) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2D2D44),
        title: const Row(
          children: [
            Icon(Icons.face, color: Colors.blueAccent),
            SizedBox(width: 10),
            Text("Verification Required", style: TextStyle(color: Colors.white, fontSize: 16)),
          ],
        ),
        content: Text(
          "To open $appName, GroomGuard needs to verify you are $expectedAge+. Please take a quick selfie to unlock the app.",
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            onPressed: () {
              Navigator.pop(ctx);
              _takeSelfie(appName, expectedAge);
            },
            child: const Text("Camera Scan", style: TextStyle(color: Colors.white)),
          ),
        ],
      )
    );
  }

  void _takeSelfie(String appName, String ageReq) async {
    // Heavily compressing the image to ~50KB so free cloud tunnels don't drop the upload connection!
    final XFile? image = await _picker.pickImage(
      source: ImageSource.camera, 
      preferredCameraDevice: CameraDevice.front,
      imageQuality: 30,
      maxWidth: 600,
    );
    if (image == null) return;

    setState(() => _isAnalyzing = true);

    try {
      // Live Camera processing to Base64
      List<int> imageBytes = await image.readAsBytes();
      String base64Image = base64Encode(imageBytes);

      // Perform real-time age verification against the local DeepFace backend
      final response = await http.post(
        Uri.parse('https://YOUR_SERVEO_URL.serveo.net/api/verify-age'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"image": base64Image}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          int estimatedAge = (data['estimated_age'] as num).toInt();
          int req = int.parse(ageReq);
          bool allowed = estimatedAge >= req;

          setState(() => _isAnalyzing = false);
          _showAIResult(appName, allowed, "DeepFace Live Scan Result: Extracted facial geometry age is $estimatedAge.\n\n${allowed ? 'Age Verification Passed. Access allowed.' : 'Access blocked. App requires age $ageReq+.'}");
        } else {
          setState(() => _isAnalyzing = false);
          _showAIResult(appName, false, "Backend AI Error: ${data['error']}");
        }
      } else {
        setState(() => _isAnalyzing = false);
        _showAIResult(appName, false, "Server Error: ${response.statusCode}");
      }
    } catch (e) {
      setState(() => _isAnalyzing = false);
      _showAIResult(appName, false, "Camera/Network Error: $e");
    }
  }

  void _showAIResult(String appName, bool allowed, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2D2D44),
        title: Row(
          children: [
            Icon(allowed ? Icons.check_circle : Icons.block, color: allowed ? Colors.green : Colors.redAccent),
            const SizedBox(width: 10),
            Text(allowed ? "Access Granted" : "Access Denied", style: const TextStyle(color: Colors.white)),
          ],
        ),
        content: Text(message, style: const TextStyle(color: Colors.white70)),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: allowed ? Colors.green : Colors.redAccent),
            onPressed: () => Navigator.pop(ctx),
            child: const Text("OK", style: TextStyle(color: Colors.white)),
          )
        ],
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isAnalyzing) ...[
            const LinearProgressIndicator(color: Colors.blueAccent, backgroundColor: Colors.transparent),
            const SizedBox(height: 20),
            const Center(child: Text("Processing Face Data securely via Python DeepFace...", style: TextStyle(color: Colors.blueAccent))),
            const SizedBox(height: 20),
          ],
          const Text("Safe App Launcher", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 10),
          const Text("Select an app. Access is strictly gated by Computer Vision Age Verification.", style: TextStyle(color: Colors.white54)),
          const SizedBox(height: 30),
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 20,
              mainAxisSpacing: 20,
              children: [
                _buildAppCard("Instagram", "16", Icons.camera_alt, Colors.pinkAccent),
                _buildAppCard("Roblox", "9", Icons.videogame_asset, Colors.deepPurpleAccent),
                _buildAppCard("Discord", "16", Icons.chat, Colors.indigoAccent),
                _buildAppCard("TikTok", "16", Icons.music_note, Colors.white60),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildAppCard(String name, String age, IconData icon, Color color) {
    return GestureDetector(
      onTap: () => _launchApp(name, age),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1F1F33),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3), width: 1),
          boxShadow: [
            BoxShadow(color: color.withOpacity(0.1), blurRadius: 10, spreadRadius: 2),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 15),
            Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(10)),
              child: Text("Age $age+", style: const TextStyle(color: Colors.white70, fontSize: 12)),
            )
          ],
        ),
      ),
    );
  }
}
