import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import 'add_staff.dart';

class DeptAdminPage extends StatefulWidget {
  final String name;
  final String department;

  const DeptAdminPage({
    super.key,
    required this.name,
    required this.department,
  });

  @override
  State<DeptAdminPage> createState() => _DeptAdminDashboardState();
}

class _DeptAdminDashboardState extends State<DeptAdminPage>
    with SingleTickerProviderStateMixin {
  List<dynamic> _complaints = [];
  bool _loading = true;
  String _error = '';

  final _searchCtrl = TextEditingController();
  dynamic _searchResult;
  bool _searching = false;
  String _searchError = '';

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _loadComplaints();
  }

  @override
  void dispose() {
    _animController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadComplaints() async {
    setState(() { _loading = true; _error = ''; });
    try {
      final result = await ApiService.getDeptComplaints(department: widget.department);
      final int statusCode = result['statusCode'] as int;
      final data = result['data'];
      if (statusCode == 200 && data['success'] == true) {
        setState(() => _complaints = data['complaints'] ?? []);
        _animController.forward(from: 0);
      } else {
        setState(() => _error = data['message'] ?? 'Failed to load');
      }
    } catch (e) {
      setState(() => _error = 'Connection failed. Pull to refresh.');
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _searchComplaint() async {
    final id = _searchCtrl.text.trim();
    if (id.isEmpty) return;
    setState(() { _searching = true; _searchResult = null; _searchError = ''; });
    try {
      final result = await ApiService.searchComplaint(complaintId: id);
      final int statusCode = result['statusCode'] as int;
      final data = result['data'];
      if (statusCode == 200 && data['success'] == true) {
        setState(() => _searchResult = data['complaint']);
      } else {
        setState(() => _searchError = data['message'] ?? 'Complaint not found.');
      }
    } catch (e) {
      setState(() => _searchError = 'Search failed. Try again.');
    } finally {
      setState(() => _searching = false);
    }
  }

  int get _pendingCount => _complaints.where((c) => (c['status'] ?? '') == 'Pending').length;
  int get _inProgressCount => _complaints.where((c) => (c['status'] ?? '').contains('Progress')).length;
  int get _completedCount => _complaints.where((c) => (c['status'] ?? '') == 'Completed').length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Stack(
          children: [
            Positioned(top: -80, left: -60,
                child: _GlowCircle(color: const Color(0xFF1E3A8A).withOpacity(0.5), size: 280)),
            Positioned(bottom: -60, right: -40,
                child: _GlowCircle(color: const Color(0xFF7C3AED).withOpacity(0.25), size: 220)),

            SafeArea(
              child: RefreshIndicator(
                onRefresh: _loadComplaints,
                color: const Color(0xFF60A5FA),
                backgroundColor: const Color(0xFF1E293B),
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _Header(department: widget.department, name: widget.name),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _StatsRow(
                          total: _complaints.length,
                          pending: _pendingCount,
                          inProgress: _inProgressCount,
                          completed: _completedCount,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _ControlCard(
                          department: widget.department,
                          onAddStaff: () async {
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => AddStaffPage(department: widget.department)));
                            _loadComplaints();
                          },
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _ComplaintsCard(
                          loading: _loading,
                          error: _error,
                          complaints: _complaints,
                          fadeAnim: _fadeAnim,
                          onRetry: _loadComplaints,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                        child: _SearchCard(
                          controller: _searchCtrl,
                          searching: _searching,
                          searchResult: _searchResult,
                          searchError: _searchError,
                          onSearch: _searchComplaint,
                          onClear: () => setState(() {
                            _searchCtrl.clear();
                            _searchResult = null;
                            _searchError = '';
                          }),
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

class _Header extends StatelessWidget {
  final String department;
  final String name;
  const _Header({required this.department, required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.white.withOpacity(0.1), Colors.white.withOpacity(0.05)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.15)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('CitySync • Department Control Center', style: TextStyle(color: const Color(0xFF60A5FA).withOpacity(0.8), fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.6)),
          const SizedBox(height: 6),
          Text('$department Department', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Monitor active complaints, manage staff, and track issue resolution.', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
          const SizedBox(height: 10),
          Text('Welcome, $name', style: const TextStyle(color: Color(0xFF93C5FD), fontSize: 13, fontWeight: FontWeight.w600)),
        ])),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: const Color(0xFF1E3A8A).withOpacity(0.5), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.3))),
          child: const Column(children: [
            Icon(Icons.admin_panel_settings_rounded, color: Color(0xFF60A5FA), size: 24),
            SizedBox(height: 4),
            const Text(
              'Dept Admin',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF93C5FD),
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final int total, pending, inProgress, completed;
  const _StatsRow({required this.total, required this.pending, required this.inProgress, required this.completed});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(child: _StatBox(count: total, label: 'Total', color: const Color(0xFF6366F1))),
      const SizedBox(width: 8),
      Expanded(child: _StatBox(count: pending, label: 'Pending', color: const Color(0xFFF59E0B))),
      const SizedBox(width: 8),
      Expanded(child: _StatBox(count: inProgress, label: 'Active', color: const Color(0xFF38BDF8))),
      const SizedBox(width: 8),
      Expanded(child: _StatBox(count: completed, label: 'Done', color: const Color(0xFF22C55E))),
    ]);
  }
}

class _StatBox extends StatelessWidget {
  final int count;
  final String label;
  final Color color;
  const _StatBox({required this.count, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.25))),
      child: Column(children: [
        Text('$count', style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(color: color.withOpacity(0.7), fontSize: 10, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _ControlCard extends StatelessWidget {
  final String department;
  final VoidCallback onAddStaff;
  const _ControlCard({required this.department, required this.onAddStaff});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.07), borderRadius: BorderRadius.circular(22), border: Border.all(color: Colors.white.withOpacity(0.13))),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.tune_rounded, color: Color(0xFF60A5FA), size: 18),
            const SizedBox(width: 8),
            const Text('Department Controls', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 6),
          Text('Manage staff and monitor complaint-resolution workflows.', style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 12)),
        ])),
        const SizedBox(width: 14),
        GestureDetector(
          onTap: onAddStaff,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF7C3AED)], begin: Alignment.centerLeft, end: Alignment.centerRight),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: const Color(0xFF2563EB).withOpacity(0.35), blurRadius: 14, offset: const Offset(0, 4))],
            ),
            child: const Row(children: [
              Icon(Icons.person_add_rounded, color: Colors.white, size: 16),
              SizedBox(width: 6),
              Text('Add Staff', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _ComplaintsCard extends StatelessWidget {
  final bool loading;
  final String error;
  final List<dynamic> complaints;
  final Animation<double> fadeAnim;
  final VoidCallback onRetry;
  const _ComplaintsCard({required this.loading, required this.error, required this.complaints, required this.fadeAnim, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.07), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white.withOpacity(0.13))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Row(children: [
            const Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B), size: 20),
            const SizedBox(width: 8),
            const Text('Active Complaints', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
            const Spacer(),
            if (!loading && error.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: const Color(0xFFF59E0B).withOpacity(0.15), borderRadius: BorderRadius.circular(999), border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.35))),
                child: Text('${complaints.length} Complaints', style: const TextStyle(color: Color(0xFFFCD34D), fontSize: 11, fontWeight: FontWeight.w700)),
              ),
          ]),
        ),
        const SizedBox(height: 14),
        if (loading)
          const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator(color: Color(0xFF60A5FA), strokeWidth: 2.5)))
        else if (error.isNotEmpty)
          Padding(padding: const EdgeInsets.all(36), child: Center(child: Column(children: [
            const Icon(Icons.wifi_off_rounded, color: Colors.white24, size: 48),
            const SizedBox(height: 10),
            Text(error, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white38, fontSize: 13)),
            const SizedBox(height: 14),
            ElevatedButton(onPressed: onRetry, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: const Text('Retry')),
          ])))
        else if (complaints.isEmpty)
          Padding(padding: const EdgeInsets.all(40), child: Center(child: Column(children: [
            Icon(Icons.check_circle_outline_rounded, color: Colors.white.withOpacity(0.2), size: 52),
            const SizedBox(height: 10),
            Text('No active complaints. All clear!', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 13)),
          ])))
        else
          FadeTransition(
            opacity: fadeAnim,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
              child: Column(children: complaints.map((c) => _ComplaintCard(complaint: c)).toList()),
            ),
          ),
      ]),
    );
  }
}

