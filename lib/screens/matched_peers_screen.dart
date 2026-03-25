import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class MatchedPeersScreen extends StatefulWidget {
  const MatchedPeersScreen({super.key});

  @override
  State<MatchedPeersScreen> createState() => _MatchedPeersScreenState();
}

class _MatchedPeersScreenState extends State<MatchedPeersScreen> {
  // Mock data simulation
  final List<Map<String, dynamic>> _allPeers = [
    {
      'name': 'Sarah Johnson',
      'skill': 'Flutter Basics',
      'level': 'Advanced',
      'rating': 4.8,
      'requested': false,
    },
    {
      'name': 'Mike Chen',
      'skill': 'Python Programming',
      'level': 'Expert',
      'rating': 4.9,
      'requested': false,
    },
    {
      'name': 'Jessica Williams',
      'skill': 'Flutter Basics',
      'level': 'Intermediate',
      'rating': 4.5,
      'requested': false,
    },
    {
      'name': 'David Kim',
      'skill': 'Data Structures',
      'level': 'Advanced',
      'rating': 4.7,
      'requested': false,
    },
    {
      'name': 'Emily Davis',
      'skill': 'Flutter Basics',
      'level': 'Expert',
      'rating': 5.0,
      'requested': false,
    },
  ];

  List<Map<String, dynamic>> _matchedPeers = [];
  String _skillName = '';
  bool _isLoading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Simulate fetching arguments and data
    final args = ModalRoute.of(context)?.settings.arguments as String?;
    if (args != null && _skillName != args) {
      _skillName = args;
      _fetchPeers();
    }
  }

  void _fetchPeers() {
    // Simulate network delay
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() {
          _matchedPeers = _allPeers
              .where(
                (peer) => peer['skill'].toString().toLowerCase().contains(
                  _skillName.toLowerCase(),
                ),
              )
              .toList();
          _isLoading = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Peers for $_skillName')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _matchedPeers.isEmpty
          ? _buildEmptyState()
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _matchedPeers.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final peer = _matchedPeers[index];
                return Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: AppColors.primary.withValues(
                                alpha: 0.1,
                              ),
                              child: Text(
                                peer['name'][0],
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    peer['name'],
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    peer['level'],
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.star,
                                        color: Colors.amber,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        peer['rating'].toString(),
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
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: peer['requested']
                                ? null
                                : () {
                                    setState(() {
                                      peer['requested'] = true;
                                    });
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Session request sent successfully',
                                        ),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: peer['requested']
                                  ? Colors.green.shade50
                                  : AppColors.primary,
                              foregroundColor: peer['requested']
                                  ? Colors.green
                                  : Colors.white,
                              elevation: peer['requested'] ? 0 : 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: peer['requested']
                                    ? const BorderSide(color: Colors.green)
                                    : BorderSide.none,
                              ),
                            ),
                            child: Text(
                              peer['requested']
                                  ? 'Request Sent'
                                  : 'Request Session',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'No peers available',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(
            'Try searching for a different skill\nor check back later.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
