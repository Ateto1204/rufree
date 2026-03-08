import 'package:flutter_test/flutter_test.dart';
import 'package:urfree/groups/group_invite_link.dart';

void main() {
  test('buildInviteLink returns the canonical https link', () {
    expect(
      buildInviteLink(groupId: 'group-1', inviteCode: 'ABC12345XY'),
      'https://urfree.app/join?groupId=group-1&code=ABC12345XY',
    );
  });

  test('parseInviteLink accepts canonical https links', () {
    final parsed = parseInviteLink(
      'https://urfree.app/join?groupId=group-1&code=ABC12345XY',
    );

    expect(parsed.groupId, 'group-1');
    expect(parsed.inviteCode, 'ABC12345XY');
  });

  test('parseInviteLink accepts urfree deep links', () {
    final parsed = parseInviteLink(
      'urfree://join?groupId=group-1&code=ABC12345XY',
    );

    expect(parsed.groupId, 'group-1');
    expect(parsed.inviteCode, 'ABC12345XY');
  });

  test('parseInviteLink rejects malformed input', () {
    expect(
      () => parseInviteLink('https://urfree.app/join?groupId=group-1'),
      throwsFormatException,
    );
  });
}
