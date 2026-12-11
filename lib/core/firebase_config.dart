/// ===== Firebase સેટિંગ્સ =====
/// Firebase Console > Project settings > Your apps > Android app માંથી
/// નીચેની કિંમતો કૉપી કરીને અહીં બદલો. બદલ્યા વગર રાખશો તો એપ
/// ફક્ત Offline (ફોનમાં) ચાલશે, ક્લાઉડ બેકઅપ બંધ રહેશે.
class FirebaseConfig {
  static const apiKey = 'YOUR_API_KEY';
  static const appId = 'YOUR_APP_ID';
  static const messagingSenderId = 'YOUR_SENDER_ID';
  static const projectId = 'YOUR_PROJECT_ID';
  static const storageBucket = 'YOUR_PROJECT_ID.appspot.com';

  static bool get isConfigured =>
      apiKey != 'YOUR_API_KEY' &&
      appId != 'YOUR_APP_ID' &&
      projectId != 'YOUR_PROJECT_ID';
}
