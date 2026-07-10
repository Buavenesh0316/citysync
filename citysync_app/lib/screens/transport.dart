import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/api_service.dart';

class TransportPage extends StatefulWidget {
  const TransportPage({super.key});

  @override
  State<TransportPage> createState() => _TransportPageState();
}

class _TransportPageState extends State<TransportPage>
    with TickerProviderStateMixin {
  late AnimationController _busController;
  late AnimationController _metroController;
  late AnimationController _fadeController;
  late Animation<double> _busAnim;
  late Animation<double> _metroAnim;
  late Animation<double> _fadeAnim;

  int _activeTab = 0;
  final _sourceCtrl = TextEditingController();
  final _destCtrl = TextEditingController();

  List<dynamic> _locations = [];
  List<dynamic> _metroStations = [];
  List<dynamic> _busRoutes = [];
  List<dynamic> _routes = [];

  bool _loadingRoute = false;
  bool _loadingData = true;
  String _routeError = '';
  String _sourceName = '';
  String _destName = '';
  String _timeLabel = '';
  String _aiTip = '';
  String _trafficMessage = '';
  String _trafficLevel = '';

  @override
  void initState() {
    super.initState();
    _busController = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
    _busAnim = Tween<double>(begin: -0.3, end: 1.2).animate(CurvedAnimation(parent: _busController, curve: Curves.linear));
    _metroController = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
    _metroAnim = Tween<double>(begin: -0.3, end: 1.2).animate(CurvedAnimation(parent: _metroController, curve: Curves.linear));
    _fadeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fadeController.forward();
    _loadData();
  }

  @override
  void dispose() {
    _busController.dispose();
    _metroController.dispose();
    _fadeController.dispose();
    _sourceCtrl.dispose();
    _destCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        ApiService.getTransportLocations(),
        ApiService.getMetroStations(),
        ApiService.getBusRoutes(),
      ]);
      setState(() {
        _locations = results[0]['data']['locations'] ?? [];
        _metroStations = results[1]['data']['stations'] ?? [];
        _busRoutes = results[2]['data']['buses'] ?? [];
        _loadingData = false;
      });
    } catch (e) {
      setState(() => _loadingData = false);
    }
  }

  Future<void> _findRoute() async {
    if (_sourceCtrl.text.trim().isEmpty || _destCtrl.text.trim().isEmpty) return;
    setState(() { _loadingRoute = true; _routes = []; _routeError = ''; });
    try {
      final result = await ApiService.findTransportRoute(
        source: _sourceCtrl.text.trim(),
        destination: _destCtrl.text.trim(),
      );
      final data = result['data'];
      if (data['success'] == true) {
        setState(() {
          _routes = data['routes'] ?? [];
          _sourceName = data['source'] ?? _sourceCtrl.text;
          _destName = data['destination'] ?? _destCtrl.text;
          _timeLabel = data['time_label'] ?? '';
          _aiTip = data['ai_tip'] ?? '';
          _trafficMessage = data['traffic_message'] ?? '';
          _trafficLevel = data['traffic_level'] ?? '';
        });
      } else {
        setState(() => _routeError = data['message'] ?? 'Route not found');
      }
    } catch (e) {
      setState(() => _routeError = 'Connection failed. Try again.');
    } finally {
      setState(() => _loadingRoute = false);
    }
  }

  void _swap() {
    final tmp = _sourceCtrl.text;
    _sourceCtrl.text = _destCtrl.text;
    _destCtrl.text = tmp;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1628),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: Column(
              children: [
                _AnimatedHeader(busAnim: _busAnim, metroAnim: _metroAnim, onBack: () => Navigator.pop(context)),
                _TransportTabBar(activeTab: _activeTab, onTabChanged: (i) => setState(() => _activeTab = i)),
                Expanded(
                  child: _loadingData
                      ? const Center(child: CircularProgressIndicator(color: Color(0xFF60A5FA)))
                      : IndexedStack(
                          index: _activeTab,
                          children: [
                            _RouteFinder(
                              sourceCtrl: _sourceCtrl,
                              destCtrl: _destCtrl,
                              locations: _locations,
                              routes: _routes,
                              loading: _loadingRoute,
                              error: _routeError,
                              sourceName: _sourceName,
                              destName: _destName,
                              timeLabel: _timeLabel,
                              aiTip: _aiTip,
                              trafficMessage: _trafficMessage,
                              trafficLevel: _trafficLevel,
                              onFind: _findRoute,
                              onSwap: _swap,
                            ),
                            _MetroTab(stations: _metroStations),
                            _BusTab(routes: _busRoutes),
                            _MapTab(stations: _metroStations),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Animated Header ───────────────────────────────────────────────────────────
class _AnimatedHeader extends StatelessWidget {
  final Animation<double> busAnim;
  final Animation<double> metroAnim;
  final VoidCallback onBack;
  const _AnimatedHeader({required this.busAnim, required this.metroAnim, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160, width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF0F172A), Color(0xFF1E3A8A), Color(0xFF0F172A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Stack(
        children: [
          Positioned(bottom: 30, left: 0, right: 0, child: Container(height: 3, color: Colors.white.withOpacity(0.1))),
          Positioned(bottom: 55, left: 0, right: 0, child: Container(height: 2, color: const Color(0xFF3B82F6).withOpacity(0.3))),
          AnimatedBuilder(animation: busAnim, builder: (ctx, _) => Positioned(bottom: 24, left: MediaQuery.of(context).size.width * busAnim.value, child: const Text('🚌', style: TextStyle(fontSize: 28)))),
          AnimatedBuilder(animation: metroAnim, builder: (ctx, _) => Positioned(bottom: 47, left: MediaQuery.of(context).size.width * metroAnim.value, child: const Text('🚇', style: TextStyle(fontSize: 24)))),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                GestureDetector(
                  onTap: onBack,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white.withOpacity(0.15))),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('CitySync • Module 2', style: TextStyle(color: const Color(0xFF60A5FA).withOpacity(0.8), fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.8)),
                    const Text('Chennai Transport', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                  ],
                ),
                const Spacer(),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  _LiveBadge(color: const Color(0xFF3B82F6), label: 'Metro'),
                  const SizedBox(height: 4),
                  _LiveBadge(color: const Color(0xFF22C55E), label: 'Bus'),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveBadge extends StatefulWidget {
  final Color color; final String label;
  const _LiveBadge({required this.color, required this.label});
  @override State<_LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<_LiveBadge> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;
  @override void initState() { super.initState(); _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true); _pulse = Tween<double>(begin: 0.4, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut)); }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: widget.color.withOpacity(0.15), borderRadius: BorderRadius.circular(999), border: Border.all(color: widget.color.withOpacity(0.4))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        AnimatedBuilder(animation: _pulse, builder: (_, __) => Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color.withOpacity(_pulse.value)))),
        const SizedBox(width: 4),
        Text(widget.label, style: TextStyle(color: widget.color, fontSize: 9, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

// ── Transport Tab Bar ─────────────────────────────────────────────────────────
class _TransportTabBar extends StatelessWidget {
  final int activeTab;
  final void Function(int) onTabChanged;
  const _TransportTabBar({required this.activeTab, required this.onTabChanged});

  @override
  Widget build(BuildContext context) {
    final tabs = [
      {'icon': Icons.route_rounded, 'label': 'Routes'},
      {'icon': Icons.subway_rounded, 'label': 'Metro'},
      {'icon': Icons.directions_bus_rounded, 'label': 'Bus'},
      {'icon': Icons.map_rounded, 'label': 'Map'},
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.1))),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final isActive = activeTab == i;
          return Expanded(
            child: GestureDetector(
              onTap: () => onTabChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isActive ? const Color(0xFF3B82F6).withOpacity(0.25) : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: isActive ? Border.all(color: const Color(0xFF3B82F6).withOpacity(0.4)) : null,
                ),
                child: Column(children: [
                  Icon(tabs[i]['icon'] as IconData, size: 18, color: isActive ? const Color(0xFF60A5FA) : Colors.white38),
                  const SizedBox(height: 3),
                  Text(tabs[i]['label'] as String, style: TextStyle(color: isActive ? const Color(0xFF93C5FD) : Colors.white38, fontSize: 10, fontWeight: isActive ? FontWeight.w700 : FontWeight.w400)),
                ]),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ── Route Finder Tab ──────────────────────────────────────────────────────────
class _RouteFinder extends StatelessWidget {
  final TextEditingController sourceCtrl;
  final TextEditingController destCtrl;
  final List<dynamic> locations;
  final List<dynamic> routes;
  final bool loading;
  final String error;
  final String sourceName;
  final String destName;
  final String timeLabel;
  final String aiTip;
  final String trafficMessage;
  final String trafficLevel;
  final VoidCallback onFind;
  final VoidCallback onSwap;

  const _RouteFinder({
    required this.sourceCtrl, required this.destCtrl, required this.locations,
    required this.routes, required this.loading, required this.error,
    required this.sourceName, required this.destName, required this.timeLabel,
    required this.aiTip, required this.trafficMessage, required this.trafficLevel,
    required this.onFind, required this.onSwap,
  });

  Color _trafficColor(String level) {
    switch (level) {
      case 'low': return const Color(0xFF22C55E);
      case 'medium': return const Color(0xFFF59E0B);
      case 'high': return const Color(0xFFEF4444);
      case 'very_high': return const Color(0xFF7F1D1D);
      default: return const Color(0xFF60A5FA);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // ── Search card ───────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.07), borderRadius: BorderRadius.circular(22), border: Border.all(color: Colors.white.withOpacity(0.12))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(children: [
                  Icon(Icons.route_rounded, color: Color(0xFF60A5FA), size: 18),
                  SizedBox(width: 8),
                  Text('Smart Route Finder', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 4),
                Text('AI finds best Metro + Bus combination', style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12)),
                const SizedBox(height: 16),
                _LocationField(controller: sourceCtrl, label: 'From', hint: 'e.g. Koyambedu', icon: Icons.circle_rounded, iconColor: const Color(0xFF22C55E), locations: locations),
                Center(
                  child: GestureDetector(
                    onTap: onSwap,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white.withOpacity(0.15))),
                      child: const Icon(Icons.swap_vert_rounded, color: Colors.white60, size: 20),
                    ),
                  ),
                ),
                _LocationField(controller: destCtrl, label: 'To', hint: 'e.g. Marina Beach', icon: Icons.location_on_rounded, iconColor: const Color(0xFFEF4444), locations: locations),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity, height: 50,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF7C3AED)], begin: Alignment.centerLeft, end: Alignment.centerRight),
                      boxShadow: [BoxShadow(color: const Color(0xFF2563EB).withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 4))],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: loading ? null : onFind,
                      icon: loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.search_rounded, color: Colors.white, size: 18),
                      label: Text(loading ? 'Finding...' : 'Find Best Route', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Error ─────────────────────────────────────────────
          if (error.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.redAccent.withOpacity(0.3))),
              child: Row(children: [
                const Icon(Icons.warning_rounded, color: Colors.redAccent, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(error, style: const TextStyle(color: Colors.redAccent, fontSize: 13))),
              ]),
            ),

          // ── Results ───────────────────────────────────────────
          if (routes.isNotEmpty) ...[

            // AI Tip Banner
            if (aiTip.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C3AED).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.3)),
                ),
                child: Row(children: [
                  const Text('🤖', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (timeLabel.isNotEmpty) Text(timeLabel, style: const TextStyle(color: Color(0xFFC4B5FD), fontSize: 11, fontWeight: FontWeight.w700)),
                    Text(aiTip, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
                  ])),
                ]),
              ),

            // 🚦 Live Traffic Banner
            if (trafficMessage.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _trafficColor(trafficLevel).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _trafficColor(trafficLevel).withOpacity(0.3)),
                ),
                child: Row(children: [
                  const Text('🚦', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Live Traffic Update', style: TextStyle(color: _trafficColor(trafficLevel), fontSize: 11, fontWeight: FontWeight.w700)),
                    Text(trafficMessage, style: const TextStyle(color: Colors.white, fontSize: 13)),
                  ])),
                ]),
              ),

            // Route header
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(children: [
                const Icon(Icons.route_rounded, color: Color(0xFF60A5FA), size: 16),
                const SizedBox(width: 8),
                Text('$sourceName → $destName', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
              ]),
            ),

            // Route cards
            ...routes.map((route) => _RouteCard(route: route)),
          ],
        ],
      ),
    );
  }
}

