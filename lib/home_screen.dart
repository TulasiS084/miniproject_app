import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Screens
import 'add_item_screen.dart';
import 'mylist_screen.dart';
import 'cart_screen.dart';
import 'profile_screen.dart';
import 'wishlist_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String selectedCategory = 'All';
  String selectedSort = 'None';
  int _selectedIndex = 0;

  final List<String> categories = [
    'All',
    'Grocery',
    'Gadgets',
    'Stationery',
    'Books',
    'Electronics',
    'Clothing',
  ];

  final List<String> sortOptions = [
    'None',
    'Price: Low → High',
    'Price: High → Low',
    'Expiry: Soonest First',
  ];

  void _onBottomNavTap(int index) {
    setState(() => _selectedIndex = index);
  }

  Future<void> _toggleCart(String itemId) async {
    final userId = FirebaseAuth.instance.currentUser!.uid;
    final cartRef = FirebaseFirestore.instance.collection('cart');

    try {
      print('DEBUG: Starting _toggleCart');
      print('DEBUG: itemId type: ${itemId.runtimeType}');
      print('DEBUG: itemId value: $itemId');
      print('DEBUG: userId: $userId');

      final existing = await cartRef
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .get();

      if (existing.docs.isNotEmpty) {
        print('Removing item from cart');
        await cartRef.doc(existing.docs.first.id).delete();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Removed from cart'),
              backgroundColor: Color(0xFF507B7B),
              duration: Duration(seconds: 1),
            ),
          );
        }
      } else {
        print('Adding item to cart');
        await cartRef.add({
          'userId': userId,
          'itemId': itemId,
          'timestamp': FieldValue.serverTimestamp(),
          'quantity': 1, // Default quantity
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Added to cart'),
              backgroundColor: Color(0xFF507B7B),
              duration: Duration(seconds: 1),
            ),
          );
        }
      }
    } catch (e) {
      print('Error toggling cart: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _toggleWishlist(String itemId) async {
    final userId = FirebaseAuth.instance.currentUser!.uid;
    final wishlistRef = FirebaseFirestore.instance.collection('wishlist');

    try {
      print('Toggling wishlist for itemId: $itemId, userId: $userId');

      final existing = await wishlistRef
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .get();

      if (existing.docs.isNotEmpty) {
        print('Removing item from wishlist');
        await wishlistRef.doc(existing.docs.first.id).delete();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Removed from wishlist'),
              backgroundColor: Color(0xFF507B7B),
              duration: Duration(seconds: 1),
            ),
          );
        }
      } else {
        print('Adding item to wishlist');
        await wishlistRef.add({
          'userId': userId,
          'itemId': itemId,
          'timestamp': FieldValue.serverTimestamp(),
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Added to wishlist'),
              backgroundColor: Color(0xFF507B7B),
              duration: Duration(seconds: 1),
            ),
          );
        }
      }
    } catch (e) {
      print('Error toggling wishlist: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Stream<bool> _isInWishlist(String itemId, String userId) {
    return FirebaseFirestore.instance
        .collection('wishlist')
        .where('userId', isEqualTo: userId)
        .where('itemId', isEqualTo: itemId)
        .snapshots()
        .map((snap) => snap.docs.isNotEmpty);
  }

  Widget _buildHomeContent() {
    final userId = FirebaseAuth.instance.currentUser!.uid;

    Query<Map<String, dynamic>> itemsQuery = FirebaseFirestore.instance
        .collection('items')
        .orderBy('timestamp', descending: true);

    if (selectedCategory != 'All') {
      itemsQuery = itemsQuery.where('category', isEqualTo: selectedCategory);
    }

    return SafeArea(
      child: Container(
        color: const Color(0xFFEDF4F3),
        child: Column(
          children: [
            // 🔍 Search Box
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search items...',
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Color(0xFF507B7B),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),

            // 🧭 Filter + Sort Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF507B7B),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButton<String>(
                        value: selectedCategory,
                        dropdownColor: const Color(0xFF507B7B),
                        style: const TextStyle(color: Colors.white),
                        underline: const SizedBox(),
                        isExpanded: true,
                        items: categories
                            .map(
                              (cat) => DropdownMenuItem(
                                value: cat,
                                child: Text(cat),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => selectedCategory = value!),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF507B7B),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButton<String>(
                        value: selectedSort,
                        dropdownColor: const Color(0xFF507B7B),
                        style: const TextStyle(color: Colors.white),
                        underline: const SizedBox(),
                        isExpanded: true,
                        items: sortOptions
                            .map(
                              (sort) => DropdownMenuItem(
                                value: sort,
                                child: Text(sort),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => selectedSort = value!),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 🛍️ Items List
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: itemsQuery.snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF507B7B),
                      ),
                    );
                  }

                  var items = snapshot.data!.docs.where((doc) {
                    final name = (doc.data()['name'] ?? '')
                        .toString()
                        .toLowerCase();
                    return name.contains(_searchController.text.toLowerCase());
                  }).toList();

                  // Sorting
                  if (selectedSort == 'Price: Low → High') {
                    items.sort(
                      (a, b) => ((a.data()['price'] ?? 0) as num).compareTo(
                        (b.data()['price'] ?? 0) as num,
                      ),
                    );
                  } else if (selectedSort == 'Price: High → Low') {
                    items.sort(
                      (a, b) => ((b.data()['price'] ?? 0) as num).compareTo(
                        (a.data()['price'] ?? 0) as num,
                      ),
                    );
                  } else if (selectedSort == 'Expiry: Soonest First' &&
                      selectedCategory == 'Grocery') {
                    items.sort((a, b) {
                      final expiryA = a.data()['expiryDate'] != null
                          ? (a.data()['expiryDate'] as Timestamp).toDate()
                          : DateTime(2100);
                      final expiryB = b.data()['expiryDate'] != null
                          ? (b.data()['expiryDate'] as Timestamp).toDate()
                          : DateTime(2100);
                      return expiryA.compareTo(expiryB);
                    });
                  }

                  if (items.isEmpty) {
                    return const Center(
                      child: Text(
                        'No items found',
                        style: TextStyle(color: Colors.grey),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final data = item.data();
                      final itemId = item.id;
                      print(
                        'DEBUG Home Item: id=$itemId type=${itemId.runtimeType}',
                      );
                      final name = data['name'] ?? 'Unnamed';
                      final type =
                          (data['type'] ?? data['category'] ?? 'No Type')
                              .toString();
                      final price = data['price'] ?? 0;
                      final category = data['category'] ?? '';
                      final rawUrl = data['imageUrl'];
                      final imageUrl =
                          (rawUrl != null && rawUrl.toString().isNotEmpty)
                          ? rawUrl.toString()
                          : 'https://via.placeholder.com/150';
                      final expiryDate = data['expiryDate'];

                      return StreamBuilder<bool>(
                        stream: _isInWishlist(itemId, userId),
                        builder: (context, snapshot) {
                          final isFav = snapshot.data ?? false;

                          return Card(
                            color: Colors.white,
                            margin: const EdgeInsets.symmetric(
                              vertical: 6,
                              horizontal: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 3,
                            child: ListTile(
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.network(
                                  imageUrl,
                                  width: 50,
                                  height: 50,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Image.asset(
                                        'assets/images/image.jpg',
                                        fit: BoxFit.cover,
                                      ),
                                ),
                              ),
                              title: Text(
                                name,
                                style: const TextStyle(
                                  color: Color(0xFF3A5F5F),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$type • ₹$price',
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 13,
                                    ),
                                  ),
                                  if (category == 'Grocery' &&
                                      expiryDate != null)
                                    Builder(
                                      builder: (context) {
                                        final expiry = (expiryDate as Timestamp)
                                            .toDate();
                                        final daysLeft = expiry
                                            .difference(DateTime.now())
                                            .inDays;
                                        String expiryText;
                                        Color expiryColor;

                                        if (daysLeft < 0) {
                                          expiryText = 'Expired!';
                                          expiryColor = Colors.red;
                                        } else if (daysLeft == 0) {
                                          expiryText = 'Expires today!';
                                          expiryColor = Colors.orange;
                                        } else {
                                          expiryText =
                                              'Expires in $daysLeft days';
                                          expiryColor = daysLeft <= 3
                                              ? Colors.orange
                                              : Colors.green;
                                        }

                                        return Text(
                                          expiryText,
                                          style: TextStyle(
                                            color: expiryColor,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      isFav
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      color: isFav
                                          ? Colors.red
                                          : const Color(0xFF507B7B),
                                    ),
                                    onPressed: () => _toggleWishlist(itemId),
                                  ),
                                  StreamBuilder<QuerySnapshot>(
                                    stream: FirebaseFirestore.instance
                                        .collection('cart')
                                        .where(
                                          'userId',
                                          isEqualTo: FirebaseAuth
                                              .instance
                                              .currentUser!
                                              .uid,
                                        )
                                        .where('itemId', isEqualTo: itemId)
                                        .snapshots(),
                                    builder: (context, cartSnapshot) {
                                      final isInCart =
                                          cartSnapshot.hasData &&
                                          cartSnapshot.data!.docs.isNotEmpty;
                                      return IconButton(
                                        icon: Icon(
                                          isInCart
                                              ? Icons.shopping_cart
                                              : Icons.shopping_cart_outlined,
                                          color: isInCart
                                              ? const Color(0xFF507B7B)
                                              : Colors.grey,
                                        ),
                                        onPressed: () => _toggleCart(itemId),
                                      );
                                    },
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
            ),
          ],
        ),
      ),
    );
  }

  final List<Widget> _otherTabs = const [
    PlaceholderScreen(title: 'Messages'),
    MyListScreen(),
    CartScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final screens = [_buildHomeContent(), ..._otherTabs];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resourcely'),
        backgroundColor: const Color(0xFF507B7B),
        elevation: 0,
        actions: _selectedIndex == 0
            ? [
                IconButton(
                  icon: const Icon(Icons.favorite, color: Colors.white),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const WishlistScreen(),
                      ),
                    );
                  },
                ),
              ]
            : null,
      ),
      body: IndexedStack(index: _selectedIndex, children: screens),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddItemScreen()),
              ),
              backgroundColor: const Color(0xFF507B7B),
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white70,
        onTap: _onBottomNavTap,
        backgroundColor: const Color(0xFF507B7B),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.message), label: 'Messages'),
          BottomNavigationBarItem(icon: Icon(Icons.list), label: 'MyList'),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: 'Cart',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class PlaceholderScreen extends StatelessWidget {
  final String title;
  const PlaceholderScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEDF4F3),
      body: SafeArea(
        child: Center(
          child: Text(
            '$title Screen Coming Soon',
            style: const TextStyle(color: Colors.grey, fontSize: 18),
          ),
        ),
      ),
    );
  }
}
