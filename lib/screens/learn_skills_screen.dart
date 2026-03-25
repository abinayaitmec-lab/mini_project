import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import '../services/supabase_service.dart';

class LearnSkillsScreen extends StatefulWidget {
  const LearnSkillsScreen({super.key});

  @override
  State<LearnSkillsScreen> createState() => _LearnSkillsScreenState();
}

class _LearnSkillsScreenState extends State<LearnSkillsScreen> {
  // Change to store full skill objects/maps
  List<Map<String, dynamic>> _learningSkills = [];
  bool _isLoading = true;

  final _skillNameController = TextEditingController();

  // New state for preferred level
  String _selectedLevel = 'Beginner';
  final List<String> _levels = ['Beginner', 'Intermediate', 'Advanced'];

  @override
  void initState() {
    super.initState();
    _fetchSkills();
  }

  Future<void> _fetchSkills() async {
    try {
      final skills = await SupabaseService.getLearningSkills();
      if (mounted) {
        setState(() {
          _learningSkills = skills;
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
      await SupabaseService.addLearningSkill(
        skillName: _skillNameController.text,
        preferredLevel: _selectedLevel,
      );

      _skillNameController.clear();
      // Reset level to default
      setState(() => _selectedLevel = 'Beginner');

      await _fetchSkills(); // Refresh list

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Added to Learning List')));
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
      await SupabaseService.deleteLearningSkill(id);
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
      appBar: AppBar(title: const Text('Skills I Want to Learn')),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _learningSkills.isEmpty
                ? const Center(child: Text('No skills added yet'))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _learningSkills.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final skill = _learningSkills[index];
                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.secondary.withValues(
                              alpha: 0.1,
                            ),
                            child: const Icon(
                              Icons.menu_book,
                              color: AppColors.secondary,
                            ),
                          ),
                          title: Text(
                            skill['skill_name'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Level: ${skill['preferred_level'] ?? 'N/A'}',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.search,
                                  color: AppColors.primary,
                                ),
                                onPressed: () {
                                  Navigator.pushNamed(
                                    context,
                                    '/matched_peers',
                                    arguments: skill['skill_name'],
                                  );
                                },
                                tooltip: 'Find Peers',
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                onPressed: () => _deleteSkill(skill['id']),
                              ),
                            ],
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
                  'What do you want to learn?',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Skill Name',
                  controller: _skillNameController,
                  prefixIcon: const Icon(Icons.search),
                  hint: 'e.g. Graphic Design',
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedLevel,
                  decoration: InputDecoration(
                    labelText: 'Preferred Level',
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
                CustomButton(
                  text: 'Add to Learning List',
                  onPressed: _addSkill,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
