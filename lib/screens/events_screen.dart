import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firestore_service.dart';

class EventsScreen extends StatelessWidget {
  const EventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();
    final uid = FirebaseAuth.instance.currentUser?.uid ?? "";

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F5F7),
        appBar: AppBar(
          title: const Text("Agenda HobbyHub"),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.tealAccent,
            tabs: [
              Tab(text: "Explorar Eventos"),
              Tab(text: "Mis Inscripciones"),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: "Recargar datos",
              onPressed: () => firestoreService.seedDatabase(),
            )
          ],
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: firestoreService.getEvents(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
               return const Center(child: Text("No hay eventos disponibles."));
            }
            
            final allEvents = snapshot.data!.docs;
            
            // Filtramos los eventos donde el usuario está inscrito
            final myEvents = allEvents.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final attendees = List.from(data['attendees'] ?? []);
              return attendees.contains(uid);
            }).toList();

            return TabBarView(
              children: [
                _EventsList(events: allEvents, uid: uid, isMyEvents: false),
                myEvents.isEmpty 
                  ? const Center(child: Text("No te has inscrito a nada aún"))
                  : _EventsList(events: myEvents, uid: uid, isMyEvents: true),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EventsList extends StatelessWidget {
  final List<DocumentSnapshot> events;
  final String uid;
  final bool isMyEvents;

  const _EventsList({required this.events, required this.uid, required this.isMyEvents});

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: events.length,
      itemBuilder: (context, index) {
        final doc = events[index];
        final event = doc.data() as Map<String, dynamic>;
        final attendees = List.from(event['attendees'] ?? []);
        final isJoined = attendees.contains(uid);
        
        // --- CORRECCIÓN DEFINITIVA DE PRECIO ---
        double price = 0.0;
        var rawPrice = event['price'];
        
        // Si viene como Texto ("$10.00"), lo limpiamos
        if (rawPrice is String) {
          String cleanString = rawPrice.replaceAll('\$', '').replaceAll(',', '').trim();
          price = double.tryParse(cleanString) ?? 0.0;
        } 
        // Si viene como Número (10 o 10.50), lo usamos directo
        else if (rawPrice is num) {
          price = rawPrice.toDouble();
        }
        // ----------------------------------------

        final type = event['type'] ?? 'workshop';
        final theme = _getEventTheme(type);

        return Card(
          elevation: 4,
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Column(
            children: [
              Container(
                height: 100,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: theme['colors'] as List<Color>),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Center(
                  child: Icon(theme['icon'] as IconData, size: 50, color: Colors.white),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(event['date'] ?? "Fecha por definir", style: TextStyle(color: Colors.deepPurple[700], fontWeight: FontWeight.bold)),
                        if(isJoined)
                          const Chip(label: Text("Inscrito ✅"), backgroundColor: Colors.greenAccent)
                      ],
                    ),
                    Text(event['title'] ?? "Evento", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    if (!isMyEvents) 
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isJoined ? null : () async {
                            try {
                              String msg = await firestoreService.registerForEvent(doc.id, price, uid);
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.green));
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isJoined ? Colors.grey : Colors.deepPurple
                          ),
                          child: Text(isJoined ? "Ya estás dentro" : "Inscribirse (\$${price.toStringAsFixed(2)})"),
                        ),
                      )
                  ],
                ),
              )
            ],
          ),
        );
      },
    );
  }

  Map<String, dynamic> _getEventTheme(String type) {
    switch (type) {
      case 'cosplay': return {'colors': [Colors.pink, Colors.purple], 'icon': Icons.masks};
      case 'tournament': return {'colors': [Colors.orange, Colors.red], 'icon': Icons.emoji_events};
      default: return {'colors': [Colors.teal, Colors.green], 'icon': Icons.brush};
    }
  }
}