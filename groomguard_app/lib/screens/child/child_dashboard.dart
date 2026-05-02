import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:app_usage/app_usage.dart';
import 'package:notification_listener_service/notification_event.dart';
import 'package:notification_listener_service/notification_listener_service.dart';
import 'chat_screen.dart';
import 'launcher_screen.dart';
import 'uploader_screen.dart';
import 'wellbeing_screen.dart';
import 'gemini_safety_ai.dart';
import '../../database/shared_prefs_helper.dart';
import 'package:url_launcher/url_launcher.dart';
import 'ai_agent_screen.dart';
class ChildDashboard extends StatefulWidget {
  const ChildDashboard({Key? key}) : super(key: key);

  @override
  State<ChildDashboard> createState() => _ChildDashboardState();
}

class _ChildDashboardState extends State<ChildDashboard> {
  int _currentIndex = 0;
  bool _isListening = false;
  final List<ServiceNotificationEvent> _flaggedNotifications = [];
  bool _nightAlertTriggered = false;
  Timer? _usageTimer;
  StreamSubscription<ServiceNotificationEvent>? _subscription;
  
  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    bool isGranted = await NotificationListenerService.isPermissionGranted();
    if (isGranted) {
      _startListening();
      _startBackgroundWellbeingMonitor();
    }
  }

  @override
  void dispose() {
    _usageTimer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }

  void _startBackgroundWellbeingMonitor() {
    _usageTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      _runNightUsageCheck();
    });
  }

  void _runNightUsageCheck() async {
    final now = DateTime.now();
    // Check if current time is between 10 PM and 6 AM
    if ((now.hour >= 22 || now.hour < 6) && !_nightAlertTriggered) {
      try {
        DateTime endDate = now;
        DateTime startDate = endDate.subtract(const Duration(minutes: 30));
        
        AppUsage appUsage = AppUsage();
        List<AppUsageInfo> infoList = await appUsage.getAppUsage(startDate, endDate);
        
        bool foundSuspiciousUsage = false;
        List<String> bannedApps = ['com.instagram.android', 'com.zhiliaoapp.musically', 'com.discord']; // Instagram, TikTok, Discord
        
        for (var info in infoList) {
          if (bannedApps.contains(info.packageName) && info.usage.inMinutes > 2) {
            foundSuspiciousUsage = true;
            break;
          }
        }

        if (foundSuspiciousUsage) {
          _nightAlertTriggered = true;
          String accountSid = 'YOUR_TWILIO_SID';
          String authToken = 'YOUR_TWILIO_AUTH_TOKEN';
          String authStr = base64Encode(utf8.encode('$accountSid:$authToken'));

          await http.post(
            Uri.parse('https://api.twilio.com/2010-04-01/Accounts/$accountSid/Messages.json'),
            headers: {"Authorization": "Basic $authStr", "Content-Type": "application/x-www-form-urlencoded"},
            body: {
              "To": '+919865022866',
              "From": '+17712515316',
              "Body": "⚠️ GroomGuard Background Alert: High-risk Late Night App Usage (Social Media) detected! Immediate review recommended."
            }
          );
        }
      } catch (e) {
        print("Background Twilio Warning: $e");
      }
    } else if (now.hour >= 6 && now.hour < 22) {
      // Reset trigger during daytime
      _nightAlertTriggered = false;
    }
  }

  void _startListening() async {
    bool isGranted = await NotificationListenerService.isPermissionGranted();
    if (!isGranted) {
      isGranted = await NotificationListenerService.requestPermission();
    }
    
    if (isGranted) {
      setState(() { _isListening = true; });
      _subscription?.cancel();
      _subscription = NotificationListenerService.notificationsStream.listen((event) async {
        // WhatsApp sometimes stores the message in title, content, or subText depending on Android version.
        String fullText = "${event.title ?? ''} ${event.content ?? ''}".trim();
        String pName = event.packageName ?? "unknown_app";
        
        if (pName != "com.team.groomguard.groomguard_app") {
          try {
            // Must guard setState because the app is often minimized when texts arrive!
            if (mounted) {
              setState(() {
                _flaggedNotifications.insert(0, ServiceNotificationEvent(packageName: "SYSTEM_$pName", content: fullText));
              });
            }

            final result = await GeminiSafetyAI.analyze(fullText);
            if (result['is_flagged'] == true) {
              if (mounted) _showEducationalNudge(result);
              
              // Push alert to the local Parent Database
              await SharedPrefsHelper.saveAlert(
                title: "Flagged Message Intercepted",
                reason: result['nudge_for_child'] ?? "Suspicious Context",
                riskLevel: result['risk_level'] ?? "High",
                category: result['category'] ?? "None",
              );

              // Automated Native Cellular Twilio Triggers with Context Thresholding
              String rLevel = result['risk_level'] ?? "High";
              if (rLevel == "High" || rLevel == "Medium" || rLevel == "Critical") {
                await SharedPrefsHelper.incrementCriticalStrikes();
                int currentStrikes = await SharedPrefsHelper.getCriticalStrikes();
                
                if (mounted) {
                   ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('AI Guardian Active: Strike $currentStrikes/3 registered.', style: const TextStyle(color: Colors.orangeAccent))));
                }

                if (currentStrikes >= 3) {
                  await SharedPrefsHelper.resetCriticalStrikes();
                  String accountSid = 'YOUR_TWILIO_SID';
                  String authToken = 'YOUR_TWILIO_AUTH_TOKEN';
                  String authStr = base64Encode(utf8.encode('$accountSid:$authToken'));

                  http.post(
                    Uri.parse('https://api.twilio.com/2010-04-01/Accounts/$accountSid/Calls.json'),
                    headers: {"Authorization": "Basic $authStr", "Content-Type": "application/x-www-form-urlencoded"},
                    body: {
                      "To": '+919865022866',
                      "From": '+17712515316',
                      "Twiml": "<Response><Say voice='alice'>Emergency Alert. Groom Guard AI has intercepted a critical pattern threat sequence regarding your child.</Say></Response>"
                    }
                  ).timeout(const Duration(seconds: 15));
                }
              }
            }
          } catch (e) {
            print("Background Notification Stream Crash prevented: $e");
          }
        }
      });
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

  Widget _buildProtectionTab() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF1F1F33),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _isListening ? Colors.green : Colors.redAccent, width: 2),
            ),
            child: Row(
              children: [
                Icon(_isListening ? Icons.security : Icons.gpp_bad, size: 40, color: _isListening ? Colors.green : Colors.redAccent),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Background Shield", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                      Text(_isListening ? "Active across all apps." : "Currently paused.", style: const TextStyle(color: Colors.white54)),
                    ],
                  ),
                ),
                Switch(
                  value: _isListening,
                  activeColor: Colors.green,
                  onChanged: (val) {
                    if (val) {
                      _startListening();
                    } else {
                      setState(() { _isListening = false; }); 
                      _subscription?.cancel();
                    }
                  },
                )
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => NotificationListenerService.requestPermission(),
              child: const Text("Can't find it? Open Android Settings", style: TextStyle(color: Colors.blueAccent, fontSize: 13)),
            ),
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, minimumSize: const Size(double.infinity, 50)),
            icon: const Icon(Icons.mark_email_unread, color: Colors.white),
            label: const Text("Simulate Incoming WhatsApp Threat", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            onPressed: () {
              TextEditingController _simController = TextEditingController();
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: const Color(0xFF2D2D44),
                  title: const Text("Simulate External Threat", style: TextStyle(color: Colors.white)),
                  content: TextField(
                    controller: _simController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: "Type custom threat (e.g. 'You are ugly', 'secret')",
                      hintStyle: TextStyle(color: Colors.white54),
                    ),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        String customText = _simController.text.trim();
                        if (customText.isEmpty) return;

                        // Force UI injection to prove receipt
                        setState(() {
                          _flaggedNotifications.insert(0, ServiceNotificationEvent(packageName: "SIMULATED_APP", content: customText));
                        });

                        // Route to the true Gemini AI logic exactly like the background OS does!
                        final result = await GeminiSafetyAI.analyze(customText);
                        if (result['is_flagged'] == true) {
                          _showEducationalNudge(result);
                          
                          // Parent Database
                          await SharedPrefsHelper.saveAlert(
                            title: "Simulated Threat Intercepted",
                            reason: result['nudge_for_child'] ?? "Suspicious Context",
                            riskLevel: result['risk_level'] ?? "High",
                            category: result['category'] ?? "None",
                          );

                          // Trigger Twilio counter logic identically
                          if (result['risk_level'] == "High" || result['risk_level'] == "Critical") {
                             await SharedPrefsHelper.incrementCriticalStrikes();
                             int currentStrikes = await SharedPrefsHelper.getCriticalStrikes();
                             if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('AI Guardian Active: Strike $currentStrikes/3 registered offline.', style: const TextStyle(color: Colors.orangeAccent))));
                             }
                          }
                        }
                      },
                      child: const Text("Inject to Gemini AI", style: TextStyle(color: Colors.white)),
                    )
                  ],
                )
              );
            },
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, minimumSize: const Size(double.infinity, 50)),
            icon: const Icon(Icons.phone_in_talk, color: Colors.white),
            label: const Text("Trigger Twilio Rescue Call (Demo)", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            onPressed: () async {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dispatching Twilio Emergency Call...', style: TextStyle(color: Colors.white))));
                  String accountSid = 'YOUR_TWILIO_SID';
                  String authToken = 'YOUR_TWILIO_AUTH_TOKEN';
                  String authStr = base64Encode(utf8.encode('$accountSid:$authToken'));
                  await http.post(
                    Uri.parse('https://api.twilio.com/2010-04-01/Accounts/$accountSid/Calls.json'),
                    headers: {"Authorization": "Basic $authStr", "Content-Type": "application/x-www-form-urlencoded"},
                    body: {
                      "To": '+919865022866',
                      "From": '+17712515316',
                      "Twiml": "<Response><Say voice='alice'>Emergency Alert. Groom Guard AI has intercepted a critical hackathon threat sequence. Please review the Dashboard immediately.</Say></Response>"
                    }
                  );
            },
          ),
          const SizedBox(height: 30),
          const Text("Intercepted Threats (Other Apps)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 10),
          Expanded(
            child: _flaggedNotifications.isEmpty 
              ? const Center(child: Text("No threats detected yet. Tell a friend to send you a secret message on WhatsApp/SMS!", textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)))
              : ListView.builder(
                  itemCount: _flaggedNotifications.length,
                  itemBuilder: (context, index) {
                    final note = _flaggedNotifications[index];
                    return Card(
                      color: const Color(0xFF1F1F33),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      child: ListTile(
                        leading: const Icon(Icons.warning, color: Colors.redAccent),
                        title: Text(note.packageName ?? 'Unknown App', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        subtitle: Text('"${note.content}"', style: const TextStyle(color: Colors.white70)),
                      ),
                    );
                  },
                ),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _buildProtectionTab(),
      const ChatScreen(),
      const LauncherScreen(),
      const UploaderScreen(),
      const WellbeingScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _currentIndex == 0 ? "App Guardian" : _currentIndex == 1 ? "Safe Chat" : _currentIndex == 2 ? "Launcher" : _currentIndex == 3 ? "Uploads" : "Wellbeing", 
          style: const TextStyle(fontWeight: FontWeight.bold)
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome, color: Colors.deepPurpleAccent),
            tooltip: "AI Guide",
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AIAgentScreen())),
          ),
          const SizedBox(width: 8),
        ],
        leading: IconButton(
          icon: const Icon(Icons.emergency, color: Colors.redAccent),
          tooltip: "Emergency SOS",
          onPressed: () {
             showDialog(
               context: context,
               builder: (ctx) => AlertDialog(
                 backgroundColor: const Color(0xFF2D2D44),
                 title: const Row(children: [Icon(Icons.warning, color: Colors.red), SizedBox(width: 10), Text("Emergency", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))]),
                 content: const Text("Are you in immediate danger? Trigger an emergency communication protocol.", style: TextStyle(color: Colors.white70)),
                 actions: [
                   TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel", style: TextStyle(color: Colors.white54))),
                   TextButton.icon(
                     style: TextButton.styleFrom(backgroundColor: Colors.blueAccent.withOpacity(0.2)),
                     icon: const Icon(Icons.message, color: Colors.blueAccent, size: 18),
                     label: const Text("Text Guardian", style: TextStyle(color: Colors.blueAccent, fontSize: 13)),
                     onPressed: () async {
                       Navigator.pop(ctx);
                       final Uri smsUrl = Uri.parse('sms:1234567890?body=SOS!%20I%20am%20in%20danger%20and%20need%20help%20immediately!');
                       if (await canLaunchUrl(smsUrl)) await launchUrl(smsUrl);
                     },
                   ),
                   ElevatedButton.icon(
                     style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                     icon: const Icon(Icons.phone, color: Colors.white, size: 18),
                     label: const Text("Call 911", style: TextStyle(color: Colors.white, fontSize: 13)),
                     onPressed: () async {
                       Navigator.pop(ctx);
                       final Uri telUrl = Uri.parse('tel:911'); 
                       if (await canLaunchUrl(telUrl)) await launchUrl(telUrl);
                     },
                   )
                 ]
               )
             );
          },
        ),
      ),
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF1F1F33),
        selectedItemColor: Colors.deepPurpleAccent,
        unselectedItemColor: Colors.white54,
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.security), label: "Guardian"),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble), label: "Chat"),
          BottomNavigationBarItem(icon: Icon(Icons.apps), label: "Launcher"),
          BottomNavigationBarItem(icon: Icon(Icons.cloud_upload), label: "Uploads"),
          BottomNavigationBarItem(icon: Icon(Icons.timeline), label: "Wellbeing"),
        ],
      ),
    );
  }
}
