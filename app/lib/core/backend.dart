import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:http/http.dart' as http;

import 'package:lokma/core/env.dart';

/// Not a real key. The Android SDK refuses to call anything unless the key looks
/// like one ("A" and 38 more characters), even on the emulators.
const _localApiKey = 'A-demo-key-for-the-local-emulators-only';

/// Starts Firebase: the local emulators when FIREBASE_EMULATOR_HOST is set,
/// otherwise the hosted project from env.json.
Future<void> initFirebase() async {
  final local = Env.isLocal;
  await Firebase.initializeApp(
    options: FirebaseOptions(
      apiKey: local ? _localApiKey : Env.apiKey,
      appId: local ? '1:0:web:0' : Env.appId,
      messagingSenderId: local ? '0' : Env.messagingSenderId,
      projectId: local ? Env.demoProjectId : Env.projectId,
      authDomain: local
          ? null
          : (Env.authDomain.isEmpty ? null : Env.authDomain),
      storageBucket: Env.storageBucket,
    ),
  );
  if (local) {
    final h = Env.emulatorHost;
    await FirebaseAuth.instance.useAuthEmulator(h, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(h, 8080);
    // With API_BASE_URL set, calls go to that server (the local Vercel
    // stand-in) instead: an emulator origin would override the URL on web.
    if (Env.apiBaseUrl.isEmpty) {
      FirebaseFunctions.instanceFor(region: Env.functionsRegion)
          .useFunctionsEmulator(h, 5001);
    }
    await FirebaseStorage.instance.useStorageEmulator(h, 9199);
  }
}

/// Everything the repositories need from Firebase, in one place.
class Backend {
  final FirebaseAuth auth;
  final FirebaseFirestore db;
  final FirebaseFunctions functions;
  final FirebaseStorage storage;

  /// Plain HTTP, for photo uploads to Cloudinary.
  final http.Client httpClient;

  Backend({
    required this.auth,
    required this.db,
    required this.functions,
    required this.storage,
    http.Client? httpClient,
  }) : httpClient = httpClient ?? http.Client();

  factory Backend.instance() => Backend(
    auth: FirebaseAuth.instance,
    db: FirebaseFirestore.instance,
    functions: FirebaseFunctions.instanceFor(region: Env.functionsRegion),
    storage: FirebaseStorage.instance,
  );

  String? get uid => auth.currentUser?.uid;

  /// Calls a server function: on Vercel in production ([Env.apiBaseUrl]),
  /// on the Firebase emulators locally. Both speak Firebase's callable
  /// protocol, so errors arrive as FirebaseFunctionsException whose message is
  /// `LOKMA_<CODE>[:detail]` (see core/errors.dart).
  Future<dynamic> call(String name, [Map<String, dynamic>? data]) async {
    final options = HttpsCallableOptions(timeout: const Duration(seconds: 30));
    final fn = Env.apiBaseUrl.isEmpty
        ? functions.httpsCallable(name, options: options)
        : functions.httpsCallableFromUrl(
            '${Env.apiBaseUrl}/api/$name',
            options: options,
          );
    final res = await fn.call<dynamic>(data ?? const {});
    return plainJson(res.data);
  }

  /// Photos go to Cloudinary in production, to the Storage emulator locally.
  bool get usesCloudinary => !Env.isLocal && Env.cloudinaryCloudName.isNotEmpty;

  /// Public URL of a photo saved at `photos/<path>`.
  String photoUrl(String path) {
    if (usesCloudinary) {
      // Resized and in the best format for the device (free plan transformations).
      return 'https://res.cloudinary.com/${Env.cloudinaryCloudName}'
          '/image/upload/f_auto,q_auto,w_800/photos/$path';
    }
    final object = Uri.encodeComponent('photos/$path');
    final bucket = Env.storageBucket;
    final base = Env.isLocal
        ? 'http://${Env.emulatorHost}:9199'
        : 'https://firebasestorage.googleapis.com';
    return '$base/v0/b/$bucket/o/$object?alt=media';
  }
}

/// Callable results come back as `Map<Object?, Object?>`: make them JSON maps.
dynamic plainJson(Object? v) {
  if (v is Map) {
    return <String, dynamic>{
      for (final e in v.entries) e.key.toString(): plainJson(e.value),
    };
  }
  if (v is List) return v.map(plainJson).toList();
  return v;
}

/// A Firestore document as the JSON the models read: the doc id under [idField],
/// Timestamps as ISO-8601 strings (a server time not yet written is null).
Map<String, dynamic> docJson(
  DocumentSnapshot<Map<String, dynamic>> d, {
  String idField = 'id',
}) {
  final data = d.data();
  return {idField: d.id, ...?_timestamps(data) as Map<String, dynamic>?};
}

Object? _timestamps(Object? v) {
  if (v is Timestamp) return v.toDate().toUtc().toIso8601String();
  if (v is Map) {
    return <String, dynamic>{
      for (final e in v.entries) e.key.toString(): _timestamps(e.value),
    };
  }
  if (v is List) return v.map(_timestamps).toList();
  return v;
}
