import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class EventsPage extends StatefulWidget {
  const EventsPage({super.key});
  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> with SingleTickerProviderStateMixin {
  List<dynamic> _allEvents = [];
  List<dynamic> _filteredEvents = [];
  bool _loading = true;
  String _error = '';
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  static const String baseUrl = 'https://citysync-backend-production-a401.up.railway.app';

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
    _loadEvents();
  }

  @override
  void dispose() { _fadeCtrl.dispose(); super.dispose(); }

  Future<void> _loadEvents() async {
    setState(() { _loading = true; _error = ''; });
    try {
      final res = await http.get(Uri.parse('$baseUrl/api/events'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['success'] == true) {
          if (mounted) setState(() {
            _allEvents = data['events'] ?? [];
            _filteredEvents = List.from(_allEvents);
            _loading = false;
          });
        } else {
          if (mounted) setState(() { _error = data['message'] ?? 'Failed to load'; _loading = false; });
        }
      }
    } catch (e) {
      if (mounted) setState(() { _error = 'Connection failed. Try again.'; _loading = false; });
    }
  }

  String _formatDate(String dateStr, String timeStr) {
    if (dateStr.isEmpty) return 'Date TBA';
    try {
      final date = DateTime.parse(dateStr);
      final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      final days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
      String formatted = '${days[date.weekday-1]}, ${months[date.month-1]} ${date.day}';
      if (timeStr.isNotEmpty) {
        final parts = timeStr.split(':');
        if (parts.length >= 2) {
          int hour = int.tryParse(parts[0]) ?? 0;
          final min = parts[1];
          final ampm = hour >= 12 ? 'PM' : 'AM';
          hour = hour % 12 == 0 ? 12 : hour % 12;
          formatted += ' · $hour:$min $ampm';
        }
      }
      return formatted;
    } catch (_) { return dateStr; }
  }

  String _getGenreEmoji(String genre) {
    final g = genre.toLowerCase();
    if (g.contains('music')) return '🎵';
    if (g.contains('sport')) return '🏟️';
    if (g.contains('art') || g.contains('theatre')) return '🎭';
    if (g.contains('family')) return '👨‍👩‍👧';
    if (g.contains('comedy')) return '😂';
    if (g.contains('film')) return '🎬';
    if (g.contains('food')) return '🍽️';
    return '🎪';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050810),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: FadeTransition(
          opacity: _fadeAnim,
          child: Stack(
            children: [
              Positioned(top: -80, right: -80,
                child: Container(width: 300, height: 300,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                    color: const Color(0xFFF59E0B).withOpacity(0.06),
                    boxShadow: [BoxShadow(color: const Color(0xFFF59E0B).withOpacity(0.06), blurRadius: 200)]))),
              Positioned(bottom: -60, left: -60,
                child: Container(width: 250, height: 250,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                    color: const Color(0xFF7C3AED).withOpacity(0.07),
                    boxShadow: [BoxShadow(color: const Color(0xFF7C3AED).withOpacity(0.07), blurRadius: 200)]))),

              SafeArea(
                child: Column(
                  children: [

                    // ── Header ──────────────────────────────────
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                      decoration: const BoxDecoration(
                        color: Color(0xFF080C18),
                        border: Border(bottom: BorderSide(color: Color(0xFF131928))),
                      ),
                      child: Row(children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 36, height: 36,
                            decoration: BoxDecoration(color: const Color(0xFF0D1220), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF1C2A4A))),
                            child: const Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: Colors.white),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('CitySync · Module 3', style: TextStyle(color: const Color(0xFFF59E0B).withOpacity(0.7), fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.8)),
                          const Text('Chennai Events', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                        ]),
                        const Spacer(),
                        GestureDetector(
                          onTap: _loadEvents,
                          child: Container(
                            width: 36, height: 36,
                            decoration: BoxDecoration(color: const Color(0xFF0D1220), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF1C2A4A))),
                            child: const Icon(Icons.refresh_rounded, size: 16, color: Colors.white),
                          ),
                        ),
                      ]),
                    ),

                    // ── Content ──────────────────────────────────
                    Expanded(
                      child: _loading
                          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                              const SizedBox(width: 32, height: 32, child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFFF59E0B))),
                              const SizedBox(height: 14),
                              Text('Fetching Chennai events...', style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 13)),
                            ]))
                          : _error.isNotEmpty
                              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                                  const Text('⚠️', style: TextStyle(fontSize: 40)),
                                  const SizedBox(height: 12),
                                  Text(_error, style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13)),
                                  const SizedBox(height: 16),
                                  GestureDetector(
                                    onTap: _loadEvents,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                      decoration: BoxDecoration(color: const Color(0xFFF59E0B).withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.3))),
                                      child: const Text('Retry', style: TextStyle(color: Color(0xFFF59E0B), fontWeight: FontWeight.w700))),
                                  ),
                                ]))
                              : _filteredEvents.isEmpty
                                  ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                                      const Text('🎪', style: TextStyle(fontSize: 48)),
                                      const SizedBox(height: 12),
                                      const Text('No events found', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                                      const SizedBox(height: 6),
                                      Text('Check back later', style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 13)),
                                    ]))
                                  : Column(children: [
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                                        child: Row(children: [
                                          Text('${_filteredEvents.length} events', style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 12)),
                                          const Spacer(),
                                          Text('Chennai, Tamil Nadu', style: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 11)),
                                        ]),
                                      ),
                                      Expanded(
                                        child: ListView.builder(
                                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                                          itemCount: _filteredEvents.length,
                                          itemBuilder: (ctx, i) => _EventCard(
                                            event: _filteredEvents[i],
                                            formatDate: _formatDate,
                                            getEmoji: _getGenreEmoji,
                                          ),
                                        ),
                                      ),
                                    ]),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Event Card ────────────────────────────────────────────────────────────────
class _EventCard extends StatelessWidget {
  final dynamic event;
  final String Function(String, String) formatDate;
  final String Function(String) getEmoji;
  const _EventCard({required this.event, required this.formatDate, required this.getEmoji});

  @override
  Widget build(BuildContext context) {
    final name = event['name'] ?? '';
    final date = event['date'] ?? '';
    final time = event['time'] ?? '';
    final venue = event['venue'] ?? '';
    final genre = event['genre'] ?? '';
    final url = event['url'] ?? '';
    final emoji = getEmoji(genre);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1220),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF1C2A4A)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            if (url.isNotEmpty && url != '#') {
              final uri = Uri.parse(url);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52, height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.15)),
                  ),
                  child: Center(child: Text(emoji, style: const TextStyle(fontSize: 24))),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (genre.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF59E0B).withOpacity(0.08),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.15)),
                          ),
                          child: Text(genre, style: const TextStyle(color: Color(0xFFF59E0B), fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                        ),
                      Text(name,
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700, height: 1.3),
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 8),
                      if (date.isNotEmpty)
                        Row(children: [
                          const Icon(Icons.calendar_today_rounded, size: 11, color: Color(0xFF4F8EF7)),
                          const SizedBox(width: 5),
                          Text(formatDate(date, time), style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 12)),
                        ]),
                      if (venue.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(children: [
                          const Icon(Icons.location_on_rounded, size: 11, color: Color(0xFFF59E0B)),
                          const SizedBox(width: 5),
                          Expanded(child: Text(venue,
                            style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
                            maxLines: 1, overflow: TextOverflow.ellipsis)),
                        ]),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded, color: Colors.white.withOpacity(0.2), size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}