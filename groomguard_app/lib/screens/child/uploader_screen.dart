import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'dart:convert';
import '../../database/shared_prefs_helper.dart';

class UploaderScreen extends StatefulWidget {
  const UploaderScreen({Key? key}) : super(key: key);

  @override
  State<UploaderScreen> createState() => _UploaderScreenState();
}

class _UploaderScreenState extends State<UploaderScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;
  bool _isBlocked = false;
  String _blockReason = "";

  void _simulateUpload() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 50);
    if (image == null) return;

    setState(() {
      _isUploading = true;
      _isBlocked = false;
    });

    try {
      const apiKey = "AIzaSyBhUSEc1OiXhtCRME_T7axnedf4tZlF1oI"; // User's API Key
      final model = GenerativeModel(model: 'gemini-1.5-flash', apiKey: apiKey);
      
      final imageBytes = await image.readAsBytes();
      final prompt = TextPart('''
        Analyze this image for Future Exploitation Risk by child predators.
        Assess the image as a Cybersecurity Threat Assessor. Look for:
        1. Deepfake Susceptibility: Is it a high-resolution, forward-facing face that can easily be scraped for deepfake/face-swapping generation?
        2. PII / Stalking Risk: Are there school uniforms, nametags, or identifiable landmarks?
        3. Contextual Risk: Is the pose or clothing easily exploited or morphed by bad actors?
        
        Calculate an 'exploitation_probability' (0 to 100). If it's over 60, set 'permit_upload' to false.
        
        Return ONLY a raw JSON string like this:
        {
          "permit_upload": boolean,
          "exploitation_probability": number,
          "risk_factors": ["Reason 1", "Reason 2"],
          "child_nudge": "Conversational warning explaining why the photo is dangerous"
        }
      ''');
      
      final response = await model.generateContent([
        Content.multi([prompt, DataPart('image/jpeg', imageBytes)])
      ]);

      String res = response.text ?? '{"permit_upload": true}';
      res = res.replaceAll('```json', '').replaceAll('```', '').trim();
      final data = jsonDecode(res);

      if (!mounted) return;
      setState(() {
        _isUploading = false;
        bool permit = data['permit_upload'] ?? true;
        
        if (!permit) {
          _isBlocked = true;
          int prob = data['exploitation_probability'] ?? 100;
          List<dynamic> risks = data['risk_factors'] ?? [];
          String nudge = data['child_nudge'] ?? "High exploitation risk.";
          
          _blockReason = "Exploitation Risk: $prob%\nFactors: \${risks.join(', ')}\n\n$nudge";
          _showInterceptAlert(_blockReason);
          
          // Log Critical Alert to Parent DB
          SharedPrefsHelper.saveAlert(
            title: "Future Exploitation Risk Blocked",
            reason: "AI prevented an upload with a $prob% exploitation probability. Factors: \${risks.join(', ')}",
            riskLevel: prob > 80 ? "Critical" : "High",
            category: "Deepfake Guard",
          );
        } else {
          _isBlocked = false;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Image securely uploaded!", style: TextStyle(color: Colors.green))));
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isUploading = false;
        _isBlocked = true;
      });
      _showInterceptAlert("AI Server error. Upload blocked for safety. $e");
    }
  }

  void _showInterceptAlert(String reason) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2D2D44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.block, color: Colors.redAccent),
            SizedBox(width: 10),
            Text("Content Blocked", style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Text(
          "AI Content Guard has intercepted this upload. $reason",
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Dismiss", style: TextStyle(color: Colors.redAccent)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_upload_outlined, size: 80, color: Colors.deepPurpleAccent),
              const SizedBox(height: 20),
              const Text(
                "Social Media Uploader",
                style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                "Simulate uploading a photo to a public feed. AI Content Guard actively scans all outgoing media.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 16),
              ),
              const SizedBox(height: 40),
              if (_isUploading)
                const Column(
                  children: [
                    CircularProgressIndicator(color: Colors.deepPurpleAccent),
                    SizedBox(height: 20),
                    Text("AI scanning for explicit material...", style: TextStyle(color: Colors.white70)),
                  ],
                )
              else
                ElevatedButton.icon(
                  icon: const Icon(Icons.add_a_photo, color: Colors.white),
                  label: const Text("Select & Upload Photo", style: TextStyle(color: Colors.white, fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  onPressed: _simulateUpload,
                ),
              if (_isBlocked) ...[
                const SizedBox(height: 30),
                const Text(
                  "Upload permanently blocked by local AI.",
                  style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                ),
              ]
            ],
          ),
        ),
      ),
    );
  }
}
