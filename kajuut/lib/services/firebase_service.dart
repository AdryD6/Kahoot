import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math';

class FirebaseService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // 1. Iniciar sesión sin contraseña (Anónimo)
  static Future<void> signInAnonymously() async {
    await _auth.signInAnonymously();
  }

  // 2. Crear una nueva partida y generar un PIN aleatorio
  static Future<String> createGame() async {
    // Generar un PIN de 6 dígitos aleatorio
    String pin = (Random().nextInt(900000) + 100000).toString();

    // Guardar en la colección 'games'
    DocumentReference docRef = await _db.collection('games').add({
      'code': pin,
      'status': 'waiting', // Estado inicial
      'createdAt': FieldValue.serverTimestamp(),
    });

    return docRef.id; // Devuelve el ID del documento creado
  }

  // 3. Obtener el PIN de una partida específica
  static Future<String> getGameCode(String gameId) async {
    DocumentSnapshot doc = await _db.collection('games').doc(gameId).get();
    return doc['code'].toString();
  }

  // 4. Escuchar en tiempo real los alumnos que se unen
  static Stream<QuerySnapshot> playersStream(String gameId) {
    return _db.collection('games')
        .doc(gameId)
        .collection('players')
        .orderBy('joinedAt')
        .snapshots();
  }
}