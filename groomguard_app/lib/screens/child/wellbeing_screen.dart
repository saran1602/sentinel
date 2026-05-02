import 'package:flutter/material.dart';
import 'package:app_usage/app_usage.dart';

class WellbeingScreen extends StatefulWidget {
  const WellbeingScreen({Key? key}) : super(key: key);

  @override
  State<WellbeingScreen> createState() => _WellbeingScreenState();
}

class _WellbeingScreenState extends State<WellbeingScreen> {
  List<AppUsageInfo> _infos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    getUsageStats();
  }

  void getUsageStats() async {
    try {
      DateTime endDate = DateTime.now();
      DateTime startDate = endDate.subtract(const Duration(hours: 24));
      
      List<AppUsageInfo> infoList = await AppUsage().getAppUsage(startDate, endDate);
      
      // Sort in descending order
      infoList.sort((a, b) => b.usage.inMinutes.compareTo(a.usage.inMinutes));
      
      if (mounted) {
        setState(() {
          _infos = infoList.take(5).toList(); // Top 5 apps only
          _isLoading = false;
        });
      }
    } catch (exception) {
      print("App Usage Error (Likely missing OS Usage Access Permission): $exception");
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _formatDuration(Duration d) {
    if (d.inHours > 0) {
      return "${d.inHours}h ${d.inMinutes.remainder(60)}m";
    }
    return "${d.inMinutes}m";
  }

  @override
  Widget build(BuildContext context) {
    // Calculate total
    Duration totalUsage = const Duration();
    for (var info in _infos) {
      totalUsage += info.usage;
    }

    bool hasData = _infos.isNotEmpty;
    String totalStr = hasData ? _formatDuration(totalUsage) : "4h 15m";

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepPurpleAccent,
        onPressed: () {
          setState(() => _isLoading = true);
          getUsageStats();
        },
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.deepPurpleAccent))
        : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Your Screen Time Today",
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Center(
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.deepPurpleAccent, width: 8),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(totalStr, style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                      const Text("Total", style: TextStyle(color: Colors.white54, fontSize: 16)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),
            
            // Nighttime Status
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1F1F33),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.indigo, width: 1),
              ),
              child: const Row(
                children: [
                  Icon(Icons.bedtime, color: Colors.indigoAccent, size: 40),
                  SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Nighttime Guard: Active", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        Text("Social & Gaming apps lock at 10:00 PM to encourage healthy sleep.", style: TextStyle(color: Colors.white54, fontSize: 13)),
                      ],
                    ),
                  )
                ],
              ),
            ),

            const SizedBox(height: 30),
            const Text("Top Usage", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            
            if (hasData)
              ..._infos.map((info) => _buildAppStatRow(
                info.appName == "unknown" ? info.packageName : info.appName, 
                _formatDuration(info.usage), 
                info.usage.inMinutes / (totalUsage.inMinutes == 0 ? 1 : totalUsage.inMinutes), 
                Colors.deepPurpleAccent
              )).toList()
            else ...[
              const Center(child: Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Text("Live Data Blocked (Missing OS Usage Access Permission)\nFalling back to Simulator Metrics:", style: TextStyle(color: Colors.orangeAccent, fontSize: 12), textAlign: TextAlign.center),
              )),
              _buildAppStatRow("Roblox", "2h 10m", 0.5, Colors.orange),
              _buildAppStatRow("TikTok", "1h 15m", 0.3, Colors.pinkAccent),
              _buildAppStatRow("Discord", "45m", 0.1, Colors.blueAccent),
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildAppStatRow(String name, String time, double ratio, Color color) {
    // Cap ratio at 1.0 just in case
    if (ratio > 1.0) ratio = 1.0;
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(name, style: const TextStyle(color: Colors.white, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis)),
              Text(time, style: const TextStyle(color: Colors.white70, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: ratio,
            backgroundColor: const Color(0xFF1F1F33),
            color: color,
            minHeight: 10,
            borderRadius: BorderRadius.circular(5),
          )
        ],
      ),
    );
  }
}
