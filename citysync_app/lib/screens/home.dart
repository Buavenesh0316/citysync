import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'user.dart';
import 'transport.dart';
import 'chat.dart';
import 'events.dart';

class HomePage extends StatefulWidget {
  final String name;
  final String userId;
  const HomePage({super.key, required this.name, required this.userId});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {

  late AnimationController _busCtrl;
  late AnimationController _fadeCtrl;
  late AnimationController _slideCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slide1;
  late Animation<Offset> _slide2;

  // Weather
  String _temp = '--', _desc = '...', _humidity = '--', _wind = '--', _feels = '--', _icon = '🌤️';
  bool _weatherLoaded = false;

  // Map
  List<dynamic> _metroStations = [];
  List<dynamic> _complaints = [];

  static const String baseUrl = 'https://citysync-backend-production-a401.up.railway.app';

  @override
  void initState() {
    super.initState();

    _busCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();

    _slideCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    _slide1 = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(CurvedAnimation(parent: _slideCtrl, curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic)));
    _slide2 = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(CurvedAnimation(parent: _slideCtrl, curve: const Interval(0.2, 0.8, curve: Curves.easeOutCubic)));
    Future.delayed(const Duration(milliseconds: 300), () => _slideCtrl.forward());

    _loadWeather();
    _loadMapData();
  }

  @override
  void dispose() { _busCtrl.dispose(); _fadeCtrl.dispose(); _slideCtrl.dispose(); super.dispose(); }

