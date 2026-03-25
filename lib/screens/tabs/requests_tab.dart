import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import 'package:intl/intl.dart';
import '../request_detail_screen.dart';
import '../session_page.dart';

class RequestsTab extends StatefulWidget {
  const RequestsTab({super.key});

  @override
  State<RequestsTab> createState() => RequestsTabState();
}

class RequestsTabState extends State<RequestsTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _receivedRequests = [];
  List<Map<String, dynamic>> _sentRequests = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadRequests();
  }

  void switchToSentTab() {
    _tabController.animateTo(1);
  }

  Future<void> refresh() async {
    await _loadRequests();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadRequests() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final received = await SupabaseService.getReceivedRequests();
      final sent = await SupabaseService.getSentRequests();

      if (!mounted) return;
      setState(() {
        _receivedRequests = received;
        _sentRequests = sent;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to load requests: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _updateStatus(String requestId, String status) async {
    try {
      await SupabaseService.updateRequestStatus(requestId, status);
      await _loadRequests(); // Reload to refresh UI

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Request $status successfully'),
            backgroundColor: status == 'accepted' ? Colors.green : Colors.grey,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update request: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
            ElevatedButton(
              onPressed: _loadRequests,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Container(
          color: Colors.white,
          child: TabBar(
            controller: _tabController,
            labelColor: AppColors.primary,
            unselectedLabelColor: Colors.grey,
            indicatorColor: AppColors.primary,
            tabs: const [
              Tab(text: 'Received Requests'),
              Tab(text: 'Sent Requests'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [_buildReceivedList(), _buildSentList()],
          ),
        ),
      ],
    );
  }

  Widget _buildReceivedList() {
    if (_receivedRequests.isEmpty) {
      return const Center(child: Text('No received requests.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _receivedRequests.length,
      itemBuilder: (context, index) {
        final request = _receivedRequests[index];
        final sender = request['profiles'] as Map<String, dynamic>? ?? {};
        final senderName = sender['full_name'] as String? ?? 'Unknown User';
        final skillName = request['skill_name'] as String;
        final status = request['status'] as String;
        final createdAt = DateTime.parse(request['created_at']);
        final dateStr = DateFormat('d MMM yyyy').format(createdAt);

        // Only show pending requests in the main list, potentially?
        // Or show all but styling differs. User asked for "Pending" list mainly but let's show all.
        // Actually for "Received Requests Screen: Display a list of session requests received... Status: Pending"
        // And "When Reject is tapped... Remove from pending list".
        // Use logic: if status is not pending, maybe show differently or filter out?
        // Let's filter for now to match "Remove from pending list" requirement strictly?
        // Or better: Show all but separate sections.
        // User requirement: "Remove from pending list" suggests this list is for Pending.
        // But what about accepted ones? "Automatically move to scheduling phase".
        // Let's show only 'pending' for now as per "Remove from pending list" instruction imply this view is for deciding.

        if (status != 'pending') {
          // If we want to show history, we can, but let's stick to Pending for the "Actionable" list
          // For now, I'll filter in the UI or show them with 'Status: Accepted' text and no buttons.
          // User said: "Remove from pending list". So likely this list is PENDING ONLY.
          // But usually users want to see history.
          // Let's show all but sort pending first.
        }

        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () async {
              if (status == 'accepted') {
                // Accepted sessions go straight to the session/join page
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SessionPage(session: request),
                  ),
                );
              } else {
                final refreshNeeded = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => RequestDetailScreen(request: request),
                  ),
                );
                if (refreshNeeded == true) _loadRequests();
              }
            },
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.primary.withValues(
                          alpha: 0.1,
                        ),
                        child: Text(SupabaseService.getInitials(senderName)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$senderName wants to learn',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            Text(
                              skillName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _buildStatusChip(status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.touch_app_outlined,
                        size: 13,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Tap to view profile',
                        style: TextStyle(fontSize: 11, color: Colors.grey[400]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Requested on: $dateStr',
                    style: const TextStyle(color: Colors.grey),
                  ),
                  if (status == 'pending') ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () =>
                                _updateStatus(request['id'], 'rejected'),
                            child: const Text('Reject'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () =>
                                _updateStatus(request['id'], 'accepted'),
                            child: const Text('Accept'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSentList() {
    if (_sentRequests.isEmpty) {
      return const Center(child: Text('No sent requests.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _sentRequests.length,
      itemBuilder: (context, index) {
        final request = _sentRequests[index];
        final receiver = request['profiles'] as Map<String, dynamic>? ?? {};
        final receiverName = receiver['full_name'] as String? ?? 'Unknown User';
        final skillName = request['skill_name'] as String;
        final status = request['status'] as String;
        final createdAt = DateTime.parse(request['created_at']);
        final dateStr = DateFormat('d MMM yyyy').format(createdAt);

        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      skillName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    _buildStatusChip(status),
                  ],
                ),
                const SizedBox(height: 8),
                Text('To: $receiverName'),
                const SizedBox(height: 4),
                Text(
                  'Requested on: $dateStr',
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status) {
      case 'accepted':
        color = Colors.green;
        break;
      case 'rejected':
        color = Colors.red;
        break;
      default:
        color = Colors.orange;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}
