import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/api_service.dart';

class RaiseComplaintPage extends StatefulWidget {
  final String userId;
  const RaiseComplaintPage({super.key, required this.userId});

  @override
  State<RaiseComplaintPage> createState() => _RaiseComplaintPageState();
}

class _RaiseComplaintPageState extends State<RaiseComplaintPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();

  File? _selectedImage;
  LatLng? _pickedLocation;

  bool _loading = false;
  String _errorMessage = '';

  final MapController _mapController = MapController();

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  // Default map center — Chennai
  static const LatLng _defaultCenter = LatLng(13.0827, 80.2707);

  @override
  void initState() {
    super.initState();
    print('🔴 ComplaintPage received userId = ${widget.userId}');
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 1200,
    );
    if (picked != null) {
      setState(() => _selectedImage = File(picked.path));
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Upload Image',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Choose image proof for your complaint',
              style:
                  TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _SourceTile(
                    icon: Icons.camera_alt_rounded,
                    label: 'Camera',
                    color: const Color(0xFF3B82F6),
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.camera);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SourceTile(
                    icon: Icons.photo_library_rounded,
                    label: 'Gallery',
                    color: const Color(0xFF7C3AED),
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.gallery);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _submitComplaint() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedImage == null) {
      setState(() => _errorMessage = 'Please upload an image of the issue.');
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = '';
    });

    try {
      print('🔴 Submitting complaint with userId = ${widget.userId}');
      final result = await ApiService.raiseComplaint(
        userId: widget.userId,
        description: _descCtrl.text.trim(),
        category: 'Auto',   // AI will predict on server
        priority: 'Auto',   // AI will predict on server
        location: _locationCtrl.text.trim(),
        lat: _pickedLocation?.latitude,
        lon: _pickedLocation?.longitude,
        imagePath: _selectedImage!.path,
      );

      final int statusCode = result['statusCode'] as int;
      final data = result['data'] as Map<String, dynamic>;

      if (!mounted) return;

      if ((statusCode == 200 || statusCode == 201) &&
          data['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Complaint submitted successfully!'),
            backgroundColor: const Color(0xFF22C55E),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        );
        Navigator.pop(context);
      } else {
        setState(() {
          _errorMessage = data['message'] ?? 'Submission failed. Try again.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(
          () => _errorMessage = 'Connection failed. Check your network.');
    } finally {
      if (!mounted) return;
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
            // Background glow
            Positioned(
              top: -80,
              left: -60,
              child: _GlowCircle(
                  color: const Color(0xFF7C3AED).withOpacity(0.3),
                  size: 280),
            ),
            Positioned(
              bottom: -60,
              right: -40,
              child: _GlowCircle(
                  color: const Color(0xFF2563EB).withOpacity(0.25),
                  size: 220),
            ),

            SafeArea(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: CustomScrollView(
                  slivers: [
                    // ── App bar ───────────────────────────────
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
                          child: const Icon(Icons.arrow_back_ios_new_rounded,
                              size: 16, color: Colors.white),
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                      pinned: false,
                    ),

                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          // ── Hero ─────────────────────────────
                          _HeroSection(),

                          const SizedBox(height: 24),

                          // ── Form card ─────────────────────────
                          Form(
                            key: _formKey,
                            child: _GlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const _SectionTitle(
                                      title: 'Complaint Details'),
                                  const SizedBox(height: 20),

                                  // Image upload
                                  _ImageUploadArea(
                                    image: _selectedImage,
                                    onTap: _showImageSourceSheet,
                                  ),

                                  const SizedBox(height: 16),

                                  // AI info chip
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF7C3AED)
                                          .withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: const Color(0xFF7C3AED)
                                              .withOpacity(0.3)),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(Icons.auto_awesome_rounded,
                                            color: Color(0xFFC4B5FD),
                                            size: 16),
                                        SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'AI will auto-detect Category from description & Priority from image',
                                            style: TextStyle(
                                                color: Color(0xFFC4B5FD),
                                                fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(height: 16),

                                  // Description
                                  _FieldLabel(label: 'Description'),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _descCtrl,
                                    maxLines: 5,
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 14),
                                    validator: (v) {
                                      if (v == null || v.trim().isEmpty) {
                                        return 'Please describe the issue';
                                      }
                                      if (v.trim().length < 10) {
                                        return 'Description too short';
                                      }
                                      return null;
                                    },
                                    decoration: _glassInputDecoration(
                                      hint: 'Describe the issue clearly...',
                                      icon: Icons.description_outlined,
                                    ),
                                  ),

                                  const SizedBox(height: 16),

                                  // Location text
                                  _FieldLabel(label: 'Location / Area'),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _locationCtrl,
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 14),
                                    validator: (v) {
                                      if (v == null || v.trim().isEmpty) {
                                        return 'Please enter the area name';
                                      }
                                      return null;
                                    },
                                    decoration: _glassInputDecoration(
                                      hint: 'Enter area name or address',
                                      icon: Icons.location_on_outlined,
                                    ),
                                  ),

                                  const SizedBox(height: 10),

                                  // Map hint
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF3B82F6)
                                          .withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: const Color(0xFF3B82F6)
                                              .withOpacity(0.25)),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(Icons.location_pin,
                                            color: Color(0xFF60A5FA),
                                            size: 15),
                                        SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Click on the map below to pin the exact issue location.',
                                            style: TextStyle(
                                                color: Color(0xFF93C5FD),
                                                fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // ── Map card ──────────────────────────
                          _GlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _SectionTitle(
                                    title: 'Select Location on Map'),
                                const SizedBox(height: 16),

                                if (_pickedLocation != null)
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF22C55E)
                                          .withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: const Color(0xFF22C55E)
                                              .withOpacity(0.3)),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.check_circle_rounded,
                                            color: Color(0xFF22C55E), size: 15),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Pinned: ${_pickedLocation!.latitude.toStringAsFixed(5)}, ${_pickedLocation!.longitude.toStringAsFixed(5)}',
                                            style: const TextStyle(
                                                color: Color(0xFF86EFAC),
                                                fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: SizedBox(
                                    height: 280,
                                    child: FlutterMap(
                                      mapController: _mapController,
                                      options: MapOptions(
                                        initialCenter: _defaultCenter,
                                        initialZoom: 12,
                                        onTap: (tapPos, latlng) {
                                          setState(
                                              () => _pickedLocation = latlng);
                                        },
                                      ),
                                      children: [
                                        TileLayer(
                                          urlTemplate:
                                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                          userAgentPackageName:
                                              'com.citysync.app',
                                        ),
                                        if (_pickedLocation != null)
                                          MarkerLayer(
                                            markers: [
                                              Marker(
                                                point: _pickedLocation!,
                                                width: 40,
                                                height: 40,
                                                child: const Icon(
                                                  Icons.location_pin,
                                                  color: Colors.redAccent,
                                                  size: 40,
                                                ),
                                              ),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 10),

                                Row(
                                  children: [
                                    Icon(Icons.info_outline_rounded,
                                        size: 14,
                                        color: Colors.white.withOpacity(0.4)),
                                    const SizedBox(width: 6),
                                    Text(
                                      'After clicking the map, the pin will be saved automatically.',
                                      style: TextStyle(
                                          color: Colors.white.withOpacity(0.4),
                                          fontSize: 11),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          // ── Error message ─────────────────────
                          if (_errorMessage.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(bottom: 12),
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
                                      color: Colors.redAccent, size: 18),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(_errorMessage,
                                        style: const TextStyle(
                                            color: Colors.redAccent,
                                            fontSize: 13)),
                                  ),
                                ],
                              ),
                            ),

                          // ── Submit button ─────────────────────
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: _loading
                                    ? LinearGradient(colors: [
                                        const Color(0xFF2563EB).withOpacity(0.5),
                                        const Color(0xFF7C3AED).withOpacity(0.5),
                                      ])
                                    : const LinearGradient(
                                        colors: [
                                          Color(0xFF2563EB),
                                          Color(0xFF7C3AED)
                                        ],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                      ),
                                boxShadow: _loading
                                    ? []
                                    : [
                                        BoxShadow(
                                          color: const Color(0xFF2563EB)
                                              .withOpacity(0.4),
                                          blurRadius: 20,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                              ),
                              child: ElevatedButton.icon(
                                onPressed: _loading ? null : _submitComplaint,
                                icon: _loading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: Colors.white),
                                      )
                                    : const Icon(Icons.send_rounded,
                                        size: 20, color: Colors.white),
                                label: Text(
                                  _loading
                                      ? 'Submitting...'
                                      : 'Submit Complaint',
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
                                      borderRadius: BorderRadius.circular(16)),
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
          ],
        ),
      ),
    );
  }
}