  Future<void> _loadWeather() async {
    try {
      final res = await http.get(Uri.parse('https://wttr.in/Chennai?format=j1')).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final c = data['current_condition'][0];
        final code = int.tryParse(c['weatherCode'].toString()) ?? 800;
        String icon = '☀️';
        if (code >= 200 && code < 300) icon = '⛈️';
        else if (code >= 300 && code < 400) icon = '🌦️';
        else if (code >= 500 && code < 600) icon = '🌧️';
        else if (code >= 600 && code < 700) icon = '❄️';
        else if (code >= 700 && code < 800) icon = '🌫️';
        else if (code == 800) icon = '☀️';
        else if (code > 800) icon = '⛅';
        if (mounted) setState(() {
          _temp = c['temp_C'].toString();
          _feels = c['FeelsLikeC'].toString();
          _desc = c['weatherDesc'][0]['value'].toString();
          _humidity = c['humidity'].toString();
          _wind = c['windspeedKmph'].toString();
          _icon = icon;
          _weatherLoaded = true;
        });
      }
    } catch (e) { if (mounted) setState(() => _weatherLoaded = true); }
  }

  Future<void> _loadMapData() async {
    try {
      final r1 = await http.get(Uri.parse('$baseUrl/api/transport/metro'));
      final r2 = await http.get(Uri.parse('$baseUrl/api/complaints/map'));
      if (mounted) setState(() {
        _metroStations = jsonDecode(r1.body)['stations'] ?? [];
        _complaints = jsonDecode(r2.body)['complaints'] ?? [];
      });
    } catch (e) {}
  }

  @override
  Widget build(BuildContext context) {
    final blue = _metroStations.where((s) => s['line'].toString().contains('Blue')).toList();
    final green = _metroStations.where((s) => s['line'].toString().contains('Green')).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF050810),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: FadeTransition(
          opacity: _fadeAnim,
          child: Stack(
            children: [
              // Gradient background
              Positioned(top: -100, left: -100, child: _GradOrb(color: const Color(0xFF2563EB).withOpacity(0.15), size: 350)),
              Positioned(top: 300, right: -80, child: _GradOrb(color: const Color(0xFF7C3AED).withOpacity(0.1), size: 280)),

              SafeArea(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      // ── Transport strip ─────────────────────────
                      _Strip(ctrl: _busCtrl),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            // ── Nav ──────────────────────────────
                            Row(children: [
                              Container(
                                width: 38, height: 38,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(11),
                                  gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF7C3AED)]),
                                  boxShadow: [BoxShadow(color: const Color(0xFF4F8EF7).withOpacity(0.4), blurRadius: 16)],
                                ),
                                child: const Icon(Icons.location_city_rounded, color: Colors.white, size: 18),
                              ),
                              const SizedBox(width: 10),
                              RichText(text: const TextSpan(children: [
                                TextSpan(text: 'City', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                                TextSpan(text: 'Sync', style: TextStyle(color: Color(0xFF4F8EF7), fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                              ])),
                              const Spacer(),
                              // Live badge
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10D98C).withOpacity(0.08),
                                  border: Border.all(color: const Color(0xFF10D98C).withOpacity(0.2)),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  _PulseDot(color: const Color(0xFF10D98C)),
                                  const SizedBox(width: 4),
                                  const Text('LIVE', style: TextStyle(color: Color(0xFF10D98C), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1)),
                                ]),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0D1220),
                                  border: Border.all(color: const Color(0xFF1C2A4A)),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  const Icon(Icons.shield_rounded, size: 12, color: Color(0xFF4F8EF7)),
                                  const SizedBox(width: 5),
                                  Text(widget.name, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                                ]),
                              ),
                            ]),

                            const SizedBox(height: 24),

                            // ── Weather card ──────────────────────
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(22),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [const Color(0xFF1A2A6C).withOpacity(0.9), const Color(0xFF2D1B69).withOpacity(0.7)],
                                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: const Color(0xFF4F8EF7).withOpacity(0.15)),
                              ),
                              child: _weatherLoaded ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Text(_icon, style: const TextStyle(fontSize: 52)),
                                    const SizedBox(width: 16),
                                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Text('$_temp°C', style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: -1)),
                                      Text(_desc, style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 14)),
                                      const SizedBox(height: 3),
                                      Row(children: [
                                        const Icon(Icons.location_on_rounded, size: 11, color: Color(0xFF4F8EF7)),
                                        const SizedBox(width: 3),
                                        Text('Chennai, Tamil Nadu', style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 11)),
                                      ]),
                                    ]),
                                  ]),
                                  const SizedBox(height: 16),
                                  Container(height: 1, color: Colors.white.withOpacity(0.07)),
                                  const SizedBox(height: 14),
                                  Row(children: [
                                    Expanded(child: _WeatherStat(label: 'Humidity', value: '$_humidity%', color: const Color(0xFF4F8EF7))),
                                    Expanded(child: _WeatherStat(label: 'Wind', value: '$_wind km/h', color: const Color(0xFF8B5CF6))),
                                    Expanded(child: _WeatherStat(label: 'Feels Like', value: '$_feels°C', color: const Color(0xFFF59E0B))),
                                  ]),
                                ],
                              ) : Row(children: [
                                SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white.withOpacity(0.3))),
                                const SizedBox(width: 10),
                                Text('Fetching weather...', style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 13)),
                              ]),
                            ),

                            const SizedBox(height: 16),

                            // ── Stats row ─────────────────────────
                            Row(children: [
                              Expanded(child: _StatBox(icon: Icons.subway_rounded, color: const Color(0xFF4F8EF7), value: '2', label: 'Metro Lines')),
                              const SizedBox(width: 10),
                              Expanded(child: _StatBox(icon: Icons.directions_bus_rounded, color: const Color(0xFF10D98C), value: '146', label: 'Bus Routes')),
                              const SizedBox(width: 10),
                              Expanded(child: _StatBox(icon: Icons.place_rounded, color: const Color(0xFFF59E0B), value: '38', label: 'Stations')),
                            ]),

                            const SizedBox(height: 28),

                            // ── Section label ─────────────────────
                            Text('MODULES', style: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 2)),
                            const SizedBox(height: 12),

                            // ── City Issues card ──────────────────
                            SlideTransition(
                              position: _slide1,
                              child: _ModuleCard(
                                tag: 'MODULE 01', tagColor: const Color(0xFF4F8EF7),
                                title: 'City Issues',
                                desc: 'Report road, water, electricity & sanitation. AI categorizes & prioritizes automatically.',
                                chips: ['🛣️ Road', '💧 Water', '⚡ Electricity', '♻️ Sanitation'],
                                bgColors: [const Color(0xFF1A2A6C), const Color(0xFF11143A)],
                                borderColor: const Color(0xFF4F8EF7).withOpacity(0.2),
                                ctaLabel: 'Get Started',
                                ctaColor: const Color(0xFF4F8EF7),
                                bigNum: '01',
                                onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => UserDashboard(name: widget.name, userId: widget.userId))),
                              ),
                            ),

                            const SizedBox(height: 14),

                            // ── Transport card ────────────────────
                            SlideTransition(
                              position: _slide2,
                              child: _ModuleCard(
                                tag: 'MODULE 02', tagColor: const Color(0xFF10D98C),
                                title: 'Public Transport',
                                desc: 'Find Metro & Bus routes with AI smart recommendation & live traffic updates.',
                                chips: ['🚇 Metro', '🚌 MTC Bus', '🚦 Live Traffic', '⭐ AI Pick'],
                                bgColors: [const Color(0xFF0A2A1A), const Color(0xFF071A2A)],
                                borderColor: const Color(0xFF10D98C).withOpacity(0.15),
                                ctaLabel: 'Plan Route',
                                ctaColor: const Color(0xFF10D98C),
                                bigNum: '02',
                                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TransportPage())),
                              ),
                            ),

                            const SizedBox(height: 14),

                            // ── Events card ───────────────────────
                            GestureDetector(
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EventsPage())),
                              
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(colors: [Color(0xFF2D1B00), Color(0xFF1A1040)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(color: Color(0xFFF59E0B).withOpacity(0.2)),
                                ),
                                child: Stack(children: [
                                  Positioned(bottom: -10, right: -5,
                                    child: Text('03', style: TextStyle(color: Colors.white.withOpacity(0.04), fontSize: 80, fontWeight: FontWeight.w900, letterSpacing: -4))),
                                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(color: const Color(0xFFF59E0B).withOpacity(0.1), border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.2)), borderRadius: BorderRadius.circular(999)),
                                      child: const Text('MODULE 03', style: TextStyle(color: Color(0xFFF59E0B), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1)),
                                    ),
                                    const SizedBox(height: 14),
                                    const Text('City Events', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                                    const SizedBox(height: 10),
                                    Text('Discover concerts, festivals, sports & entertainment happening in Chennai.', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13, height: 1.5)),
                                    const SizedBox(height: 14),
                                    Wrap(spacing: 6, runSpacing: 6, children: ['🎵 Music', '🏟️ Sports', '🎭 Arts', '🎪 Festivals'].map((chip) => Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.white.withOpacity(0.08))),
                                      child: Text(chip, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11)),
                                    )).toList()),
                                    const SizedBox(height: 18),
                                    const Row(children: [
                                      Text('Explore Events', style: TextStyle(color: Color(0xFFF59E0B), fontSize: 14, fontWeight: FontWeight.w700)),
                                      SizedBox(width: 6),
                                      Icon(Icons.arrow_forward_rounded, color: Color(0xFFF59E0B), size: 16),
                                    ]),
                                  ]),
                                ]),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // ── Map section ───────────────────────
                            Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF0D1220),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: const Color(0xFF1C2A4A)),
                              ),
                              child: Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                                    child: Row(children: [
                                      Container(
                                        width: 32, height: 32,
                                        decoration: BoxDecoration(color: const Color(0xFF4F8EF7).withOpacity(0.1), borderRadius: BorderRadius.circular(9), border: Border.all(color: const Color(0xFF4F8EF7).withOpacity(0.2))),
                                        child: const Icon(Icons.map_rounded, color: Color(0xFF4F8EF7), size: 15),
                                      ),
                                      const SizedBox(width: 10),
                                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        const Text('Chennai City Map', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                                        Text('Metro lines & complaint hotspots', style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 11)),
                                      ]),
                                      const Spacer(),
                                      _PulseDot(color: const Color(0xFF10D98C)),
                                    ]),
                                  ),
                                  ClipRRect(
                                    borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(22), bottomRight: Radius.circular(22)),
                                    child: SizedBox(
                                      height: 280,
                                      child: FlutterMap(
                                        options: const MapOptions(initialCenter: LatLng(13.0500, 80.2200), initialZoom: 11),
                                        children: [
                                          TileLayer(urlTemplate: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png', userAgentPackageName: 'com.citysync.app'),
                                          TileLayer(urlTemplate: 'https://api.tomtom.com/traffic/map/4/tile/flow/relative-delay/{z}/{x}/{y}.png?key=qipp1IocDYzc3xVKNxksBxtg26Oblkrn', userAgentPackageName: 'com.citysync.app'),
                                          if (blue.length > 1)
                                            PolylineLayer(polylines: [
                                              Polyline(points: blue.map((s) => LatLng((s['lat'] as num).toDouble(), (s['lon'] as num).toDouble())).toList(), color: const Color(0xFF1E40AF), strokeWidth: 7),
                                              Polyline(points: blue.map((s) => LatLng((s['lat'] as num).toDouble(), (s['lon'] as num).toDouble())).toList(), color: const Color(0xFF4F8EF7), strokeWidth: 3),
                                            ]),
                                          if (green.length > 1)
                                            PolylineLayer(polylines: [
                                              Polyline(points: green.map((s) => LatLng((s['lat'] as num).toDouble(), (s['lon'] as num).toDouble())).toList(), color: const Color(0xFF064E3B), strokeWidth: 7),
                                              Polyline(points: green.map((s) => LatLng((s['lat'] as num).toDouble(), (s['lon'] as num).toDouble())).toList(), color: const Color(0xFF10D98C), strokeWidth: 3),
                                            ]),
                                          MarkerLayer(markers: [
                                            ..._metroStations.where((s) => s['lat'] != null && s['lon'] != null).map((s) {
                                              final isBlue = s['line'].toString().contains('Blue');
                                              return Marker(
                                                point: LatLng((s['lat'] as num).toDouble(), (s['lon'] as num).toDouble()),
                                                width: 10, height: 10,
                                                child: Container(decoration: BoxDecoration(shape: BoxShape.circle, color: isBlue ? const Color(0xFF4F8EF7) : const Color(0xFF10D98C), border: Border.all(color: const Color(0xFF0D1220), width: 1.5))),
                                              );
                                            }),
                                            ..._complaints.where((c) => c['lat'] != null && c['lon'] != null).map((c) => Marker(
                                              point: LatLng((c['lat'] as num).toDouble(), (c['lon'] as num).toDouble()),
                                              width: 11, height: 11,
                                              child: Container(decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFEF4444), boxShadow: [BoxShadow(color: Color(0x99EF4444), blurRadius: 6)])),
                                            )),
                                          ]),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 24),

                            // ── Footer ────────────────────────────
                            Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.memory_rounded, size: 12, color: Color(0xFF4F8EF7)),
                              const SizedBox(width: 6),
                              Text('AI-Powered Smart City Platform', style: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 11)),
                            ])),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Weather Stat ──────────────────────────────────────────────────────────────
