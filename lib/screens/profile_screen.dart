import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../providers/walk_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _pickImage(
      BuildContext context, WalkProvider walk, ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source);
    if (pickedFile != null && walk.userProfile != null) {
      final updatedProfile =
          walk.userProfile!.copyWith(photoPath: pickedFile.path);
      await walk.setUserProfile(updatedProfile);
    }
  }

  void _showImagePickerOptions(BuildContext context, WalkProvider walk) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading:
                    const Icon(Icons.photo_library, color: Color(0xFFE35205)),
                title: const Text('Upload from Gallery',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImage(context, walk, ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFFE35205)),
                title: const Text('Take a Photo',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImage(context, walk, ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProfileRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE35205).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFFE35205), size: 24),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.white54, fontSize: 14),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final walk = context.watch<WalkProvider>();
    final profile = walk.userProfile;

    if (profile == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A0E1A),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text('Profile'),
        ),
        body: const Center(
            child: Text('No profile found.',
                style: TextStyle(color: Colors.white))),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Profile Information',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 30),
            GestureDetector(
              onTap: () => _showImagePickerOptions(context, walk),
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: const Color(0xFFE35205), width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE35205).withOpacity(0.2),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: CircleAvatar(
                      radius: 60,
                      backgroundColor: const Color(0xFF1A2035),
                      backgroundImage: profile.photoPath != null &&
                              profile.photoPath!.isNotEmpty &&
                              File(profile.photoPath!).existsSync()
                          ? FileImage(File(profile.photoPath!))
                          : null,
                      onBackgroundImageError: profile.photoPath != null &&
                              profile.photoPath!.isNotEmpty &&
                              File(profile.photoPath!).existsSync()
                          ? (exception, stackTrace) {
                              // Suppress error if file is missing/corrupted
                            }
                          : null,
                      child: profile.photoPath == null ||
                              profile.photoPath!.isEmpty ||
                              !File(profile.photoPath!).existsSync()
                          ? const Icon(Icons.person,
                              size: 80, color: Color(0xFFE35205))
                          : null,
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Color(0xFFE35205),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.camera_alt,
                          color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              profile.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE35205).withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                profile.level,
                style: const TextStyle(
                  color: Color(0xFFE35205),
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                ),
              ),
            ),
            const SizedBox(height: 40),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1A2035),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                children: [
                  _buildProfileRow(
                      'Weight',
                      '${profile.weightKg.toStringAsFixed(1)} kg',
                      Icons.monitor_weight_outlined),
                  const Divider(color: Colors.white10, height: 1),
                  _buildProfileRow(
                      'Height',
                      '${profile.heightCm.toStringAsFixed(1)} cm',
                      Icons.height),
                  const Divider(color: Colors.white10, height: 1),
                  _buildProfileRow('Age', '${profile.age} years', Icons.cake),
                  const Divider(color: Colors.white10, height: 1),
                  _buildProfileRow(
                      'Date of Birth',
                      profile.dateOfBirth.isEmpty
                          ? 'Not set'
                          : profile.dateOfBirth,
                      Icons.calendar_today),
                  const Divider(color: Colors.white10, height: 1),
                  _buildProfileRow('Gender', profile.gender, Icons.transgender),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
