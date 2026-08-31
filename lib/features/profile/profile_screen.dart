import 'dart:io';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme/theme_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/storage_service.dart';
import '../admission/models/upload_file.dart';
import '../auth/login_screen.dart';
import 'fullscreen_image_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  bool _isLoading = true;

  String _name = '';
  String _email = '';
  String _phone = '';
  String _university = '';
  String _college = '';
  String _major = '';
  String _bio = '';
  String? _photoUrl;
  String? _role;
  File? _profileImage;
  bool _isUploadingImage = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    final user = _authService.currentUser;
    if (user != null) {
      _email = user.email ?? '';
      _name = user.displayName ?? (context.locale.languageCode == 'ar' ? 'طالب' : 'Student');
      _photoUrl = user.photoURL;

      final data = await _authService.getUserData(user.uid);
      if (data != null && mounted) {
        setState(() {
          _name = data['name'] ?? _name;
          _phone = data['phone'] ?? '';
          _university = data['university'] ?? '';
          _college = data['college'] ?? '';
          _major = data['major'] ?? '';
          _bio = data['bio'] ?? '';
          _role = data['role'] as String?;
          if (data['photoUrl'] != null) _photoUrl = data['photoUrl'];
        });
      }
    }
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showImagePickerModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext context) {
        final isArabic = context.locale.languageCode == 'ar';
        return Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isArabic ? 'صورة الملف الشخصي' : 'Profile picture',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.camera_alt_outlined, color: Theme.of(context).primaryColor),
                ),
                title: Text(
                  isArabic ? 'الكاميرا' : 'Camera',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.photo_library_outlined, color: Theme.of(context).primaryColor),
                ),
                title: Text(
                  isArabic ? 'المعرض' : 'Gallery',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final isAr = context.locale.languageCode == 'ar';
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        if (!mounted) return;
        final CroppedFile? croppedFile = await ImageCropper().cropImage(
          sourcePath: pickedFile.path,
          aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: isAr ? 'اقتصاص الصورة' : 'Crop Image',
              toolbarColor: const Color(0xFF1C1C1E),
              toolbarWidgetColor: Colors.white,
              initAspectRatio: CropAspectRatioPreset.square,
              lockAspectRatio: true,
              hideBottomControls: false,
              cropGridColor: Colors.white,
              backgroundColor: const Color(0xFF1C1C1E),
              activeControlsWidgetColor: Colors.green,
            ),
            IOSUiSettings(
              title: isAr ? 'اقتصاص الصورة' : 'Crop Image',
              aspectRatioLockEnabled: true,
              resetAspectRatioEnabled: false,
              aspectRatioPickerButtonHidden: true,
            ),
          ],
        );

        if (croppedFile != null) {
          setState(() {
            _profileImage = File(croppedFile.path);
            _isUploadingImage = true;
          });
          
          try {
            final bytes = await croppedFile.readAsBytes();
            final uploadFile = UploadFile(
              name: croppedFile.path.split('/').last,
              bytes: bytes,
            );
            final url = await StorageService().uploadImage(uploadFile);
            await _authService.updateProfilePicture(url);
            if (mounted) {
              setState(() {
                _photoUrl = url;
                _isUploadingImage = false;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isAr ? 'تم تحديث الصورة بنجاح' : 'Profile picture updated successfully',
                  ),
                  backgroundColor: Colors.green,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          } catch (e) {
            if (mounted) {
              setState(() {
                _isUploadingImage = false;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('error_occurred'.tr()),
                  backgroundColor: Colors.red,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploadingImage = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('error_occurred'.tr()),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _openEditProfileModal() {
    final nameController = TextEditingController(text: _name);
    final phoneController = TextEditingController(text: _phone);
    final universityController = TextEditingController(text: _university);
    final collegeController = TextEditingController(text: _college);
    final majorController = TextEditingController(text: _major);
    final bioController = TextEditingController(text: _bio);
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                top: 24,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(bottomSheetContext).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: Theme.of(bottomSheetContext).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 25,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: AppTheme.primaryGradient(bottomSheetContext),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.edit, color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            context.locale.languageCode == 'ar'
                                ? 'تعديل البيانات الشخصية'
                                : 'Edit Profile Details',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildModalTextField(
                        controller: nameController,
                        label: context.locale.languageCode == 'ar' ? 'الاسم الكامل' : 'Full Name',
                        icon: Icons.person_outline,
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'field_required'.tr();
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildModalTextField(
                        controller: phoneController,
                        label: context.locale.languageCode == 'ar' ? 'رقم الهاتف' : 'Phone Number',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 12),
                      _buildModalTextField(
                        controller: universityController,
                        label: context.locale.languageCode == 'ar' ? 'الجامعة' : 'University',
                        icon: Icons.account_balance_outlined,
                      ),
                      const SizedBox(height: 12),
                      _buildModalTextField(
                        controller: collegeController,
                        label: context.locale.languageCode == 'ar' ? 'الكلية' : 'College',
                        icon: Icons.school_outlined,
                      ),
                      const SizedBox(height: 12),
                      _buildModalTextField(
                        controller: majorController,
                        label: context.locale.languageCode == 'ar' ? 'التخصص' : 'Major',
                        icon: Icons.auto_stories_outlined,
                      ),
                      const SizedBox(height: 12),
                      _buildModalTextField(
                        controller: bioController,
                        label: context.locale.languageCode == 'ar' ? 'نبذة شخصية' : 'Bio / About',
                        icon: Icons.info_outline,
                        maxLines: 2,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 4,
                          ),
                          onPressed: isSaving
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setModalState(() => isSaving = true);
                                  try {
                                    await _authService.updateUserProfile(
                                      name: nameController.text,
                                      phone: phoneController.text,
                                      university: universityController.text,
                                      college: collegeController.text,
                                      major: majorController.text,
                                      bio: bioController.text,
                                    );
                                    if (mounted) {
                                      setState(() {
                                        _name = nameController.text.trim();
                                        _phone = phoneController.text.trim();
                                        _university = universityController.text.trim();
                                        _college = collegeController.text.trim();
                                        _major = majorController.text.trim();
                                        _bio = bioController.text.trim();
                                      });
                                    }
                                    if (bottomSheetContext.mounted) {
                                      Navigator.pop(bottomSheetContext);
                                      ScaffoldMessenger.of(bottomSheetContext).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            context.locale.languageCode == 'ar'
                                                ? 'تم تحديث البيانات بنجاح'
                                                : 'Profile updated successfully',
                                          ),
                                          backgroundColor: Colors.green,
                                          behavior: SnackBarBehavior.floating,
                                          margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    setModalState(() => isSaving = false);
                                    if (bottomSheetContext.mounted) {
                                      ScaffoldMessenger.of(bottomSheetContext).showSnackBar(
                                        SnackBar(
                                          content: Text('error_occurred'.tr()),
                                          backgroundColor: Colors.red,
                                          behavior: SnackBarBehavior.floating,
                                          margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                                        ),
                                      );
                                    }
                                  }
                                },
                          child: Ink(
                            decoration: BoxDecoration(
                              gradient: AppTheme.primaryGradient(bottomSheetContext),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Center(
                              child: isSaving
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : Text(
                                      context.locale.languageCode == 'ar'
                                          ? 'حفظ التعديلات'
                                          : 'Save Changes',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildModalTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Theme.of(context).primaryColor, size: 22),
        filled: true,
        fillColor: Theme.of(context).cardColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: Theme.of(context).primaryColor.withValues(alpha: 0.2),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: Colors.grey.withValues(alpha: 0.2),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: Theme.of(context).primaryColor,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  void _showChangePasswordDialog() {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final isArabic = context.locale.languageCode == 'ar';
    bool isLoading = false;
    String? errorMessage;
    bool obscureCurrentPassword = true;
    bool obscureNewPassword = true;
    bool obscureConfirmPassword = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(
                isArabic ? 'تغيير كلمة المرور' : 'Change Password',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(8),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        errorMessage!,
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  TextField(
                    controller: currentPasswordController,
                    obscureText: obscureCurrentPassword,
                    decoration: InputDecoration(
                      labelText: isArabic ? 'كلمة المرور الحالية' : 'Current Password',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(obscureCurrentPassword ? Icons.visibility_off : Icons.visibility),
                        onPressed: () {
                          setState(() {
                            obscureCurrentPassword = !obscureCurrentPassword;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: newPasswordController,
                    obscureText: obscureNewPassword,
                    decoration: InputDecoration(
                      labelText: isArabic ? 'كلمة المرور الجديدة' : 'New Password',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(obscureNewPassword ? Icons.visibility_off : Icons.visibility),
                        onPressed: () {
                          setState(() {
                            obscureNewPassword = !obscureNewPassword;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: confirmPasswordController,
                    obscureText: obscureConfirmPassword,
                    decoration: InputDecoration(
                      labelText: isArabic ? 'تأكيد كلمة المرور الجديدة' : 'Confirm New Password',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(obscureConfirmPassword ? Icons.visibility_off : Icons.visibility),
                        onPressed: () {
                          setState(() {
                            obscureConfirmPassword = !obscureConfirmPassword;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isLoading ? null : () => Navigator.pop(dialogContext),
                  child: Text(
                    'cancel'.tr(),
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: isLoading
                      ? null
                      : () async {
                          final currentPwd = currentPasswordController.text.trim();
                          final newPwd = newPasswordController.text.trim();
                          final confirmPwd = confirmPasswordController.text.trim();
                          
                          if (currentPwd.isEmpty || newPwd.isEmpty || confirmPwd.isEmpty) {
                            setState(() {
                              errorMessage = isArabic ? 'الرجاء إدخال جميع الحقول' : 'Please fill all fields';
                            });
                            return;
                          }
                          if (newPwd != confirmPwd) {
                            setState(() {
                              errorMessage = isArabic ? 'كلمة المرور الجديدة غير متطابقة' : 'New passwords do not match';
                            });
                            return;
                          }
                          if (newPwd.length < 6) {
                            setState(() {
                              errorMessage = isArabic ? 'كلمة المرور يجب أن تكون 6 أحرف على الأقل' : 'Password must be at least 6 characters';
                            });
                            return;
                          }

                          setState(() {
                            isLoading = true;
                            errorMessage = null;
                          });

                          try {
                            await _authService.changePassword(
                              currentPassword: currentPwd,
                              newPassword: newPwd,
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isArabic ? 'تم تغيير كلمة المرور بنجاح' : 'Password changed successfully',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          } catch (e) {
                            setState(() {
                              isLoading = false;
                              errorMessage = isArabic ? 'فشل تغيير كلمة المرور، تأكد من كلمة المرور الحالية' : 'Failed to change password, check current password';
                            });
                          }
                        },
                  child: isLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(
                          isArabic ? 'تأكيد' : 'Confirm',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _handleSignOut() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'logout'.tr(),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          context.locale.languageCode == 'ar'
              ? 'هل أنت متأكد من رغبتك في تسجيل الخروج؟'
              : 'Are you sure you want to sign out?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'cancel'.tr(),
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              await _authService.signOut();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: Text(
              'logout'.tr(),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final isArabic = context.locale.languageCode == 'ar';
    final user = _authService.currentUser;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Theme.of(context).scaffoldBackgroundColor,
            Theme.of(context).primaryColor.withValues(alpha: 0.04),
          ],
        ),
      ),
      child: RefreshIndicator(
        onRefresh: _fetchUserData,
        color: Theme.of(context).primaryColor,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          children: [
            // Header Profile Hero Card
          FadeInDown(
            duration: const Duration(milliseconds: 700),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient(context),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6200EE).withValues(alpha: 0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        child: GestureDetector(
                          onTap: () {
                            if (_profileImage != null || (_photoUrl != null && _photoUrl!.isNotEmpty)) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FullscreenImageScreen(
                                    imageFile: _profileImage,
                                    imageUrl: _photoUrl,
                                    onEditPressed: _showImagePickerModal,
                                  ),
                                ),
                              );
                            }
                          },
                          child: Hero(
                            tag: 'profile_image_hero',
                            child: CircleAvatar(
                              radius: 44,
                              backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                              backgroundImage: _profileImage != null
                                  ? FileImage(_profileImage!) as ImageProvider
                                  : (_photoUrl != null && _photoUrl!.isNotEmpty
                                      ? CachedNetworkImageProvider(_photoUrl!)
                                      : null),
                              child: _isUploadingImage
                                  ? const CircularProgressIndicator(color: Colors.white)
                                  : (_profileImage == null && (_photoUrl == null || _photoUrl!.isEmpty)
                                      ? Text(
                                          _name.isNotEmpty ? _name[0].toUpperCase() : 'S',
                                          style: TextStyle(
                                            fontSize: 36,
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context).primaryColor,
                                          ),
                                        )
                                      : null),
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _showImagePickerModal,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            gradient: AppTheme.accentGradient(context),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _email,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // User Role Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: (_role == 'admin' || _role == 'مشرف') 
                          ? Colors.amber.shade700 
                          : Colors.black.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          (_role == 'admin' || _role == 'مشرف') ? Icons.verified : Icons.school,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          (_role == 'admin' || _role == 'مشرف') 
                              ? (isArabic ? 'مشرف' : 'Admin') 
                              : (isArabic ? 'طالب' : 'Student'),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.verified_user, color: Colors.white, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          isArabic ? 'طالب موثق' : 'Verified Student',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Academic Stats Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatItem(isArabic ? 'مجموعات' : 'Groups', '2', Icons.groups_rounded),
                      _buildStatItem(isArabic ? 'ملفات' : 'Files', '15', Icons.folder_shared_rounded),
                      _buildStatItem(isArabic ? 'مستوى' : 'Level', '3', Icons.military_tech_rounded),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _openEditProfileModal,
                    icon: const Icon(Icons.edit, size: 18, color: Color(0xFF6200EE)),
                    label: Text(
                      isArabic ? 'تعديل البيانات' : 'Edit Profile',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6200EE),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Academic & Personal Information Section
          FadeInUp(
            duration: const Duration(milliseconds: 600),
            delay: const Duration(milliseconds: 100),
            child: _buildSectionTitle(
              context,
              title: isArabic ? 'البيانات الشخصية والأكاديمية' : 'Personal & Academic Info',
              icon: Icons.person_pin_rounded,
            ),
          ),
          const SizedBox(height: 10),
          FadeInUp(
            duration: const Duration(milliseconds: 600),
            delay: const Duration(milliseconds: 150),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildInfoRow(
                    context,
                    icon: Icons.person_outline,
                    label: isArabic ? 'الاسم' : 'Name',
                    value: _name.isNotEmpty ? _name : (isArabic ? 'غير محدد' : 'Not set'),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6200EE), Color(0xFF9C27B0)],
                    ),
                  ),
                  const Divider(height: 24),
                  _buildInfoRow(
                    context,
                    icon: Icons.email_outlined,
                    label: isArabic ? 'البريد الإلكتروني' : 'Email',
                    value: _email.isNotEmpty ? _email : (isArabic ? 'غير محدد' : 'Not set'),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00C853), Color(0xFF00E676)],
                    ),
                  ),
                  const Divider(height: 24),
                  _buildInfoRow(
                    context,
                    icon: Icons.phone_outlined,
                    label: isArabic ? 'رقم الهاتف' : 'Phone',
                    value: _phone.isNotEmpty ? _phone : (isArabic ? 'أضف رقم الهاتف' : 'Add phone'),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF9800), Color(0xFFFFB74D)],
                    ),
                  ),
                  const Divider(height: 24),
                  _buildInfoRow(
                    context,
                    icon: Icons.account_balance_outlined,
                    label: isArabic ? 'الجامعة' : 'University',
                    value: _university.isNotEmpty
                        ? _university
                        : (isArabic ? 'أضف اسم الجامعة' : 'Add university'),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00B0FF), Color(0xFF80D8FF)],
                    ),
                  ),
                  const Divider(height: 24),
                  _buildInfoRow(
                    context,
                    icon: Icons.school_outlined,
                    label: isArabic ? 'الكلية والتخصص' : 'College & Major',
                    value: (_college.isNotEmpty || _major.isNotEmpty)
                        ? '$_college ${_major.isNotEmpty ? "· $_major" : ""}'.trim()
                        : (isArabic ? 'أضف الكلية والتخصص' : 'Add college/major'),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE91E63), Color(0xFFFF4081)],
                    ),
                  ),
                  if (_bio.isNotEmpty) ...[
                    const Divider(height: 24),
                    _buildInfoRow(
                      context,
                      icon: Icons.info_outline,
                      label: isArabic ? 'نبذة عني' : 'About Me',
                      value: _bio,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF795548), Color(0xFFA1887F)],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Settings & Preferences Section
          FadeInUp(
            duration: const Duration(milliseconds: 600),
            delay: const Duration(milliseconds: 200),
            child: _buildSectionTitle(
              context,
              title: isArabic ? 'التفضيلات والأمان' : 'Preferences & Security',
              icon: Icons.tune_rounded,
            ),
          ),
          const SizedBox(height: 10),
          FadeInUp(
            duration: const Duration(milliseconds: 600),
            delay: const Duration(milliseconds: 250),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF6200EE), Color(0xFF9C27B0)],
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.language, color: Colors.white, size: 20),
                    ),
                    title: Text(
                      'language'.tr(),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    subtitle: Text(
                      isArabic ? 'العربية' : 'English',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    ),
                    trailing: Switch(
                      value: isArabic,
                      onChanged: (value) {
                        if (value) {
                          context.setLocale(const Locale('ar'));
                        } else {
                          context.setLocale(const Locale('en'));
                        }
                      },
                      activeTrackColor: Theme.of(context).primaryColor,
                    ),
                  ),
                  const Divider(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF00C853), Color(0xFF00E676)],
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.dark_mode, color: Colors.white, size: 20),
                    ),
                    title: Text(
                      'dark_mode'.tr(),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    subtitle: Text(
                      context.watch<ThemeProvider>().isDarkMode ? 'On' : 'Off',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    ),
                    trailing: Switch(
                      value: context.watch<ThemeProvider>().isDarkMode,
                      onChanged: (value) => context.read<ThemeProvider>().toggleTheme(),
                      activeTrackColor: Theme.of(context).primaryColor,
                    ),
                  ),
                  if (user?.email != null && user!.email!.isNotEmpty) ...[
                    const Divider(height: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFFFF9800), Color(0xFFFF5722)],
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.password, color: Colors.white, size: 20),
                      ),
                      title: Text(
                        isArabic ? 'تغيير كلمة المرور' : 'Change Password',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      subtitle: Text(
                        isArabic
                            ? 'تغيير كلمة المرور الحالية'
                            : 'Change current password',
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: _showChangePasswordDialog,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Logout Button
          FadeInUp(
            duration: const Duration(milliseconds: 600),
            delay: const Duration(milliseconds: 300),
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withValues(alpha: 0.08),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.logout, color: Colors.red, size: 20),
                ),
                title: Text(
                  'logout'.tr(),
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                trailing: const Icon(Icons.arrow_forward_ios, color: Colors.red, size: 16),
                onTap: _handleSignOut,
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildSectionTitle(
    BuildContext context, {
    required String title,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).primaryColor),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Gradient gradient,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 1),
          ),
          child: Icon(icon, color: Colors.white, size: 26),
        ),
        const SizedBox(height: 10),
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Colors.white.withValues(alpha: 0.9),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
