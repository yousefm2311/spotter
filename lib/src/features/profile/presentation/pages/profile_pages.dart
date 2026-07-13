import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:spotter/src/core/routing/identity_route_middleware.dart';
import 'package:spotter/src/core/network/network_status_controller.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/features/profile/domain/entities/profile_entities.dart';
import 'package:spotter/src/features/profile/presentation/controllers/profile_controllers.dart';

final class ProfilePage extends GetView<ProfileController> {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('profile.title'.tr)),
      body: Obx(() {
        if (controller.state.value == ProfileLoadState.loading) {
          return const _ProfileSkeleton();
        }
        if (controller.state.value == ProfileLoadState.error) {
          return _FullError(
            message: (controller.errorKey.value ?? 'profile.errors.load').tr,
            onRetry: controller.load,
          );
        }
        final profile = controller.profile.value;
        if (profile == null) {
          return _FullError(
            message: 'profile.errors.load'.tr,
            onRetry: controller.load,
          );
        }
        return RefreshIndicator(
          onRefresh: controller.refreshProfile,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const _OfflineBanner(),
              if (controller.state.value == ProfileLoadState.partial)
                _InlineError(
                  message:
                      (controller.errorKey.value ?? 'profile.errors.load').tr,
                ),
              if (controller.freshness.value != ProfileDataFreshness.fresh)
                _InlineError(
                  message: _freshnessKey(controller.freshness.value).tr,
                ),
              _ProfileHeader(profile: profile),
              const SizedBox(height: 20),
              _Section(
                title: 'profile.sections.account'.tr,
                children: [
                  _InfoRow(label: 'auth.email'.tr, value: profile.email),
                  _InfoRow(
                    label: 'profile.accountStatus'.tr,
                    value: _accountStatusKey(profile.accountStatus).tr,
                  ),
                  _InfoRow(
                    label: 'profile.executionEligibility'.tr,
                    value: _eligibilityKey(
                      profile.executionEligibilityStatus,
                    ).tr,
                  ),
                  _NavTile(
                    title: _identityActionKey(
                      profile.executionEligibilityStatus,
                    ).tr,
                    icon: Icons.verified_user_outlined,
                    route: IdentityRouteMiddleware.routeForEligibility(
                      profile.executionEligibilityStatus,
                    ),
                  ),
                  _InfoRow(
                    label: 'profile.completion.required'.tr,
                    value:
                        ProfileCompletion.fromProfile(
                          profile: profile,
                          hasSavedPlaces: false,
                          emailVerified: true,
                        ).requiredComplete
                        ? 'profile.completion.ready'.tr
                        : 'profile.completion.needsName'.tr,
                  ),
                ],
              ),
              _Section(
                title: 'profile.sections.manage'.tr,
                children: [
                  _NavTile(
                    title: 'profile.edit.title'.tr,
                    icon: Icons.edit_outlined,
                    route: AppRoutes.editProfile,
                  ),
                  _NavTile(
                    title: 'savedPlaces.title'.tr,
                    icon: Icons.place_outlined,
                    route: AppRoutes.savedPlaces,
                  ),
                  _NavTile(
                    title: 'devices.title'.tr,
                    icon: Icons.devices_outlined,
                    route: AppRoutes.devices,
                  ),
                  _NavTile(
                    title: 'security.title'.tr,
                    icon: Icons.lock_outline,
                    route: AppRoutes.security,
                  ),
                ],
              ),
              if (profile.deletionState.isPending)
                _InlineError(message: 'accountDeletion.pending'.tr),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: controller.signOut,
                icon: const Icon(Icons.logout),
                label: Text('auth.logout'.tr),
              ),
            ],
          ),
        );
      }),
    );
  }
}

