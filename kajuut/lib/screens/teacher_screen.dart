import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firebase_service.dart';

class TeacherScreen extends StatefulWidget {
  const TeacherScreen({super.key});

  @override
  State<TeacherScreen> createState() => _TeacherScreenState();
}

class _TeacherScreenState extends State<TeacherScreen> {
  String? gameId;
  String? gameCode;

  // Función que se ejecuta al pulsar "Crear Kahoot"
  void _startNewGame() async {
    String id = await FirebaseService.createGame();
    String code = await FirebaseService.getGameCode(id);

    setState(() {
      gameId = id;
      gameCode = code;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Panel del Profesor')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _startNewGame,
              child: const Text('Crear Kahoot', style: TextStyle(fontSize: 20)),
            ),
            const SizedBox(height: 20),

            // Si el juego ya se ha creado, mostramos el código y los alumnos
            if (gameId != null) ...[
              Text(
                'PIN del juego: $gameCode',
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.blue),
              ),
              const SizedBox(height: 20),
              const Text('Alumnos conectados:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),

              // Lista en tiempo real de los alumnos
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseService.playersStream(gameId!),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                    final docs = snapshot.data!.docs;
                    if (docs.isEmpty) return const Text('Ningún alumno conectado aún...');

                    return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        return ListTile(
                          leading: const Icon(Icons.person),
                          title: Text(docs[index]['name']),
                        );
                      },
                    );
                  },
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}