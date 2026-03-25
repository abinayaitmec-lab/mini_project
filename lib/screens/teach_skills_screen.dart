import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import '../services/supabase_service.dart';

class TeachSkillsScreen extends StatefulWidget {
  const TeachSkillsScreen({super.key});

  @override
  State<TeachSkillsScreen> createState() => _TeachSkillsScreenState();
}

class _TeachSkillsScreenState extends State<TeachSkillsScreen> {
  // Use map for skills to match database/service structure
  List<Map<String, dynamic>> _skills = [];
  bool _isLoading = true;

  final _skillNameController = TextEditingController();

  String _selectedLevel = 'Beginner';
  final List<String> _levels = [
    'Beginner',
    'Intermediate',
    'Advanced',
    'Expert',
  ];

  @override
  void initState() {
    super.initState();
    _fetchSkills();
  }

  Future<void> _fetchSkills() async {
    try {
      final skills = await SupabaseService.getTeachingSkills();
      if (mounted) {
        setState(() {
          _skills = skills;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading skills: $e')));
      }
    }
  }

  Future<void> _addSkill() async {
    if (_skillNameController.text.isEmpty) return;

    try {
      await SupabaseService.addTeachingSkill(
        skillName: _skillNameController.text,
        skillLevel: _selectedLevel,
      );

      _skillNameController.clear();
      setState(() => _selectedLevel = 'Beginner');

      await _fetchSkills(); // Refresh list

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Skill Added')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(SupabaseService.formatError(e))));
      }
    }
  }

  Future<void> _deleteSkill(String id) async {
    try {
      await SupabaseService.deleteTeachingSkill(id);
      await _fetchSkills(); // Refresh list
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error deleting skill: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Skills I Can Teach')),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _skills.isEmpty
                ? const Center(child: Text('No teaching skills added yet'))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _skills.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final skill = _skills[index];
                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.orange.withValues(
                              alpha: 0.1,
                            ),
                            child: const Icon(
                              Icons.school,
                              color: Colors.orange,
                            ),
                          ),
                          title: Text(
                            skill['skill_name'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Level: ${skill['skill_level'] ?? 'N/A'}',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            onPressed: () => _deleteSkill(skill['id']),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Add New Skill',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Skill Name',
                  controller: _skillNameController,
                  prefixIcon: const Icon(Icons.edit),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedLevel,
                  decoration: InputDecoration(
                    labelText: 'Proficiency Level',
                    prefixIcon: const Icon(Icons.bar_chart),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: _levels.map((String level) {
                    return DropdownMenuItem<String>(
                      value: level,
                      child: Text(level),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      setState(() {
                        _selectedLevel = newValue;
                      });
                    }
                  },
                ),
                const SizedBox(height: 24),
                CustomButton(text: 'Add Teaching Skill', onPressed: _addSkill),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
