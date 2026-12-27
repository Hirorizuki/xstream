import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/data/media_storage.dart';
import '../community/data/community_repository.dart';

/// Ubah foto, nama tampilan, dan username (dipakai untuk tag @).
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  String _oldUsername = '';
  String? _photo;
  File? _picked;
  bool _loading = true;
  bool _saving = false;

  User get _user => FirebaseAuth.instance.currentUser!;
  DocumentReference<Map<String, dynamic>> get _doc =>
      FirebaseFirestore.instance.collection('users').doc(_user.uid);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _name.text = _user.displayName ?? '';
    _photo = _user.photoURL;
    try {
      final data = (await _doc.get()).data();
      _oldUsername = data?['username'] as String? ?? '';
      _username.text = _oldUsername;
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final file = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 2048, maxHeight: 2048);
    if (file == null) return;
    final cropped = await ImageCropper().cropImage(
      sourcePath: file.path,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      maxWidth: 512,
      maxHeight: 512,
      compressQuality: 85,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Atur foto profil',
          toolbarColor: Colors.black,
          toolbarWidgetColor: Colors.white,
          cropStyle: CropStyle.circle,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
          hideBottomControls: true,
        ),
        IOSUiSettings(
          title: 'Atur foto profil',
          cropStyle: CropStyle.circle,
          aspectRatioLockEnabled: true,
        ),
      ],
    );
    if (cropped != null && mounted) {
      setState(() => _picked = File(cropped.path));
    }
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final name = _name.text.trim();
    final username = _username.text.trim().toLowerCase().replaceAll('@', '');
    if (name.isEmpty) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Nama tidak boleh kosong.')));
      return;
    }
    setState(() => _saving = true);
    try {
      if (username.isNotEmpty && username != _oldUsername) {
        await CommunityRepository()
            .claimUsername(uid: _user.uid, rawUsername: username);
        _oldUsername = username;
      }
      final changes = <String, dynamic>{
        'displayName': name,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (_picked != null) {
        final url = await MediaStorage.instance.upload(_picked!, 'avatar');
        await _user.updatePhotoURL(url);
        changes['photoUrl'] = url;
      }
      await _user.updateDisplayName(name);
      await _doc.update(changes);
      await _user.reload();
      messenger
          .showSnackBar(const SnackBar(content: Text('Profil diperbarui.')));
      navigator.pop();
    } catch (e) {
      final text = e is FormatException
          ? e.message
          : e is StateError
              ? e.message
              : 'Gagal menyimpan profil: $e';
      messenger.showSnackBar(SnackBar(content: Text(text)));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ImageProvider? image = _picked != null
        ? FileImage(_picked!)
        : _photo != null
            ? NetworkImage(_photo!)
            : null;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: GestureDetector(
                    onTap: _saving ? null : _pick,
                    child: CircleAvatar(
                      radius: 52,
                      backgroundImage: image,
                      child: image == null
                          ? const Icon(Icons.add_a_photo_outlined)
                          : null,
                    ),
                  ),
                ),
                TextButton(
                    onPressed: _saving ? null : _pick,
                    child: const Text('Ganti foto')),
                TextField(
                  controller: _name,
                  maxLength: 60,
                  decoration:
                      const InputDecoration(labelText: 'Nama tampilan'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _username,
                  maxLength: 20,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Username (tanpa @)',
                    helperText: 'Huruf kecil, angka, underscore (3-20)',
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
                ),
              ],
            ),
    );
  }
}
