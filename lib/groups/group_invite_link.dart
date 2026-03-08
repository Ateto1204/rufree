class ParsedInvite {
  const ParsedInvite({required this.groupId, required this.inviteCode});

  final String groupId;
  final String inviteCode;
}

String buildInviteLink({
  required String groupId,
  required String inviteCode,
}) {
  return Uri(
    scheme: 'https',
    host: 'urfree.app',
    path: '/join',
    queryParameters: <String, String>{
      'groupId': groupId,
      'code': inviteCode,
    },
  ).toString();
}

ParsedInvite parseInviteLink(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Invalid invitation link');
  }

  final uri = Uri.tryParse(trimmed);
  if (uri == null) {
    throw const FormatException('Invalid invitation link');
  }

  final isHttpsInvite =
      uri.scheme == 'https' && uri.host == 'urfree.app' && uri.path == '/join';
  final isDeepLink = uri.scheme == 'urfree' && uri.host == 'join';

  if (!isHttpsInvite && !isDeepLink) {
    throw const FormatException('Invalid invitation link');
  }

  final groupId = uri.queryParameters['groupId']?.trim() ?? '';
  final inviteCode = uri.queryParameters['code']?.trim() ?? '';
  if (groupId.isEmpty || inviteCode.isEmpty) {
    throw const FormatException('Invalid invitation link');
  }

  return ParsedInvite(groupId: groupId, inviteCode: inviteCode);
}