class _WeatherStat extends StatelessWidget {
  final String label, value; final Color color;
  const _WeatherStat({required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(value, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w700)),
    const SizedBox(height: 2),
    Text(label, style: TextStyle(color: Colors.white.withOpacity(0.25), fontSize: 10)),
  ]);
}

// ── Stat Box ──────────────────────────────────────────────────────────────────
class _StatBox extends StatelessWidget {
  final IconData icon; final Color color; final String value, label;
  const _StatBox({required this.icon, required this.color, required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
    decoration: BoxDecoration(color: const Color(0xFF0D1220), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1C2A4A))),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: color, size: 18),
      const SizedBox(height: 6),
      Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
      const SizedBox(height: 2),
      Text(label, style: TextStyle(color: Colors.white.withOpacity(0.25), fontSize: 9), textAlign: TextAlign.center),
    ]),
  );
}

// ── Module Card ───────────────────────────────────────────────────────────────
class _ModuleCard extends StatelessWidget {
  final String tag, title, desc, ctaLabel, bigNum;
  final Color tagColor, ctaColor, borderColor;
  final List<String> chips;
  final List<Color> bgColors;
  final VoidCallback onTap;
  const _ModuleCard({required this.tag, required this.title, required this.desc, required this.ctaLabel, required this.bigNum, required this.tagColor, required this.ctaColor, required this.borderColor, required this.chips, required this.bgColors, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: bgColors, begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: borderColor),
        ),
        child: Stack(
          children: [
            // Big number watermark
            Positioned(bottom: -10, right: -5,
              child: Text(bigNum, style: TextStyle(color: Colors.white.withOpacity(0.04), fontSize: 80, fontWeight: FontWeight.w900, letterSpacing: -4))),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Tag
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: tagColor.withOpacity(0.1), border: Border.all(color: tagColor.withOpacity(0.2)), borderRadius: BorderRadius.circular(999)),
                child: Text(tag, style: TextStyle(color: tagColor, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1)),
              ),
              const SizedBox(height: 14),
              Text(title, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -0.5, height: 1)),
              const SizedBox(height: 10),
              Text(desc, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13, height: 1.5)),
              const SizedBox(height: 14),
              Wrap(spacing: 6, runSpacing: 6, children: chips.map((chip) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.white.withOpacity(0.08))),
                child: Text(chip, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11, fontWeight: FontWeight.w500)),
              )).toList()),
              const SizedBox(height: 18),
              Row(children: [
                Text(ctaLabel, style: TextStyle(color: ctaColor, fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(width: 6),
                Icon(Icons.arrow_forward_rounded, color: ctaColor, size: 16),
              ]),
            ]),
          ],
        ),
      ),
    );
  }
}

