import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';

class FeedbackPage extends StatefulWidget {
  final String userId;
  final String? complaintId;
  final String? complaintDescription;

  const FeedbackPage({
    super.key,
    required this.userId,
    this.complaintId,
    this.complaintDescription,
  });

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _feedbackCtrl = TextEditingController();

  int _rating = 0; // 1–5 stars
  bool _loading = false;
  bool _submitted = false;
  String _errorMessage = '';

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  static const List<Map<String, dynamic>> _quickTags = [
    {'label': 'Fast Response', 'icon': Icons.bolt_rounded},
    {'label': 'Professional', 'icon': Icons.verified_rounded},
    {'label': 'Well Done', 'icon': Icons.thumb_up_rounded},
    {'label': 'Needs Improvement', 'icon': Icons.construction_rounded},
    {'label': 'Delayed', 'icon': Icons.timer_off_rounded},
    {'label': 'Poor Quality', 'icon': Icons.thumb_down_rounded},
  ];

  final Set<String> _selectedTags = {};

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.10),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _feedbackCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitFeedback() async {
    if (!_formKey.currentState!.validate()) return;
    if (_rating == 0) {
      setState(() => _errorMessage = 'Please select a star rating.');
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = '';
    });

    try {
      final tags = _selectedTags.join(', ');
      final fullFeedback = tags.isNotEmpty
          ? '${_feedbackCtrl.text.trim()} [$tags]'
          : _feedbackCtrl.text.trim();

      final result = await ApiService.submitFeedback(
        userId: widget.userId,
        complaintId: widget.complaintId,
        feedback: fullFeedback,
        rating: _rating,
      );

      final int statusCode = result['statusCode'] as int;
      final data = result['data'] as Map<String, dynamic>;

      if (!mounted) return;

      if ((statusCode == 200 || statusCode == 201) &&
          data['success'] == true) {
        setState(() => _submitted = true);
        await Future.delayed(const Duration(seconds: 2));
        if (!mounted) return;
        Navigator.pop(context, true);
      } else {
        setState(() {
          _errorMessage = data['message'] ?? 'Submission failed. Try again.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Connection failed. Check your network.');
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _ratingLabel() {
    switch (_rating) {
      case 1:
        return 'Very Poor';
      case 2:
        return 'Poor';
      case 3:
        return 'Average';
      case 4:
        return 'Good';
      case 5:
        return 'Excellent!';
      default:
        return 'Tap a star to rate';
    }
  }

  Color _ratingColor() {
    switch (_rating) {
      case 1:
      case 2:
        return const Color(0xFFEF4444);
      case 3:
        return const Color(0xFFF59E0B);
      case 4:
        return const Color(0xFF22C55E);
      case 5:
        return const Color(0xFF3B82F6);
      default:
        return Colors.white38;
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
            // ── Background glows ────────────────────────────
            Positioned(
              top: -80,
              left: -60,
              child: _GlowCircle(
                  color: const Color(0xFF7C3AED).withOpacity(0.3), size: 260),
            ),
            Positioned(
              bottom: -60,
              right: -40,
              child: _GlowCircle(
                  color: const Color(0xFF0EA5E9).withOpacity(0.25), size: 200),
            ),

            SafeArea(
              child: _submitted
                  ? _SuccessView()
                  : FadeTransition(
                      opacity: _fadeAnim,
                      child: SlideTransition(
                        position: _slideAnim,
                        child: CustomScrollView(
                          slivers: [
                            // ── App bar ──────────────────────
                            SliverAppBar(
                              backgroundColor: Colors.transparent,
                              elevation: 0,
                              leading: IconButton(
                                icon: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color:
                                            Colors.white.withOpacity(0.15)),
                                  ),
                                  child: const Icon(
                                      Icons.arrow_back_ios_new_rounded,
                                      size: 16,
                                      color: Colors.white),
                                ),
                                onPressed: () => Navigator.pop(context),
                              ),
                              pinned: false,
                            ),

                            SliverPadding(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 0, 20, 40),
                              sliver: SliverList(
                                delegate: SliverChildListDelegate([
                                  // ── Hero ─────────────────
                                  _HeroSection(),
                                  const SizedBox(height: 24),

                                  // ── Complaint reference ──
                                  if (widget.complaintDescription != null)
                                    _ComplaintRefCard(
                                        description:
                                            widget.complaintDescription!),

                                  if (widget.complaintDescription != null)
                                    const SizedBox(height: 16),

                                  // ── Rating card ──────────
                                  _GlassCard(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const _CardLabel(
                                            label: 'Rate the Service'),
                                        const SizedBox(height: 16),

                                        // Stars
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: List.generate(5, (i) {
                                            final starIdx = i + 1;
                                            return GestureDetector(
                                              onTap: () => setState(
                                                  () => _rating = starIdx),
                                              child: AnimatedContainer(
                                                duration: const Duration(
                                                    milliseconds: 200),
                                                padding:
                                                    const EdgeInsets.all(6),
                                                child: Icon(
                                                  starIdx <= _rating
                                                      ? Icons.star_rounded
                                                      : Icons
                                                          .star_outline_rounded,
                                                  color: starIdx <= _rating
                                                      ? const Color(
                                                          0xFFFBBF24)
                                                      : Colors.white24,
                                                  size: starIdx <= _rating
                                                      ? 40
                                                      : 34,
                                                ),
                                              ),
                                            );
                                          }),
                                        ),

                                        const SizedBox(height: 10),

                                        // Rating label
                                        Center(
                                          child: AnimatedSwitcher(
                                            duration: const Duration(
                                                milliseconds: 200),
                                            child: Text(
                                              _ratingLabel(),
                                              key: ValueKey(_rating),
                                              style: TextStyle(
                                                color: _ratingColor(),
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(height: 14),

                                  // ── Quick tags card ───────
                                  _GlassCard(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const _CardLabel(
                                            label: 'Quick Tags'),
                                        Text(
                                          'Select all that apply',
                                          style: TextStyle(
                                              color: Colors.white
                                                  .withOpacity(0.4),
                                              fontSize: 12),
                                        ),
                                        const SizedBox(height: 14),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: _quickTags.map((tag) {
                                            final isSelected = _selectedTags
                                                .contains(tag['label']);
                                            return GestureDetector(
                                              onTap: () {
                                                setState(() {
                                                  if (isSelected) {
                                                    _selectedTags.remove(
                                                        tag['label']);
                                                  } else {
                                                    _selectedTags.add(
                                                        tag['label']);
                                                  }
                                                });
                                              },
                                              child: AnimatedContainer(
                                                duration: const Duration(
                                                    milliseconds: 200),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                        vertical: 8),
                                                decoration: BoxDecoration(
                                                  color: isSelected
                                                      ? const Color(0xFF3B82F6)
                                                          .withOpacity(0.25)
                                                      : Colors.white
                                                          .withOpacity(0.06),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          999),
                                                  border: Border.all(
                                                    color: isSelected
                                                        ? const Color(
                                                            0xFF60A5FA)
                                                        : Colors.white
                                                            .withOpacity(0.12),
                                                    width: isSelected ? 1.5 : 1,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      tag['icon'] as IconData,
                                                      size: 13,
                                                      color: isSelected
                                                          ? const Color(
                                                              0xFF60A5FA)
                                                          : Colors.white54,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      tag['label'] as String,
                                                      style: TextStyle(
                                                        color: isSelected
                                                            ? const Color(
                                                                0xFF93C5FD)
                                                            : Colors.white
                                                                .withOpacity(
                                                                    0.6),
                                                        fontSize: 12,
                                                        fontWeight: isSelected
                                                            ? FontWeight.w600
                                                            : FontWeight.w400,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(height: 14),

                                  // ── Feedback text card ────
                                  _GlassCard(
                                    child: Form(
                                      key: _formKey,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const _CardLabel(
                                              label: 'Your Feedback'),
                                          const SizedBox(height: 12),
                                          TextFormField(
                                            controller: _feedbackCtrl,
                                            maxLines: 5,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 14),
                                            validator: (v) {
                                              if (v == null ||
                                                  v.trim().isEmpty) {
                                                return 'Please write your feedback';
                                              }
                                              if (v.trim().length < 5) {
                                                return 'Feedback is too short';
                                              }
                                              return null;
                                            },
                                            decoration: InputDecoration(
                                              hintText:
                                                  'Share your experience with the service...',
                                              hintStyle: TextStyle(
                                                  color: Colors.white
                                                      .withOpacity(0.25),
                                                  fontSize: 13),
                                              filled: true,
                                              fillColor: Colors.white
                                                  .withOpacity(0.06),
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                borderSide: BorderSide(
                                                    color: Colors.white
                                                        .withOpacity(0.1)),
                                              ),
                                              enabledBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                borderSide: BorderSide(
                                                    color: Colors.white
                                                        .withOpacity(0.1)),
                                              ),
                                              focusedBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                borderSide: const BorderSide(
                                                    color: Color(0xFF3B82F6),
                                                    width: 1.5),
                                              ),
                                              errorBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                borderSide: const BorderSide(
                                                    color: Colors.redAccent),
                                              ),
                                              focusedErrorBorder:
                                                  OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                borderSide: const BorderSide(
                                                    color: Colors.redAccent,
                                                    width: 1.5),
                                              ),
                                              errorStyle: const TextStyle(
                                                  color: Colors.redAccent,
                                                  fontSize: 12),
                                              contentPadding:
                                                  const EdgeInsets.all(14),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 14),

                                  // ── Error box ────────────
                                  AnimatedSwitcher(
                                    duration:
                                        const Duration(milliseconds: 250),
                                    child: _errorMessage.isNotEmpty
                                        ? Container(
                                            key:
                                                const ValueKey('err'),
                                            padding: const EdgeInsets
                                                .symmetric(
                                                horizontal: 14,
                                                vertical: 12),
                                            decoration: BoxDecoration(
                                              color: Colors.redAccent
                                                  .withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              border: Border.all(
                                                  color: Colors.redAccent
                                                      .withOpacity(0.35)),
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                    Icons
                                                        .error_outline_rounded,
                                                    color: Colors.redAccent,
                                                    size: 18),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                      _errorMessage,
                                                      style: const TextStyle(
                                                          color: Colors
                                                              .redAccent,
                                                          fontSize: 13)),
                                                ),
                                              ],
                                            ),
                                          )
                                        : const SizedBox(
                                            key: ValueKey('no-err')),
                                  ),

                                  const SizedBox(height: 20),

                                  // ── Submit button ─────────
                                  SizedBox(
                                    width: double.infinity,
                                    height: 56,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(16),
                                        gradient: _loading
                                            ? LinearGradient(colors: [
                                                const Color(0xFF2563EB)
                                                    .withOpacity(0.5),
                                                const Color(0xFF7C3AED)
                                                    .withOpacity(0.5),
                                              ])
                                            : const LinearGradient(
                                                colors: [
                                                  Color(0xFF2563EB),
                                                  Color(0xFF7C3AED),
                                                ],
                                                begin: Alignment.centerLeft,
                                                end: Alignment.centerRight,
                                              ),
                                        boxShadow: _loading
                                            ? []
                                            : [
                                                BoxShadow(
                                                  color: const Color(
                                                          0xFF2563EB)
                                                      .withOpacity(0.4),
                                                  blurRadius: 20,
                                                  offset:
                                                      const Offset(0, 6),
                                                ),
                                              ],
                                      ),
                                      child: ElevatedButton.icon(
                                        onPressed: _loading
                                            ? null
                                            : _submitFeedback,
                                        icon: _loading
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                        strokeWidth: 2.5,
                                                        color: Colors.white),
                                              )
                                            : const Icon(
                                                Icons.send_rounded,
                                                color: Colors.white,
                                                size: 20),
                                        label: Text(
                                          _loading
                                              ? 'Submitting...'
                                              : 'Submit Feedback',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.transparent,
                                          shadowColor: Colors.transparent,
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16)),
                                        ),
                                      ),
                                    ),
                                  ),
                                ]),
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

// ── Success view ──────────────────────────────────────────────────────────────
class _SuccessView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF22C55E), Color(0xFF16A34A)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF22C55E).withOpacity(0.4),
                    blurRadius: 30,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: const Icon(Icons.check_rounded,
                  color: Colors.white, size: 48),
            ),
            const SizedBox(height: 24),
            const Text(
              'Thank You!',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Text(
              'Your feedback has been submitted successfully.\nWe use it to improve city services.',
              textAlign: TextAlign.center,
              style:
                  TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Hero section ──────────────────────────────────────────────────────────────
class _HeroSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CitySync • Service Review',
          style: TextStyle(
              color: const Color(0xFF60A5FA).withOpacity(0.8),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8),
        ),
        const SizedBox(height: 6),
        const Text(
          'Provide Service Feedback',
          style: TextStyle(
              color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          'Rate the service quality and help us improve civic response times.',
          style:
              TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13),
        ),
      ],
    );
  }
}

// ── Complaint reference card ──────────────────────────────────────────────────
class _ComplaintRefCard extends StatelessWidget {
  final String description;
  const _ComplaintRefCard({required this.description});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E3A8A).withOpacity(0.3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.receipt_long_rounded,
              color: Color(0xFF60A5FA), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Feedback for complaint',
                  style: TextStyle(
                      color: Color(0xFF93C5FD),
                      fontSize: 11,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style:
                      TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Glass card wrapper ────────────────────────────────────────────────────────
class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.07),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withOpacity(0.13)),
        ),
        child: child,
      );
}

// ── Card label ────────────────────────────────────────────────────────────────
class _CardLabel extends StatelessWidget {
  final String label;
  const _CardLabel({required this.label});

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: const TextStyle(
            color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
      );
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