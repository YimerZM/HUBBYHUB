import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firestore_service.dart';
import '../models/product_model.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _descController = TextEditingController();
  final List<String> _selectedProductIds = [];
  final _firestoreService = FirestoreService();
  bool _isLoading = false;

  void _submit() async {
    if (_descController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Escribe una descripción")));
      return;
    }
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("No logueado");

      await _firestoreService.createPost(
        _descController.text.trim(), 
        "https://placehold.co/600x400/6A1B9A/FFFFFF?text=Proyecto", 
        _selectedProductIds, 
        user.uid
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("¡Publicado! 🎉"), backgroundColor: Colors.teal));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(title: const Text("Nuevo Proyecto"), elevation: 0),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              height: 200, width: double.infinity, color: Colors.deepPurple[100],
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.add_a_photo_outlined, size: 50, color: Colors.deepPurple[300]),
                  const SizedBox(height: 10),
                  Text("Subir Foto", style: TextStyle(color: Colors.deepPurple[300])),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Card(elevation: 2, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: TextField(
                        controller: _descController,
                        decoration: const InputDecoration(hintText: "Cuéntanos sobre tu creación...", border: InputBorder.none),
                        maxLines: 4,
                    )),
                  ),
                  const SizedBox(height: 24),
                  const Text("Vincular Productos:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.deepPurple)),
                  const SizedBox(height: 8),
                  Container(
                    height: 200, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade300)),
                    child: StreamBuilder<List<Product>>(
                      stream: _firestoreService.getProducts(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                        final products = snapshot.data!;
                        if (products.isEmpty) return const Center(child: Text("No hay productos"));
                        return ListView.separated(
                          itemCount: products.length,
                          separatorBuilder: (ctx, i) => const Divider(height: 1),
                          itemBuilder: (ctx, i) {
                            final product = products[i];
                            final isSelected = _selectedProductIds.contains(product.id);
                            return CheckboxListTile(
                              activeColor: Colors.deepPurple,
                              title: Text(product.name),
                              subtitle: Text("\$${product.price}"),
                              value: isSelected,
                              onChanged: (val) {
                                setState(() {
                                  if (val == true) _selectedProductIds.add(product.id);
                                  else _selectedProductIds.remove(product.id);
                                });
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 30),
                  SizedBox(width: double.infinity, height: 55, child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _submit,
                      icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white)) : const Icon(Icons.send_rounded),
                      label: Text(_isLoading ? "PUBLICANDO..." : "PUBLICAR"),
                  ))
              ]),
            ),
          ],
        ),
      ),
    );
  }
}