// ── Location field ────────────────────────────────────────────────────────────
class _LocationField extends StatelessWidget {
  final TextEditingController controller;
  final String label, hint;
  final IconData icon;
  final Color iconColor;
  final List<dynamic> locations;
  const _LocationField({required this.controller, required this.label, required this.hint, required this.icon, required this.iconColor, required this.locations});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [Icon(icon, color: iconColor, size: 10), const SizedBox(width: 6), Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500))]),
        const SizedBox(height: 6),
        Autocomplete<String>(
          optionsBuilder: (v) { if (v.text.isEmpty) return const []; return locations.map((l) => l['name'].toString()).where((n) => n.toLowerCase().contains(v.text.toLowerCase())).take(5); },
          onSelected: (val) => controller.text = val,
          fieldViewBuilder: (ctx, ctrl, focusNode, _) {
            ctrl.text = controller.text;
            ctrl.addListener(() => controller.text = ctrl.text);
            return TextField(
              controller: ctrl, focusNode: focusNode,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: hint, hintStyle: TextStyle(color: Colors.white.withOpacity(0.25), fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded, color: Colors.white38, size: 18),
                filled: true, fillColor: Colors.white.withOpacity(0.06),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 1.5)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            );
          },
          optionsViewBuilder: (ctx, onSelected, options) => Align(
            alignment: Alignment.topLeft,
            child: Material(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(12),
              child: SizedBox(width: MediaQuery.of(ctx).size.width - 68,
                child: Column(mainAxisSize: MainAxisSize.min,
                  children: options.map((opt) => ListTile(dense: true, leading: const Icon(Icons.location_on_outlined, color: Color(0xFF60A5FA), size: 16), title: Text(opt, style: const TextStyle(color: Colors.white, fontSize: 13)), onTap: () => onSelected(opt))).toList()),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Route Card ────────────────────────────────────────────────────────────────
class _RouteCard extends StatelessWidget {
  final dynamic route;
  const _RouteCard({required this.route});

  @override
  Widget build(BuildContext context) {
    final isAiPick = route['ai_recommended'] == true;
    final isRecommended = route['type'] == 'metro_then_bus' || isAiPick;
    final steps = route['steps'] as List? ?? [];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isAiPick ? const Color(0xFF7C3AED).withOpacity(0.1) : isRecommended ? const Color(0xFF3B82F6).withOpacity(0.08) : Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isAiPick ? const Color(0xFF7C3AED).withOpacity(0.5) : isRecommended ? const Color(0xFF3B82F6).withOpacity(0.4) : Colors.white.withOpacity(0.1), width: isRecommended ? 1.5 : 1),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (isAiPick)
          Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xFF7C3AED).withOpacity(0.2), borderRadius: BorderRadius.circular(999), border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.4))),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [Text('🤖', style: TextStyle(fontSize: 11)), SizedBox(width: 4), Text('AI Recommended', style: TextStyle(color: Color(0xFFC4B5FD), fontSize: 11, fontWeight: FontWeight.w700))]),
          )
        else if (isRecommended)
          Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xFFFBBF24).withOpacity(0.2), borderRadius: BorderRadius.circular(999), border: Border.all(color: const Color(0xFFFBBF24).withOpacity(0.4))),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.star_rounded, color: Color(0xFFFBBF24), size: 12), SizedBox(width: 4), Text('Recommended', style: TextStyle(color: Color(0xFFFBBF24), fontSize: 11, fontWeight: FontWeight.w700))]),
          ),

        Text(route['label'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),

        Row(children: [
          _MetaChip(icon: Icons.access_time_rounded, label: route['total_time'] ?? ''),
          const SizedBox(width: 8),
          _MetaChip(icon: Icons.currency_rupee_rounded, label: route['total_fare'] ?? ''),
        ]),
        const SizedBox(height: 14),

        ...List.generate(steps.length, (i) {
          final step = steps[i];
          final mode = step['mode'] ?? '';
          Color stepColor;
          String modeIcon;
          switch (mode) {
            case 'metro': stepColor = const Color(0xFF3B82F6); modeIcon = '🚇'; break;
            case 'bus':   stepColor = const Color(0xFF22C55E); modeIcon = '🚌'; break;
            case 'walk':  stepColor = const Color(0xFFF59E0B); modeIcon = '🚶'; break;
            default:      stepColor = Colors.white38;           modeIcon = '📍';
          }
          return Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(width: 38, height: 38,
                decoration: BoxDecoration(color: stepColor.withOpacity(0.15), borderRadius: BorderRadius.circular(10), border: Border.all(color: stepColor.withOpacity(0.35))),
                child: Center(child: Text(modeIcon, style: const TextStyle(fontSize: 18))),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(step['detail'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Wrap(spacing: 10, children: [
                  if (step['time'] != null) _StepMeta(icon: Icons.access_time_rounded, label: step['time']),
                  if (step['fare'] != null) _StepMeta(icon: Icons.currency_rupee_rounded, label: step['fare']),
                  if (step['frequency'] != null) _StepMeta(icon: Icons.repeat_rounded, label: 'Every ${step['frequency']}'),
                ]),
              ])),
            ]),
            if (i < steps.length - 1) Container(margin: const EdgeInsets.only(left: 18, top: 2, bottom: 2), width: 2, height: 14, color: Colors.white.withOpacity(0.1)),
          ]);
        }),
      ]),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon; final String label;
  const _MetaChip({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.white.withOpacity(0.12))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 12, color: Colors.white60), const SizedBox(width: 4), Text(label, style: const TextStyle(color: Colors.white, fontSize: 12))]),
  );
}

