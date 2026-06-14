// ИНСТРУКЦИЯ: Этот файл генерируется автоматически командой:
//   dart pub global activate flutterfire_cli
//   flutterfire configure --project=ВАШ_ПРОЕКТ_ID
//
// Или заполни вручную из Firebase Console → Настройки проекта → Общие → Ваши приложения

import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => android;

  static const FirebaseOptions android = FirebaseOptions(
    apiKey:            'ВАШ_API_KEY',
    appId:             'ВАШ_APP_ID',
    messagingSenderId: 'ВАШ_SENDER_ID',
    projectId:         'ВАШ_PROJECT_ID',
    databaseURL:       'https://ВАШ_PROJECT_ID-default-rtdb.firebaseio.com',
    storageBucket:     'ВАШ_PROJECT_ID.appspot.com',
  );
}
