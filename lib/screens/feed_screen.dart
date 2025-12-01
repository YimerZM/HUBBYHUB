import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../models/post_model.dart';
import 'create_post_screen.dart';

class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: const Row(children: [Icon(Icons.hub), SizedBox(width: 8), Text("HobbyHub")]),
        automaticallyImplyLeading: false,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatePostScreen())),
        label: const Text("Nuevo Proyecto"),
        icon: const Icon(Icons.add_a_photo),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<Post>>(
        stream: firestoreService.getPosts(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final posts = snapshot.data!;
          if (posts.isEmpty) return const Center(child: Text("¡Sé el primero en compartir!"));

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: posts.length,
            itemBuilder: (context, index) {
              final post = posts[index];
              // Color aleatorio consistente
              final color = Colors.primaries[index % Colors.primaries.length];

              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ListTile(
                      leading: CircleAvatar(child: Icon(Icons.person)),
                      title: Text("Usuario HobbyHub", style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("Compartido recientemente"),
                    ),
                    // IMAGEN PLANA (Sin errores de red)
                    Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.2),
                        border: Border(bottom: BorderSide(color: Colors.grey[200]!))
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image, size: 60, color: color),
                          const SizedBox(height: 10),
                          Text(
                            "Proyecto #${index + 1}", 
                            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)
                          )
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // BOTONES DE ACCIÓN (Like funcional)
                          Row(
                            children: [
                              IconButton(
                                onPressed: () {
                                  // ¡AQUÍ ESTÁ LA MAGIA! ❤️
                                  firestoreService.likePost(post.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text("¡Te gustó esto! ❤️"), duration: Duration(milliseconds: 500))
                                  );
                                }, 
                                icon: const Icon(Icons.favorite_border, size: 28, color: Colors.pink)
                              ),
                              // Mostramos el número de likes
                              Text("${post.likes}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              const SizedBox(width: 15),
                              IconButton(onPressed: (){}, icon: const Icon(Icons.chat_bubble_outline, size: 28)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(post.description, style: const TextStyle(fontSize: 16)),
                          if (post.relatedProductIds.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            const Divider(),
                            Text("MATERIALES USADOS:", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[600])),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8.0,
                              children: post.relatedProductIds.map((id) => Chip(
                                label: Text(id, style: const TextStyle(fontSize: 11)),
                                backgroundColor: Colors.white,
                                shape: StadiumBorder(side: BorderSide(color: Colors.grey[300]!)),
                              )).toList(),
                            )
                          ]
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}