class _ComplaintCard extends StatefulWidget {
  final dynamic complaint;
  const _ComplaintCard({required this.complaint});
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
    final staff = c['assigned_staff']?.toString() ?? 'Not Assigned';
    final contact = c['staff_contact']?.toString() ?? '-';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.09))),
      child: Column(children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFF1E3A8A).withOpacity(0.5), borderRadius: BorderRadius.circular(7)),
                child: Text('#$id', style: const TextStyle(color: Color(0xFF93C5FD), fontSize: 11, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(description, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
              const SizedBox(width: 8),
              _PriorityBadge(priority: priority),
              const SizedBox(width: 6),
              _StatusBadge(status: status),
              const SizedBox(width: 4),
              Icon(_expanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: Colors.white30, size: 18),
            ]),
          ),
        ),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 250),
          crossFadeState: _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          firstChild: const SizedBox.shrink(),
          secondChild: Container(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.white.withOpacity(0.08)))),
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(description, style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 13)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _InfoChip(icon: Icons.category_outlined, label: category, color: const Color(0xFF6366F1)),
                _InfoChip(icon: Icons.location_on_outlined, label: location, color: const Color(0xFF0EA5E9)),
                _InfoChip(icon: Icons.person_outline_rounded, label: staff, color: const Color(0xFF22C55E)),
                if (contact != '-') _InfoChip(icon: Icons.phone_outlined, label: contact, color: const Color(0xFFF59E0B)),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _SearchCard extends StatelessWidget {
  final TextEditingController controller;
  final bool searching;
  final dynamic searchResult;
  final String searchError;
  final VoidCallback onSearch;
  final VoidCallback onClear;
  const _SearchCard({required this.controller, required this.searching, required this.searchResult, required this.searchError, required this.onSearch, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.07), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white.withOpacity(0.13))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.search_rounded, color: Color(0xFF60A5FA), size: 20),
          SizedBox(width: 8),
          Text('Search Past Records', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              keyboardType: TextInputType.number,
              onSubmitted: (_) => onSearch(),
              decoration: InputDecoration(
                hintText: 'Enter Complaint ID',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.25), fontSize: 13),
                prefixIcon: const Icon(Icons.tag_rounded, color: Colors.white38, size: 18),
                filled: true, fillColor: Colors.white.withOpacity(0.06),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
                focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14)), borderSide: BorderSide(color: Color(0xFF3B82F6), width: 1.5)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: searching ? null : onSearch,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF7C3AED)]),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: const Color(0xFF2563EB).withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 4))],
              ),
              child: searching
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.search_rounded, color: Colors.white, size: 20),
            ),
          ),
        ]),
        if (searchError.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.redAccent.withOpacity(0.3))),
            child: Row(children: [
              const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text(searchError, style: const TextStyle(color: Colors.redAccent, fontSize: 12))),
            ]),
          ),
        ],
        if (searchResult != null) ...[
          const SizedBox(height: 14),
          _SearchResultCard(result: searchResult, onClear: onClear),
        ],
      ]),
    );
  }
}

