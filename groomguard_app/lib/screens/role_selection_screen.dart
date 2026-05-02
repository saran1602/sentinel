import 'package:flutter/material.dart';
import 'child/child_dashboard.dart';
import 'parent/parent_dashboard.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Who is using\nthis device?",
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, height: 1.2),
              ),
              const SizedBox(height: 10),
              const Text(
                "Select a mode to continue to the respective dashboard.",
                style: TextStyle(fontSize: 16, color: Colors.white54),
              ),
              const SizedBox(height: 50),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildRoleCard(
                      context,
                      title: "Parent Mode",
                      subtitle: "Monitor alerts, screen time, and manage safety lock.",
                      icon: Icons.admin_panel_settings,
                      gradient: const [Color(0xFF4A00E0), Color(0xFF8E2DE2)],
                      onTap: () {
                        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ParentDashboard()));
                      },
                    ),
                    const SizedBox(height: 30),
                    _buildRoleCard(
                      context,
                      title: "Child Mode",
                      subtitle: "Access safe chat, safe launcher, and learn digital safety.",
                      icon: Icons.face,
                      gradient: const [Color(0xFF00C9FF), Color(0xFF92FE9D)],
                      onTap: () {
                        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ChildDashboard()));
                      },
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

  Widget _buildRoleCard(BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
          boxShadow: [
            BoxShadow(
              color: gradient[0].withOpacity(0.4),
              blurRadius: 15,
              offset: const Offset(0, 8),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
              child: Icon(icon, size: 36, color: Colors.white),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 8),
                  Text(subtitle, style: const TextStyle(fontSize: 14, color: Colors.white70)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white70),
          ],
        ),
      ),
    );
  }
}
