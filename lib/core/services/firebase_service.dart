import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'package:nwd_drilling_app/core/auth/user_role.dart';
import 'package:nwd_drilling_app/core/models/drilling_models.dart';

/// Configuration constants for Firebase & Windows Desktop Google OAuth.
/// Run `flutterfire configure` to populate `firebase_options.dart`,
/// and set `windowsGoogleClientId` from your Firebase/Google Cloud OAuth Desktop client.
class FirebaseConfig {
  static const String firestoreDatabaseId = String.fromEnvironment(
    'NWD_FIRESTORE_DB_ID',
    defaultValue: 'ai-studio-nwdmobile-599280ee-0746-40c3-ba1e-9332d51b1beb',
  );
  static const String windowsGoogleClientId = String.fromEnvironment(
    'NWD_WINDOWS_GOOGLE_CLIENT_ID',
    defaultValue: '',
  );
  static const String windowsGoogleClientSecret = String.fromEnvironment(
    'NWD_WINDOWS_GOOGLE_CLIENT_SECRET',
    defaultValue: '',
  );
}

class FirebaseService {
  bool _initialized = false;
  bool get isReady => _initialized;

  FirebaseFirestore get _db => FirebaseFirestore.instanceFor(
        app: Firebase.app(),
        databaseId: FirebaseConfig.firestoreDatabaseId,
      );

  Future<bool> tryInitialize({FirebaseOptions? options}) async {
    try {
      if (Firebase.apps.isEmpty) {
        if (options != null) {
          await Firebase.initializeApp(options: options);
        } else {
          await Firebase.initializeApp();
        }
      }
      _db.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
      _initialized = true;
      return true;
    } catch (e) {
      debugPrint('Firebase running in Offline-First mode (not yet configured): $e');
      _initialized = false;
      return false;
    }
  }

  /// Signs in with Google on both Android (native SDK) and Windows (OAuth 2.0 PKCE loopback).
  /// First-time users automatically receive the `driller` role in Firestore (`users/{uid}`).
  Future<AppUser?> signInWithGoogle() async {
    if (!_initialized) {
      throw StateError(
        'Firebase غير مُهيأ بعد. شغّل `flutterfire configure` لربط مشروع Firebase.',
      );
    }

    UserCredential userCredential;
    if (!kIsWeb && Platform.isAndroid) {
      final googleUser = await GoogleSignIn(scopes: ['email', 'profile']).signIn();
      if (googleUser == null) return null; // User cancelled
      final googleAuth = await googleUser.authentication;
      final cred = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      userCredential = await FirebaseAuth.instance.signInWithCredential(cred);
    } else if (!kIsWeb && Platform.isWindows) {
      final tokens = await _signInGoogleWindowsLoopback();
      if (tokens == null) return null;
      final cred = GoogleAuthProvider.credential(
        accessToken: tokens['access_token'],
        idToken: tokens['id_token'],
      );
      userCredential = await FirebaseAuth.instance.signInWithCredential(cred);
    } else {
      final provider = GoogleAuthProvider();
      userCredential = await FirebaseAuth.instance.signInWithPopup(provider);
    }

    final fbUser = userCredential.user;
    if (fbUser == null) return null;
    return _ensureUserProfile(fbUser);
  }