// ── Strip ─────────────────────────────────────────────────────────────────────
class _Strip extends StatelessWidget {
  final AnimationController ctrl;
  const _Strip({required this.ctrl});
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final busAnim = Tween<double>(begin: -0.2, end: 1.1).animate(CurvedAnimation(parent: ctrl, curve: Curves.linear));
    final metroAnim = Tween<double>(begin: -0.3, end: 1.15).animate(CurvedAnimation(parent: ctrl, curve: const Interval(0.3, 1.0, curve: Curves.linear)));
    return Container(
      height: 52, width: double.infinity,
      decoration: const BoxDecoration(color: Color(0xFF080C18), border: Border(bottom: BorderSide(color: Color(0xFF131928)))),
      child: Stack(children: [
        Positioned(bottom: 10, left: 0, right: 0, child: Container(height: 1, color: const Color(0xFF131928))),
        Positioned(bottom: 26, left: 0, right: 0, child: Container(height: 1, color: const Color(0xFF1C2A4A))),
        AnimatedBuilder(animation: busAnim, builder: (_, __) => Positioned(bottom: 3, left: w * busAnim.value, child: const Text('🚌', style: TextStyle(fontSize: 22)))),
        AnimatedBuilder(animation: metroAnim, builder: (_, __) => Positioned(bottom: 18, left: w * metroAnim.value, child: const Text('🚇', style: TextStyle(fontSize: 18)))),
        Positioned(top: 0, bottom: 0, left: 20, child: Center(child: Text('CHENNAI SMART CITY', style: TextStyle(color: Colors.white.withOpacity(0.1), fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 2.5)))),
      ]),
    );
  }
}

// ── Pulse Dot ─────────────────────────────────────────────────────────────────
class _PulseDot extends StatefulWidget {
  final Color color;
  const _PulseDot({required this.color});
  @override State<_PulseDot> createState() => _PulseDotState();
}
class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _a;
  @override void initState() { super.initState(); _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true); _a = Tween<double>(begin: 0.3, end: 1.0).animate(_c); }
  @override void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: _a, builder: (_, __) => Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color.withOpacity(_a.value))));
}

// ── Gradient Orb ──────────────────────────────────────────────────────────────
class _GradOrb extends StatelessWidget {
  final Color color; final double size;
  const _GradOrb({required this.color, required this.size});
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color,
      boxShadow: [BoxShadow(color: color, blurRadius: size * 0.9, spreadRadius: size * 0.05)]),
  );
}