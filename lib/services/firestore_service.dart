import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product_model.dart';
import '../models/post_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- 1. TIENDA ---
  Stream<List<Product>> getProducts() {
    return _db.collection('products').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Product.fromMap(doc.data(), doc.id)).toList();
    });
  }

  // --- 2. COMUNIDAD ---
  Stream<List<Post>> getPosts() {
    return _db.collection('posts')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => Post.fromFirestore(doc)).toList());
  }

  // Obtener mis posts
  Stream<List<Post>> getUserPosts(String uid) {
    return _db.collection('posts')
        .where('authorId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => Post.fromFirestore(doc)).toList());
  }

  Future<void> createPost(String desc, String imageUrl, List<String> productIds, String uid) async {
    await _db.collection('posts').add({
      'description': desc,
      'imageUrl': imageUrl,
      'relatedProductIds': productIds,
      'authorId': uid,
      'createdAt': FieldValue.serverTimestamp(),
      'likes': 0,
    });
  }

  // NUEVA FUNCIÓN: DAR LIKE ❤️
  Future<void> likePost(String postId) async {
    final postRef = _db.collection('posts').doc(postId);
    // Usamos FieldValue.increment para sumar 1 de forma segura y atómica
    await postRef.update({'likes': FieldValue.increment(1)});
  }

  // --- 3. EVENTOS ---
  Stream<QuerySnapshot> getEvents() {
    return _db.collection('events').orderBy('date').snapshots();
  }

  // Inscribirse a evento (Pago)
  Future<String> registerForEvent(String eventId, double price, String uid) async {
    final userRef = _db.collection('users').doc(uid);
    final eventRef = _db.collection('events').doc(eventId);

    return _db.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userRef);
      final eventSnapshot = await transaction.get(eventRef);

      if (!userSnapshot.exists) throw "Recarga saldo en tu Perfil primero.";
      
      double currentBalance = (userSnapshot.data() as Map)['balance']?.toDouble() ?? 0.0;
      List attendees = (eventSnapshot.data() as Map)['attendees'] ?? [];
      int spots = (eventSnapshot.data() as Map)['spots'] ?? 0;

      if (attendees.contains(uid)) throw "Ya estás inscrito.";
      if (spots <= 0) throw "Cupos agotados.";
      if (currentBalance < price) throw "Saldo insuficiente ($currentBalance).";

      transaction.update(userRef, {'balance': currentBalance - price});
      transaction.update(eventRef, {
        'spots': spots - 1,
        'attendees': FieldValue.arrayUnion([uid])
      });

      return "¡Inscripción exitosa!";
    });
  }

  // --- 4. USUARIOS ---
  Stream<DocumentSnapshot> getUserStream(String uid) {
    return _db.collection('users').doc(uid).snapshots();
  }

  Future<void> addFunds(String uid, double amount) async {
    await _db.collection('users').doc(uid).set({
      'balance': FieldValue.increment(amount),
      'email': 'usuario@hobbyhub.com'
    }, SetOptions(merge: true));
  }

  // --- 5. SEEDER ---
  Future<void> seedDatabase() async {
    // Productos
    final productsRef = _db.collection('products');
    if ((await productsRef.get()).docs.isEmpty) {
      List<Map<String, dynamic>> products = [
        {'name': 'Kit Pinturas Vallejo', 'price': 25.50, 'imageUrl': ''},
        {'name': 'Goma EVA Alta Densidad', 'price': 12.00, 'imageUrl': ''},
        {'name': 'Aerógrafo Pro V2', 'price': 120.00, 'imageUrl': ''},
        {'name': 'Arcilla Polimérica', 'price': 15.99, 'imageUrl': ''},
      ];
      for (var p in products) await productsRef.add(p);
    }
    // Eventos
    final eventsRef = _db.collection('events');
    if ((await eventsRef.get()).docs.isEmpty) {
      List<Map<String, dynamic>> events = [
        {'title': 'Taller de Pintura', 'date': '15 Nov - 4:00 PM', 'type': 'workshop', 'spots': 5, 'price': 0.0, 'attendees': []},
        {'title': 'Cosplay Armor Making', 'date': '20 Nov - 10:00 AM', 'type': 'cosplay', 'spots': 10, 'price': 20.0, 'attendees': []},
        {'title': 'Torneo Warhammer', 'date': '01 Dic - 9:00 AM', 'type': 'tournament', 'spots': 2, 'price': 10.0, 'attendees': []},
      ];
      for (var e in events) await eventsRef.add(e);
    }
  }
}