final class EditProfilePage extends GetView<EditProfileController> {
  const EditProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !controller.isDirty.value,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || !controller.isDirty.value) {
          return;
        }
        final leave = await _confirmDiscard(context);
        if (leave && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text('profile.edit.title'.tr)),
        body: Obx(() {
          if (controller.state.value == ProfileLoadState.loading) {
            return const _ProfileSkeleton();
          }
          if (controller.state.value == ProfileLoadState.error) {
            return _FullError(
              message: (controller.errorKey.value ?? 'profile.errors.load').tr,
              onRetry: controller.load,
            );
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _AvatarEditor(controller: controller),
              const SizedBox(height: 20),
              _ReactiveTextField(
                label: 'auth.fullName'.tr,
                value: controller.fullName.value,
                onChanged: (value) {
                  controller.fullName.value = value;
                  controller.markDirty();
                },
              ),
              const SizedBox(height: 12),
              _ReactiveTextField(
                label: 'profile.edit.bio'.tr,
                value: controller.bio.value,
                maxLines: 4,
                onChanged: (value) {
                  controller.bio.value = value;
                  controller.markDirty();
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: controller.localeCode.value,
                decoration: InputDecoration(labelText: 'profile.language'.tr),
                items: [
                  DropdownMenuItem(value: 'en', child: Text('English')),
                  DropdownMenuItem(value: 'ar', child: Text('العربية')),
                ],
                onChanged: (value) {
                  controller.localeCode.value = value ?? 'en';
                  controller.markDirty();
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ThemeMode>(
                initialValue: controller.themeMode.value,
                decoration: InputDecoration(labelText: 'profile.theme'.tr),
                items: [
                  DropdownMenuItem(
                    value: ThemeMode.system,
                    child: Text('profile.theme.system'.tr),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.light,
                    child: Text('profile.theme.light'.tr),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.dark,
                    child: Text('profile.theme.dark'.tr),
                  ),
                ],
                onChanged: (value) {
                  controller.themeMode.value = value ?? ThemeMode.system;
                  controller.markDirty();
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<PreferredContactChannel>(
                initialValue: controller.preferredContact.value,
                decoration: InputDecoration(
                  labelText: 'profile.contactPreference'.tr,
                ),
                items: PreferredContactChannel.values
                    .where((value) => value != PreferredContactChannel.unknown)
                    .map(
                      (value) => DropdownMenuItem(
                        value: value,
                        child: Text(_contactKey(value).tr),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  controller.preferredContact.value =
                      value ?? PreferredContactChannel.email;
                  controller.markDirty();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('profile.productUpdates'.tr),
                value: controller.productUpdates.value,
                onChanged: (value) {
                  controller.productUpdates.value = value;
                  controller.markDirty();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('profile.marketing'.tr),
                value: controller.marketing.value,
                onChanged: (value) {
                  controller.marketing.value = value;
                  controller.markDirty();
                },
              ),
              if (controller.errorKey.value != null)
                _InlineError(message: controller.errorKey.value!.tr),
              FilledButton(
                key: const Key('profile-save'),
                onPressed: controller.state.value == ProfileLoadState.saving
                    ? null
                    : controller.save,
                child: Text('profile.edit.save'.tr),
              ),
            ],
          );
        }),
      ),
    );
  }
}

final class SavedPlacesPage extends GetView<SavedPlacesController> {
  const SavedPlacesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('savedPlaces.title'.tr)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('saved-place-add'),
        onPressed: () => Get.toNamed(AppRoutes.newSavedPlace),
        icon: const Icon(Icons.add),
        label: Text('savedPlaces.add'.tr),
      ),
      body: Obx(() {
        if (controller.state.value == ProfileLoadState.loading) {
          return const _ProfileSkeleton();
        }
        if (controller.state.value == ProfileLoadState.error) {
          return _FullError(
            message:
                (controller.errorKey.value ?? 'savedPlaces.errors.load').tr,
            onRetry: controller.load,
          );
        }
        if (controller.places.isEmpty) {
          return _EmptyState(
            icon: Icons.place_outlined,
            title: 'savedPlaces.empty'.tr,
          );
        }
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: controller.places.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final place = controller.places[index];
              return ListTile(
                title: Text(place.label),
                subtitle: Text(
                  '${place.addressLine}, ${place.city}, ${place.governorate}',
                ),
                leading: Icon(
                  place.isDefault ? Icons.star : Icons.place_outlined,
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'default') {
                      controller.setDefault(place.id);
                    } else if (value == 'delete') {
                      controller.delete(place.id);
                    } else {
                      Get.toNamed(
                        AppRoutes.editSavedPlace.replaceFirst(':id', place.id),
                      );
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text('savedPlaces.edit'.tr),
                    ),
                    PopupMenuItem(
                      value: 'default',
                      child: Text('savedPlaces.setDefault'.tr),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('savedPlaces.delete'.tr),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      }),
    );
  }
}

final class SavedPlaceFormPage extends GetView<SavedPlacesController> {
  const SavedPlaceFormPage({super.key});

  @override
  Widget build(BuildContext context) {
    final id = Get.parameters['id'];
    final existing = controller.byId(id);
    if (id != null && existing == null) {
      return Scaffold(
        appBar: AppBar(title: Text('savedPlaces.edit'.tr)),
        body: _FullError(
          message: 'savedPlaces.notFound'.tr,
          onRetry: () => Get.offNamed(AppRoutes.savedPlaces),
        ),
      );
    }
    return _SavedPlaceForm(existing: existing);
  }
}

final class DevicesPage extends GetView<DevicesController> {
  const DevicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('devices.title'.tr)),
      body: Obx(() {
        if (controller.state.value == ProfileLoadState.loading) {
          return const _ProfileSkeleton();
        }
        if (controller.state.value == ProfileLoadState.error) {
          return _FullError(
            message: (controller.errorKey.value ?? 'devices.errors.load').tr,
            onRetry: controller.load,
          );
        }
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _InlineInfo(message: 'devices.sessionGuarantee'.tr),
              const SizedBox(height: 12),
              for (final device in controller.devices)
                ListTile(
                  leading: Icon(
                    device.isCurrent ? Icons.phone_android : Icons.devices,
                  ),
                  title: Text(device.deviceLabel),
                  subtitle: Text(
                    '${device.platform} ${device.osVersion}\n'
                    '${'devices.lastSeen'.tr}: ${device.lastSeenAt}',
                  ),
                  isThreeLine: true,
                  trailing: device.isCurrent || device.isRevoked
                      ? Text(
                          device.isCurrent
                              ? 'devices.current'.tr
                              : 'devices.revoked'.tr,
                        )
                      : TextButton(
                          onPressed: () => controller.revoke(device.id),
                          child: Text('devices.revoke'.tr),
                        ),
                ),
              FilledButton.tonalIcon(
                onPressed: controller.revokeOthers,
                icon: const Icon(Icons.logout),
                label: Text('devices.signOutOthers'.tr),
              ),
            ],
          ),
        );
      }),
    );
  }
}

