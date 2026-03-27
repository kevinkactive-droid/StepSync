import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/walk_provider.dart';
import '../providers/auth_provider.dart';
import '../models/walk_session.dart';
import '../main.dart'; // Import for MainNavigation
import 'summary_screen.dart';
import 'welcome_screen.dart';
import 'auth_screen.dart';
import 'profile_screen.dart';

import 'update_status_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  void _navigateToProfile(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
  }

  void _navigateToUpdateStatus(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const UpdateStatusScreen()),
    );
  }

  Future<void> _showGoalDialog(BuildContext context) async {
    final walk = context.read<WalkProvider>();
    final controller = TextEditingController(
      text: walk.goalKm != null ? walk.goalKm!.toStringAsFixed(2) : '',
    );
    await showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A2035),
          title: const Text('Set Goal (km)', style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'e.g. 5',
              hintStyle: TextStyle(color: Colors.white38),
              enabledBorder:
                  UnderlineInputBorder(borderSide: BorderSide(color: Colors.white38)),
              focusedBorder:
                  UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFE35205))),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
            ),
            ElevatedButton(
              onPressed: () async {
                final value = double.tryParse(controller.text.trim());
                await walk.setGoalKm(value);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE35205)),
              child: const Text('Save', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E1A),
        elevation: 0,
        title: const Text('Walk History',
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 22)),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.settings, color: Colors.white),
            onSelected: (value) async {
              if (value == 'home') {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                  (route) => false,
                );
              } else if (value == 'update_status') {
                _navigateToUpdateStatus(context);
              } else if (value == 'goal') {
                _showGoalDialog(context);
              } else if (value == 'logout') {
                final auth = context.read<AuthProvider>();
                final walk = context.read<WalkProvider>();
                await auth.logout(walk);
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const AuthScreen()),
                    (route) => false,
                  );
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'home',
                child: Row(
                  children: [
                    Icon(Icons.home, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text('Home', style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'update_status',
                child: Row(
                  children: [
                    Icon(Icons.edit_document, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text('Update Status',
                        style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'goal',
                child: Row(
                  children: [
                    Icon(Icons.flag_outlined, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text('Goal', style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Text('Logout', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Consumer<WalkProvider>(
        builder: (context, walk, _) {
          if (walk.history.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.directions_walk, color: Colors.white24, size: 64),
                  SizedBox(height: 16),
                  Text('No walks yet',
                      style: TextStyle(color: Colors.white54, fontSize: 18)),
                  SizedBox(height: 8),
                  Text('Start your first walk!',
                      style: TextStyle(color: Colors.white30, fontSize: 14)),
                ],
              ),
            );
          }
          final grouped = <String, List<WalkSession>>{};
          for (final s in walk.history) {
            final key = DateFormat('MMMM yyyy').format(s.startTime);
            grouped.putIfAbsent(key, () => []).add(s);
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: grouped.length,
            itemBuilder: (context, idx) {
              final month = grouped.keys.elementAt(idx);
              final sessions = grouped[month]!;
              final totalKm =
                  sessions.fold<double>(0, (s, e) => s + e.distanceKm);
              final totalSteps = sessions.fold<int>(0, (s, e) => s + e.steps);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Text(month,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                        const Spacer(),
                        Text(
                            '${totalKm.toStringAsFixed(1)} km · $totalSteps steps',
                            style: const TextStyle(
                                color: Colors.white38, fontSize: 12)),
                      ],
                    ),
                  ),
                  ...sessions.map((s) => _WalkTile(
                        session: s,
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => SummaryScreen(session: s))),
                        onDelete: () => _confirmDelete(context, walk, s.id),
                      )),
                  const SizedBox(height: 8),
                ],
              );
            },
          );
        },
      ),
    );
  }

  void _confirmDelete(BuildContext context, WalkProvider walk, String id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A2035),
        title:
            const Text('Delete Walk?', style: TextStyle(color: Colors.white)),
        content: const Text('This cannot be undone.',
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.white54))),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              walk.deleteWalk(id);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _WalkTile extends StatelessWidget {
  final WalkSession session;
  final VoidCallback onTap, onDelete;
  const _WalkTile(
      {required this.session, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: const Color(0xFF1A2035),
            borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50).withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.directions_walk,
                  color: Color(0xFF4CAF50), size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      DateFormat('EEE, MMM d · h:mm a')
                          .format(session.startTime),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _MiniStat(
                          icon: Icons.straighten,
                          value: session.distanceKm >= 1
                              ? '${session.distanceKm.toStringAsFixed(2)} km'
                              : '${session.distanceMeters.toStringAsFixed(0)} m'),
                      const SizedBox(width: 12),
                      _MiniStat(
                          icon: Icons.timer, value: session.formattedDuration),
                      const SizedBox(width: 12),
                      Consumer<WalkProvider>(
                        builder: (context, walk, _) {
                          final weight = walk.userProfile?.weightKg ?? 70.0;
                          final calories = session.distanceKm * weight;
                          return _MiniStat(
                            icon: Icons.local_fire_department,
                            value: '${calories.toStringAsFixed(0)} kcal',
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline,
                  color: Colors.white30, size: 20),
              onPressed: onDelete,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String value;
  const _MiniStat({required this.icon, required this.value});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white38, size: 12),
        const SizedBox(width: 3),
        Text(value,
            style: const TextStyle(color: Colors.white54, fontSize: 12)),
      ],
    );
  }
}
