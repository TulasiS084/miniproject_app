import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  // Helper method to handle wishlist item removal
  Future<void> _removeFromWishlist(String wishlistDocId) async {
    try {
      await FirebaseFirestore.instance
          .collection('wishlist')
          .doc(wishlistDocId)
          .delete();
    } catch (e) {
      print('Error removing from wishlist: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFEDF4F3),
      appBar: AppBar(
        title: const Text('Wishlist', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('wishlist')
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

          // Handle no data
          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(
              child: Text(
                'Unable to load wishlist',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          final wishlistDocs = snapshot.data!.docs;

          // Handle empty wishlist
          if (wishlistDocs.isEmpty) {
            return const Center(
              child: Text(
                'Your wishlist is empty',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            itemCount: wishlistDocs.length,
            itemBuilder: (context, index) {
              final wishlistItem = wishlistDocs[index];
              final itemId =
                  (wishlistItem.data() as Map<String, dynamic>)['itemId']
                      as String;

              print('Fetching item details for itemId: $itemId');

              return StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('items')
                    .doc(itemId)
                    .snapshots(),
                builder: (context, itemSnapshot) {
                  if (itemSnapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox(
                      height: 100,
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.teal),
                      ),
                    );
                  }

                  if (!itemSnapshot.hasData) {
                    print('No data found for itemId: $itemId');
                    return const SizedBox();
                  }

                  if (!itemSnapshot.data!.exists) {
                    print('Item does not exist for itemId: $itemId');
                    // Clean up wishlist entry for non-existent item
                    wishlistItem.reference.delete();
                    return const SizedBox();
                  }

                  final itemData =
                      itemSnapshot.data!.data() as Map<String, dynamic>;
                  final imageUrl = itemData['imageUrl'] ?? '';
                  final name = itemData['name'] ?? 'Unnamed';
                  final type =
                      itemData['type'] ?? itemData['category'] ?? 'No Type';
                  final price = itemData['price'] ?? 0;

                  return Card(
                    color: Colors.white,
                    elevation: 2,
                    margin: const EdgeInsets.symmetric(
                      vertical: 6,
                      horizontal: 12,
                    ),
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
                                    Icons.image,
                                    color: Colors.grey,
                                  ),
                                ),
                        ),
                      ),
                      title: Text(
                        name,
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '$type • ₹$price',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        onPressed: () async {
                          await wishlistItem.reference.delete();
                        },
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