final class SecurityPage extends GetView<SecurityController> {
  const SecurityPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('security.title'.tr)),
      body: Obx(() {
        if (controller.state.value == ProfileLoadState.loading) {
          return const _ProfileSkeleton();
        }
        final profile = controller.profile.value;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (profile != null)
              _InfoRow(label: 'auth.email'.tr, value: profile.email),
            _NavTile(
              title: 'changePassword.title'.tr,
              icon: Icons.password,
              route: AppRoutes.changePassword,
            ),
            _NavTile(
              title: 'devices.title'.tr,
              icon: Icons.devices_outlined,
              route: AppRoutes.devices,
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text('devices.signOutOthers'.tr),
              onTap: controller.signOutOtherDevices,
            ),
            _NavTile(
              title: 'accountDeletion.title'.tr,
              icon: Icons.delete_outline,
              route: AppRoutes.deleteAccount,
            ),
            _InlineInfo(message: 'security.guidance'.tr),
          ],
        );
      }),
    );
  }
}

final class ChangePasswordPage extends GetView<ChangePasswordController> {
  const ChangePasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    return Scaffold(
      appBar: AppBar(title: Text('changePassword.title'.tr)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: current,
            obscureText: true,
            decoration: InputDecoration(labelText: 'changePassword.current'.tr),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: next,
            obscureText: true,
            decoration: InputDecoration(labelText: 'changePassword.new'.tr),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: confirm,
            obscureText: true,
            decoration: InputDecoration(labelText: 'auth.confirmPassword'.tr),
          ),
          const SizedBox(height: 16),
          Obx(() {
            return FilledButton(
              onPressed: controller.state.value == ProfileLoadState.saving
                  ? null
                  : () => controller.submit(
                      currentPassword: current.text,
                      newPassword: next.text,
                      confirmPassword: confirm.text,
                    ),
              child: Text('changePassword.submit'.tr),
            );
          }),
          Obx(
            () => controller.errorKey.value == null
                ? const SizedBox.shrink()
                : _InlineError(message: controller.errorKey.value!.tr),
          ),
          Obx(
            () => controller.successKey.value == null
                ? const SizedBox.shrink()
                : _InlineInfo(message: controller.successKey.value!.tr),
          ),
        ],
      ),
    );
  }
}

