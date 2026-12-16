import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:powerboards/ui/powerboards_adaptive_input.dart' show powerboardsFieldLabelTextStyle;
import 'package:powerboards/ui/powerboards_shad_dialog.dart';

import 'package:meshagent/meshagent.dart';

import 'package:powerboards/meshagent/grant.dart';
import 'package:powerboards/meshagent/user_builder.dart';
import 'package:powerboards/meshagent/meshagent.dart';
import 'package:powerboards/ui/adaptive_shad_context_menu.dart';
import 'package:powerboards/ui/avatar_menu_button.dart';
import 'package:powerboards/theme/theme.dart';
import 'package:meshagent_flutter_shadcn/forms/select_users.dart';

enum _View { permissions, addUser }

enum _LoadingState { loading, loaded }

bool _usesMobileDialogLayout(BuildContext context) => powerboardsUsesNativeMobileDialogLayout(context);

double _desktopTaskDialogHeight(BoxConstraints constraints) {
  final maxHeight = constraints.maxHeight;
  if (!maxHeight.isFinite) {
    return 600.0;
  }

  return (maxHeight - 100.0).clamp(0.0, 600.0).toDouble();
}

double _desktopTaskDialogWidth(BoxConstraints constraints) {
  final maxWidth = constraints.maxWidth;
  if (!maxWidth.isFinite) {
    return 512.0;
  }

  return (maxWidth - 100.0).clamp(360.0, 512.0).toDouble();
}

BoxConstraints? _desktopTaskDialogConstraints(BuildContext context, BoxConstraints constraints) {
  if (_usesMobileDialogLayout(context)) {
    return null;
  }

  final width = _desktopTaskDialogWidth(constraints);
  final height = _desktopTaskDialogHeight(constraints);
  return BoxConstraints(minWidth: width, maxWidth: width, minHeight: height, maxHeight: height);
}

class _UserSettingsMenuButton extends StatefulWidget {
  const _UserSettingsMenuButton({
    required this.role,
    required this.onSetSiteUser,
    required this.onSetOwner,
    required this.onSetNonOwner,
    required this.onRemove,
  });

  final GrantRole role;
  final VoidCallback onSetSiteUser;
  final VoidCallback onSetOwner;
  final VoidCallback onSetNonOwner;
  final VoidCallback onRemove;

  @override
  State createState() => _UserSettingsMenuButtonState();
}

class _UserSettingsMenuButtonState extends State<_UserSettingsMenuButton> {
  final controller = ShadContextMenuController();

  @override
  void dispose() {
    controller.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = ShadTheme.of(context).colorScheme;
    final items = [
      if (widget.role != GrantRole.siteUser)
        ShadContextMenuItem(
          height: 40.0,
          leading: Icon(LucideIcons.globe, size: 16),
          onPressed: widget.onSetSiteUser,
          child: const Text('Set as Site User'),
        ),
      if (widget.role != GrantRole.nonOwner)
        ShadContextMenuItem(
          height: 40.0,
          leading: Icon(LucideIcons.user, size: 16),
          onPressed: widget.onSetNonOwner,
          child: const Text('Set as Member'),
        ),
      if (widget.role != GrantRole.owner)
        ShadContextMenuItem(
          height: 40.0,
          leading: Icon(LucideIcons.user, size: 16),
          onPressed: widget.onSetOwner,
          child: const Text('Set as Owner'),
        ),
      ShadContextMenuItem(
        height: 40.0,
        leading: Icon(LucideIcons.trash2, size: 16, color: cs.destructive),
        onPressed: widget.onRemove,
        textStyle: TextStyle(color: cs.destructive),
        child: const Text('Remove'),
      ),
    ];

    final triggerButton = ShadButton.ghost(
      onPressed: _usesMobileDialogLayout(context) ? controller.toggle : controller.show,
      padding: EdgeInsets.zero,
      child: const SizedBox(width: 40, height: 30, child: Icon(LucideIcons.settings, size: 16)),
    );

    if (!_usesMobileDialogLayout(context)) {
      return ShadContextMenuRegion(
        controller: controller,
        constraints: const BoxConstraints(minWidth: 220),
        items: items,
        child: triggerButton,
      );
    }

    return AdaptiveShadContextMenu(
      controller: controller,
      constraints: const BoxConstraints(minWidth: 220),
      estimatedMenuWidth: 220,
      estimatedMenuHeight: 128,
      items: items,
      child: triggerButton,
    );
  }
}

