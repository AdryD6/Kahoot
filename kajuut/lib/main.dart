import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'dart:math';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MaterialApp(home: TeacherScreen(), debugShowCheckedModeBanner: false));
}

class TeacherScreen extends StatefulWidget {
  const TeacherScreen({super.key});
  @override
  State<TeacherScreen> createState() => _TeacherScreenState();
}

class _TeacherScreenState extends State<TeacherScreen> {
  String? gameId;
  String? gameCode;
  int currentQuestion = 0;

  // Lista de preguntas (puedes añadir las que quieras)
  final List<Map<String, dynamic>> questions = [
    {'q': '¿De qué color es el caballo blanco de Santiago?', 'o': ['Azul', 'Blanco', 'Verde', 'Negro'], 'a': 'Blanco'},
    {'q': '¿Cuál es la capital de España?', 'o': ['Barcelona', 'Madrid', 'Sevilla', 'Valencia'], 'a': 'Madrid'},
    {'q': '¿Cuántos bits tiene un byte?', 'o': ['4', '16', '8', '32'], 'a': '8'},
  ];

  void _createGame() async {
    String pin = (Random().nextInt(900000) + 100000).toString();
    DocumentReference ref = await FirebaseFirestore.instance.collection('games').add({
      'code': pin,
      'status': 'waiting',
      'questionIndex': 0,
    });
    setState(() { gameId = ref.id; gameCode = pin; });
  }

  void _nextStep() async {
    if (currentQuestion < questions.length - 1) {
      currentQuestion++;
      await FirebaseFirestore.instance.collection('games').doc(gameId).update({
        'status': 'question',
        'questionIndex': currentQuestion,
      });
      setState(() {});
    } else {
      await FirebaseFirestore.instance.collection('games').doc(gameId).update({'status': 'finished'});
    }
  }

  void _startFirstQuestion() async {
    await FirebaseFirestore.instance.collection('games').doc(gameId).update({'status': 'question', 'questionIndex': 0});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KAHOOT PROFESOR 👨‍🏫'), backgroundColor: Colors.indigo, foregroundColor: Colors.white),
      body: Center(
        child: gameId == null
            ? ElevatedButton(onPressed: _createGame, child: const Text('CREAR PARTIDA'))
            : Column(
          children: [
            Text('PIN: $gameCode', style: const TextStyle(fontSize: 45, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance.collection('games').doc(gameId).snapshots(),
                builder: (context, snap) {
                  if (!snap.hasData) return const CircularProgressIndicator();
                  var status = snap.data!['status'];
                  if (status == 'waiting') return ElevatedButton(onPressed: _startFirstQuestion, child: const Text('EMPEZAR JUEGO'));
                  if (status == 'finished') return const Text('¡JUEGO TERMINADO!', style: TextStyle(fontSize: 30, color: Colors.red));
                  return ElevatedButton(onPressed: _nextStep, style: ElevatedButton.styleFrom(backgroundColor: Colors.orange), child: const Text('SIGUIENTE PREGUNTA ➡️'));
                }
            ),
            const Divider(),
            const Text('RANKING EN TIEMPO REAL:', style: TextStyle(fontWeight: FontWeight.bold)),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('games').doc(gameId).collection('players').orderBy('score', descending: true).snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const CircularProgressIndicator();
                    return ListView(children: snapshot.data!.docs.map((d) => ListTile(
                      leading: const Icon(Icons.star, color: Colors.amber),
                      title: Text(d['name']),
                      trailing: Text('${d['score']} pts', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    )).toList());
                  }
              ),
            )
          ],
        ),
      ),
    );
  }
}