final class AccountDeletionPage extends GetView<AccountDeletionController> {
  const AccountDeletionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final password = TextEditingController();
    return Scaffold(
      appBar: AppBar(title: Text('accountDeletion.title'.tr)),
      body: Obx(() {
        if (controller.state.value == ProfileLoadState.loading) {
          return const _ProfileSkeleton();
        }
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _InlineError(message: 'accountDeletion.warning'.tr),
            const SizedBox(height: 12),
            _InfoRow(
              label: 'accountDeletion.status'.tr,
              value: _deletionKey(controller.deletionState.value.status).tr,
            ),
            if (!controller.deletionState.value.isPending) ...[
              TextField(
                controller: password,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'accountDeletion.password'.tr,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('account-deletion-request'),
                onPressed: () => controller.request(password.text),
                child: Text('accountDeletion.request'.tr),
              ),
            ],
            if (controller.deletionState.value.canCancel)
              TextButton(
                onPressed: controller.cancel,
                child: Text('accountDeletion.cancel'.tr),
              ),
            if (controller.errorKey.value != null)
              _InlineError(message: controller.errorKey.value!.tr),
          ],
        );
      }),
    );
  }
}

final class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});
  final UnifiedProfile profile;

  @override
  Widget build(BuildContext context) {
    final initials = profile.fullName.trim().isEmpty
        ? 'S'
        : profile.fullName.trim().characters.first.toUpperCase();
    return Row(
      children: [
        Semantics(
          label: 'avatar.label'.tr,
          child: CircleAvatar(
            radius: 36,
            backgroundImage: profile.avatarUrl == null
                ? null
                : NetworkImage(profile.avatarUrl!),
            child: profile.avatarUrl == null
                ? Text(initials, style: Theme.of(context).textTheme.titleLarge)
                : null,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.fullName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                profile.email,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

final class _AvatarEditor extends StatelessWidget {
  const _AvatarEditor({required this.controller});
  final EditProfileController controller;

  @override
  Widget build(BuildContext context) {
    final profile = controller.profile.value;
    return Column(
      children: [
        if (profile != null) _ProfileHeader(profile: profile),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => controller.pickAvatar(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text('avatar.chooseGallery'.tr),
            ),
            OutlinedButton.icon(
              onPressed: () => controller.pickAvatar(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text('avatar.chooseCamera'.tr),
            ),
            TextButton(
              onPressed: controller.removeAvatar,
              child: Text('avatar.remove'.tr),
            ),
          ],
        ),
      ],
    );
  }
}

final class _SavedPlaceForm extends StatefulWidget {
  const _SavedPlaceForm({this.existing});
  final SavedPlace? existing;

  @override
  State<_SavedPlaceForm> createState() => _SavedPlaceFormState();
}

final class _SavedPlaceFormState extends State<_SavedPlaceForm> {
  late final TextEditingController label;
  late final TextEditingController address;
  late final TextEditingController city;
  late final TextEditingController governorate;
  late final TextEditingController notes;
  bool isDefault = false;

  @override
  void initState() {
    super.initState();
    final place = widget.existing;
    label = TextEditingController(text: place?.label);
    address = TextEditingController(text: place?.addressLine);
    city = TextEditingController(text: place?.city);
    governorate = TextEditingController(text: place?.governorate);
    notes = TextEditingController(text: place?.notes);
    isDefault = place?.isDefault ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SavedPlacesController>();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null
              ? 'savedPlaces.add'.tr
              : 'savedPlaces.edit'.tr,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: label,
            decoration: InputDecoration(labelText: 'savedPlaces.label'.tr),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: address,
            decoration: InputDecoration(labelText: 'savedPlaces.address'.tr),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: city,
            decoration: InputDecoration(labelText: 'savedPlaces.city'.tr),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: governorate,
            decoration: InputDecoration(
              labelText: 'savedPlaces.governorate'.tr,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: notes,
            decoration: InputDecoration(labelText: 'savedPlaces.notes'.tr),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('savedPlaces.default'.tr),
            value: isDefault,
            onChanged: (value) => setState(() => isDefault = value),
          ),
          Obx(
            () => controller.errorKey.value == null
                ? const SizedBox.shrink()
                : _InlineError(message: controller.errorKey.value!.tr),
          ),
          FilledButton(
            key: const Key('saved-place-save'),
            onPressed: () async {
              await controller.save(
                id: widget.existing?.id,
                input: SavedPlaceInput(
                  label: label.text,
                  addressLine: address.text,
                  city: city.text,
                  governorate: governorate.text,
                  notes: notes.text,
                  isDefault: isDefault,
                ),
              );
              if (context.mounted && controller.errorKey.value == null) {
                Get.offNamed(AppRoutes.savedPlaces);
              }
            },
            child: Text('profile.edit.save'.tr),
          ),
        ],
      ),
    );
  }
}

final class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).dividerColor),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

