import 'dart:core';

import '../../domain/entities/connection_profile.dart';

class ProfileInputValidator {
  const ProfileInputValidator();

  static final _domainPattern = RegExp(
    r'^(?=.{1,255}$)(?!-)[a-zA-Z0-9-]{1,63}(?<!-)(\.(?!-)[a-zA-Z0-9-]{1,63}(?<!-))*$',
  );
  static final _posixPathPattern = RegExp(r'^\/([^\/\0]+\/?)*$');

  String? validateAlias(String value) {
    if (value.trim().isEmpty) {
      return 'alias_required';
    }
    return null;
  }

  String? validateHost(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return 'server_required';
    }
    if (RegExp(r'^[0-9.]+$').hasMatch(trimmed) && !_isIpv4(trimmed)) {
      return 'invalid_server';
    }
    if (_isIpv4(trimmed) ||
        _isIpv6(trimmed) ||
        _domainPattern.hasMatch(trimmed)) {
      return null;
    }
    return 'invalid_server';
  }

  String? validatePort(String value) {
    final port = int.tryParse(value);
    if (port == null) {
      return 'port_required';
    }
    if (port < 1 || port > 65535) {
      return 'invalid_port';
    }
    return null;
  }

  String? validateUsername(String value) {
    if (value.trim().isEmpty) {
      return 'username_required';
    }
    return null;
  }

  String? validateInitialPath(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (!_posixPathPattern.hasMatch(trimmed)) {
      return 'invalid_path';
    }
    return null;
  }

  String? validateAuthenticationConsistency({
    required AuthenticationKind authKind,
    required String? identityId,
    required bool wantsStoredPassword,
  }) {
    if (authKind == AuthenticationKind.key &&
        (identityId == null || identityId.isEmpty)) {
      return 'identity_required';
    }
    if (authKind != AuthenticationKind.password && wantsStoredPassword) {
      return 'password_auth_required';
    }
    return null;
  }

  bool _isIpv4(String host) {
    final pieces = host.split('.');
    if (pieces.length != 4) {
      return false;
    }
    for (final piece in pieces) {
      final parsed = int.tryParse(piece);
      if (parsed == null || parsed < 0 || parsed > 255) {
        return false;
      }
      if (piece.length > 1 && piece.startsWith('0')) {
        return false;
      }
    }
    return true;
  }

  bool _isIpv6(String host) {
    if (host.isEmpty || host.contains(' ')) {
      return false;
    }
    final uri = Uri.tryParse('http://[$host]');
    return uri != null && uri.host == host;
  }
}
