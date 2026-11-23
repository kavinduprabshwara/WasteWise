import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class GoogleMapsLauncher {
  const GoogleMapsLauncher();
  static const channel = MethodChannel('lk.wastewise/navigation');

  Future<bool> hasNativeMaps() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return await channel.invokeMethod<bool>('hasGoogleMaps') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> openNative(Uri uri) async {
    try {
      return await channel.invokeMethod<bool>(
            'openGoogleMaps',
            uri.toString(),
          ) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> openBrowser(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  Future<bool> open(Uri uri) async {
    if (await hasNativeMaps() && await openNative(uri)) return true;
    return openBrowser(uri);
  }
}