class _SearchResultCard extends StatelessWidget {
  final dynamic result;
  final VoidCallback onClear;
  const _SearchResultCard({required this.result, required this.onClear});

  @override
  Widget build(BuildContext context) {
    final id = result['id']?.toString() ?? '-';
    final description = result['description']?.toString() ?? '-';
    final category = result['category']?.toString() ?? '-';
    final priority = result['priority']?.toString() ?? '-';
    final status = result['status']?.toString() ?? '-';
    final location = result['location']?.toString() ?? '-';
    final staff = result['assigned_staff']?.toString() ?? 'Not Assigned';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF1E3A8A).withOpacity(0.2), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: const Color(0xFF1E3A8A), borderRadius: BorderRadius.circular(8)),
              child: Text('#$id', style: const TextStyle(color: Color(0xFF93C5FD), fontSize: 12, fontWeight: FontWeight.w700))),
          const Spacer(),
          _StatusBadge(status: status),
          const SizedBox(width: 8),
          GestureDetector(onTap: onClear, child: Icon(Icons.close_rounded, color: Colors.white.withOpacity(0.4), size: 18)),
        ]),
        const SizedBox(height: 10),
        Text(description, style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 13)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 6, children: [
          _InfoChip(icon: Icons.category_outlined, label: category, color: const Color(0xFF6366F1)),
          _InfoChip(icon: Icons.flag_outlined, label: priority, color: const Color(0xFFF59E0B)),
          _InfoChip(icon: Icons.location_on_outlined, label: location, color: const Color(0xFF0EA5E9)),
          _InfoChip(icon: Icons.person_outline_rounded, label: staff, color: const Color(0xFF22C55E)),
        ]),
      ]),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  final String priority;
  const _PriorityBadge({required this.priority});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (priority) {
      case 'High': bg = const Color(0xFFEF4444); fg = Colors.white; break;
      case 'Medium': bg = const Color(0xFFF59E0B); fg = const Color(0xFF111827); break;
      default: bg = const Color(0xFF9CA3AF); fg = Colors.white;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(priority, style: TextStyle(color: fg, fontSize: 9, fontWeight: FontWeight.w700)),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    if (status.contains('Progress')) { bg = const Color(0xFF38BDF8); fg = const Color(0xFF0F172A); }
    else if (status == 'Completed') { bg = const Color(0xFF22C55E); fg = Colors.white; }
    else if (status == 'Pending') { bg = const Color(0xFFF59E0B); fg = const Color(0xFF111827); }
    else { bg = const Color(0xFF6B7280); fg = Colors.white; }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(status, style: TextStyle(color: fg, fontSize: 9, fontWeight: FontWeight.w700)),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _InfoChip({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(9), border: Border.all(color: color.withOpacity(0.25))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: color, size: 12),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 11)),
      ]),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  final Color color;
  final double size;
  const _GlowCircle({required this.color, required this.size});

  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: color, blurRadius: size * 0.7, spreadRadius: size * 0.15)], color: color),
  );
}