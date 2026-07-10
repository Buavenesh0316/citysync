import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';

class SuperAdminPage extends StatefulWidget {
  final String name;
  const SuperAdminPage({super.key, required this.name});

  @override
  State<SuperAdminPage> createState() => _SuperAdminDashboardState();
}

class _SuperAdminDashboardState extends State<SuperAdminPage>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic> _stats = {};
  List<dynamic> _deptAdmins = [];
  bool _loading = true;
  String _error = '';

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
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
    setState(() { _loading = true; _error = ''; });
    try {
      final results = await Future.wait([
        ApiService.getAllStats(),
        ApiService.getSuperAdminData(),
      ]);

      final statsRes = results[0];
      final adminsRes = results[1];

      if (statsRes['statusCode'] == 200 && statsRes['data']['success'] == true) {
        _stats = statsRes['data'] as Map<String, dynamic>;
      }
      if (adminsRes['statusCode'] == 200 && adminsRes['data']['success'] == true) {
        _deptAdmins = adminsRes['data']['dept_admins'] ?? [];
      }

      if (_stats.isEmpty && _deptAdmins.isEmpty) {
        setState(() => _error = 'Failed to load dashboard data.');
      } else {
        _animController.forward(from: 0);
      }
    } catch (e) {
      setState(() => _error = 'Connection failed. Pull to refresh.');
    } finally {
      setState(() => _loading = false);
    }
  }

  // ── Create Admin Bottom Sheet ─────────────────────────────────────────────
  Future<void> _showCreateAdminDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String selectedDept = 'Road';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0D1220),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
              left: 20, right: 20, top: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Text('Create Dept Admin',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.pop(ctx),
                  child: Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(9)),
                    child: Icon(Icons.close_rounded, color: Colors.white.withOpacity(0.4), size: 16),
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              _field(nameCtrl, 'Full Name', Icons.person_rounded),
              const SizedBox(height: 12),
              _field(phoneCtrl, 'Phone Number', Icons.phone_rounded),
              const SizedBox(height: 12),
              _field(passCtrl, 'Password', Icons.lock_rounded, obscure: true),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedDept,
                dropdownColor: const Color(0xFF131928),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.business_rounded, color: Colors.white38, size: 18),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.06),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
                ),
                items: ['Road', 'Water', 'Electricity', 'Sanitation']
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
                onChanged: (v) => setModalState(() => selectedDept = v!),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    await ApiService.createDeptAdmin(
                      name: nameCtrl.text,
                      phone: phoneCtrl.text,
                      password: passCtrl.text,
                      department: selectedDept,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                    _loadData();
                  },
                  child: const Text('Create Admin',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String hint, IconData icon, {bool obscure = false}) {
    return TextField(
      controller: ctrl,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.25)),
        prefixIcon: Icon(icon, color: Colors.white38, size: 18),
        filled: true,
        fillColor: Colors.white.withOpacity(0.06),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
        focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: Color(0xFF3B82F6), width: 1.5)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060D1F),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Stack(
          children: [
            Positioned(top: -100, left: -80,
                child: _GlowCircle(color: const Color(0xFF1E3A8A).withOpacity(0.55), size: 320)),
            Positioned(top: -60, right: -60,
                child: _GlowCircle(color: const Color(0xFF7C3AED).withOpacity(0.3), size: 240)),
            Positioned(bottom: -80, left: -40,
                child: _GlowCircle(color: const Color(0xFF0EA5E9).withOpacity(0.2), size: 200)),

            SafeArea(
              child: RefreshIndicator(
                onRefresh: _loadData,
                color: const Color(0xFF60A5FA),
                backgroundColor: const Color(0xFF1E293B),
                child: _loading
                    ? const Center(child: CircularProgressIndicator(color: Color(0xFF60A5FA), strokeWidth: 2.5))
                    : _error.isNotEmpty && _stats.isEmpty
                        ? _ErrorView(error: _error, onRetry: _loadData)
                        : FadeTransition(
                            opacity: _fadeAnim,
                            child: CustomScrollView(
                              slivers: [
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                                    child: _Header(name: widget.name),
                                  ),
                                ),
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                                    child: _AnalyticsGrid(stats: _stats),
                                  ),
                                ),
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                                    child: _ControlPanel(
                                      onCreateDeptAdmin: () async {
                                        await _showCreateAdminDialog(context);
                                      },
                                      onDepartments: () {},
                                      onAnalytics: () {},
                                    ),
                                  ),
                                ),
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
                                    child: _DeptAdminsCard(admins: _deptAdmins),
                                  ),
                                ),
                              ],
                            ),
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Header ────────────────────────────────────────────────────────────────────
class _Header extends StatelessWidget {
  final String name;
  const _Header({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.white.withOpacity(0.1), Colors.white.withOpacity(0.04)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withOpacity(0.14)),
        boxShadow: [BoxShadow(color: const Color(0xFF1E3A8A).withOpacity(0.3), blurRadius: 30, offset: const Offset(0, 8))],
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('CitySync • Module 5', style: TextStyle(color: const Color(0xFF60A5FA).withOpacity(0.8), fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.8)),
          const SizedBox(height: 6),
          const Text('Smart Command Center', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1.15)),
          const SizedBox(height: 8),
          Text('Centralized monitoring for smart-city governance and urban intelligence.', style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 12, height: 1.5)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: const Color(0xFF1E3A8A).withOpacity(0.4), borderRadius: BorderRadius.circular(999), border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.35))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.person_rounded, size: 13, color: Color(0xFF60A5FA)),
              const SizedBox(width: 6),
              Text('Welcome, $name', style: const TextStyle(color: Color(0xFF93C5FD), fontSize: 12, fontWeight: FontWeight.w600)),
            ]),
          ),
        ])),
        const SizedBox(width: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF1E3A8A), Color(0xFF4C1D95)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: const Color(0xFF1E3A8A).withOpacity(0.5), blurRadius: 20, spreadRadius: 2)],
          ),
          child: const Column(children: [
            Icon(Icons.shield_rounded, color: Colors.white, size: 28),
            SizedBox(height: 6),
            Text('Super Admin', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
          ]),
        ),
      ]),
    );
  }
}