class _StepMeta extends StatelessWidget {
  final IconData icon; final String label;
  const _StepMeta({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 11, color: Colors.white38), const SizedBox(width: 3), Text(label, style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 11))]);
}

// ── Metro Tab ─────────────────────────────────────────────────────────────────
class _MetroTab extends StatelessWidget {
  final List<dynamic> stations;
  const _MetroTab({required this.stations});
  @override
  Widget build(BuildContext context) {
    final blue = stations.where((s) => s['line'].contains('Blue')).toList();
    final green = stations.where((s) => s['line'].contains('Green')).toList();
    return SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
      _MetroLine(lineName: 'Blue Line', color: const Color(0xFF3B82F6), stations: blue),
      const SizedBox(height: 16),
      _MetroLine(lineName: 'Green Line', color: const Color(0xFF22C55E), stations: green),
    ]));
  }
}

class _MetroLine extends StatelessWidget {
  final String lineName; final Color color; final List<dynamic> stations;
  const _MetroLine({required this.lineName, required this.color, required this.stations});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withOpacity(0.25))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 4, height: 20, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 10),
          Text(lineName, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w800)),
          const Spacer(),
          Text('${stations.length} stations', style: TextStyle(color: color.withOpacity(0.6), fontSize: 12)),
        ]),
        const SizedBox(height: 14),
        ...stations.map((s) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(shape: BoxShape.circle, color: color, border: Border.all(color: Colors.white, width: 2))),
          const SizedBox(width: 12),
          Expanded(child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.04), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white.withOpacity(0.07))),
            child: Row(children: [
              Text(s['name'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
              const Spacer(),
              Text('Stn ${s['order']}', style: TextStyle(color: color.withOpacity(0.6), fontSize: 11)),
            ]),
          )),
        ]))),
      ]),
    );
  }
}

