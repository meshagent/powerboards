import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meshagent/meshagent.dart';
import 'package:meshagent_flutter_shadcn/forms/select_users.dart';
import 'package:powerboards/nav/update_room_perms_dialog.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const alice = {'id': 'alice', 'first_name': 'Alice', 'last_name': 'Nguyen', 'email': 'team@example.test'};
const owner = {'id': 'existing', 'first_name': 'Existing', 'last_name': 'Owner', 'email': 'owner@example.test'};
const room = {'type': 'room', 'id': 'room-1'};

class _Directory {
  _Directory({this.admin = false});
  final bool admin;
  final lookups = <Uri>[];
  final invitations = <String>[];
  final grants = <Map<String, dynamic>>[];
  int roleChecks = 0;
  bool saved = false;

  Future<http.Response> handle(http.Request request) async {
    http.Response json(Object data) => http.Response(jsonEncode(data), 200);
    switch (request.url.pathSegments.last) {
      case 'access:test':
        roleChecks++;
        expectSync(jsonDecode(request.body)['relation'], 'admin');
        return json({'allowed': admin});
      case 'users':
        lookups.add(request.url);
        expectSync(request.url.queryParameters['include_roles'], 'false');
        final email = request.url.queryParameters['email'];
        return json({
          'users': [
            for (final user in [alice, owner])
              if (email == null || user['email'] == email) {'user': user},
          ],
        });
      case 'policy':
        return json({
          'resource': room,
          'access_grants': [
            {
              'resource': room,
              'subject': {'type': 'user', ...owner},
              'direct_roles': ['admin'],
            },
          ],
        });
      case 'invitations':
        invitations.add(jsonDecode(request.body)['email'] as String);
        return json({'ok': true});
      case 'policy:grant':
        grants.add(jsonDecode(request.body) as Map<String, dynamic>);
        return json({'ok': true});
      default:
        throw StateError('Unexpected request ${request.url}');
    }
  }

  Future<void> open(WidgetTester tester, {bool mobile = false}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = mobile ? const Size(390, 844) : const Size(1180, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = Meshagent(baseUrl: 'https://example.test', token: 'test', client: MockClient(handle));
    await tester.pumpWidget(
      ShadApp(
        home: Scaffold(
          resizeToAvoidBottomInset: false,
          body: Center(
            child: AddUserDialog(
              projectId: 'project-1',
              room: const Room(id: 'room-1', name: 'Room', metadata: {}, annotations: {}),
              title: 'Invite user',
              description: 'Find people.',
              client: client,
              onSaved: () => saved = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SelectSubjects), findsOneWidget);
    expect(roleChecks, 1);
  }
}

void main() {
  final input = find.byType(EditableText);
  for (final mobile in [true, false]) {
    testWidgets('room invitation searches by name and grants by user id on ${mobile ? 'mobile' : 'desktop'}', (tester) async {
      final directory = _Directory();
      await directory.open(tester, mobile: mobile);
      if (mobile) {
        tester.view.viewInsets = const FakeViewPadding(bottom: 325);
        addTearDown(tester.view.resetViewInsets);
      }
      await tester.enterText(input, 'ngu');
      await tester.pumpAndSettle();
      final result = find.text('Alice Nguyen');
      expect(result, findsOneWidget);
      if (mobile) expect(tester.getBottomLeft(result).dy, lessThan(844 - 325));
      await tester.tap(result);
      await tester.pumpAndSettle();
      if (mobile) {
        expect(tester.widget<EditableText>(input).focusNode.hasFocus, isFalse);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(directory.saved, isTrue);
      expect(directory.lookups, hasLength(1));
      expect(directory.grants.single['subject']['id'], 'alice');
      expect(directory.grants.single['roles'], ['operator', 'list']);
      expect(directory.invitations, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a non-admin cannot invite an unknown address', (tester) async {
    final directory = _Directory();
    await directory.open(tester);
    await tester.enterText(input, 'new@example.test');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(directory.invitations, isEmpty);
    expect(directory.grants, isEmpty);
    expect(directory.saved, isFalse);
    expect(find.textContaining('Only project admins'), findsOneWidget);
  });

  testWidgets('admin bulk paste skips existing room roles and invites only nonmembers', (tester) async {
    final directory = _Directory(admin: true);
    await directory.open(tester);
    await tester.enterText(input, 'owner@example.test, team@example.test, new@example.test');
    await tester.pumpAndSettle();
    expect(find.textContaining('will also invite'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(directory.saved, isTrue);
    expect(directory.invitations, ['new@example.test']);
    expect(directory.grants.map((g) => g['subject']['email']), ['team@example.test', 'new@example.test']);
    expect(tester.takeException(), isNull);
  });
}
