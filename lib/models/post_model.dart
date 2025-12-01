import 'package:cloud_firestore/cloud_firestore.dart';

class Post {
  final String id;
  final String authorId;
  final String description;
  final String imageUrl;
  final List<String> relatedProductIds;
  final DateTime createdAt;
  final int likes; // <--- ¡AQUÍ ESTABA EL FALTANTE!

  Post({
    required this.id,
    required this.authorId,
    required this.description,
    required this.imageUrl,
    required this.relatedProductIds,
    required this.createdAt,
    required this.likes, // Agregado al constructor
  });

  factory Post.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return Post(
      id: doc.id,
      authorId: data['authorId'] ?? '',
      description: data['description'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      relatedProductIds: List<String>.from(data['relatedProductIds'] ?? []),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      likes: data['likes'] ?? 0, // Leemos los likes de la base de datos (o 0 si no hay)
    );
  }
}