import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  // Helper method to handle cart item removal
  Future<void> _removeFromCart(String cartDocId) async {
    try {
      await FirebaseFirestore.instance
          .collection('cart')
          .doc(cartDocId)
          .delete();
    } catch (e) {
      print('Error removing from cart: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFEDF4F3),
      appBar: AppBar(
        title: const Text('My Cart', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('cart')
            .where('userId', isEqualTo: userId)
            .snapshots(),
        builder: (context, snapshot) {
          // Handle error state
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error: ${snapshot.error}',
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          // Handle loading state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF507B7B)),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                '🛒 Your cart is empty',
                style: TextStyle(
                  color: Color(0xFF507B7B),
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final cartItem = snapshot.data!.docs[index];
              final itemId = cartItem.get('itemId');
              final quantity = cartItem.get('quantity') ?? 1;

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('items')
                    .doc(itemId)
                    .get(),
                builder: (context, itemSnapshot) {
                  if (itemSnapshot.connectionState == ConnectionState.waiting) {
                    return const Card(
                      child: ListTile(
                        title: Text('Loading...'),
                        leading: CircularProgressIndicator(),
                      ),
                    );
                  }

                  if (!itemSnapshot.hasData) {
                    print('No data found for itemId: $itemId');
                    return const SizedBox();
                  }

                  if (!itemSnapshot.data!.exists) {
                    print('Item does not exist for itemId: $itemId');
                    // Clean up cart entry for non-existent item
                    cartItem.reference.delete();
                    return const SizedBox();
                  }

                  final itemData = itemSnapshot.data!.data() as Map<String, dynamic>;
                  final imageUrl = itemData['imageUrl'] ?? '';
                  final name = itemData['name'] ?? 'Unnamed';
                  final type = itemData['type'] ?? itemData['category'] ?? 'No Type';
                  final price = itemData['price'] ?? 0;

                  return Card(
                    color: Colors.white,
                    elevation: 2,
                    margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          width: 50,
                          height: 50,
                          child: imageUrl.isNotEmpty
                              ? Image.network(
                                  imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(
                                        Icons.image_not_supported,
                                        color: Colors.grey,
                                      ),
                                )
                              : Container(
                                  color: Colors.grey[300],
                                  child: const Icon(
                                    Icons.image_not_supported,
                                    color: Colors.grey,
                                  ),
                                ),
                        ),
                      ),
                      title: Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF3A5F5F),
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$type • ₹$price',
                            style: const TextStyle(color: Colors.grey),
                          ),
                          Text(
                            'Quantity: $quantity',
                            style: const TextStyle(
                              color: Color(0xFF507B7B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Quantity controls
                          IconButton(
                            icon: const Icon(
                              Icons.remove_circle_outline,
                              color: Color(0xFF507B7B),
                            ),
                            onPressed: () async {
                              if (quantity > 1) {
                                await cartItem.reference
                                    .update({'quantity': quantity - 1});
                              }
                            },
                          ),
                          Text('$quantity'),
                          IconButton(
                            icon: const Icon(
                              Icons.add_circle_outline,
                              color: Color(0xFF507B7B),
                            ),
                            onPressed: () async {
                              await cartItem.reference
                                  .update({'quantity': quantity + 1});
                            },
                          ),
                          // Delete button
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            onPressed: () => _removeFromCart(cartItem.id),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}