import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../database/shared_prefs_helper.dart';

class ParentDashboard extends StatefulWidget {
  const ParentDashboard({Key? key}) : super(key: key);

  @override
  State<ParentDashboard> createState() => _ParentDashboardState();
}

class _ParentDashboardState extends State<ParentDashboard> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Guardian Dashboard", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(icon: const Icon(Icons.notifications_active, color: Colors.redAccent), onPressed: (){})
        ],
      ),
      body: _currentIndex == 0 
          ? FutureBuilder<List<Map<String, dynamic>>>(
              future: SharedPrefsHelper.getAlerts(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                return _buildOverview(snapshot.data ?? []);
              }
            )
          : _buildSettings(),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF1F1F33),
        selectedItemColor: Colors.deepPurpleAccent,
        unselectedItemColor: Colors.white54,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: "Overview"),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: "Settings"),
        ],
      ),
    );
  }

  String _formatTime(String? isoStr) {
    if (isoStr == null) return "Just Now";
    try {
      final dt = DateTime.parse(isoStr);
      return "${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
    } catch (_) {
      return "Unknown Time";
    }
  }

  Widget _buildOverview(List<Map<String, dynamic>> alerts) {
    int highCount = alerts.where((a) => a['risk_level'] == 'High' || a['risk_level'] == 'Critical').length;
    int medCount = alerts.where((a) => a['risk_level'] == 'Medium').length;

    // Generate dynamic chart data based on alerts this week
    List<FlSpot> chartSpots = [];
    if (alerts.isEmpty) {
      chartSpots = const [
        FlSpot(0, 0), FlSpot(1, 0), FlSpot(2, 0), 
        FlSpot(3, 0), FlSpot(4, 0), FlSpot(5, 0), FlSpot(6, 0)
      ];
    } else {
      Map<int, int> alertsByDay = {0:0, 1:0, 2:0, 3:0, 4:0, 5:0, 6:0};
      for (var alert in alerts) {
        if (alert['time'] != null) {
          try {
            DateTime time = DateTime.parse(alert['time']);
            int diffDays = DateTime.now().difference(time).inDays;
            if (diffDays >= 0 && diffDays < 7) {
              int dayIndex = 6 - diffDays; // 6 is today, 0 is 6 days ago
              alertsByDay[dayIndex] = (alertsByDay[dayIndex] ?? 0) + 1;
            }
          } catch (_) {}
        }
      }
      alertsByDay.forEach((key, value) {
        chartSpots.add(FlSpot(key.toDouble(), value.toDouble()));
      });
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Risk Analysis", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildStatCard("High Risk", highCount.toString(), Colors.redAccent),
              const SizedBox(width: 16),
              _buildStatCard("Medium", medCount.toString(), Colors.orangeAccent),
            ],
          ),
          const SizedBox(height: 30),
          const Text("Recent Alerts", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 16),
          if (alerts.isEmpty)
             const Text("No alerts detected yet. All clear!", style: TextStyle(color: Colors.green))
          else
             ...alerts.take(5).map((a) {
                String? extra = a['reason'];
                if (a['normalized_substance'] != null) {
                  extra = "Substance: \${a['normalized_substance']} | Intent: \${a['intent_context'] ?? 'Unknown'}";
                } else if (a['intent_context'] != null) {
                  extra = "Intent Context: \${a['intent_context']}";
                } else if (a['category'] == 'Deepfake Guard' && a['title'] == 'Deepfake Voice Intercepted') {
                  extra = "\u26A0\uFE0F AI Voice Clone Sequence Detected";
                }
                
                return _buildAlertTile(
                  title: a['title'] ?? 'Alert',
                  time: _formatTime(a['time']),
                  risk: a['risk_level'] ?? 'High',
                  icon: a['category'] == 'Content Guard' ? Icons.block : 
                        a['category'] == 'Drugs' ? Icons.local_hospital : 
                        a['category'] == 'Deepfake Guard' ? Icons.record_voice_over : Icons.warning,
                  color: a['risk_level'] == 'Critical' ? Colors.red : 
                         a['risk_level'] == 'High' ? Colors.redAccent : Colors.orangeAccent,
                  extraDetail: extra,
                );
             }).toList(),
          const SizedBox(height: 30),
          const Text("Weekly Activity", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: false),
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: chartSpots,
                    isCurved: true,
                    color: Colors.deepPurpleAccent,
                    barWidth: 4,
                    belowBarData: BarAreaData(
                      show: true,
                      color: Colors.deepPurpleAccent.withOpacity(0.3),
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1F1F33),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.5), width: 1),
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontSize: 14, color: Colors.white70)),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertTile({required String title, required String time, required String risk, required IconData icon, required Color color, String? extraDetail}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F33),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color.withOpacity(0.2), child: Icon(icon, color: color)),
        title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(time, style: const TextStyle(color: Colors.white54)),
            if (extraDetail != null) ...[
              const SizedBox(height: 4),
              Text(extraDetail, style: const TextStyle(color: Colors.orangeAccent, fontStyle: FontStyle.italic, fontSize: 13)),
            ]
          ]
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: color.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
          child: Text(risk, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  Widget _buildSettings() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text("Parental Controls", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 20),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.phonelink_lock, color: Colors.blueAccent),
          title: const Text("Device Lock", style: TextStyle(color: Colors.white)),
          subtitle: const Text("Instantly lock the child's device", style: TextStyle(color: Colors.white54)),
          trailing: Switch(value: false, onChanged: (v) {}, activeColor: Colors.blueAccent),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.notifications_active, color: Colors.redAccent),
          title: const Text("Twilio SMS Alerts", style: TextStyle(color: Colors.white)),
          subtitle: const Text("Receive direct texts for critical threats", style: TextStyle(color: Colors.white54)),
          trailing: Switch(value: true, onChanged: (v) {}, activeColor: Colors.redAccent),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.bedtime, color: Colors.purpleAccent),
          title: const Text("Bedtime Enforcement", style: TextStyle(color: Colors.white)),
          subtitle: const Text("Block internet access 10 PM - 6 AM", style: TextStyle(color: Colors.white54)),
          trailing: Switch(value: true, onChanged: (v) {}, activeColor: Colors.purpleAccent),
        ),
        const Divider(color: Colors.white24, height: 40),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.history, color: Colors.white),
          title: const Text("Clear Alert History", style: TextStyle(color: Colors.white)),
          trailing: const Icon(Icons.chevron_right, color: Colors.white),
          onTap: () async {
            await SharedPrefsHelper.resetCriticalStrikes();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Strikes reset!')));
            }
          },
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.logout, color: Colors.redAccent),
          title: const Text("Exit Guardian Dashboard", style: TextStyle(color: Colors.redAccent)),
          onTap: () => Navigator.of(context).pushReplacementNamed('/'),
        )
      ],
    );
  }
}