// ── Bus Tab ───────────────────────────────────────────────────────────────────
class _BusTab extends StatefulWidget {
  final List<dynamic> routes;
  const _BusTab({required this.routes});
  @override State<_BusTab> createState() => _BusTabState();
}

class _BusTabState extends State<_BusTab> {
  String _search = '';
  @override
  Widget build(BuildContext context) {
    final filtered = widget.routes.where((r) {
      final s = _search.toLowerCase();
      return s.isEmpty || r['route_no'].toString().toLowerCase().contains(s) || r['start'].toString().toLowerCase().contains(s) || r['end'].toString().toLowerCase().contains(s);
    }).toList();
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: TextField(
          onChanged: (v) => setState(() => _search = v),
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Search route no or place...', hintStyle: TextStyle(color: Colors.white.withOpacity(0.25), fontSize: 13),
            prefixIcon: const Icon(Icons.search_rounded, color: Colors.white38, size: 18),
            filled: true, fillColor: Colors.white.withOpacity(0.07),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF22C55E), width: 1.5)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Expanded(child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        itemCount: filtered.length,
        itemBuilder: (ctx, i) => _BusCard(bus: filtered[i]),
      )),
    ]);
  }
}

class _BusCard extends StatelessWidget {
  final dynamic bus;
  const _BusCard({required this.bus});
  @override
  Widget build(BuildContext context) {
    final stops = (bus['stops'] as List?)?.cast<String>() ?? [];
    return Container(
      margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.1))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF22C55E), Color(0xFF16A34A)]), borderRadius: BorderRadius.circular(8)),
            child: Text(bus['route_no'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800))),
          const SizedBox(width: 10),
          Expanded(child: Text(bus['route_name'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
          Text(bus['frequency'] ?? '', style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 11)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.circle, color: Color(0xFF22C55E), size: 8), const SizedBox(width: 6),
          Text(bus['start'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 12)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.arrow_forward_rounded, color: Colors.white.withOpacity(0.3), size: 14)),
          const Icon(Icons.location_on_rounded, color: Color(0xFFEF4444), size: 10), const SizedBox(width: 4),
          Expanded(child: Text(bus['end'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 12), overflow: TextOverflow.ellipsis)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Icon(Icons.wb_sunny_rounded, size: 12, color: Colors.white.withOpacity(0.4)), const SizedBox(width: 4),
          Text(bus['first_bus'] ?? '', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11)),
          const SizedBox(width: 12),
          Icon(Icons.nightlight_round, size: 12, color: Colors.white.withOpacity(0.4)), const SizedBox(width: 4),
          Text(bus['last_bus'] ?? '', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11)),
        ]),
        if (stops.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 4, runSpacing: 4, children: stops.take(6).map((s) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.white.withOpacity(0.1))),
            child: Text(s.trim(), style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 10)),
          )).toList()),
        ],
      ]),
    );
  }
}