// ── Analytics grid ────────────────────────────────────────────────────────────
class _AnalyticsGrid extends StatelessWidget {
  final Map<String, dynamic> stats;
  const _AnalyticsGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    final items = [
      {'icon': Icons.warning_amber_rounded, 'value': stats['total_complaints']?.toString() ?? '0', 'label': 'Total Complaints', 'color': const Color(0xFFF59E0B), 'bg': const Color(0xFFF59E0B)},
      {'icon': Icons.autorenew_rounded, 'value': stats['active_complaints']?.toString() ?? '0', 'label': 'Active Cases', 'color': const Color(0xFF38BDF8), 'bg': const Color(0xFF38BDF8)},
      {'icon': Icons.check_circle_rounded, 'value': stats['completed_complaints']?.toString() ?? '0', 'label': 'Completed', 'color': const Color(0xFF22C55E), 'bg': const Color(0xFF22C55E)},
      {'icon': Icons.groups_rounded, 'value': stats['total_staff']?.toString() ?? '0', 'label': 'Total Staff', 'color': const Color(0xFF818CF8), 'bg': const Color(0xFF6366F1)},
    ];

    return GridView.count(
      crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.55,
      children: items.map((item) {
        final color = item['color'] as Color;
        final bg = item['bg'] as Color;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: bg.withOpacity(0.08), borderRadius: BorderRadius.circular(20), border: Border.all(color: bg.withOpacity(0.22))),
          child: Row(children: [
            Container(width: 44, height: 44, decoration: BoxDecoration(color: bg.withOpacity(0.18), borderRadius: BorderRadius.circular(13)),
                child: Icon(item['icon'] as IconData, color: color, size: 22)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(item['value'] as String, style: TextStyle(color: color, fontSize: 26, fontWeight: FontWeight.w800, height: 1)),
              const SizedBox(height: 4),
              Text(item['label'] as String, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11, fontWeight: FontWeight.w500)),
            ])),
          ]),
        );
      }).toList(),
    );
  }
}

