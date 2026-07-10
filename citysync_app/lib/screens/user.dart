import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import 'complaint.dart';
import 'past_records.dart';
import 'transport.dart';

class UserDashboard extends StatefulWidget {
  final String name;
  final String userId;

  const UserDashboard({super.key, required this.name, required this.userId});

  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard>
    with SingleTickerProviderStateMixin {
  List<dynamic> complaints = [];
  bool _loading = true;
  String _error = '';

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    print('🟡 UserDashboard userId = \${widget.userId}');
    _loadComplaints();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadComplaints() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      print('🟡 Fetching complaints for userId = \${widget.userId}');
      final result = await ApiService.getUserComplaints(userId: widget.userId);
      final int statusCode = result['statusCode'] as int;
      final data = result['data'];

      if (statusCode == 200 && data['success'] == true) {
        setState(() {
          complaints = data['complaints'] ?? [];
        });
        _animController.forward(from: 0);
      } else {
        setState(() => _error = data['message'] ?? 'Failed to load complaints');
      }
    } catch (e) {
      setState(() => _error = 'Connection failed. Pull to refresh.');
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _confirmDone(String complaintId, String feedback) async {
    try {
      final result = await ApiService.confirmDone(
        complaintId: complaintId,
        feedback: feedback,
      );
      final data = result['data'];
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(data['message'] ?? 'Confirmed!'),
          backgroundColor:
              data['success'] == true ? Colors.green : Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      if (data['success'] == true) _loadComplaints();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Failed to confirm. Try again.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  void _showFeedbackDialog(String complaintId) {
    final feedbackCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Confirm Work Done',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Please share your feedback before confirming.',
                style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 13),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: feedbackCtrl,
                maxLines: 3,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Enter your feedback...',
                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.35)),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.08),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: Colors.white.withOpacity(0.15)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: Colors.white.withOpacity(0.15)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF60A5FA)),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: TextButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(
                        'Cancel',
                        style:
                            TextStyle(color: Colors.white.withOpacity(0.5)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final fb = feedbackCtrl.text.trim();
                        if (fb.isEmpty) return;
                        Navigator.pop(ctx);
                        _confirmDone(complaintId, fb);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF22C55E),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Yes, Done!',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Stack(
          children: [
            // Background gradients
            Positioned(
              top: -100,
              left: -80,
              child: _GlowCircle(
                  color: const Color(0xFF7C3AED).withOpacity(0.45), size: 320),
            ),
            Positioned(
              top: -80,
              right: -60,
              child: _GlowCircle(
                  color: const Color(0xFF2563EB).withOpacity(0.4), size: 260),
            ),

            // Main scrollable content
            SafeArea(
              child: RefreshIndicator(
                onRefresh: _loadComplaints,
                color: const Color(0xFF60A5FA),
                backgroundColor: const Color(0xFF1E293B),
                child: CustomScrollView(
                  slivers: [
                    // ── Top bar ───────────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _TopBar(name: widget.name),
                      ),
                    ),

                    // ── Hero ─────────────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _HeroCard(
                          activeCount: complaints
                              .where((c) =>
                                  (c['status'] ?? '') != 'Closed' &&
                                  (c['status'] ?? '') != 'Confirmed')
                              .length,
                        ),
                      ),
                    ),

                    // ── Action cards ─────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: Row(
                          children: [
                            Expanded(
                              child: _ActionCard(
                                icon: Icons.add_circle_outline_rounded,
                                title: 'Raise New Issue',
                                subtitle:
                                    'Submit a civic complaint with location and image.',
                                buttonLabel: 'Raise New Issue',
                                buttonColor: const Color(0xFF22C55E),
                                buttonColor2: const Color(0xFF16A34A),
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) { print('🟡 Navigating to complaint with userId = \${widget.userId}'); return RaiseComplaintPage(userId: widget.userId); },
                                    ),
                                  );
                                  _loadComplaints();
                                },
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _ActionCard(
                                icon: Icons.history_rounded,
                                title: 'Past Records',
                                subtitle:
                                    'Check closed complaints and past feedback.',
                                buttonLabel: 'View Past Records',
                                buttonColor: const Color(0xFFF59E0B),
                                buttonColor2: const Color(0xFFD97706),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => PastRecordsPage(
                                          userId: widget.userId),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ── Complaint list panel ──────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                        child: _ComplaintPanel(
                          loading: _loading,
                          error: _error,
                          complaints: complaints,
                          fadeAnim: _fadeAnim,
                          onFeedbackTap: _showFeedbackDialog,
                          onRetry: _loadComplaints,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Glow circle ───────────────────────────────────────────────────────────────
class _GlowCircle extends StatelessWidget {
  final Color color;
  final double size;
  const _GlowCircle({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: color, blurRadius: size * 0.7, spreadRadius: size * 0.15),
        ],
        color: color,
      ),
    );
  }
}

