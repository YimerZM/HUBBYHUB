import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';
import '../models/post_model.dart';
import 'login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final firestoreService = FirestoreService();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: StreamBuilder<DocumentSnapshot>(
        stream: firestoreService.getUserStream(user!.uid),
        builder: (context, snapshot) {
          double balance = 0.0;
          if (snapshot.hasData && snapshot.data!.exists) {
            final data = snapshot.data!.data() as Map<String, dynamic>;
            balance = (data['balance'] ?? 0).toDouble();
          }

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    // Cabecera
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 60, 20, 30),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(colors: [Colors.deepPurple, Colors.indigo]),
                        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
                      ),
                      child: Column(
                        children: [
                          const CircleAvatar(
                            radius: 40, 
                            backgroundColor: Colors.white, 
                            child: Icon(Icons.person, size: 50, color: Colors.deepPurple)
                          ),
                          const SizedBox(height: 10),
                          Text(user.email ?? "", style: const TextStyle(color: Colors.white, fontSize: 16)),
                          const SizedBox(height: 20),
                          
                          // BILLETERA
                          Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(15)
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.account_balance_wallet, color: Colors.white),
                                const SizedBox(width: 10),
                                Text(
                                  "\$${balance.toStringAsFixed(2)}", 
                                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)
                                ),
                                const SizedBox(width: 10),
                                IconButton(
                                  icon: const Icon(Icons.add_circle, color: Colors.tealAccent),
                                  onPressed: () => _showRechargeDialog(context, firestoreService, user.uid),
                                  tooltip: "Recargar Saldo",
                                )
                              ],
                            ),
                          )
                        ],
                      ),
                    ),
                    
                    const Padding(
                      padding: EdgeInsets.all(20.0),
                      child: Align(
                        alignment: Alignment.centerLeft, 
                        child: Text("Mis Publicaciones", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.deepPurple))
                      ),
                    ),
                  ],
                ),
              ),

              // GRID DE MIS POSTS
              StreamBuilder<List<Post>>(
                stream: firestoreService.getUserPosts(user.uid),
                builder: (context, postSnapshot) {
                  if (!postSnapshot.hasData) {
                    return const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator()));
                  }
                  final posts = postSnapshot.data!;
                  if (posts.isEmpty) {
                    return const SliverToBoxAdapter(child: Center(child: Text("No has publicado nada aún.")));
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 0.8,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final post = posts[index];
                          // Usamos colores aleatorios basados en el índice para que se vea colorido
                          final color = Colors.primaries[index % Colors.primaries.length];
                          
                          return Container(
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: color.withOpacity(0.5))
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.image, size: 40, color: color),
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Text(
                                    post.description, 
                                    maxLines: 2, 
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: color, fontWeight: FontWeight.bold)
                                  ),
                                ),
                                Text("❤️ ${post.likes}", style: const TextStyle(color: Colors.grey))
                              ],
                            ),
                          );
                        },
                        childCount: posts.length,
                      ),
                    ),
                  );
                },
              ),
              
              const SliverToBoxAdapter(child: SizedBox(height: 80)), // Espacio final
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await FirebaseAuth.instance.signOut();
          if (context.mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
        },
        backgroundColor: Colors.redAccent,
        child: const Icon(Icons.logout),
      ),
    );
  }

  void _showRechargeDialog(BuildContext context, FirestoreService service, String uid) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Recargar Billetera"),
        content: const Text("¿Deseas agregar \$50.00 a tu cuenta de prueba?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
          ElevatedButton(
            onPressed: () {
              service.addFunds(uid, 50.0);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("¡Recarga exitosa! 💰")));
            },
            child: const Text("Recargar"),
          )
        ],
      ),
    );
  }
}