// ── Control panel ─────────────────────────────────────────────────────────────
class _ControlPanel extends StatelessWidget {
  final VoidCallback onCreateDeptAdmin;
  final VoidCallback onDepartments;
  final VoidCallback onAnalytics;
  const _ControlPanel({required this.onCreateDeptAdmin, required this.onDepartments, required this.onAnalytics});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(26), border: Border.all(color: Colors.white.withOpacity(0.12))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFF3B82F6).withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.tune_rounded, color: Color(0xFF60A5FA), size: 18)),
          const SizedBox(width: 10),
          const Text('Administrative Controls', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 6),
        Text('Manage department administrators and centralized governance.', style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12)),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: _ActionCard(icon: Icons.person_add_rounded, title: 'Create Dept Admin', subtitle: 'Add department administrators.', color: const Color(0xFF3B82F6), onTap: onCreateDeptAdmin)),
          const SizedBox(width: 10),
          Expanded(child: _ActionCard(icon: Icons.business_rounded, title: 'Departments', subtitle: 'Monitor all departments.', color: const Color(0xFF22C55E), onTap: onDepartments)),
          const SizedBox(width: 10),
          Expanded(child: _ActionCard(icon: Icons.bar_chart_rounded, title: 'AI Analytics', subtitle: 'View city analytics.', color: const Color(0xFF818CF8), onTap: onAnalytics)),
        ]),
      ]),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  const _ActionCard({required this.icon, required this.title, required this.subtitle, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(18), border: Border.all(color: color.withOpacity(0.22))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 18)),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 9), maxLines: 2, overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}

// ── Dept admins card ──────────────────────────────────────────────────────────
class _DeptAdminsCard extends StatelessWidget {
  final List<dynamic> admins;
  const _DeptAdminsCard({required this.admins});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(26), border: Border.all(color: Colors.white.withOpacity(0.12))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Row(children: [
            Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.admin_panel_settings_rounded, color: Color(0xFF818CF8), size: 18)),
            const SizedBox(width: 10),
            const Text('Department Administrators', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.15), borderRadius: BorderRadius.circular(999), border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.3))),
              child: Text('${admins.length}', style: const TextStyle(color: Color(0xFFA5B4FC), fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        if (admins.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Center(child: Column(children: [
              Icon(Icons.person_off_rounded, color: Colors.white.withOpacity(0.2), size: 52),
              const SizedBox(height: 10),
              Text('No department admins yet.\nCreate one to get started.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 13)),
            ])),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
            child: Column(children: admins.map((a) => _AdminRow(admin: a)).toList()),
          ),
      ]),
    );
    
  }
}

class _AdminRow extends StatelessWidget {
  final dynamic admin;
  const _AdminRow({required this.admin});

  static const List<Color> _deptColors = [Color(0xFF3B82F6), Color(0xFF22C55E), Color(0xFF818CF8), Color(0xFFF59E0B), Color(0xFF38BDF8), Color(0xFFEC4899)];

  @override
  Widget build(BuildContext context) {
    final id = admin['id']?.toString() ?? '-';
    final name = admin['name']?.toString() ?? '-';
    final phone = admin['phone']?.toString() ?? '-';
    final department = admin['department']?.toString() ?? '-';
    final colorIdx = department.isNotEmpty ? department.codeUnitAt(0) % _deptColors.length : 0;
    final deptColor = _deptColors[colorIdx];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.04), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.08))),
      child: Row(children: [
        Container(width: 42, height: 42,
          decoration: BoxDecoration(color: deptColor.withOpacity(0.15), shape: BoxShape.circle, border: Border.all(color: deptColor.withOpacity(0.3))),
          child: Center(child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?', style: TextStyle(color: deptColor, fontSize: 16, fontWeight: FontWeight.w800)))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(name, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(width: 8),
            Text('#$id', style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 11)),
          ]),
          const SizedBox(height: 3),
          Row(children: [
            Icon(Icons.phone_outlined, size: 11, color: Colors.white.withOpacity(0.35)),
            const SizedBox(width: 4),
            Text(phone, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
          ]),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: deptColor.withOpacity(0.12), borderRadius: BorderRadius.circular(999), border: Border.all(color: deptColor.withOpacity(0.3))),
          child: Text(department, style: TextStyle(color: deptColor, fontSize: 11, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(child: Padding(padding: const EdgeInsets.all(40), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.wifi_off_rounded, color: Colors.white24, size: 56),
      const SizedBox(height: 14),
      Text(error, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white38, fontSize: 14)),
      const SizedBox(height: 18),
      ElevatedButton(onPressed: onRetry, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6), padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          child: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w700))),
    ])));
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