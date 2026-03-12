import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MaterialApp(home: StudentScreen(), debugShowCheckedModeBanner: false));
}

class StudentScreen extends StatefulWidget {
  const StudentScreen({super.key});
  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen> {
  final _pinController = TextEditingController();
  final _nameController = TextEditingController();
  String? playerId;
  String? gameId;
  int score = 0;
  int lastAnsweredIndex = -1; // Para no responder dos veces la misma

  final List<Map<String, dynamic>> questions = [
    {'q': '¿De qué color es el caballo blanco de Santiago?', 'o': ['Azul', 'Blanco', 'Verde', 'Negro'], 'a': 'Blanco'},
    {'q': '¿Cuál es la capital de España?', 'o': ['Barcelona', 'Madrid', 'Sevilla', 'Valencia'], 'a': 'Madrid'},
    {'q': '¿Cuántos bits tiene un byte?', 'o': ['4', '16', '8', '32'], 'a': '8'},
  ];

  void _join() async {
    var query = await FirebaseFirestore.instance.collection('games').where('code', isEqualTo: _pinController.text).get();
    if (query.docs.isNotEmpty) {
      gameId = query.docs.first.id;
      var pRef = await query.docs.first.reference.collection('players').add({'name': _nameController.text, 'score': 0});
      setState(() { playerId = pRef.id; });
    }
  }

  void _submitAnswer(String answer, String correctAnswer, int index) async {
    if (lastAnsweredIndex == index) return;
    if (answer == correctAnswer) {
      score += 100;
      await FirebaseFirestore.instance.collection('games').doc(gameId).collection('players').doc(playerId).update({'score': score});
    }
    setState(() { lastAnsweredIndex = index; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('ALUMNO: ${_nameController.text}'), backgroundColor: Colors.orange),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: playerId == null
            ? Column(children: [
          TextField(controller: _pinController, decoration: const InputDecoration(labelText: 'PIN')),
          TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'Nombre')),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: _join, child: const Text('UNIRSE'))
        ])
            : StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('games').doc(gameId).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const CircularProgressIndicator();
              var game = snapshot.data!;
              if (game['status'] == 'waiting') return const Center(child: Text('Esperando al profe... ⏳', style: TextStyle(fontSize: 24)));
              if (game['status'] == 'finished') return Center(child: Text('FIN - Puntos: $score 🏆', style: const TextStyle(fontSize: 30)));

              int idx = game['questionIndex'];
              var q = questions[idx];

              return Column(children: [
                Text('Puntos: $score', style: const TextStyle(fontSize: 20, color: Colors.blue, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                Text(q['q'], style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                if (lastAnsweredIndex == idx) const Text('¡Respuesta enviada! Espera...', style: TextStyle(color: Colors.grey))
                else ...(q['o'] as List).map((opt) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                    onPressed: () => _submitAnswer(opt, q['a'], idx),
                    child: Text(opt),
                  ),
                )).toList(),
              ]);
            }
        ),
      ),
    );
  }
}