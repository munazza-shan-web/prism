import 'package:flutter/services.dart';

const gameName = 'Prism Breaker';
const versionName = '1.0.0';
const publisher = '[Developer or publisher name]';
const supportEmail = 'support@example.com';
const supportConfigured = supportEmail != 'support@example.com';
const platform = MethodChannel('prism_breaker/platform');

Future<bool> platformAction(String method, [Object? arguments]) async {
  try {
    return await platform.invokeMethod<bool>(method, arguments) ?? false;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}
