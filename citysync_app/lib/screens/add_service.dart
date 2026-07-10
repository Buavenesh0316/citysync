import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';

class AddServicePage extends StatefulWidget {
  const AddServicePage({super.key});

  @override
  State<AddServicePage> createState() => _AddServicePageState();
}

class _AddServicePageState extends State<AddServicePage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  String _selectedType = 'Electrician';
  bool _loading = false;
  bool _success = false;
  String _errorMessage = '';

  static const List<Map<String, dynamic>> _serviceTypes = [
    {
      'label': 'Electrician',
      'icon': Icons.electrical_services_rounded,
      'color': Color(0xFFF59E0B),
      'desc': 'Electrical wiring, faults & repairs',
    },
    {
      'label': 'Plumber',
      'icon': Icons.plumbing_rounded,
      'color': Color(0xFF38BDF8),
      'desc': 'Water pipes, leaks & drainage',
    },
    {
      'label': 'Mechanic',
      'icon': Icons.build_rounded,
      'color': Color(0xFF9CA3AF),
      'desc': 'Vehicle & machinery repairs',
    },
    {
      'label': 'Cleaner',
      'icon': Icons.cleaning_services_rounded,
      'color': Color(0xFF22C55E),
      'desc': 'Sanitation & waste management',
    },
  ];

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _selectedTypeData =>
      _serviceTypes.firstWhere((s) => s['label'] == _selectedType);

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _errorMessage = '';
    });

    try {
      final result = await ApiService.addService(
        name: _nameCtrl.text.trim(),
        type: _selectedType,
        phone: _phoneCtrl.text.trim(),
      );

      final int statusCode = result['statusCode'] as int;
      final data = result['data'] as Map<String, dynamic>;

      if (!mounted) return;

      if ((statusCode == 200 || statusCode == 201) &&
          data['success'] == true) {
        setState(() => _success = true);
        await Future.delayed(const Duration(seconds: 2));
        if (!mounted) return;
        Navigator.pop(context, true);
      } else {
        setState(() =>
            _errorMessage = data['message'] ?? 'Failed to add service. Try again.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Connection failed. Check your network.');
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final typeData = _selectedTypeData;
    final accent = typeData['color'] as Color;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Stack(
          children: [
            // ── Background glows ──────────────────────
            Positioned(
              top: -80,
              right: -60,
              child: _GlowCircle(
                  color: accent.withOpacity(0.25), size: 260),
            ),
            Positioned(
              bottom: -60,
              left: -40,
              child: _GlowCircle(
                  color: const Color(0xFF7C3AED).withOpacity(0.2),
                  size: 220),
            ),

            SafeArea(
              child: _success
                  ? _SuccessView(
                      name: _nameCtrl.text.trim(),
                      type: _selectedType,
                      accent: accent,
                      icon: typeData['icon'] as IconData,
                    )
                  : FadeTransition(
                      opacity: _fadeAnim,
                      child: SlideTransition(
                        position: _slideAnim,
                        child: CustomScrollView(
                          slivers: [
                            // ── App bar ──────────────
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
                                        color: Colors.white.withOpacity(0.15)),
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
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                              sliver: SliverList(
                                delegate: SliverChildListDelegate([
                                  // ── Hero ─────────────
                                  _HeroSection(accent: accent),
                                  const SizedBox(height: 24),

                                  // ── Service type picker
                                  _TypePickerCard(
                                    types: _serviceTypes,
                                    selected: _selectedType,
                                    onSelect: (t) =>
                                        setState(() => _selectedType = t),
                                  ),
                                  const SizedBox(height: 16),

                                  // ── Form card ─────────
                                  _FormCard(
                                    formKey: _formKey,
                                    nameCtrl: _nameCtrl,
                                    phoneCtrl: _phoneCtrl,
                                    selectedType: _selectedType,
                                    typeData: typeData,
                                    accent: accent,
                                    errorMessage: _errorMessage,
                                    loading: _loading,
                                    onSubmit: _submit,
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

// ── Hero section ──────────────────────────────────────────────────────────────
class _HeroSection extends StatelessWidget {
  final Color accent;
  const _HeroSection({required this.accent});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CitySync • Service Registry',
                style: TextStyle(
                  color: const Color(0xFF60A5FA).withOpacity(0.8),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Add Service\nProvider',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Register skilled service providers — electricians, plumbers, mechanics, and cleaners — to the smart-city network.',
                style: TextStyle(
                    color: Colors.white.withOpacity(0.45), fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),

        // Badge — animates color with selected type
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: accent.withOpacity(0.15),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accent.withOpacity(0.4)),
            boxShadow: [
              BoxShadow(
                color: accent.withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(Icons.home_repair_service_rounded,
                  color: accent, size: 26),
              const SizedBox(height: 5),
              Text(
                'Service\nReg.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: accent,
                    fontSize: 9,
                    fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Type picker card ──────────────────────────────────────────────────────────
class _TypePickerCard extends StatelessWidget {
  final List<Map<String, dynamic>> types;
  final String selected;
  final void Function(String) onSelect;

  const _TypePickerCard({
    required this.types,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.category_rounded,
                  color: Color(0xFF60A5FA), size: 16),
              const SizedBox(width: 8),
              const Text(
                'Service Type',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 2x2 grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 2.4,
            children: types.map((t) {
              final isSelected = t['label'] == selected;
              final color = t['color'] as Color;
              return GestureDetector(
                onTap: () => onSelect(t['label'] as String),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? color.withOpacity(0.15)
                        : Colors.white.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? color.withOpacity(0.5)
                          : Colors.white.withOpacity(0.08),
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? color.withOpacity(0.2)
                              : Colors.white.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          t['icon'] as IconData,
                          color: isSelected ? color : Colors.white30,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              t['label'] as String,
                              style: TextStyle(
                                color: isSelected
                                    ? color
                                    : Colors.white54,
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                              ),
                            ),
                            Text(
                              t['desc'] as String,
                              style: TextStyle(
                                color: isSelected
                                    ? color.withOpacity(0.6)
                                    : Colors.white24,
                                fontSize: 9,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (isSelected)
                        Icon(Icons.check_circle_rounded,
                            color: color, size: 14),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ── Form card ─────────────────────────────────────────────────────────────────
class _FormCard extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController nameCtrl;
  final TextEditingController phoneCtrl;
  final String selectedType;
  final Map<String, dynamic> typeData;
  final Color accent;
  final String errorMessage;
  final bool loading;
  final VoidCallback onSubmit;

  const _FormCard({
    required this.formKey,
    required this.nameCtrl,
    required this.phoneCtrl,
    required this.selectedType,
    required this.typeData,
    required this.accent,
    required this.errorMessage,
    required this.loading,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card header
            Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(typeData['icon'] as IconData,
                      color: accent, size: 18),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Provider Details',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Fill in the details to register this service provider.',
              style: TextStyle(
                  color: Colors.white.withOpacity(0.4), fontSize: 12),
            ),

            const SizedBox(height: 22),

            // ── Name ────────────────────────────────────
            _FieldLabel(label: 'Provider Name'),
            const SizedBox(height: 8),
            _GlassField(
              controller: nameCtrl,
              hint: 'Enter provider name',
              icon: Icons.person_outline_rounded,
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Please enter the provider name';
                }
                if (v.trim().length < 2) return 'Name is too short';
                return null;
              },
            ),

            const SizedBox(height: 18),

            // ── Phone ────────────────────────────────────
            _FieldLabel(label: 'Phone Number'),
            const SizedBox(height: 8),
            _GlassField(
              controller: phoneCtrl,
              hint: 'Enter phone number',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Please enter a phone number';
                }
                if (v.trim().length < 10) {
                  return 'Enter a valid 10-digit number';
                }
                return null;
              },
            ),

            const SizedBox(height: 18),

            // ── Selected type display (read only) ─────────
            _FieldLabel(label: 'Service Type'),
            const SizedBox(height: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.07),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: accent.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(typeData['icon'] as IconData,
                      color: accent, size: 18),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedType,
                        style: TextStyle(
                            color: accent,
                            fontSize: 14,
                            fontWeight: FontWeight.w700),
                      ),
                      Text(
                        typeData['desc'] as String,
                        style: TextStyle(
                            color: accent.withOpacity(0.6),
                            fontSize: 11),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Selected above',
                      style: TextStyle(
                          color: Colors.white54,
                          fontSize: 9,
                          fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Error ─────────────────────────────────────
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: errorMessage.isNotEmpty
                  ? Container(
                      key: const ValueKey('err'),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: Colors.redAccent.withOpacity(0.35)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded,
                              color: Colors.redAccent, size: 16),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(errorMessage,
                                style: const TextStyle(
                                    color: Colors.redAccent,
                                    fontSize: 12)),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox(key: ValueKey('no-err')),
            ),

            const SizedBox(height: 24),

            // ── Submit ────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 56,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: loading
                      ? LinearGradient(colors: [
                          accent.withOpacity(0.4),
                          const Color(0xFF7C3AED).withOpacity(0.4),
                        ])
                      : LinearGradient(
                          colors: [accent, const Color(0xFF7C3AED)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                  boxShadow: loading
                      ? []
                      : [
                          BoxShadow(
                            color: accent.withOpacity(0.35),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                ),
                child: ElevatedButton.icon(
                  onPressed: loading ? null : onSubmit,
                  icon: loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5, color: Colors.white),
                        )
                      : const Icon(Icons.add_circle_rounded,
                          color: Colors.white, size: 20),
                  label: Text(
                    loading ? 'Adding...' : 'Add Service',
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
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
  final String name;
  final String type;
  final Color accent;
  final IconData icon;

  const _SuccessView({
    required this.name,
    required this.type,
    required this.accent,
    required this.icon,
  });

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
                color: accent.withOpacity(0.12),
                border: Border.all(color: accent.withOpacity(0.4), width: 2),
                boxShadow: [
                  BoxShadow(
                      color: accent.withOpacity(0.4),
                      blurRadius: 30,
                      spreadRadius: 4),
                ],
              ),
              child: Icon(icon, color: accent, size: 44),
            ),
            const SizedBox(height: 24),
            const Text(
              'Service Added!',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Text(
              '$name has been registered\nas a $type in the CitySync network.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.5), fontSize: 14),
            ),
            const SizedBox(height: 20),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: accent.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_rounded, color: accent, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    'Redirecting back...',
                    style: TextStyle(
                        color: accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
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

// ── Field label ───────────────────────────────────────────────────────────────
class _FieldLabel extends StatelessWidget {
  final String label;
  const _FieldLabel({required this.label});

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: const TextStyle(
            color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
      );
}

// ── Glass field ───────────────────────────────────────────────────────────────
class _GlassField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;

  const _GlassField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
            color: Colors.white.withOpacity(0.25), fontSize: 14),
        prefixIcon: Icon(icon, color: Colors.white38, size: 18),
        filled: true,
        fillColor: Colors.white.withOpacity(0.06),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              BorderSide(color: Colors.white.withOpacity(0.1), width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              BorderSide(color: Colors.white.withOpacity(0.1), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: Color(0xFF3B82F6), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        errorStyle:
            const TextStyle(color: Colors.redAccent, fontSize: 12),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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