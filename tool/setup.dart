import 'dart:io';

/// À lancer après `flutter create` : permission INTERNET et Android 11 minimum.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml');
  var xml = manifest.readAsStringSync();
  if (!xml.contains('android.permission.INTERNET')) {
    xml = xml.replaceFirst('<application', '<uses-permission android:name="android.permission.INTERNET"/>\n    <application');
    manifest.writeAsStringSync(xml);
  }
  for (final name in ['android/app/build.gradle.kts', 'android/app/build.gradle']) {
    final file = File(name);
    if (!file.existsSync()) continue;
    final text = file.readAsStringSync().replaceAll('flutter.minSdkVersion', '30');
    file.writeAsStringSync(text);
    stdout.writeln(text.contains(RegExp(r'minSdk\w*\s*=?\s*30')) ? 'OK : minSdk 30' : 'Règle minSdk = 30 à la main dans $name');
  }
}
