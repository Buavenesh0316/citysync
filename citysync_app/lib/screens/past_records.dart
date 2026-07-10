import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';

class PastRecordsPage extends StatefulWidget {
  final String userId;
  const PastRecordsPage({super.key, required this.userId});

  @override
  State<PastRecordsPage> createState() => _PastRecordsPageState();
}

class _PastRecordsPageState extends State<PastRecordsPage>
    with SingleTickerProviderStateMixin {
  List<dynamic> _complaints = [];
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
    _loadPastRecords();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadPastRecords() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final result =
          await ApiService.getPastRecords(userId: widget.userId);
      final int statusCode = result['statusCode'] as int;
      final data = result['data'];

      if (statusCode == 200 && data['success'] == true) {
        setState(() => _complaints = data['complaints'] ?? []);
        _animController.forward(from: 0);
      } else {
        setState(() => _error = data['message'] ?? 'Failed to load records');
      }
    } catch (e) {
      setState(() => _error = 'Connection failed. Pull to refresh.');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Stack(
          children: [
            // ── Background glows ──────────────────────────────
            Positioned(
              top: -80,
              right: -60,
              child: _GlowCircle(
                  color: const Color(0xFF7C3AED).withOpacity(0.3),
                  size: 260),
            ),
            Positioned(
              bottom: -60,
              left: -40,
              child: _GlowCircle(
                  color: const Color(0xFF0EA5E9).withOpacity(0.25),
                  size: 220),
            ),

            SafeArea(
              child: RefreshIndicator(
                onRefresh: _loadPastRecords,
                color: const Color(0xFF60A5FA),
                backgroundColor: const Color(0xFF1E293B),
                child: CustomScrollView(
                  slivers: [
                    // ── Header ────────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _Header(),
                      ),
                    ),

                    // ── Table card ────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                        child: _TableCard(
                          loading: _loading,
                          error: _error,
                          complaints: _complaints,
                          fadeAnim: _fadeAnim,
                          onRetry: _loadPastRecords,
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
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
                color: color,
                blurRadius: size * 0.7,
                spreadRadius: size * 0.15)
          ],
          color: color,
        ),
      );
}

// ── Header ────────────────────────────────────────────────────────────────────
class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Back button row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: Colors.white.withOpacity(0.15)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.arrow_back_ios_new_rounded,
                        size: 14, color: Colors.white),
                    SizedBox(width: 6),
                    Text(
                      'Back Dashboard',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
            // Mini brand chip
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.07),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white.withOpacity(0.12)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_city_rounded,
                      size: 13, color: Color(0xFF60A5FA)),
                  const SizedBox(width: 5),
                  Text(
                    'CitySync',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // Title block
        Text(
          'CitySync • Complaint Archive',
          style: TextStyle(
            color: const Color(0xFF60A5FA).withOpacity(0.8),
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Past Complaint Records',
          style: TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'View completed and closed civic complaints with department and resolution details.',
          style:
              TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13),
        ),
      ],
    );
  }
}

// ── Table card ────────────────────────────────────────────────────────────────
class _TableCard extends StatelessWidget {
  final bool loading;
  final String error;
  final List<dynamic> complaints;
  final Animation<double> fadeAnim;
  final VoidCallback onRetry;

