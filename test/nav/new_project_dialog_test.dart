import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meshagent/meshagent.dart';
import 'package:powerboards/nav/new_project_dialog.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

void main() {
  testWidgets('a used offer keeps the project form open for correction', (tester) async {
    final submissions = <String?>[];
    Map<String, dynamic>? createdProject;
    await tester.pumpWidget(
      ShadApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ShadButton(
              child: const Text('New'),
              onPressed: () async {
                createdProject = await showNewProjectDialog(
                  context,
                  createProject: (name, {offerCode}) async {
                    expect(name, 'Example');
                    submissions.add(offerCode);
                    if (offerCode == 'USED') {
                      throw MeshagentException('HTTP 409', errorMessage: 'This offer code has already been used.');
                    }
                    return {'id': 'new-project'};
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('New'));
    await tester.pumpAndSettle();
    final fields = find.byType(EditableText);
    await tester.enterText(fields.at(0), 'Example');
    await tester.enterText(fields.at(1), 'USED');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('This offer code has already been used.'), findsOneWidget);
    expect(createdProject, isNull);

    await tester.enterText(fields.at(1), 'AVAILABLE');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(submissions, ['USED', 'AVAILABLE']);
    expect(createdProject, {'id': 'new-project'});
    expect(find.byType(NewProjectDialog), findsNothing);
  });
}
