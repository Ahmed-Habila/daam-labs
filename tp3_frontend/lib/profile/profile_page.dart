import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../auth/auth_api.dart';
import '../auth/session_provider.dart';
import '../settings/app_localizations.dart';
import 'location_picker_page.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _imagePicker = ImagePicker();
  SelectedAddress? _selectedAddress;
  String _savedAddress = '';
  Uint8List? _selectedImageBytes;
  String? _selectedImageName;
  bool _isSaving = false;
  bool _isPickingImage = false;
  bool _initialized = false;

  @override
  void dispose() {
    _nameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _initializeProfile(AuthenticatedUser user) {
    if (_initialized) return;
    _initialized = true;
    _nameController.text = user.name;
    _savedAddress = user.address ?? '';
    if (user.latitude != null && user.longitude != null) {
      _selectedAddress = SelectedAddress(
        address: _savedAddress.isNotEmpty
            ? _savedAddress
            : '${user.latitude}, ${user.longitude}',
        latitude: user.latitude!,
        longitude: user.longitude!,
      );
    }
  }

  Future<void> _selectAddress() async {
    final selected = await Navigator.of(context).push<SelectedAddress>(
      MaterialPageRoute<SelectedAddress>(
        builder: (_) => LocationPickerPage(initialAddress: _selectedAddress),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() => _selectedAddress = selected);
  }

  Future<void> _selectProfilePhoto() async {
    if (_isPickingImage) return;
    setState(() => _isPickingImage = true);
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 5 * 1024 * 1024) {
        _showMessage(AppLocalizations.of(context).text('imageTooLarge'));
        return;
      }
      setState(() {
        _selectedImageBytes = bytes;
        _selectedImageName = image.name;
      });
    } catch (_) {
      if (mounted) {
        _showMessage(AppLocalizations.of(context).text('imagePickerError'));
      }
    } finally {
      if (mounted) setState(() => _isPickingImage = false);
    }
  }

  Future<void> _saveProfile() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    final currentUser = ref.read(sessionProvider);
    if (currentUser == null) return;
    setState(() => _isSaving = true);

    try {
      var updatedUser = await ref
          .read(authApiProvider)
          .updateProfile(
            token: currentUser.token,
            name: _nameController.text.trim(),
            password: _passwordController.text,
            address: _selectedAddress?.address ?? _savedAddress,
            latitude: _selectedAddress?.latitude,
            longitude: _selectedAddress?.longitude,
          );
      await ref.read(sessionProvider.notifier).updateUser(updatedUser);

      final imageBytes = _selectedImageBytes;
      final imageName = _selectedImageName;
      if (imageBytes != null && imageName != null) {
        updatedUser = await ref
            .read(authApiProvider)
            .uploadProfilePicture(
              token: currentUser.token,
              filename: imageName,
              bytes: imageBytes,
            );
        await ref.read(sessionProvider.notifier).updateUser(updatedUser);
      }

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final strings = AppLocalizations.of(context);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              imageBytes == null
                  ? strings.text('profileSaved')
                  : strings.text('profileImageSaved'),
            ),
          ),
        );
      Navigator.of(context).pop();
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  ImageProvider<Object>? _profileImage(AuthenticatedUser user) {
    if (_selectedImageBytes case final bytes?) return MemoryImage(bytes);
    final imagePath = user.profileImageUrl;
    if (imagePath == null) return null;
    final uri = ref.read(authApiProvider).profileImageUri(imagePath);
    return NetworkImage(uri.toString());
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final user = ref.watch(sessionProvider)!;
    _initializeProfile(user);
    final image = _profileImage(user);

    return Scaffold(
      appBar: AppBar(title: Text(strings.text('profile'))),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 54,
                      backgroundImage: image,
                      child: image == null
                          ? const Icon(Icons.person_outline, size: 54)
                          : null,
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      key: const Key('changeProfilePhotoButton'),
                      onPressed: _isPickingImage || _isSaving
                          ? null
                          : _selectProfilePhoto,
                      icon: _isPickingImage
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.photo_library_outlined),
                      label: Text(strings.text('changeProfilePhoto')),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                key: const Key('profileNameField'),
                controller: _nameController,
                maxLength: 100,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: strings.text('profileName'),
                  border: const OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? strings.text('enterProfileName')
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('profilePasswordField'),
                controller: _passwordController,
                obscureText: true,
                maxLength: 72,
                decoration: InputDecoration(
                  labelText: strings.text('newPassword'),
                  helperText: strings.text('newPasswordHint'),
                  border: const OutlineInputBorder(),
                ),
                validator: (value) =>
                    value != null && value.isNotEmpty && value.length < 8
                    ? strings.text('profilePasswordLength')
                    : null,
              ),
              const SizedBox(height: 16),
              InputDecorator(
                decoration: InputDecoration(
                  labelText: strings.text('profileAddress'),
                  border: const OutlineInputBorder(),
                ),
                child: Text(
                  _selectedAddress?.address ??
                      (_savedAddress.isNotEmpty
                          ? _savedAddress
                          : strings.text('selectLocationFirst')),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('selectProfileAddressButton'),
                onPressed: _isSaving ? null : _selectAddress,
                icon: const Icon(Icons.map_outlined),
                label: Text(strings.text('selectAddressOnMap')),
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('saveProfileButton'),
                onPressed: _isSaving ? null : _saveProfile,
                child: _isSaving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(strings.text('saveProfile')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
