import 'package:borascan/services/security_service.dart';
import 'package:flutter/material.dart';

/// Applies FLAG_SECURE on sensitive screens when the user has enabled it.
class SecureScreenWrapper extends StatefulWidget {
  const SecureScreenWrapper({
    required this.child,
    super.key,
  });

  final Widget child;

  @override
  State<SecureScreenWrapper> createState() => _SecureScreenWrapperState();
}

class _SecureScreenWrapperState extends State<SecureScreenWrapper> {
  final SecurityService _security = SecurityService.instance;

  @override
  void initState() {
    super.initState();
    _security.enableScreenshotProtection();
  }

  @override
  void dispose() {
    _security.disableScreenshotProtection();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