final class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(title: Text(label), subtitle: Text(value), dense: true);
  }
}

final class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.title,
    required this.icon,
    required this.route,
  });
  final String title;
  final IconData icon;
  final String route;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Get.toNamed(route),
    );
  }
}

final class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: List.generate(
        6,
        (index) => Container(
          height: index == 0 ? 88 : 56,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }
}

final class _FullError extends StatelessWidget {
  const _FullError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onRetry,
              child: Text('onboarding.actions.retry'.tr),
            ),
          ],
        ),
      ),
    );
  }
}

final class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

final class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(message, style: TextStyle(color: scheme.error)),
    );
  }
}

final class _InlineInfo extends StatelessWidget {
  const _InlineInfo({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(message),
    );
  }
}

final class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final network = Get.find<NetworkStatusController>();
    return Obx(
      () => network.isOnline.value
          ? const SizedBox.shrink()
          : _InlineInfo(message: 'profile.offlineCached'.tr),
    );
  }
}

final class _ReactiveTextField extends StatelessWidget {
  const _ReactiveTextField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.maxLines = 1,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: value,
      maxLines: maxLines,
      onChanged: onChanged,
      decoration: InputDecoration(labelText: label),
    );
  }
}

Future<bool> _confirmDiscard(BuildContext context) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('profile.edit.discardTitle'.tr),
          content: Text('profile.edit.discardBody'.tr),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('profile.edit.keepEditing'.tr),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text('profile.edit.discard'.tr),
            ),
          ],
        ),
      ) ??
      false;
}

String _accountStatusKey(ProfileAccountStatus value) {
  return 'profile.account.${value.name}';
}

String _eligibilityKey(ExecutionEligibilityStatus value) {
  return 'profile.eligibility.${value.name}';
}

String _identityActionKey(ExecutionEligibilityStatus status) {
  return switch (status) {
    ExecutionEligibilityStatus.notStarted => 'identity.profile.verifyAction',
    ExecutionEligibilityStatus.incomplete => 'identity.profile.continueAction',
    ExecutionEligibilityStatus.pendingReview => 'identity.profile.statusAction',
    ExecutionEligibilityStatus.verified => 'identity.profile.verifiedAction',
    ExecutionEligibilityStatus.requiresUpdate =>
      'identity.profile.updateAction',
    ExecutionEligibilityStatus.rejected => 'identity.profile.reasonAction',
    ExecutionEligibilityStatus.expired => 'identity.profile.reverifyAction',
    ExecutionEligibilityStatus.temporarilyRestricted ||
    ExecutionEligibilityStatus.unknown => 'identity.profile.statusAction',
  };
}

String _freshnessKey(ProfileDataFreshness value) {
  return 'profile.freshness.${value.name}';
}

String _contactKey(PreferredContactChannel value) {
  return 'profile.contact.${value.name}';
}

String _deletionKey(AccountDeletionStatus value) {
  return 'accountDeletion.status.${value.name}';
}
