class AppConfig {
  /// Change the name in one place once it is decided.
  static const String appName = 'StayApp';

  /// Android emulator reaches your laptop at 10.0.2.2.
  /// A real phone needs your laptop's WiFi IP, e.g. http://192.168.1.5:8080
  /// Override without editing code:
  ///   flutter run --dart-define=API_BASE_URL=http://192.168.1.5:8080
  /// Photos come back as relative paths like /media/3/abc.jpg
  static String mediaUrl(String path) =>
      path.startsWith('http') ? path : '$baseUrl$path';

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );
}
