import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/validators.dart';
import '../../data/models/app_user.dart';
import '../../data/repositories/image_repository.dart';
import '../auth/auth_providers.dart';
import '../auth/user_providers.dart';
import '../shared/async_views.dart';
import '../shared/image_providers.dart';
import '../shared/photo_picker.dart';

/// Edição dos dados da própria conta, com fotografia de perfil. As
/// organizações também preenchem o local de recolha e o horário.
class ProfileEditScreen extends ConsumerStatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _bio = TextEditingController();
  final _address = TextEditingController();
  final _hours = TextEditingController();

  AppUser? _user;
  PickedPhoto? _newPhoto;
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _bio.dispose();
    _address.dispose();
    _hours.dispose();
    super.dispose();
  }

  void _fill(AppUser user) {
    _user = user;
    _name.text = user.name;
    _phone.text = user.phone;
    _bio.text = user.bio;
    _address.text = user.address;
    _hours.text = user.openingHours;
    _loaded = true;
  }

  Future<void> _changePhoto() async {
    final picked = await pickPhotos(context);
    if (!mounted || picked.isEmpty) return;
    setState(() => _newPhoto = picked.first);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = _user!;
    final isOrg = user.role == UserRole.organization;
    final newName = _name.text.trim();

    setState(() => _saving = true);
    try {
      final images = ref.read(imageRepositoryProvider);
      String? photoUrl;
      if (_newPhoto != null) {
        photoUrl = await images.uploadProfilePhoto(
          user.uid,
          _newPhoto!.bytes,
          _newPhoto!.name,
        );
      }

      await ref.read(userRepositoryProvider).updateProfile(
            user.uid,
            name: newName,
            phone: _phone.text.trim(),
            bio: _bio.text.trim(),
            address: isOrg ? _address.text.trim() : null,
            openingHours: isOrg ? _hours.text.trim() : null,
            photoUrl: photoUrl,
            updateAnimalNames: isOrg && newName != user.name,
          );

      // Fotografia antiga: apaga-a do Storage (sem bloquear o resto)
      if (photoUrl != null && user.photoUrl != null) {
        unawaited(images.deleteByUrl(user.photoUrl!));
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil guardado.')),
      );
      if (context.canPop()) context.pop();
    } on FirebaseException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível guardar o perfil. Verifica a ligação e se as '
            'regras do Firestore e do Storage estão atualizadas.',
          ),
        ),
      );
    } on ImageUploadException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      final async = ref.watch(appUserProvider);
      return async.when(
        loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
        error: (_, _) => Scaffold(
          appBar: AppBar(),
          body: ErrorView(onRetry: () => ref.invalidate(appUserProvider)),
        ),
        data: (user) {
          if (user == null) {
            return Scaffold(appBar: AppBar(), body: const LoadingView());
          }
          _fill(user);
          return _buildForm(context, user);
        },
      );
    }
    return _buildForm(context, _user!);
  }

  Widget _buildForm(BuildContext context, AppUser user) {
    final isOrg = user.role == UserRole.organization;
    final ImageProvider? avatar = _newPhoto != null
        ? MemoryImage(_newPhoto!.bytes)
        : (user.photoUrl != null ? NetworkImage(user.photoUrl!) : null);

    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 48,
                            backgroundImage: avatar,
                            child: avatar == null
                                ? Icon(
                                    isOrg ? Icons.home_work_outlined : Icons.person,
                                    size: 48,
                                  )
                                : null,
                          ),
                          TextButton.icon(
                            onPressed: _saving ? null : _changePhoto,
                            icon: const Icon(Icons.photo_camera_outlined),
                            label: const Text('Alterar fotografia'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: isOrg ? 'Nome da organização' : 'Nome',
                        border: const OutlineInputBorder(),
                      ),
                      validator: Validators.name,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Telefone (opcional)',
                        border: OutlineInputBorder(),
                      ),
                      validator: Validators.phoneOptional,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _bio,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: 500,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText:
                            isOrg ? 'Descrição da organização' : 'Sobre mim',
                        alignLabelWithHint: true,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    if (isOrg) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _address,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Local de recolha (morada)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _hours,
                        decoration: const InputDecoration(
                          labelText: 'Horário de atendimento',
                          helperText: 'Ex.: Seg–Sex, 9h–18h',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Guardar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