  /// OAuth 2.0 Loopback with PKCE for Windows Desktop Google Sign-In.
  Future<Map<String, String>?> _signInGoogleWindowsLoopback() async {
    final clientId = FirebaseConfig.windowsGoogleClientId;
    if (clientId.isEmpty) {
      throw StateError(
        'يرجى تمرير معرف عميل OAuth لويندوز (NWD_WINDOWS_GOOGLE_CLIENT_ID) من Google Cloud Console.',
      );
    }

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final redirectUri = 'http://127.0.0.1:${server.port}/callback';

    // PKCE code verifier & challenge
    final rng = Random.secure();
    final verifierBytes = List<int>.generate(32, (_) => rng.nextInt(256));
    final verifier = base64UrlEncode(verifierBytes).replaceAll('=', '');
    final challenge = base64UrlEncode(sha256.convert(utf8.encode(verifier)).bytes)
        .replaceAll('=', '');

    final authUrl = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
      'client_id': clientId,
      'redirect_uri': redirectUri,
      'response_type': 'code',
      'scope': 'openid email profile',
      'code_challenge': challenge,
      'code_challenge_method': 'S256',
      'prompt': 'select_account',
    });

    await launchUrl(authUrl, mode: LaunchMode.externalApplication);

    try {
      final req = await server.first.timeout(const Duration(minutes: 2));
      final code = req.uri.queryParameters['code'];
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.html
        ..write(
          '<html><body style="font-family:sans-serif;text-align:center;padding:40px">'
          '<h2>تم تسجيل الدخول بنجاح — NWD Drilling</h2>'
          '<p>يمكنك إغلاق هذه النافذة والعودة للتطبيق.</p></body></html>',
        );
      await req.response.close();
      await server.close();

      if (code == null || code.isEmpty) return null;

      final body = <String, String>{
        'client_id': clientId,
        'code': code,
        'code_verifier': verifier,
        'grant_type': 'authorization_code',
        'redirect_uri': redirectUri,
      };
      if (FirebaseConfig.windowsGoogleClientSecret.isNotEmpty) {
        body['client_secret'] = FirebaseConfig.windowsGoogleClientSecret;
      }

      final resp = await http.post(
        Uri.https('oauth2.googleapis.com', '/token'),
        body: body,
      );
      if (resp.statusCode != 200) {
        throw StateError('Google OAuth token exchange failed: ${resp.body}');
      }
      final map = jsonDecode(resp.body) as Map<String, dynamic>;
      return {
        'access_token': (map['access_token'] ?? '').toString(),
        'id_token': (map['id_token'] ?? '').toString(),
      };
    } catch (_) {
      await server.close();
      rethrow;
    }
  }

  Future<AppUser> _ensureUserProfile(User fbUser) async {
    final docRef = _db.collection('users').doc(fbUser.uid);
    final snap = await docRef.get();
    final now = DateTime.now();

    if (!snap.exists) {
      // Enforce default `driller` role & empty rig list (matches firestore.rules)
      final newUser = AppUser(
        uid: fbUser.uid,
        email: fbUser.email ?? '',
        displayName: fbUser.displayName ?? fbUser.email ?? 'Driller',
        photoUrl: fbUser.photoURL,
        role: UserRole.driller,
        assignedRigIds: const [],
        createdAt: now,
        updatedAt: now,
      );
      await docRef.set({
        ...newUser.toJson(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return newUser;
    }

    final data = snap.data()!;
    return AppUser.fromJson({
      ...data,
      'uid': fbUser.uid,
      'createdAt': (data['createdAt'] is Timestamp)
          ? (data['createdAt'] as Timestamp).toDate().toIso8601String()
          : data['createdAt'],
      'updatedAt': (data['updatedAt'] is Timestamp)
          ? (data['updatedAt'] as Timestamp).toDate().toIso8601String()
          : data['updatedAt'],
    });
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    if (!kIsWeb && Platform.isAndroid) {
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
    }
    await FirebaseAuth.instance.signOut();
  }

  Future<void> syncWell(WellModel well, {required bool isPersonalSandbox, required String uid}) async {
    if (!_initialized) return;
    final ref = isPersonalSandbox
        ? _db
            .collection('personal_wells')
            .doc(uid)
            .collection('wells')
            .doc(well.id)
        : _db
            .collection('rigs')
            .doc(well.rigId)
            .collection('wells')
            .doc(well.id);

    await ref.set({
      ...well.toJson(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> syncRig(RigModel rig, {required String uid}) async {
    if (!_initialized) return;
    await _db.collection('rigs').doc(rig.id).set({
      ...rig.toJson(),
      'createdBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> writeAuditLog(AuditLogEntry entry) async {
    if (!_initialized) return;
    await _db.collection('audit_logs').doc(entry.id).set({
      ...entry.toJson(),
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateUserRoleAndRigs({
    required String targetUid,
    required UserRole newRole,
    required List<String> assignedRigIds,
  }) async {
    if (!_initialized) return;
    await _db.collection('users').doc(targetUid).update({
      'role': newRole.key,
      'assignedRigIds': assignedRigIds,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<AppUser>> fetchAllUsers() async {
    if (!_initialized) return const [];
    final qs = await _db.collection('users').get();
    return qs.docs.map((d) {
      final data = d.data();
      return AppUser.fromJson({...data, 'uid': d.id});
    }).toList();
  }
}
