import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:jitsi_meet_flutter_sdk/jitsi_meet_flutter_sdk.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';

/// Displays details of an accepted session and allows participants to join
/// the live Jitsi video call.
class SessionPage extends StatefulWidget {
  /// The full session_requests record (already fetched from Supabase).
  final Map<String, dynamic> session;

  const SessionPage({super.key, required this.session});

  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  final JitsiMeet _jitsiMeet = JitsiMeet();
  bool _isJoining = false;

  // ── Jitsi meeting launcher ────────────────────────────────────────────────

  /// Launches a Jitsi Meet session using the public meet.jit.si server.
  ///
  /// [roomName] – the unique room identifier (e.g. peerlearn_session_101)
  /// [userName] – display name shown to other participants
  Future<void> startMeeting({
    required String roomName,
    required String userName,
  }) async {
    setState(() => _isJoining = true);

    try {
      final options = JitsiMeetConferenceOptions(
        serverURL: 'https://meet.jit.si',
        room: roomName,
        userInfo: JitsiMeetUserInfo(
          displayName: userName,
        ),
        configOverrides: {
          // Video starts muted, audio starts active
          'startWithVideoMuted': true,
          'startWithAudioMuted': false,
        },
      );

      await _jitsiMeet.join(options);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to join meeting: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isJoining = false);
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _peerName() {
    final currentUserId = SupabaseService.currentUser?.id;
    final senderId = widget.session['sender_id'] as String?;

    // If the current user is the sender, "peer" is the receiver profile.
    // If current user is the receiver, "peer" is the sender profile.
    final isSender = currentUserId == senderId;
    final peer = widget.session['profiles'] as Map<String, dynamic>? ?? {};

    // Both getSentRequests and getAcceptedSessions join peer profile as 'profiles'.
    // For sent rows the joined profile is receiver; for received rows it's sender.
    // Since getAcceptedSessions fetches both perspectives the join is always the
    // "other" participant — this is correct as-is.
    return peer['full_name'] as String? ??
        (isSender ? 'Your Mentor' : 'Your Learner');
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final currentUserId = SupabaseService.currentUser?.id;
    final senderId = widget.session['sender_id'] as String?;
    final receiverId = widget.session['receiver_id'] as String?;
    final meetingRoom = widget.session['meeting_room'] as String?;
    final skillName = widget.session['skill_name'] as String? ?? 'Session';
    final durationDays = widget.session['duration_days'] as int?;
    final preferredDatesRaw =
        widget.session['preferred_dates'] as List<dynamic>?;
    final preferredDates =
        preferredDatesRaw?.map((d) => DateTime.parse(d as String)).toList();

    // ── Security: only mentor & learner see the Join button ─────────────────
    final isParticipant =
        currentUserId != null &&
        (currentUserId == senderId || currentUserId == receiverId);

    final peerName = _peerName();
    final currentUserName =
        SupabaseService.currentUser?.email?.split('@').first ?? 'User';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      appBar: AppBar(
        title: const Text('Live Session'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero card ──────────────────────────────────────────────────
            _HeroCard(
              skillName: skillName,
              peerName: peerName,
              meetingRoom: meetingRoom,
            ),

            const SizedBox(height: 20),

            // ── Session details ────────────────────────────────────────────
            if (durationDays != null ||
                (preferredDates != null && preferredDates.isNotEmpty))
              _SectionCard(
                icon: Icons.calendar_today_outlined,
                title: 'Schedule',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (durationDays != null)
                      _DetailRow(
                        label: 'Duration',
                        value:
                            '$durationDays ${durationDays == 1 ? 'day' : 'days'}',
                      ),
                    if (preferredDates != null && preferredDates.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Preferred Dates',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: preferredDates
                            .map(
                              (d) => Chip(
                                label: Text(
                                  DateFormat('MMM d, yyyy').format(d),
                                  style: const TextStyle(fontSize: 12),
                                ),
                                backgroundColor:
                                    AppColors.primary.withValues(alpha: 0.1),
                                padding: EdgeInsets.zero,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),

            const SizedBox(height: 16),

            // ── Meeting room info ──────────────────────────────────────────
            if (meetingRoom != null)
              _SectionCard(
                icon: Icons.meeting_room_outlined,
                title: 'Meeting Room',
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        meetingRoom,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.lock_outline,
                      size: 16,
                      color: Colors.grey[400],
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 32),

            // ── Join Session button (participants only) ─────────────────────
            if (isParticipant && meetingRoom != null)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isJoining
                      ? null
                      : () => startMeeting(
                            roomName: meetingRoom,
                            userName: currentUserName,
                          ),
                  icon: _isJoining
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.video_call_rounded),
                  label: Text(
                    _isJoining ? 'Connecting…' : 'Join Session',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 4,
                  ),
                ),
              ),

            if (!isParticipant || meetingRoom == null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    meetingRoom == null
                        ? 'Meeting room not yet generated.'
                        : 'You are not a participant of this session.',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),

            const SizedBox(height: 24),

            // ── Tips ───────────────────────────────────────────────────────
            if (isParticipant && meetingRoom != null)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.blue.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 16,
                      color: Colors.blue,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Your camera will be muted when you join. '
                        'You can enable it anytime during the session.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blueGrey,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Private widgets ──────────────────────────────────────────────────────────

class _HeroCard extends StatelessWidget {
  final String skillName;
  final String peerName;
  final String? meetingRoom;

  const _HeroCard({
    required this.skillName,
    required this.peerName,
    required this.meetingRoom,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.75)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.videocam_rounded, color: Colors.white, size: 22),
              const SizedBox(width: 8),
              const Text(
                'LIVE SESSION',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.greenAccent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.greenAccent.withValues(alpha: 0.6),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 8, color: Colors.greenAccent),
                    SizedBox(width: 4),
                    Text(
                      'Accepted',
                      style: TextStyle(
                        color: Colors.greenAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            skillName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'with $peerName',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '$label: ',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        Text(value, style: const TextStyle(fontSize: 14)),
      ],
    );
  }
}
