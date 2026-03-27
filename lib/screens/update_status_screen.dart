import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/walk_provider.dart';
import '../models/user_profile.dart';

class UpdateStatusScreen extends StatefulWidget {
  const UpdateStatusScreen({super.key});

  @override
  State<UpdateStatusScreen> createState() => _UpdateStatusScreenState();
}

class _UpdateStatusScreenState extends State<UpdateStatusScreen> {
  late TextEditingController _nameController;
  late TextEditingController _weightController;
  late TextEditingController _heightController;
  late TextEditingController _dobDayController;
  late TextEditingController _dobMonthController;
  late TextEditingController _dobYearController;

  String _selectedGender = 'Not specified';
  String _selectedLevel = 'Beginner';

  final List<String> _genders = ['Male', 'Female', 'Other', 'Not specified'];
  final List<String> _levels = [
    'Beginner',
    'Casual',
    'Intermediate',
    'Advanced',
    'Pro',
    'Athlete',
  ];

  @override
  void initState() {
    super.initState();
    final walk = context.read<WalkProvider>();
    final profile = walk.userProfile;

    _nameController = TextEditingController(text: profile?.name ?? '');
    _weightController = TextEditingController(
      text: profile != null && profile.weightKg > 0
          ? profile.weightKg.toStringAsFixed(1)
          : '',
    );
    _heightController = TextEditingController(
      text: profile != null && profile.heightCm > 0
          ? profile.heightCm.toStringAsFixed(1)
          : '',
    );
    _dobDayController = TextEditingController();
    _dobMonthController = TextEditingController();
    _dobYearController = TextEditingController();

    if (profile != null) {
      if (_genders.contains(profile.gender)) _selectedGender = profile.gender;
      if (_levels.contains(profile.level)) _selectedLevel = profile.level;
      final m = RegExp(r'^(\\d{4})-(\\d{2})-(\\d{2})$')
          .firstMatch(profile.dateOfBirth);
      if (m != null) {
        _dobYearController.text = m.group(1) ?? '';
        _dobMonthController.text = m.group(2) ?? '';
        _dobDayController.text = m.group(3) ?? '';
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _dobDayController.dispose();
    _dobMonthController.dispose();
    _dobYearController.dispose();
    super.dispose();
  }

  Widget _buildTextField(String label, TextEditingController controller,
      {TextInputType type = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: TextField(
        controller: controller,
        keyboardType: type,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Colors.white24),
            borderRadius: BorderRadius.circular(12),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Color(0xFFE35205)),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Update Status',
            style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTextField('Name', _nameController),
            _buildTextField('Weight (kg)', _weightController,
                type: const TextInputType.numberWithOptions(decimal: true)),
            _buildTextField('Height (cm)', _heightController,
                type: const TextInputType.numberWithOptions(decimal: true)),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _dobDayController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(2),
                    ],
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Day',
                      labelStyle: const TextStyle(color: Colors.white70),
                      enabledBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Colors.white24),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Color(0xFFE35205)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _dobMonthController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(2),
                    ],
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Month',
                      labelStyle: const TextStyle(color: Colors.white70),
                      enabledBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Colors.white24),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Color(0xFFE35205)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _dobYearController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Year',
                      labelStyle: const TextStyle(color: Colors.white70),
                      enabledBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Colors.white24),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: Color(0xFFE35205)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const Text(
              'Gender',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              children: _genders.map((gender) {
                final isSelected = _selectedGender == gender;
                return ChoiceChip(
                  label: Text(gender),
                  selected: isSelected,
                  onSelected: (val) => setState(() => _selectedGender = gender),
                  selectedColor: const Color(0xFFE35205),
                  backgroundColor: Colors.white10,
                  labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.white70),
                );
              }).toList(),
            ),
            const SizedBox(height: 30),
            const Text(
              'Level',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              children: _levels.map((level) {
                final isSelected = _selectedLevel == level;
                return ChoiceChip(
                  label: Text(level),
                  selected: isSelected,
                  onSelected: (val) => setState(() => _selectedLevel = level),
                  selectedColor: const Color(0xFFE35205),
                  backgroundColor: Colors.white10,
                  labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.white70),
                );
              }).toList(),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () async {
                final walk = context.read<WalkProvider>();
                final currentProfile = walk.userProfile;
                if (currentProfile == null) return;

                final newWeight = double.tryParse(_weightController.text) ??
                    currentProfile.weightKg;
                final newHeight = double.tryParse(_heightController.text) ??
                    currentProfile.heightCm;

                final updatedProfile = currentProfile.copyWith(
                  name: _nameController.text.isNotEmpty
                      ? _nameController.text
                      : currentProfile.name,
                  weightKg: newWeight,
                  heightCm: newHeight,
                  dateOfBirth: _dobYearController.text.isNotEmpty &&
                          _dobMonthController.text.isNotEmpty &&
                          _dobDayController.text.isNotEmpty
                      ? '${_dobYearController.text.padLeft(4, '0')}-${_dobMonthController.text.padLeft(2, '0')}-${_dobDayController.text.padLeft(2, '0')}'
                      : '',
                  gender: _selectedGender,
                  level: _selectedLevel,
                );

                await walk.setUserProfile(updatedProfile);
                if (context.mounted) {
                  Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE35205),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Save Changes',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