// ── Map Tab ───────────────────────────────────────────────────────────────────
class _MapTab extends StatelessWidget {
  final List<dynamic> stations;
  const _MapTab({required this.stations});
  @override
  Widget build(BuildContext context) {
    final blueStations = stations.where((s) => s['line'].toString().contains('Blue')).toList();
    final greenStations = stations.where((s) => s['line'].toString().contains('Green')).toList();
    List<Marker> markers = [];
    for (var s in stations) {
      final lat = (s['lat'] as num?)?.toDouble();
      final lon = (s['lon'] as num?)?.toDouble();
      if (lat == null || lon == null) continue;
      final isBlue = s['line'].toString().contains('Blue');
      markers.add(Marker(
        point: LatLng(lat, lon), width: 30, height: 30,
        child: GestureDetector(
          onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${s['name']} — ${s['line']}'),
            backgroundColor: const Color(0xFF1E293B), behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          )),
          child: Container(width: 14, height: 14,
            decoration: BoxDecoration(shape: BoxShape.circle,
              color: isBlue ? const Color(0xFF3B82F6) : const Color(0xFF22C55E),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [BoxShadow(color: (isBlue ? const Color(0xFF3B82F6) : const Color(0xFF22C55E)).withOpacity(0.5), blurRadius: 6)],
            ),
          ),
        ),
      ));
    }
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _LegendDot(color: const Color(0xFF3B82F6), label: 'Blue Line'),
          const SizedBox(width: 16),
          _LegendDot(color: const Color(0xFF22C55E), label: 'Green Line'),
        ]),
        const SizedBox(height: 12),
        Expanded(child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: FlutterMap(
            options: const MapOptions(initialCenter: LatLng(13.0500, 80.2100), initialZoom: 11.5),
            children: [
              TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.citysync.app'),
              TileLayer(urlTemplate: 'https://api.tomtom.com/traffic/map/4/tile/flow/relative-delay/{z}/{x}/{y}.png?key=qipp1IocDYzc3xVKNxksBxtg26Oblkrn', userAgentPackageName: 'com.citysync.app'),
              if (blueStations.length > 1)
                PolylineLayer(polylines: [Polyline(points: blueStations.map((s) => LatLng((s['lat'] as num).toDouble(), (s['lon'] as num).toDouble())).toList(), color: const Color(0xFF3B82F6), strokeWidth: 5)]),
              if (greenStations.length > 1)
                PolylineLayer(polylines: [Polyline(points: greenStations.map((s) => LatLng((s['lat'] as num).toDouble(), (s['lon'] as num).toDouble())).toList(), color: const Color(0xFF22C55E), strokeWidth: 5)]),
              MarkerLayer(markers: markers),
            ],
          ),
        )),
      ]),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color; final String label;
  const _LegendDot({required this.color, required this.label});
  @override
  Widget build(BuildContext context) => Row(children: [
    Container(width: 12, height: 12, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
    const SizedBox(width: 6),
    Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
  ]);
}