class _UserGrantRow extends StatelessWidget {
  const _UserGrantRow({
    required this.grantSummary,
    required this.user,
    required this.canEdit,
    required this.setAsSiteUser,
    required this.setAsOwner,
    required this.setAsNonOwner,
    required this.onRemove,
  });

  final GrantSummary grantSummary;
  final User user;
  final bool canEdit;
  final VoidCallback setAsSiteUser;
  final VoidCallback setAsOwner;
  final VoidCallback setAsNonOwner;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final cs = ShadTheme.of(context).colorScheme;
    final avatarInitials = userAvatarInitialsFromEmail(user.email);
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    return Row(
      crossAxisAlignment: isMobile ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: isMobile ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [
              UserAvatarCircle(initials: avatarInitials, variant: UserAvatarVariant.standard),
              const SizedBox(width: 18),
              Expanded(
                child: isMobile
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.email,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: powerboardsInterTextStyle(color: cs.foreground, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          Text(grantSummary.role.displayName, style: TextStyle(color: cs.foreground)),
                        ],
                      )
                    : Text(
                        user.email,
                        overflow: TextOverflow.ellipsis,
                        style: powerboardsInterTextStyle(color: cs.foreground, fontWeight: FontWeight.w600),
                      ),
              ),
            ],
          ),
        ),
        if (!isMobile) ...[
          const SizedBox(width: 8),
          SizedBox(
            width: 90,
            child: Text(grantSummary.role.displayName, style: TextStyle(color: cs.foreground)),
          ),
        ] else ...[
          const SizedBox(width: 12),
        ],

        if (canEdit)
          _UserSettingsMenuButton(
            role: grantSummary.role,
            onSetSiteUser: setAsSiteUser,
            onSetOwner: setAsOwner,
            onSetNonOwner: setAsNonOwner,
            onRemove: onRemove,
          )
        else
          SizedBox(width: 40, height: 30, child: Icon(LucideIcons.lock, size: 16)),
      ],
    );
  }
}

class _PermissionDialog extends StatefulWidget {
  const _PermissionDialog({
    super.key,
    required this.projectId,
    required this.room,
    required this.title,
    required this.description,
    required this.onAddUser,
  });

  final String projectId;
  final Room room;
  final String title;
  final String description;
  final VoidCallback onAddUser;

  @override
  State createState() => _PermissionDialogState();
}

class _PermissionDialogState extends State<_PermissionDialog> {
  Map<String, GrantSummary> grants = {};
  _LoadingState state = _LoadingState.loading;
  Map<String, User> userMap = {};

  GrantSummary? get myGrant => grants.values.firstWhereOrNull((g) => isMe(g.userId));

  bool get canEdit => myGrant?.role == GrantRole.owner;

  Future<User> _fetchUser(String userId) async {
    final client = getMeshagentClient();
    final profileJson = await client.getUserProfile(userId, projectId: widget.projectId);

    return User.fromJson(profileJson);
  }

  Future<Map<String, User>> _fetchAllUsers(Iterable<GrantSummary> grants) async {
    final um = <String, User>{};

    final futures = grants.map(
      (g) => _fetchUser(g.userId).then((user) {
        um[g.userId] = user;
      }),
    );

    await Future.wait(futures);

    return um;
  }

  Future<void> _loadGrants() async {
    final grantMap = await roomGrantSummaries(projectId: widget.projectId, roomId: widget.room.id);

    if (!mounted) return;

    final um = await _fetchAllUsers(grantMap.values);

    if (!mounted) return;

    setState(() {
      state = _LoadingState.loaded;
      grants = grantMap;
      userMap = um;
    });
  }

  @override
  void initState() {
    super.initState();

    _loadGrants();
  }