// ── Input decoration helper ───────────────────────────────────────────────────
InputDecoration _glassInputDecoration(
    {required String hint, required IconData icon}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: Colors.white.withOpacity(0.25), fontSize: 14),
    prefixIcon: Icon(icon, color: Colors.white38, size: 20),
    filled: true,
    fillColor: Colors.white.withOpacity(0.07),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Colors.redAccent),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
    ),
    errorStyle: const TextStyle(color: Colors.redAccent, fontSize: 12),
    contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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

// ── Hero section ──────────────────────────────────────────────────────────────
class _HeroSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CitySync • Module 1',
          style: TextStyle(
            color: const Color(0xFF60A5FA).withOpacity(0.8),
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Report a Civic Issue',
          style: TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                'Submit roads, water, electricity, sanitation, or infrastructure issues with image proof and map location.',
                style: TextStyle(
                    color: Colors.white.withOpacity(0.55), fontSize: 13),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white.withOpacity(0.15)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield_rounded,
                      size: 13, color: Color(0xFF93C5FD)),
                  SizedBox(width: 5),
                  Text(
                    'Smart Civic',
                    style: TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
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
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.15)),
        ),
        child: child,
      );
}

// ── Section title ─────────────────────────────────────────────────────────────
class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) => Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      );
}

// ── Field label ───────────────────────────────────────────────────────────────
class _FieldLabel extends StatelessWidget {
  final String label;
  const _FieldLabel({required this.label});

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      );
}

// ── Image upload area ─────────────────────────────────────────────────────────
class _ImageUploadArea extends StatelessWidget {
  final File? image;
  final VoidCallback onTap;

  const _ImageUploadArea({required this.image, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: image != null ? 200 : 130,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: image != null
                ? const Color(0xFF22C55E).withOpacity(0.5)
                : Colors.white.withOpacity(0.15),
            width: 1.5,
          ),
        ),
        child: image != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(image!, fit: BoxFit.cover),
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.edit_rounded,
                                size: 13, color: Colors.white),
                            SizedBox(width: 4),
                            Text('Change',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6).withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.cloud_upload_rounded,
                        color: Color(0xFF60A5FA), size: 28),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Upload Image',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap to take a photo or choose from gallery',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.4), fontSize: 12),
                  ),
                ],
              ),
      ),
    );
  }
}

// ── Bottom sheet source tile ──────────────────────────────────────────────────
class _SourceTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _SourceTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}