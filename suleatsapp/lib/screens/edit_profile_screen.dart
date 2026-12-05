import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../services/profile_service.dart';
import '../theme/app_theme.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() =>
      _EditProfileScreenState();
}

class _EditProfileScreenState
    extends State<EditProfileScreen> {

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _service = ProfileService.instance;

  late final TextEditingController _nameController;

  Uint8List? _selectedPhoto;
  Uint8List? _existingPhoto;

  bool _removePhoto = false;
  bool _saving = false;
  bool _picking = false;
  bool _loadingPhoto = true;
  bool _photoLoadFailed = false;

  bool get _busy =>
      _saving || _picking || _loadingPhoto;

  @override
  void initState() {
    super.initState();

    final user = FirebaseAuth.instance.currentUser;

    _nameController = TextEditingController(
      text: user?.displayName ??
          user?.email?.split('@').first ??
          '',
    );

    _loadExistingPhoto();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // MESSAGES

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // LOAD EXISTING PHOTO

  Future<void> _loadExistingPhoto() async {
    if (!mounted) return;

    setState(() {
      _loadingPhoto = true;
      _photoLoadFailed = false;
    });

    try {
      final photo = await _service.getPhoto();

      if (!mounted) return;

      setState(() {
        _existingPhoto = photo;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _photoLoadFailed = true;
      });

      _message(ProfileService.errorMessage(e));
    } finally {
      if (mounted) {
        setState(() {
          _loadingPhoto = false;
        });
      }
    }
  }

  // SELECT PHOTO

  Future<void> _pickPhoto(String source) async {
    if (_busy) return;

    setState(() {
      _picking = true;
    });

    try {
      Uint8List? bytes;
      String? path;

      // WEB: READ IMAGE BYTES DIRECTLY
      if (kIsWeb) {
        final image = await _picker.pickImage(
          source: source == 'camera'
              ? ImageSource.camera
              : ImageSource.gallery,
          maxWidth: 1200,
          maxHeight: 1200,
          imageQuality: 90,
        );

        if (image == null) return;

        bytes = await image.readAsBytes();
      }

      // ANDROID / IOS
      else {
        if (source == 'files') {
          final result = await FilePicker.pickFiles(
            type: FileType.custom,
            allowedExtensions: [
              'jpg',
              'jpeg',
              'png',
              'webp',
            ],
          );

          if (result.isEmpty) return;

          path = result.first.path;
        } else {
          final image = await _picker.pickImage(
            source: source == 'camera'
                ? ImageSource.camera
                : ImageSource.gallery,
            maxWidth: 1200,
            maxHeight: 1200,
            imageQuality: 90,
          );

          path = image?.path;
        }

        if (path == null || !mounted) return;

        final cropped = await ImageCropper().cropImage(
          sourcePath: path,
          maxWidth: 600,
          maxHeight: 600,
          compressFormat: ImageCompressFormat.jpg,
          compressQuality: 85,
          aspectRatio: const CropAspectRatio(
            ratioX: 1,
            ratioY: 1,
          ),
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: 'Adjust Profile Photo',
              toolbarColor: AppTheme.primaryOrange,
              toolbarWidgetColor: Colors.white,
              lockAspectRatio: true,
              initAspectRatio: CropAspectRatioPreset.square,
            ),
            IOSUiSettings(
              title: 'Adjust Profile Photo',
              aspectRatioLockEnabled: true,
            ),
          ],
        );

        if (cropped == null) return;

        bytes = await cropped.readAsBytes();
      }

      if (bytes == null || bytes.isEmpty) {
        throw Exception('Unable to read selected photo.');
      }

      debugPrint('Selected image: ${bytes.length} bytes');

      // AUTOMATIC SQUARE CROP AND COMPRESSION
      final compressed = _service.compressPhoto(bytes);

      debugPrint('Compressed image: ${compressed.length} bytes');

      if (!mounted) return;

      setState(() {
        _selectedPhoto = compressed;
        _removePhoto = false;
      });

      _message('Photo selected. Tap Save Changes to apply.');
    } catch (e, stackTrace) {
      debugPrint('Photo selection error: $e');
      debugPrintStack(stackTrace: stackTrace);

      _message(ProfileService.errorMessage(e));
    } finally {
      if (mounted) {
        setState(() {
          _picking = false;
        });
      }
    }
  }

  // PHOTO OPTIONS

  Future<void> _showPhotoOptions() async {
    if (_busy) return;

    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),

      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                20, 0, 20, 20,
              ),

              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  const Text(
                    'Profile Photo',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'Choose how you want to add your photo.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),

                  const SizedBox(height: 16),

                  _photoOption(
                    sheetContext,
                    Icons.photo_library_outlined,
                    'Choose from gallery',
                    'Select an existing photo',
                    'gallery',
                  ),

                  _photoOption(
                    sheetContext,
                    Icons.folder_open_outlined,
                    'Browse device files',
                    'Import an image from your device',
                    'files',
                  ),

                  _photoOption(
                    sheetContext,
                    Icons.camera_alt_outlined,
                    'Take a photo',
                    'Use your device camera',
                    'camera',
                  ),

                  if (!_removePhoto &&
                      (_existingPhoto != null ||
                          _selectedPhoto != null)) ...[
                    const Divider(),

                    ListTile(
                      leading: const Icon(
                        Icons.delete_outline,
                        color: AppTheme.cardRust,
                      ),
                      title: const Text(
                        'Remove photo',
                        style: TextStyle(
                          color: AppTheme.cardRust,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Restore your default avatar',
                      ),
                      onTap: () {
                        Navigator.pop(
                          sheetContext,
                          'remove',
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );

    if (choice == null || !mounted) return;

    if (choice == 'remove') {
      setState(() {
        _selectedPhoto = null;
        _removePhoto = true;
      });

      _message('Tap Save Changes to remove your photo.');
    } else {
      await _pickPhoto(choice);
    }
  }

  Widget _photoOption(
    BuildContext sheetContext,
    IconData icon,
    String title,
    String subtitle,
    String value,
  ) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        vertical: 4,
      ),

      leading: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: AppTheme.peachBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          color: AppTheme.primaryOrange,
        ),
      ),

      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
        ),
      ),

      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12),
      ),

      trailing: const Icon(Icons.chevron_right),

      onTap: () {
        Navigator.pop(sheetContext, value);
      },
    );
  }

  // SAVE PROFILE

  Future<void> _saveProfile() async {
    if (_busy) return;

    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _saving = true;
    });

    try {
      final selected = _selectedPhoto;

      if (selected != null) {
        await _service.uploadPhoto(selected);

        if (!mounted) return;

        setState(() {
          _existingPhoto = selected;
          _selectedPhoto = null;
          _removePhoto = false;
        });
      } else if (_removePhoto) {
        await _service.removePhoto();

        if (!mounted) return;

        setState(() {
          _existingPhoto = null;
          _removePhoto = false;
        });
      }

      await _service.updateName(
        _nameController.text,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      _message(ProfileService.errorMessage(e));
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  // AVATAR IMAGE

  ImageProvider? _avatarImage() {
    if (_removePhoto) return null;

    final bytes = _selectedPhoto ?? _existingPhoto;

    if (bytes == null || bytes.isEmpty) {
      return null;
    }

    return MemoryImage(bytes);
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) {
      return 'SE';
    }

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return (
      parts.first[0] + parts.last[0]
    ).toUpperCase();
  }

  Widget _avatarFallback() {
    return Center(
      child: Text(
        _initials(_nameController.text),
        style: const TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w800,
          color: AppTheme.primaryOrange,
        ),
      ),
    );
  }

  // MAIN UI

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final avatar = _avatarImage();

    return PopScope(
      canPop: !_saving,

      child: Scaffold(
        backgroundColor: AppTheme.background,

        appBar: AppBar(
          title: const Text(
            'Edit Profile',
            style: TextStyle(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),

        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 700;
              final horizontalPadding = isWide ? 28.0 : 16.0;

              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: isWide ? 28 : 16,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Form(
                      key: _formKey,

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,

                children: [
                  // PROFILE PHOTO

                  Container(
                    padding: const EdgeInsets.all(24),

                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppTheme.border,
                      ),
                    ),

                    child: Column(
                      children: [
                        Stack(
                          children: [
                            CircleAvatar(
                              radius: 58,
                              backgroundColor: AppTheme.peachBg,

                              child: ClipOval(
                                child: SizedBox(
                                  width: 116,
                                  height: 116,

                                  child: _loadingPhoto
                                      ? const Center(
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppTheme.primaryOrange,
                                          ),
                                        )
                                      : avatar != null
                                          ? Image(
                                              image: avatar,
                                              fit: BoxFit.cover,
                                              gaplessPlayback: true,

                                              errorBuilder: (
                                                context,
                                                error,
                                                stackTrace,
                                              ) {
                                                debugPrint(
                                                  'Avatar error: $error',
                                                );

                                                return _avatarFallback();
                                              },
                                            )
                                          : _avatarFallback(),
                                ),
                              ),
                            ),

                            Positioned(
                              right: 0,
                              bottom: 0,

                              child: Material(
                                color: AppTheme.primaryOrange,
                                shape: const CircleBorder(),

                                child: IconButton(
                                  tooltip: 'Change profile photo',
                                  onPressed: _busy
                                      ? null
                                      : _showPhotoOptions,

                                  icon: const Icon(
                                    Icons.camera_alt_outlined,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        if (_photoLoadFailed)
                          TextButton.icon(
                            onPressed: _busy
                                ? null
                                : _loadExistingPhoto,
                            icon: const Icon(Icons.refresh),
                            label: const Text(
                              'Retry loading photo',
                            ),
                          ),

                        if (_selectedPhoto != null) ...[
                          const SizedBox(height: 12),

                          Container(
                            padding: const EdgeInsets.all(10),

                            decoration: BoxDecoration(
                              color: AppTheme.secondaryGreen,
                              borderRadius: BorderRadius.circular(10),
                            ),

                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  color: AppTheme.greenText,
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'New photo ready to save',
                                    style: TextStyle(
                                      color: AppTheme.greenText,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 26),

                  // PERSONAL INFORMATION

                  const Text(
                    'Personal Information',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _nameController,
                    enabled: !_saving,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 60,

                    onChanged: (_) {
                      setState(() {});
                    },

                    decoration: InputDecoration(
                      labelText: 'Full name',
                      prefixIcon: const Icon(
                        Icons.person_outline,
                      ),
                      filled: true,
                      fillColor: AppTheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),

                    validator: (value) {
                      if (value == null ||
                          value.trim().length < 2) {
                        return 'Enter at least 2 characters.';
                      }

                      if (value.trim().length > 60) {
                        return 'Maximum of 60 characters.';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 12),

                  InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Email address',
                      prefixIcon: const Icon(
                        Icons.email_outlined,
                      ),
                      suffixIcon: const Icon(
                        Icons.lock_outline,
                        size: 18,
                      ),
                      filled: true,
                      fillColor: AppTheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),

                    child: Text(
                      user?.email ?? 'No email',
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Your email address is linked to your account.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // SAVE PROGRESS

                  if (_saving) ...[
                    const LinearProgressIndicator(
                      color: AppTheme.primaryOrange,
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'Saving your profile...',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),

                    const SizedBox(height: 14),
                  ],

                  // SAVE

                  ElevatedButton(
                    onPressed: _busy || user == null
                        ? null
                        : _saveProfile,

                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryOrange,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),

                    child: Text(
                      _saving ? 'Saving...' : 'Save Changes',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // CANCEL

                  OutlinedButton(
                    onPressed: _saving || _picking
                        ? null
                        : () => Navigator.pop(context),

                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      foregroundColor: AppTheme.textPrimary,
                      side: const BorderSide(
                        color: AppTheme.border,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),

                    child: const Text('Cancel'),
                  ),
                ],
                    ),
                  ),
                ),
              ),
              );
            },
          ),
        ),
      ),
    );
  }
}
