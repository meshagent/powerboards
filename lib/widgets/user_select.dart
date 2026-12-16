import 'package:flutter/material.dart';
import 'package:meshagent/meshagent.dart';
import 'package:meshagent_flutter_shadcn/forms/select_users.dart';
import 'package:powerboards/meshagent/meshagent.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class UserSelect extends StatefulWidget {
  const UserSelect({super.key, required this.projectId, this.focusNode, this.initialUser, this.onChanged});

  final FocusNode? focusNode;
  final String projectId;
  final String? initialUser;
  final void Function(String?)? onChanged;

  @override
  State<UserSelect> createState() => _UserSelectState();
}

class _UserSelectState extends State<UserSelect> {
  late final _client = getMeshagentClient();

  @override
  Widget build(BuildContext context) => SelectSubjects.users(
    client: _client,
    projectId: widget.projectId,
    focusNode: widget.focusNode,
    maxSelected: 1,
    allowNewUserEmail: true,
    initialValue: [if (widget.initialUser case final email?) AccessSubject(type: 'user', email: email)],
    onChanged: (users) => widget.onChanged?.call(users.firstOrNull?.email),
  );
}

class UserSelectFormField extends ShadFormBuilderField<String?> {
  UserSelectFormField({
    super.key,
    super.id,
    super.focusNode,
    required this.projectId,
    super.label,
    super.description,
    super.onChanged,
    super.validator,
  }) : super(
         builder: (state) {
           return UserSelect(projectId: projectId, focusNode: focusNode, initialUser: state.value, onChanged: state.didChange);
         },
       );

  final String projectId;
}

class UserSelectFormFieldState extends ShadFormBuilderFieldState<UserSelectFormField, String?> {}