  const _TableCard({
    required this.loading,
    required this.error,
    required this.complaints,
    required this.fadeAnim,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Card top bar ────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              children: [
                const Icon(Icons.history_rounded,
                    color: Color(0xFF60A5FA), size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Complaint History',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                if (!loading && error.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF7C3AED).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                          color: const Color(0xFF7C3AED).withOpacity(0.4)),
                    ),
                    child: Text(
                      '${complaints.length} Records',
                      style: const TextStyle(
                          color: Color(0xFFC4B5FD),
                          fontSize: 12,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Body ─────────────────────────────────────────────
          if (loading)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(
                child: CircularProgressIndicator(
                    color: Color(0xFF60A5FA), strokeWidth: 2.5),
              ),
            )
          else if (error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(40),
              child: Center(
                child: Column(
                  children: [
                    const Icon(Icons.wifi_off_rounded,
                        color: Colors.white24, size: 52),
                    const SizedBox(height: 12),
                    Text(error,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white38, fontSize: 14)),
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
            Padding(
              padding: const EdgeInsets.all(48),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.folder_open_rounded,
                        color: Colors.white.withOpacity(0.2), size: 56),
                    const SizedBox(height: 12),
                    Text(
                      'No past records found.\nCompleted complaints will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.35),
                          fontSize: 14),
                    ),
                  ],
                ),
              ),
            )
          else
            FadeTransition(
              opacity: fadeAnim,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: Column(
                  children: complaints
                      .map((c) => _RecordCard(complaint: c))
                      .toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Record card ───────────────────────────────────────────────────────────────
class _RecordCard extends StatefulWidget {
  final dynamic complaint;
  const _RecordCard({required this.complaint});

  @override
  State<_RecordCard> createState() => _RecordCardState();
}

class _RecordCardState extends State<_RecordCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.complaint;
    final id = c['id']?.toString() ?? '-';
    final description = c['description']?.toString() ?? '-';
    final category = c['category']?.toString() ?? '-';
    final priority = c['priority']?.toString() ?? '-';
    final status = c['status']?.toString() ?? '-';
    final location = c['location']?.toString() ?? '-';
    final staff = c['assigned_staff']?.toString() ?? 'Not Assigned';
    final contact = c['staff_contact']?.toString() ?? '-';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.09)),
      ),
      child: Column(
        children: [
          // ── Main row (always visible) ───────────────────────
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  // ID badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E3A8A).withOpacity(0.6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '#$id',
                      style: const TextStyle(
                          color: Color(0xFF93C5FD),
                          fontSize: 12,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Description (truncated)
                  Expanded(
                    child: Text(
                      description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Status badge
                  _StatusBadge(status: status),
                  const SizedBox(width: 6),

                  // Expand arrow
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: Colors.white38,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),

          // ── Expanded details ────────────────────────────────
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 250),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Colors.white.withOpacity(0.08)),
                ),
              ),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Description full
                  Text(
                    description,
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 13),
                  ),
                  const SizedBox(height: 14),

                  // Detail chips grid
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _DetailChip(
                          icon: Icons.category_outlined,
                          label: 'Category',
                          value: category,
                          color: const Color(0xFF6366F1)),
                      _DetailChip(
                          icon: Icons.flag_outlined,
                          label: 'Priority',
                          value: priority,
                          color: _priorityColor(priority)),
                      _DetailChip(
                          icon: Icons.location_on_outlined,
                          label: 'Location',
                          value: location,
                          color: const Color(0xFF0EA5E9)),
                      _DetailChip(
                          icon: Icons.person_outline_rounded,
                          label: 'Staff',
                          value: staff,
                          color: const Color(0xFF22C55E)),
                      if (contact != '-')
                        _DetailChip(
                            icon: Icons.phone_outlined,
                            label: 'Contact',
                            value: contact,
                            color: const Color(0xFFF59E0B)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _priorityColor(String priority) {
    switch (priority) {
      case 'High':
        return const Color(0xFFEF4444);
      case 'Medium':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF9CA3AF);
    }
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
      case 'Completed':
        bg = const Color(0xFF22C55E);
        fg = Colors.white;
        break;
      case 'Closed':
        bg = const Color(0xFF9CA3AF);
        fg = Colors.white;
        break;
      case 'Confirmed':
        bg = const Color(0xFF3B82F6);
        fg = Colors.white;
        break;
      default:
        bg = const Color(0xFF6B7280);
        fg = Colors.white;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(status,
          style: TextStyle(
              color: fg, fontSize: 10, fontWeight: FontWeight.w700)),
    );
  }
}

// ── Detail chip ───────────────────────────────────────────────────────────────
class _DetailChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _DetailChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      color: color.withOpacity(0.7),
                      fontSize: 10,
                      fontWeight: FontWeight.w500)),
              Text(value,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}