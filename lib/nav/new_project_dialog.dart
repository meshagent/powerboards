import 'package:flutter/material.dart';
import 'package:meshagent/meshagent.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:powerboards/ui/powerboards_adaptive_input.dart';
import 'package:powerboards/ui/powerboards_shad_dialog.dart';

typedef CreateProject = Future<Map<String, dynamic>> Function(String name, {String? offerCode});

class NewProjectDialog extends StatefulWidget {
  const NewProjectDialog({super.key, required this.createProject});

  final CreateProject createProject;

  @override
  State<NewProjectDialog> createState() => _NewProjectDialogState();
}

class _NewProjectDialogState extends State<NewProjectDialog> {
  final _formKey = GlobalKey<ShadFormState>();
  bool _creating = false;
  String? _error;

  Future<void> _create() async {
    if (_creating || !_formKey.currentState!.saveAndValidate()) return;
    final values = _formKey.currentState!.value;
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final project = await widget.createProject((values['name'] as String).trim(), offerCode: values['offer_code'] as String?);
      if (mounted) Navigator.of(context).pop(project);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _creating = false;
        _error = error is MeshagentException ? error.displayMessage : error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final labelStyle = powerboardsFieldLabelTextStyle(context);

    return PopScope(
      canPop: !_creating,
      child: PowerboardsShadDialog.compact(
        title: Text("New Project"),
        description: Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('Each project has its own members and billing')),
        actions: [
          ShadButton.outline(onPressed: _creating ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
          ShadButton(onPressed: _creating ? null : _create, child: Text(_creating ? 'Creating…' : 'Create')),
        ],
        child: ShadForm(
          key: _formKey,
          enabled: !_creating,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                PowerboardsAdaptiveInputFormField(
                  id: 'name',
                  label: Text('Name', style: labelStyle),
                  placeholder: Text('e.g. General'),
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    final value = v.trim();

                    if (value.isEmpty) return 'Please enter a name.';
                    if (value.length < 2) return 'Name must be at least 2 characters.';
                    return null;
                  },
                ),

                PowerboardsAdaptiveInputFormField(
                  id: 'offer_code',
                  label: Text('Offer Code (optional)', style: labelStyle),
                  textInputAction: TextInputAction.done,
                ),
                if (_error != null) ShadAlert.destructive(description: Text(_error!)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<Map<String, dynamic>?> showNewProjectDialog(BuildContext context, {required CreateProject createProject}) {
  return showPowerboardsAlertDialog<Map<String, dynamic>>(
    context: context,
    builder: (context) => NewProjectDialog(createProject: createProject),
  );
}
