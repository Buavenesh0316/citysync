import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/api_service.dart';

class ProviderPage extends StatefulWidget {
  final String staffId;
  final String phone;
  final String department;

  const ProviderPage({
    super.key,
    required this.staffId,
    required this.phone,
    required this.department,
  });

  @override
  State<ProviderPage> createState() => _ProviderDashboardState();
}

class _ProviderDashboardState extends State<ProviderPage>
    with SingleTickerProviderStateMixin {
  List<dynamic> _newComplaints = [];
  List<dynamic> _myComplaints = [];
  bool _loading = true;
  String _error = '';

  // Tab: 0 = New, 1 = My Work, 2 = Map
  int _activeTab = 0;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _loadData();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final result = await ApiService.getProviderDashboard(
        staffId: widget.staffId,
        phone: widget.phone,
      );
      final int statusCode = result['statusCode'] as int;
      final data = result['data'];

      if (statusCode == 200 && data['success'] == true) {
        setState(() {
          _newComplaints = data['new_complaints'] ?? [];
          _myComplaints = data['my_complaints'] ?? [];
        });
        _animController.forward(from: 0);
      } else {
        setState(() => _error = data['message'] ?? 'Failed to load data');
      }
    } catch (e) {
      setState(() => _error = 'Connection failed. Pull to refresh.');
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _acceptComplaint(String complaintId) async {
    try {
      final result = await ApiService.acceptComplaint(
        complaintId: complaintId,
        phone: widget.phone,
      );
      final data = result['data'];
      if (!mounted) return;
      _showSnack(
        data['message'] ?? 'Accepted!',
        success: data['success'] == true,
      );
      if (data['success'] == true) _loadData();
    } catch (e) {
      _showSnack('Failed to accept complaint.', success: false);
    }
  }

  Future<void> _markCompleted(String complaintId) async {
    try {
      final result = await ApiService.markCompleted(
        complaintId: complaintId,
      );
      final data = result['data'];
      if (!mounted) return;
      _showSnack(
        data['message'] ?? 'Marked as completed!',
        success: data['success'] == true,
      );
      if (data['success'] == true) _loadData();
    } catch (e) {
      _showSnack('Failed to mark completed.', success: false);
    }
  }

  void _showSnack(String msg, {required bool success}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor:
          success ? const Color(0xFF22C55E) : Colors.redAccent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  void _confirmAccept(String complaintId, String description) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF1E293B),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Accept Complaint',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.55), fontSize: 13),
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
                      child: Text('Cancel',
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.5))),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _acceptComplaint(complaintId);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3B82F6),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Accept',
                          style: TextStyle(fontWeight: FontWeight.w700)),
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

  // ── Build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Stack(
          children: [
            Positioned(
              top: -80,
              left: -60,
              child: _GlowCircle(
                  color: const Color(0xFF7C3AED).withOpacity(0.3),
                  size: 260),
            ),
            Positioned(
              bottom: -60,
              right: -40,
              child: _GlowCircle(
                  color: const Color(0xFF0EA5E9).withOpacity(0.2),
                  size: 200),
            ),
            SafeArea(
              child: RefreshIndicator(
                onRefresh: _loadData,
                color: const Color(0xFF60A5FA),
                backgroundColor: const Color(0xFF1E293B),
                child: CustomScrollView(
                  slivers: [
                    // ── Top bar ───────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _TopBar(department: widget.department),
                      ),
                    ),

                    // ── Stats row ─────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _StatsRow(
                          newCount: _newComplaints.length,
                          inProgressCount: _myComplaints
                              .where((c) =>
                                  (c['status'] ?? '').contains('Progress'))
                              .length,
                          completedCount: _myComplaints
                              .where((c) => c['status'] == 'Completed')
                              .length,
                        ),
                      ),
                    ),

                    // ── Tab bar ───────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _TabBar(
                          activeTab: _activeTab,
                          newCount: _newComplaints.length,
                          myCount: _myComplaints.length,
                          onTabChanged: (i) =>
                              setState(() => _activeTab = i),
                        ),
                      ),
                    ),

                    // ── Content ───────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                        child: _loading
                            ? const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(60),
                                  child: CircularProgressIndicator(
                                      color: Color(0xFF60A5FA),
                                      strokeWidth: 2.5),
                                ),
                              )
                            : _error.isNotEmpty
                                ? _ErrorView(
                                    error: _error, onRetry: _loadData)
                                : FadeTransition(
                                    opacity: _fadeAnim,
                                    child: _activeTab == 0
                                        ? _NewComplaintsTab(
                                            complaints: _newComplaints,
                                            onAccept: _confirmAccept,
                                          )
                                        : _activeTab == 1
                                            ? _MyWorkTab(
                                                complaints: _myComplaints,
                                                onMarkCompleted:
                                                    _markCompleted,
                                              )
                                            : _MapTab(
                                                allComplaints: [
                                                  ..._newComplaints,
                                                  ..._myComplaints
                                                ],
                                              ),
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

// ── Top bar ───────────────────────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final String department;
  const _TopBar({required this.department});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_city_rounded,
              color: Color(0xFF60A5FA), size: 20),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('CitySync',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
              Text(
                '$department Department',
                style: TextStyle(
                    color: Colors.white.withOpacity(0.5), fontSize: 11),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF7C3AED).withOpacity(0.2),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                  color: const Color(0xFF7C3AED).withOpacity(0.4)),
            ),
            child: const Row(
              children: [
                Icon(Icons.engineering_rounded,
                    size: 13, color: Color(0xFFC4B5FD)),
                SizedBox(width: 5),
                Text('Provider',
                    style: TextStyle(
                        color: Color(0xFFC4B5FD),
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stats row ─────────────────────────────────────────────────────────────────
class _StatsRow extends StatelessWidget {
  final int newCount;
  final int inProgressCount;
  final int completedCount;

  const _StatsRow({
    required this.newCount,
    required this.inProgressCount,
    required this.completedCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
            child: _StatBox(
                count: newCount,
                label: 'New',
                color: const Color(0xFFF59E0B))),
        const SizedBox(width: 10),
        Expanded(
            child: _StatBox(
                count: inProgressCount,
                label: 'In Progress',
                color: const Color(0xFF38BDF8))),
        const SizedBox(width: 10),
        Expanded(
            child: _StatBox(
                count: completedCount,
                label: 'Completed',
                color: const Color(0xFF22C55E))),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  final int count;
  final String label;
  final Color color;
  const _StatBox(
      {required this.count, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        children: [
          Text('$count',
              style: TextStyle(
                  color: color,
                  fontSize: 26,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(
                  color: color.withOpacity(0.7),
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// ── Tab bar ───────────────────────────────────────────────────────────────────
class _TabBar extends StatelessWidget {
  final int activeTab;
  final int newCount;
  final int myCount;
  final void Function(int) onTabChanged;

  const _TabBar({
    required this.activeTab,
    required this.newCount,
    required this.myCount,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tabs = [
      {'label': 'New Complaints', 'icon': Icons.inbox_rounded, 'count': newCount},
      {'label': 'My Work', 'icon': Icons.build_rounded, 'count': myCount},
      {'label': 'Map View', 'icon': Icons.map_rounded, 'count': 0},
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final isActive = activeTab == i;
          final tab = tabs[i];
          return Expanded(
            child: GestureDetector(
              onTap: () => onTabChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isActive
                      ? const Color(0xFF3B82F6).withOpacity(0.25)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  border: isActive
                      ? Border.all(
                          color: const Color(0xFF3B82F6).withOpacity(0.4))
                      : null,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(tab['icon'] as IconData,
                            size: 14,
                            color: isActive
                                ? const Color(0xFF60A5FA)
                                : Colors.white38),
                        if ((tab['count'] as int) > 0) ...[
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${tab['count']}',
                              style: const TextStyle(
                                  color: Colors.black,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tab['label'] as String,
                      style: TextStyle(
                        color: isActive
                            ? const Color(0xFF93C5FD)
                            : Colors.white38,
                        fontSize: 10,
                        fontWeight: isActive
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ── New Complaints tab ────────────────────────────────────────────────────────
class _NewComplaintsTab extends StatelessWidget {
  final List<dynamic> complaints;
  final void Function(String id, String description) onAccept;

  const _NewComplaintsTab(
      {required this.complaints, required this.onAccept});

  @override
  Widget build(BuildContext context) {
    if (complaints.isEmpty) {
      return _EmptyState(
          icon: Icons.inbox_rounded,
          message: 'No new complaints.\nCheck back later.');
    }
    return Column(
      children: complaints
          .map((c) => _ComplaintCard(
                complaint: c,
                showImage: true,
                action: _ActionButton(
                  label: 'Accept',
                  icon: Icons.check_circle_outline_rounded,
                  color: const Color(0xFF3B82F6),
                  onTap: () => onAccept(
                    c['id']?.toString() ?? '',
                    c['description']?.toString() ?? '',
                  ),
                ),
              ))
          .toList(),
    );
  }
}

// ── My Work tab ───────────────────────────────────────────────────────────────
class _MyWorkTab extends StatelessWidget {
  final List<dynamic> complaints;
  final void Function(String id) onMarkCompleted;

  const _MyWorkTab(
      {required this.complaints, required this.onMarkCompleted});

  @override
  Widget build(BuildContext context) {
    if (complaints.isEmpty) {
      return _EmptyState(
          icon: Icons.build_rounded,
          message: 'No work assigned yet.\nAccept a complaint to begin.');
    }
    return Column(
      children: complaints.map((c) {
        final status = c['status']?.toString() ?? '';
        Widget action;

        if (status.contains('Progress')) {
          action = _ActionButton(
            label: 'Mark Completed',
            icon: Icons.task_alt_rounded,
            color: const Color(0xFF22C55E),
            onTap: () => onMarkCompleted(c['id']?.toString() ?? ''),
          );
        } else if (status == 'Completed') {
          action = Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF22C55E).withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: const Color(0xFF22C55E).withOpacity(0.3)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified_rounded,
                    color: Color(0xFF22C55E), size: 14),
                SizedBox(width: 6),
                Text('Completed',
                    style: TextStyle(
                        color: Color(0xFF86EFAC),
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          );
        } else {
          action = const SizedBox.shrink();
        }

        return _ComplaintCard(
          complaint: c,
          showImage: true,
          action: action,
        );
      }).toList(),
    );
  }
}

// ── Map tab ───────────────────────────────────────────────────────────────────
class _MapTab extends StatelessWidget {
  final List<dynamic> allComplaints;
  const _MapTab({required this.allComplaints});

  @override
  Widget build(BuildContext context) {
    final markers = allComplaints.where((c) {
      final lat = double.tryParse(c['lat']?.toString() ?? '');
      final lon = double.tryParse(c['lon']?.toString() ?? '');
      return lat != null && lon != null;
    }).map((c) {
      final lat = double.parse(c['lat'].toString());
      final lon = double.parse(c['lon'].toString());
      final desc = c['description']?.toString() ?? '';
      final location = c['location']?.toString() ?? '';
      final status = c['status']?.toString() ?? '';

      return Marker(
        point: LatLng(lat, lon),
        width: 40,
        height: 40,
        child: GestureDetector(
          onTap: () => _showMarkerInfo(context, desc, location, status),
          child: const Icon(Icons.location_pin,
              color: Colors.redAccent, size: 40),
        ),
      );
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Complaint Locations',
          style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          '${markers.length} complaint${markers.length == 1 ? '' : 's'} pinned on map',
          style:
              TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: 380,
            child: FlutterMap(
              options: const MapOptions(
                initialCenter: LatLng(13.0827, 80.2707),
                initialZoom: 12,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.citysync.app',
                ),
                MarkerLayer(markers: markers),
              ],
            ),
          ),
        ),
        if (markers.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Center(
              child: Text(
                'No complaints with location data yet.',
                style: TextStyle(
                    color: Colors.white.withOpacity(0.35), fontSize: 13),
              ),
            ),
          ),
      ],
    );
  }

  void _showMarkerInfo(
      BuildContext context, String desc, String location, String status) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Complaint Details',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Text(desc,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.8), fontSize: 14)),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    color: Color(0xFF60A5FA), size: 14),
                const SizedBox(width: 6),
                Text(location,
                    style: const TextStyle(
                        color: Color(0xFF93C5FD), fontSize: 12)),
                const Spacer(),
                _StatusBadge(status: status),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ── Complaint card ────────────────────────────────────────────────────────────
class _ComplaintCard extends StatefulWidget {
  final dynamic complaint;
  final bool showImage;
  final Widget action;

  const _ComplaintCard({
    required this.complaint,
    required this.showImage,
    required this.action,
  });

  @override
  State<_ComplaintCard> createState() => _ComplaintCardState();
}

class _ComplaintCardState extends State<_ComplaintCard> {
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
    final imageUrl = c['image_url']?.toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          // Header row
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E3A8A).withOpacity(0.6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('#$id',
                        style: const TextStyle(
                            color: Color(0xFF93C5FD),
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 10),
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
                  _StatusBadge(status: status),
                  const SizedBox(width: 6),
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

          // Expanded details
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 250),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Container(
              decoration: BoxDecoration(
                border: Border(
                    top: BorderSide(color: Colors.white.withOpacity(0.08))),
              ),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Image
                  if (widget.showImage && imageUrl != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        imageUrl,
                        height: 160,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Icon(Icons.broken_image_outlined,
                                color: Colors.white24),
                          ),
                        ),
                      ),
                    ),

                  if (widget.showImage && imageUrl != null)
                    const SizedBox(height: 12),

                  // Detail chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _InfoChip(
                          icon: Icons.category_outlined,
                          label: category,
                          color: const Color(0xFF6366F1)),
                      _InfoChip(
                          icon: Icons.flag_outlined,
                          label: priority,
                          color: _priorityColor(priority)),
                      _InfoChip(
                          icon: Icons.location_on_outlined,
                          label: location,
                          color: const Color(0xFF0EA5E9)),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Action button
                  widget.action,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _priorityColor(String p) {
    switch (p) {
      case 'High':
        return const Color(0xFFEF4444);
      case 'Medium':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF9CA3AF);
    }
  }
}

// ── Action button ─────────────────────────────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 16, color: Colors.white),
        label: Text(label,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w700)),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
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
    if (status.contains('Progress')) {
      bg = const Color(0xFF38BDF8);
      fg = const Color(0xFF0F172A);
    } else if (status == 'Completed') {
      bg = const Color(0xFF22C55E);
      fg = Colors.white;
    } else if (status == 'Pending') {
      bg = const Color(0xFFF59E0B);
      fg = const Color(0xFF111827);
    } else {
      bg = const Color(0xFF9CA3AF);
      fg = Colors.white;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(status,
          style: TextStyle(
              color: fg, fontSize: 10, fontWeight: FontWeight.w700)),
    );
  }
}

// ── Info chip ─────────────────────────────────────────────────────────────────
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _InfoChip(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.85), fontSize: 11)),
        ],
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          children: [
            Icon(icon, color: Colors.white.withOpacity(0.2), size: 56),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.35), fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Error view ────────────────────────────────────────────────────────────────
class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            const Icon(Icons.wifi_off_rounded,
                color: Colors.white24, size: 52),
            const SizedBox(height: 12),
            Text(error,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(color: Colors.white38, fontSize: 14)),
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