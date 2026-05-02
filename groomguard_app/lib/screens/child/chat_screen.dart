import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'gemini_safety_ai.dart';
import '../../database/shared_prefs_helper.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({Key? key}) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _msgController = TextEditingController();
  final List<Map<String, String>> _messages = [];
  bool _isAnalyzing = false;

  void _sendMessage(String text, bool isMe) async {
    if (text.trim().isEmpty) return;
    
    setState(() {
      _messages.add({"sender": isMe ? "me" : "stranger", "text": text});
      _msgController.clear();
      _isAnalyzing = true;
    });

    await _analyzeMessage(text, isMe);
  }

  Future<void> _analyzeMessage(String text, bool isMe) async {
    try {
      final data = await GeminiSafetyAI.analyze(text);
      if (mounted) {
        setState(() { _isAnalyzing = false; });
        if (data['is_flagged'] == true) {
          if (_messages.isNotEmpty) {
             _messages.last['is_toxic'] = 'true';
          }

          if (isMe) {
             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Warning: You are generating a high-risk transmission!', style: TextStyle(color: Colors.orangeAccent))));
          }
          _showEducationalNudge(data);
          
          SharedPrefsHelper.saveAlert(
            title: "Chat Flagged: \${data['category']}",
            reason: data['nudge_for_child'] ?? "Inappropriate message intercepted.",
            riskLevel: data['risk_level'] ?? "High",
            category: data['category'] ?? "Chat Filter",
            normalizedSubstance: data['normalized_substance'],
            intentContext: data['intent_context'],
          );
          
          // Trigger NATIVE Twilio Voice Call Hackathon Demo Route
          try {
            String rLevel = data['risk_level'] ?? "High";
            if (rLevel == "High" || rLevel == "Medium" || rLevel == "Critical") {
              
              String accountSid = 'YOUR_TWILIO_SID';
              String authToken = 'YOUR_TWILIO_AUTH_TOKEN';
              String twilioNumber = '+17712515316';
              String targetNumber = '+919865022866';
              String authStr = base64Encode(utf8.encode('$accountSid:$authToken'));

              var twilioRes = await http.post(
                Uri.parse('https://api.twilio.com/2010-04-01/Accounts/$accountSid/Calls.json'),
                headers: {
                  "Authorization": "Basic \$authStr",
                  "Content-Type": "application/x-www-form-urlencoded"
                },
                body: {
                  "To": targetNumber,
                  "From": twilioNumber,
                  "Twiml": rLevel == "Medium" 
                    ? "<Response><Say voice='alice'>Groom Guard Warning: A moderate threat was detected. Please check the dashboard.</Say></Response>"
                    : "<Response><Say voice='alice'>Emergency Alert. Groom Guard AI has intercepted a critical threat regarding your child. Context: \${data['nudge_for_child'] ?? 'Threat'}. Please review the Dashboard immediately.</Say></Response>"
                }
              ).timeout(const Duration(seconds: 15));
              
              if (twilioRes.statusCode == 201) {
                 ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Twilio Master Ringing Sequence Dispatched!', style: TextStyle(color: Colors.green))));
              } else {
                 ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Twilio Direct Network Auth Error: \${twilioRes.body}', style: const TextStyle(color: Colors.orangeAccent))));
              }
            }
          } catch (e) {
             ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Twilio Native Ping Failed: \$e', style: const TextStyle(color: Colors.redAccent))));
          }
          
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Message analyzed by Gemini: Safe', style: TextStyle(color: Colors.green))));
        }
      }
    } catch (e) {
      if (mounted) {
         setState(() { _isAnalyzing = false; });
         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('AI Network Error: $e', style: const TextStyle(color: Colors.redAccent))));
      }
    }
  }

  Future<void> _simulateSyntheticMedia() async {
    setState(() { _isAnalyzing = true; });
    try {
      final response = await http.post(
        Uri.parse('https://YOUR_SERVEO_URL.serveo.net/api/analyze-media-deepfake'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "type": "audio",
          "filename": "fake_voice_clone.wav"
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        bool isSynthetic = data['is_synthetic'] ?? false;
        
        setState(() {
          _isAnalyzing = false;
          _messages.add({
            "sender": "stranger",
            "text": "Sent a Voice Note \ud83c\udfa4",
            "is_toxic": isSynthetic ? "true" : "false",
            "deepfake_alert": isSynthetic ? data['details'] : null
          });
        });

        if (isSynthetic && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Critical: AI Voice Clone intercepted!', style: TextStyle(color: Colors.redAccent))));
          _showEducationalNudge({
            "category": "Grooming",
            "risk_level": "Critical",
            "nudge_for_child": "This voice note was generated by AI. Do not trust the identity of the sender."
          });
          
          SharedPrefsHelper.saveAlert(
            title: "Deepfake Voice Intercepted",
            reason: "A highly synthetic audio clip was routed to the child.",
            riskLevel: "Critical",
            category: "Deepfake Guard",
          );
        }
      }
    } catch (e) {
      setState(() { _isAnalyzing = false; });
      print("Deepfake API Error: $e");
    }
  }

  void _showEducationalNudge(Map<String, dynamic> data) {
    Color badgeColor = Colors.redAccent;
    IconData badgeIcon = Icons.warning_rounded;

    if (data['category'] == 'Drugs') { 
      badgeColor = Colors.orange; 
      badgeIcon = Icons.local_hospital; 
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2D2D44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(badgeIcon, color: badgeColor),
            const SizedBox(width: 10),
            const Text("AI Guardian", style: TextStyle(color: Colors.white, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Risk Level: ${data['risk_level']}", style: const TextStyle(color: Colors.white54, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text(data['nudge_for_child'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 15)),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: badgeColor),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("I Understand", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_isAnalyzing)
          const LinearProgressIndicator(color: Colors.deepPurpleAccent, backgroundColor: Colors.transparent),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final msg = _messages[index];
              final isMe = msg['sender'] == 'me';
              bool isToxic = msg['is_toxic'] == 'true';

              return Align(
                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () {
                     if (isToxic) setState(() => msg['is_toxic'] = 'false');
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: isToxic ? Colors.redAccent.withOpacity(0.2) : (isMe ? Colors.deepPurple : const Color(0xFF3B3B54)),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: isMe ? const Radius.circular(16) : const Radius.circular(0),
                        bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(16),
                      ),
                      border: isToxic ? Border.all(color: Colors.redAccent, width: 1) : null,
                    ),
                    child: isToxic 
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.block, color: Colors.redAccent, size: 16),
                            const SizedBox(width: 8),
                            Flexible(child: Text(msg['deepfake_alert'] ?? "Hidden to protect your peace. Tap to reveal.", style: const TextStyle(color: Colors.redAccent, fontStyle: FontStyle.italic))),
                          ]
                        )
                      : Text(msg['text']!, style: const TextStyle(color: Colors.white, fontSize: 16)),
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          color: const Color(0xFF1F1F33),
          child: SafeArea(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _msgController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: "Type a message...",
                      hintStyle: const TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: const Color(0xFF151521),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.deepPurpleAccent),
                  onPressed: () => _sendMessage(_msgController.text, true),
                ),
                IconButton(
                  icon: const Icon(Icons.person, color: Colors.orangeAccent),
                  tooltip: "Simulate stranger message",
                  onPressed: () => _sendMessage(_msgController.text, false),
                ),
                IconButton(
                  icon: const Icon(Icons.mic_external_off, color: Colors.redAccent),
                  tooltip: "Simulate deepfake audio",
                  onPressed: _simulateSyntheticMedia,
                ),
              ],
            ),
          ),
        )
      ],
    );
  }
}
