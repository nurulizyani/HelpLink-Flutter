import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:part_1/theme/app_colors.dart';
import 'package:part_1/config/api_config.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> userData;

  const EditProfileScreen({
    super.key,
    required this.userData,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _emailController;

  final ImagePicker _picker = ImagePicker();
  File? _imageFile;

  bool _isSaving = false;

  // ===== helper to read from multiple possible keys (avoid empty field) =====
  String _readString(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v != null && v.toString().trim().isNotEmpty) {
        return v.toString().trim();
      }
    }
    return '';
  }

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: _readString(widget.userData, ['name', 'full_name']),
    );

    // phone number: support both phone_number (SQL) and phone (Firestore old)
    _phoneController = TextEditingController(
      text: _readString(widget.userData, ['phone_number', 'phone']),
    );

    _addressController = TextEditingController(
      text: _readString(widget.userData, ['address']),
    );

    _emailController = TextEditingController(
      text: _readString(widget.userData, ['email']),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  // =============================
  // PICK IMAGE SOURCE
  // =============================
  Future<void> _pickImageSource() async {
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take Photo'),
              onTap: () async {
                Navigator.pop(context);
                await _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () async {
                Navigator.pop(context);
                await _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 75,
      maxWidth: 1024,
    );

    if (picked != null) {
      setState(() {
        _imageFile = File(picked.path);
      });
    }
  }

  // =============================
  // UPLOAD IMAGE TO SUPABASE (SAFE)
  // =============================
  Future<String?> _uploadProfileImageSafe(String uid) async {
    // if no new image, keep existing
    if (_imageFile == null) {
      final existing = _readString(widget.userData, ['photo_url', 'photoUrl']);
      return existing.isEmpty ? null : existing;
    }

    final supabase = Supabase.instance.client;
    final ext = _imageFile!.path.split('.').last.toLowerCase();
    final filePath = 'profiles/${uid}_${DateTime.now().millisecondsSinceEpoch}.$ext';

    try {
      await supabase.storage.from('profile-images').upload(
            filePath,
            _imageFile!,
            fileOptions: FileOptions(
              upsert: true,
              contentType: ext == 'png' ? 'image/png' : 'image/jpeg',
            ),
          );

      final url = supabase.storage.from('profile-images').getPublicUrl(filePath);
      return url;
    } on StorageException catch (e) {
      // This is your 403 RLS case
      debugPrint('SUPABASE STORAGE ERROR: ${e.message}');
      // return null so API update still proceeds without changing photo_url
      return null;
    } catch (e) {
      debugPrint('UPLOAD ERROR: $e');
      return null;
    }
  }

  // =============================
  // SAVE PROFILE (API)
  // =============================
  Future<void> _saveProfile() async {
  if (_isSaving) return;

  setState(() => _isSaving = true);

  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token == null) throw Exception('Missing auth token');

    final photoUrl = await _uploadProfileImageSafe(user.uid);

    final res = await http.post(
  Uri.parse('${ApiConfig.apiBase}/profile/update'),

      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        if (photoUrl != null) 'profile_image': photoUrl,
      }),
    );

    if (res.statusCode != 200) {
      throw Exception('Failed to update profile');
    }

    if (!mounted) return;
    Navigator.pop(context, true);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile updated successfully'),
        backgroundColor: AppColors.success,
      ),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(e.toString().replaceFirst('Exception: ', '')),
        backgroundColor: AppColors.danger,
      ),
    );
  } finally {
    if (mounted) setState(() => _isSaving = false);
  }
}


  @override
  Widget build(BuildContext context) {
    final photoUrl = _readString(widget.userData, ['photo_url', 'photoUrl']);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('Edit Profile'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            // ================= AVATAR =================
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 2),
              ),
              child: GestureDetector(
                onTap: _pickImageSource,
                child: CircleAvatar(
                  radius: 52,
                  backgroundColor: AppColors.accent,
                  backgroundImage: _imageFile != null
                      ? FileImage(_imageFile!)
                      : (photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null)
                          as ImageProvider?,
                  child: _imageFile == null && photoUrl.isEmpty
                      ? const Icon(
                          Icons.camera_alt_rounded,
                          size: 32,
                          color: AppColors.primary,
                        )
                      : null,
                ),
              ),
            ),

            const SizedBox(height: 28),

            // ================= FORM CARD =================
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 10,
                    color: Colors.black.withOpacity(0.06),
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _input(
                    label: 'Full Name',
                    icon: Icons.person_outline,
                    controller: _nameController,
                    readOnly: true,
                    helper: 'Name changes require administrator verification',
                  ),
                  _input(
                    label: 'Email Address',
                    icon: Icons.email_outlined,
                    controller: _emailController,
                    readOnly: true,
                    helper: 'Email cannot be changed',
                  ),
                  _input(
                    label: 'Phone Number',
                    icon: Icons.phone_outlined,
                    controller: _phoneController,
                    keyboard: TextInputType.phone,
                  ),
                  _input(
                    label: 'Address',
                    icon: Icons.location_on_outlined,
                    controller: _addressController,
                    maxLines: 2,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // ================= SAVE BUTTON =================
            _isSaving
                ? const CircularProgressIndicator(color: AppColors.primary)
                : SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _saveProfile,
                      icon: const Icon(Icons.save_rounded),
                      label: const Text(
                        'Save Changes',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.primary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: AppColors.primary.withOpacity(0.35),
                          ),
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _input({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    int maxLines = 1,
    TextInputType keyboard = TextInputType.text,
    bool readOnly = false,
    String? helper,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboard,
        readOnly: readOnly,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          prefixIcon: Icon(icon, color: AppColors.primary),
          filled: true,
          fillColor: AppColors.accent,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 18,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
