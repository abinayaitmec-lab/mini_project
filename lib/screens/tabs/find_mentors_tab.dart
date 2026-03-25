import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../request_detail_screen.dart';
import '../../widgets/request_dialog.dart';

class FindMentorsTab extends StatefulWidget {
  final VoidCallback? onRequestSent;

  const FindMentorsTab({super.key, this.onRequestSent});

  @override
  State<FindMentorsTab> createState() => _FindMentorsTabState();
}

class _FindMentorsTabState extends State<FindMentorsTab> {
  List<Map<String, dynamic>> _learningSkills = [];
  List<Map<String, dynamic>> _matchedPeers = [];
  Set<String> _sentRequestPeerIds = {};
  String? _selectedSkill;
  bool _isLoadingSkills = true;
  bool _isLoadingPeers = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    if (!mounted) return;
    setState(() {
      _isLoadingSkills = true;
      _errorMessage = null;
    });

    try {
      final skills = await SupabaseService.getLearningSkills();
      final sentRequests = await SupabaseService.getSentRequests();

      final sentPeerIds = sentRequests
          .map((r) => r['receiver_id'] as String)
          .toSet();

      if (!mounted) return;
      setState(() {
        _learningSkills = skills;
        _sentRequestPeerIds = sentPeerIds;
        _isLoadingSkills = false;

        if (skills.isNotEmpty) {
          _onSkillSelected(skills.first['skill_name']);
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to load data: $e';
        _isLoadingSkills = false;
      });
    }
  }

  Future<void> _onSkillSelected(String skillName) async {
    setState(() {
      _selectedSkill = skillName;
      _isLoadingPeers = true;
    });

    try {
      final peers = await SupabaseService.getMatchedPeers(skillName);
      if (!mounted) return;
      setState(() {
        _matchedPeers = peers;
        _isLoadingPeers = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to load peers: $e';
        _isLoadingPeers = false;
      });
    }
  }

  Future<void> _sendRequest(
    String peerId,
    String peerName,
    int durationDays,
    List<DateTime> preferredDates,
  ) async {
    if (_selectedSkill == null) return;

    try {
      await SupabaseService.sendSessionRequest(
        peerId: peerId,
        skillName: _selectedSkill!,
        durationDays: durationDays,
        preferredDates: preferredDates,
      );

      setState(() {
        _sentRequestPeerIds.add(peerId);
      });

      // Notify parent to switch tabs or refresh
      widget.onRequestSent?.call();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Session request sent to $peerName successfully.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send request: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingSkills) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && _learningSkills.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadInitialData,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSkillsSection(),
        const Divider(height: 1),
        Expanded(child: _buildPeersSection()),
      ],
    );
  }

  Widget _buildSkillsSection() {
    if (_learningSkills.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: Text(
            'No learning skills added yet.\nGo to "Learn" tab to add skills.',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What do you want to learn?',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _learningSkills.map((skill) {
                final name = skill['skill_name'] as String;
                final isSelected = name == _selectedSkill;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(name),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) _onSkillSelected(name);
                    },
                    selectedColor: AppColors.primary.withValues(alpha: 0.2),
                    labelStyle: TextStyle(
                      color: isSelected ? AppColors.primary : Colors.black,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeersSection() {
    if (_selectedSkill == null) {
      return const Center(child: Text('Select a skill to find mentors.'));
    }

    if (_isLoadingPeers) {
      return const Center(child: CircularProgressIndicator());
    }

    // Filter out peers who have already been requested
    final visiblePeers = _matchedPeers.where((peer) {
      final peerId = peer['user_id'] as String;
      return !_sentRequestPeerIds.contains(peerId);
    }).toList();

    if (visiblePeers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_off, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              'No new mentors available for "$_selectedSkill".',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: visiblePeers.length,
      itemBuilder: (context, index) {
        final peerData = visiblePeers[index];
        final profile = peerData['profiles'] as Map<String, dynamic>? ?? {};
        final peerName = profile['full_name'] as String? ?? 'Unknown User';
        final peerId = peerData['user_id'] as String;
        final skillLevel = peerData['skill_level'] as String;
        // isRequested is technically false here due to filtering, but kept for logic consistency if we remove filter later
        final isRequested = _sentRequestPeerIds.contains(peerId);

        // Mock rating for now
        final rating = 4.8;

        // Build a synthetic map that RequestDetailScreen understands
        final syntheticRequest = {
          'sender_id': peerId,
          'profiles': profile,
          'skill_name': _selectedSkill ?? '',
          'status': isRequested ? 'pending' : 'none',
        };

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          elevation: 2,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      RequestDetailScreen(request: syntheticRequest),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.primary.withValues(
                          alpha: 0.1,
                        ),
                        child: Text(
                          SupabaseService.getInitials(peerName),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              peerName,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  Icons.touch_app_outlined,
                                  size: 12,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  'Tap to view profile',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[400],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Level: $skillLevel',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(
                                  Icons.star,
                                  color: Colors.amber,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  rating.toString(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Wrap button in its own GestureDetector to prevent
                  // the card tap from interfering
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isRequested
                          ? null
                          : () async {
                              final result =
                                  await showDialog<Map<String, dynamic>>(
                                    context: context,
                                    builder: (context) => RequestDialog(
                                      peerName: peerName,
                                      skillName: _selectedSkill!,
                                    ),
                                  );

                              if (result != null) {
                                _sendRequest(
                                  peerId,
                                  peerName,
                                  result['durationDays'] as int,
                                  result['preferredDates'] as List<DateTime>,
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(
                        isRequested ? 'Requested' : 'Request Session',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