  Widget _userRowBuilder(BuildContext context, GrantSummary grant) {
    final user = userMap[grant.userId];

    if (user == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      key: ValueKey(grant.userId),
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: _UserGrantRow(
        grantSummary: grant,
        user: user,
        canEdit: canEdit && !isMe(grant.userId),
        setAsSiteUser: () async {
          final client = getMeshagentClient();
          await client.grantResourcePolicy(
            projectId: widget.projectId,
            resourceType: 'room',
            resourceId: widget.room.id,
            subject: AccessSubject(type: 'user', id: grant.userId),
            roles: [GrantRole.siteUser.resourceRole, 'list'],
          );

          if (!mounted) return;

          setState(() {
            grants[grant.userId] = GrantSummary(userId: grant.userId, role: GrantRole.siteUser);
          });
        },
        setAsOwner: () async {
          final client = getMeshagentClient();
          await client.grantResourcePolicy(
            projectId: widget.projectId,
            resourceType: 'room',
            resourceId: widget.room.id,
            subject: AccessSubject(type: 'user', id: grant.userId),
            roles: [GrantRole.owner.resourceRole, 'list'],
          );

          if (!mounted) return;

          setState(() {
            grants[grant.userId] = GrantSummary(userId: grant.userId, role: GrantRole.owner);
          });
        },
        setAsNonOwner: () async {
          final client = getMeshagentClient();
          await client.grantResourcePolicy(
            projectId: widget.projectId,
            resourceType: 'room',
            resourceId: widget.room.id,
            subject: AccessSubject(type: 'user', id: grant.userId),
            roles: [GrantRole.nonOwner.resourceRole, 'list'],
          );

          if (!mounted) return;

          setState(() {
            grants[grant.userId] = GrantSummary(userId: grant.userId, role: GrantRole.nonOwner);
          });
        },
        onRemove: () async {
          final client = getMeshagentClient();
          await client.revokeResourcePolicy(
            projectId: widget.projectId,
            resourceType: 'room',
            resourceId: widget.room.id,
            subject: AccessSubject(type: 'user', id: grant.userId),
          );

          if (!mounted) return;

          setState(() {
            grants.remove(grant.userId);
          });
        },
      ),
    );
  }

  String _grantToEmail(GrantSummary grant) {
    final user = userMap[grant.userId];
    return user?.email ?? 'Unknown';
  }

  @override
  Widget build(BuildContext context) {
    final sortedGrants = grants.values.where((g) => !isMe(g.userId)).toList()
      ..sort((a, b) => _grantToEmail(a).toLowerCase().compareTo(_grantToEmail(b).toLowerCase()));

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = _usesMobileDialogLayout(context);
        final permissionsList = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [if (myGrant != null) _userRowBuilder(context, myGrant!), ...sortedGrants.map((g) => _userRowBuilder(context, g))],
        );

        return PowerboardsShadDialog.task(
          scrollable: false,
          constraints: _desktopTaskDialogConstraints(context, constraints),
          title: Text(widget.title),
          description: Text(widget.description),
          mobileKeyboardBehavior: PowerboardsDialogMobileKeyboardBehavior.ignore,
          actions: [
            ShadButton.outline(onPressed: () => Navigator.of(context).pop(null), child: const Text('Close')),
            if (canEdit) ShadButton(onPressed: widget.onAddUser, child: const Text('Add user')),
          ],
          child: isMobile
              ? ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                  child: (state == _LoadingState.loading)
                      ? const Center(child: CircularProgressIndicator())
                      : Padding(
                          padding: const EdgeInsets.only(top: powerboardsDialogScrollViewportVerticalInset),
                          child: permissionsList,
                        ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: powerboardsDialogScrollViewportVerticalInset),
                    Expanded(
                      child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                        child: (state == _LoadingState.loading)
                            ? const Center(child: CircularProgressIndicator())
                            : SingleChildScrollView(child: permissionsList),
                      ),
                    ),
                    const SizedBox(height: powerboardsDialogScrollViewportVerticalInset),
                  ],
                ),
        );
      },
    );
  }
}

