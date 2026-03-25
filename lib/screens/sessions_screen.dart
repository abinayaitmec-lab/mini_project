import 'package:flutter/material.dart';
import 'tabs/find_mentors_tab.dart';
import 'tabs/requests_tab.dart';

class SessionsScreen extends StatefulWidget {
  const SessionsScreen({super.key});

  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final GlobalKey<RequestsTabState> _requestsTabKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _handleRequestSent() {
    // Switch to Requests tab
    _tabController.animateTo(1);

    // Switch to "Sent Requests" sub-tab and refresh data
    // We delay slightly to ensure the tab view is built/visible
    Future.delayed(const Duration(milliseconds: 100), () {
      _requestsTabKey.currentState?.switchToSentTab();
      _requestsTabKey.currentState?.refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sessions'),
        automaticallyImplyLeading: false,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Find Mentors'),
            Tab(text: 'Requests'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          FindMentorsTab(onRequestSent: _handleRequestSent),
          RequestsTab(key: _requestsTabKey),
        ],
      ),
    );
  }
}