// ── Top bar ───────────────────────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final String name;
  const _TopBar({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_city_rounded,
              color: Color(0xFF60A5FA), size: 22),
          const SizedBox(width: 8),
          const Text(
            'CitySync',
            style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withOpacity(0.15)),
            ),
            child: Row(
              children: [
                const Icon(Icons.shield_rounded,
                    size: 14, color: Color(0xFF93C5FD)),
                const SizedBox(width: 5),
                Text(
                  name,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Hero card ─────────────────────────────────────────────────────────────────
class _HeroCard extends StatelessWidget {
  final int activeCount;
  const _HeroCard({required this.activeCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.12),
            Colors.white.withOpacity(0.06),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'My City Complaints',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Raise issues, track progress, view assigned staff, and confirm completed work.',
                  style: TextStyle(
                      color: const Color(0xFFDBEAFE).withOpacity(0.85),
                      fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.18)),
              ),
              child: Column(
                children: [
                  Text(
                    '$activeCount',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Active\nComplaints',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: const Color(0xFFDBEAFE).withOpacity(0.85),
                        fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Action card ───────────────────────────────────────────────────────────────
class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final Color buttonColor;
  final Color buttonColor2;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.buttonColor,
    required this.buttonColor2,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 12),
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(subtitle,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.6), fontSize: 12)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient:
                    LinearGradient(colors: [buttonColor, buttonColor2]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ElevatedButton(
                onPressed: onTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  buttonLabel,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Complaint Panel ───────────────────────────────────────────────────────────
class _ComplaintPanel extends StatelessWidget {
  final bool loading;
  final String error;
  final List<dynamic> complaints;
  final Animation<double> fadeAnim;
  final void Function(String complaintId) onFeedbackTap;
  final VoidCallback onRetry;

  const _ComplaintPanel({
    required this.loading,
    required this.error,
    required this.complaints,
    required this.fadeAnim,
    required this.onFeedbackTap,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.checklist_rounded,
                  color: Color(0xFF60A5FA), size: 20),
              const SizedBox(width: 8),
              const Text(
                'Complaint List',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(
                  color: Color(0xFF60A5FA),
                  strokeWidth: 2.5,
                ),
              ),
            )
          else if (error.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.wifi_off_rounded,
                        color: Colors.white38, size: 48),
                    const SizedBox(height: 12),
                    Text(error,
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 14),
                        textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: onRetry,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3B82F6),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else if (complaints.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.inbox_rounded,
                        color: Colors.white.withOpacity(0.25), size: 56),
                    const SizedBox(height: 12),
                    Text(
                      'No complaints yet.\nTap "Raise New Issue" to get started.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.4),
                          fontSize: 14),
                    ),
                  ],
                ),
              ),
            )
          else
            FadeTransition(
              opacity: fadeAnim,
              child: Column(
                children: complaints
                    .map((c) => _ComplaintCard(
                          complaint: c,
                          onFeedbackTap: onFeedbackTap,
                        ))
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Complaint Card ────────────────────────────────────────────────────────────
class _ComplaintCard extends StatelessWidget {
  final dynamic complaint;
  final void Function(String) onFeedbackTap;

  const _ComplaintCard({required this.complaint, required this.onFeedbackTap});

  @override
  Widget build(BuildContext context) {
    final id = complaint['id']?.toString() ?? '-';
    final description = complaint['description']?.toString() ?? '-';
    final category = complaint['category']?.toString() ?? '-';
    final priority = complaint['priority']?.toString() ?? '-';
    final status = complaint['status']?.toString() ?? '-';
    final location = complaint['location']?.toString() ?? '-';
    final staff = complaint['assigned_staff']?.toString() ?? 'Not Assigned';
    final contact = complaint['staff_contact']?.toString() ?? '-';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ID + Status row
          Row(
            children: [
              Text(
                '#$id',
                style: const TextStyle(
                    color: Color(0xFF93C5FD),
                    fontSize: 12,
                    fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              _StatusBadge(status: status),
            ],
          ),
          const SizedBox(height: 10),

          // Description
          Text(
            description,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),

          // Category + Priority
          Row(
            children: [
              _InfoChip(
                  icon: Icons.category_outlined, label: category),
              const SizedBox(width: 8),
              _PriorityBadge(priority: priority),
            ],
          ),
          const SizedBox(height: 8),

          // Location
          _InfoChip(icon: Icons.location_on_outlined, label: location),
          const SizedBox(height: 8),

          // Assigned staff
          Row(
            children: [
              _InfoChip(
                  icon: Icons.person_outline_rounded, label: staff),
              if (contact != '-') ...[
                const SizedBox(width: 8),
                _InfoChip(
                    icon: Icons.phone_outlined, label: contact),
              ],
            ],
          ),

          // Confirm done button (only for Completed status)
          if (status == 'Completed') ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => onFeedbackTap(id),
                icon: const Icon(Icons.check_circle_outline_rounded,
                    size: 18),
                label: const Text(
                  'Yes, Work Done',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF22C55E),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Status badge ──────────────────────────────────────────────────────────────
class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (status) {
      case 'Pending':
        bg = const Color(0xFFF59E0B);
        fg = const Color(0xFF111827);
        break;
      case 'In Progress':
        bg = const Color(0xFF38BDF8);
        fg = const Color(0xFF0F172A);
        break;
      case 'Completed':
        bg = const Color(0xFF22C55E);
        fg = Colors.white;
        break;
      default:
        bg = const Color(0xFF9CA3AF);
        fg = Colors.white;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(status,
          style: TextStyle(
              color: fg, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}

// ── Priority badge ────────────────────────────────────────────────────────────
class _PriorityBadge extends StatelessWidget {
  final String priority;
  const _PriorityBadge({required this.priority});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (priority) {
      case 'High':
        bg = const Color(0xFFF59E0B);
        fg = const Color(0xFF111827);
        break;
      case 'Medium':
        bg = const Color(0xFF38BDF8);
        fg = const Color(0xFF0F172A);
        break;
      default:
        bg = const Color(0xFF9CA3AF);
        fg = Colors.white;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(priority,
          style: TextStyle(
              color: fg, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}

// ── Info chip ─────────────────────────────────────────────────────────────────
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withOpacity(0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white60),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }
}