class AddUserDialog extends StatefulWidget {
  const AddUserDialog({
    super.key,
    required this.projectId,
    required this.room,
    required this.title,
    required this.description,
    this.onBack,
    this.onSaved,
    this.client,
  });

  final Meshagent? client;
  final String projectId;
  final Room room;
  final String title;
  final String description;
  final VoidCallback? onBack;
  final VoidCallback? onSaved;

  @override
  State createState() => _AddUserDialogState();
}

class _AddUserDialogState extends State<AddUserDialog> {
  final _picker = GlobalKey<SelectSubjectsState>();
  final _focusNode = FocusNode();
  late final _client = widget.client ?? getMeshagentClient();
  bool _saving = false;
  bool? _canInvite;
  String? _error;
  GrantRole _role = GrantRole.nonOwner;
  List<AccessSubject> _selected = [];

  @override
  void initState() {
    super.initState();
    _checkInviteAccess();
  }

  @override
  void didUpdateWidget(AddUserDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.projectId != widget.projectId) {
      _canInvite = null;
      _selected = [];
      _checkInviteAccess();
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _checkInviteAccess() async {
    final projectId = widget.projectId;
    try {
      final access = await _client
          .testAccess(
            projectId: projectId,
            subject: const AccessSubject(type: 'user', id: 'me'),
            resource: AccessResource(type: 'project', id: projectId),
            relation: ProjectRole.admin.relation,
          )
          .timeout(const Duration(seconds: 8));
      if (mounted && projectId == widget.projectId) setState(() => _canInvite = access.allowed);
    } on Exception {
      if (!mounted || projectId != widget.projectId) return;
      setState(() => _canInvite = false);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (await _picker.currentState?.commitPending() != true || !mounted) return;
      final selected = _selected;
      if (selected.isEmpty) {
        setState(() => _error = 'Choose at least one user.');
        return;
      }

      final projectId = widget.projectId;
      final roomId = widget.room.id;
      final roles = [_role.resourceRole, 'list'];
      final newUsers = selected.where((user) => user.id.isEmpty);
      if (newUsers.isNotEmpty && _canInvite != true) {
        setState(() => _error = 'Ask a project admin to invite new members.');
        return;
      }

      final existing = summarizeRoomGrants(await _client.getResourcePolicy(projectId: projectId, resourceType: 'room', resourceId: roomId));
      final redirect = MeshagentConfig.current?.appUrl;
      for (final user in newUsers) {
        await _client.inviteProjectMember(projectId: projectId, email: user.email!, inviteRedirectUrl: redirect);
      }

      await Future.wait([
        for (final user in selected)
          if (!existing.containsKey(user.id))
            _client.grantResourcePolicy(
              projectId: projectId,
              resourceType: 'room',
              resourceId: roomId,
              subject: user,
              roles: roles,
              inviteRedirectUrl: redirect,
            ),
      ]);
      if (!mounted) return;
      widget.onSaved?.call();
      widget.onBack?.call();
    } on Exception {
      if (mounted) setState(() => _error = 'Couldn’t add everyone to the room. Check the selection and try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = _usesMobileDialogLayout(context);
    final theme = ShadTheme.of(context);
    final invites = _selected.where((item) => item.id.isEmpty).map((user) => user.email).join(', ');
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text('People', style: powerboardsFieldLabelTextStyle(context)),
        Builder(
          builder: (context) {
            // The mobile sheet lays out a second, offstage copy for measurement.
            final measuring = context.findAncestorWidgetOfExactType<Offstage>()?.offstage ?? false;
            return SelectSubjects.users(
              key: measuring ? null : _picker,
              projectId: widget.projectId,
              client: _client,
              initialValue: _selected,
              allowNewUserEmail: _canInvite == true,
              autofocus: !measuring,
              focusNode: measuring ? null : _focusNode,
              unfocusOnSelection: isMobile,
              onChanged: (users) => setState(() {
                _selected = users;
                _error = null;
              }),
            );
          },
        ),
        if (invites.isNotEmpty)
          ShadAlert(
            icon: const Icon(LucideIcons.triangleAlert),
            description: Text('Adding $invites to this room will also invite them to the project.'),
          )
        else if (_canInvite == false)
          Text('Only project admins can invite new members. You can add existing project members.', style: theme.textTheme.muted)
        else if (isMobile)
          Text(widget.description, style: theme.textTheme.muted),
        ShadSelectFormField<GrantRole>(
          label: const Text('Permission'),
          initialValue: _role,
          selectedOptionBuilder: (context, role) => Text(role.displayName),
          onChanged: (role) {
            if (role != null) setState(() => _role = role);
          },
          options: [for (final role in GrantRole.values) ShadOption<GrantRole>(value: role, child: Text(role.displayName))],
        ),
        if (_error case final error?) ShadAlert.destructive(description: Text(error)),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        return PowerboardsShadDialog.formTask(
          scrollable: false,
          constraints: _desktopTaskDialogConstraints(context, constraints),
          title: Text(widget.title),
          description: isMobile ? null : Text(widget.description),
          actions: [
            if (widget.onBack != null)
              ShadButton.outline(
                onPressed: _saving ? null : widget.onBack,
                leading: isMobile ? null : const Icon(LucideIcons.arrowLeft, size: 16),
                child: const Text('Back'),
              ),
            ShadButton(
              onPressed: !_saving && _canInvite != null ? _save : null,
              leading: _saving ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)) : null,
              child: Text(_saving ? 'Saving…' : 'Save'),
            ),
          ],
          mobilePresentation: isMobile ? PowerboardsDialogMobilePresentation.fullScreen : PowerboardsDialogMobilePresentation.flowSheet,
          mobileFlowBodyBehavior: isMobile
              ? PowerboardsDialogMobileFlowBodyBehavior.formScrollable
              : PowerboardsDialogMobileFlowBodyBehavior.fill,
          child: IgnorePointer(
            ignoring: _saving,
            child: isMobile ? Padding(padding: const EdgeInsets.only(bottom: 12), child: body) : SingleChildScrollView(child: body),
          ),
        );
      },
    );
  }
}

class _UpdateRoomPermsFlow extends StatefulWidget {
  const _UpdateRoomPermsFlow({required this.projectId, required this.room});

  final String projectId;
  final Room room;

  @override
  State<_UpdateRoomPermsFlow> createState() => _UpdateRoomPermsFlowState();
}

class _UpdateRoomPermsFlowState extends State<_UpdateRoomPermsFlow> {
  _View view = _View.permissions;
  int permissionsVersion = 0;

  void _showPermissions() {
    setState(() {
      view = _View.permissions;
    });
  }

  void _showAddUser() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      view = _View.addUser;
    });
  }

  void _refreshPermissions() {
    setState(() {
      permissionsVersion += 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (view) {
      case _View.permissions:
        return _PermissionDialog(
          key: ValueKey('permissions-$permissionsVersion'),
          room: widget.room,
          projectId: widget.projectId,
          title: 'Update room permissions',
          description: 'Adjust who can manage settings and members for this room.',
          onAddUser: _showAddUser,
        );
      case _View.addUser:
        return AddUserDialog(
          projectId: widget.projectId,
          room: widget.room,
          title: 'Invite user',
          description: 'Find project members by name or email.',
          onBack: _showPermissions,
          onSaved: _refreshPermissions,
        );
    }
  }
}

Future<void> showUpdateRoomPermsDialog(BuildContext context, {required String projectId, required Room room}) async {
  if (context.mounted == false) return;

  return showPowerboardsFlowDialog<void>(
    context: context,
    builder: (context) => _UpdateRoomPermsFlow(projectId: projectId, room: room),
  );
}

Future<void> showAddUserToRoomDialog(BuildContext context, {required String projectId, required Room room}) async {
  if (context.mounted == false) return;

  return showPowerboardsFlowDialog<void>(
    context: context,
    builder: (context) {
      return AddUserDialog(
        projectId: projectId,
        room: room,
        title: 'Invite user',
        description: 'Find project members by name or email.',
        onSaved: () {
          Navigator.of(context).pop();
        },
      );
    },
  );
}
