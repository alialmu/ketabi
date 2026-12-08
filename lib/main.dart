import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

final db = FirebaseFirestore.instance;
final auth = FirebaseAuth.instance;

const primaryColor = Color(0xFF3949AB);
const backgroundColor = Color(0xFFF5F6FA);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const KetabiApp());
}

// ======================================================
// التطبيق الرئيسي
// ======================================================

class KetabiApp extends StatelessWidget {
  const KetabiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'كتابي',
      theme: ThemeData(
        useMaterial3: true,
        primaryColor: primaryColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
        ),
        scaffoldBackgroundColor: backgroundColor,
        fontFamily: 'Arial',
        appBarTheme: const AppBarTheme(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

// ======================================================
// التحقق من تسجيل الدخول
// ======================================================

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: auth.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        return snapshot.hasData
            ? const MainNavigation()
            : const LoginScreen();
      },
    );
  }
}

// ======================================================
// تسجيل الدخول وإنشاء الحساب
// ======================================================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final nameController = TextEditingController();

  bool isRegister = false;
  bool loading = false;

  Future<void> submit() async {
    if (loading) return;

    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    final name = nameController.text.trim();

    if (email.isEmpty ||
        password.isEmpty ||
        (isRegister && name.isEmpty)) {
      showMessage('يرجى تعبئة جميع الحقول');
      return;
    }

    setState(() => loading = true);

    try {
      if (isRegister) {
        if (password.length < 6) {
          throw Exception(
            'كلمة المرور يجب أن تكون 6 أحرف على الأقل',
          );
        }

        final result = await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        await result.user!.updateDisplayName(name);

        await db.collection('users').doc(result.user!.uid).set({
          'name': name,
          'email': email,
          'location': 'لم يتم تحديد الموقع',
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        await auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }
    } on FirebaseAuthException catch (e) {
      showMessage(authErrorMessage(e.code));
    } catch (e) {
      showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  String authErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'لا يوجد حساب بهذا البريد الإلكتروني';
      case 'wrong-password':
      case 'invalid-credential':
        return 'البريد الإلكتروني أو كلمة المرور غير صحيحة';
      case 'email-already-in-use':
        return 'البريد الإلكتروني مستخدم مسبقاً';
      case 'weak-password':
        return 'كلمة المرور ضعيفة';
      case 'invalid-email':
        return 'البريد الإلكتروني غير صحيح';
      case 'network-request-failed':
        return 'تحقق من اتصال الإنترنت';
      default:
        return 'حدث خطأ، حاول مرة أخرى';
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.menu_book_rounded,
                  size: 85,
                  color: primaryColor,
                ),
                const SizedBox(height: 16),
                const Text(
                  'مرحباً بك في كتابي',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'منصتك لبيع وتبادل الكتب الدراسية',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 35),

                if (isRegister) ...[
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'الاسم الكامل',
                      prefixIcon: Icon(Icons.person),
                    ),
                  ),
                  const SizedBox(height: 15),
                ],

                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'البريد الإلكتروني',
                    prefixIcon: Icon(Icons.email),
                  ),
                ),
                const SizedBox(height: 15),

                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'كلمة المرور',
                    prefixIcon: Icon(Icons.lock),
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: loading ? null : submit,
                    child: loading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : Text(
                            isRegister
                                ? 'إنشاء حساب'
                                : 'تسجيل الدخول',
                          ),
                  ),
                ),

                TextButton(
                  onPressed: loading
                      ? null
                      : () {
                          setState(() {
                            isRegister = !isRegister;
                          });
                        },
                  child: Text(
                    isRegister
                        ? 'لديك حساب؟ سجل الدخول'
                        : 'ليس لديك حساب؟ أنشئ حساباً',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================
// التنقل الرئيسي
// ======================================================

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int currentIndex = 0;

  final searchController = TextEditingController();
  String searchText = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      buildHomePage(),
      const OrdersPage(),
      const NotificationsPage(),
      const ProfilePage(),
    ];

    const titles = [
      'تصفح الكتب',
      'الطلبات',
      'الإشعارات',
      'الملف الشخصي',
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            titles[currentIndex],
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'تسجيل الخروج',
              icon: const Icon(Icons.logout),
              onPressed: () => auth.signOut(),
            ),
          ],
        ),
        body: pages[currentIndex],

        floatingActionButton: currentIndex == 0
            ? FloatingActionButton.extended(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                onPressed: addBook,
                icon: const Icon(Icons.add),
                label: const Text('إضافة كتاب'),
              )
            : null,

        bottomNavigationBar: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: (index) {
            setState(() => currentIndex = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'الرئيسية',
            ),
            NavigationDestination(
              icon: Icon(Icons.shopping_bag_outlined),
              selectedIcon: Icon(Icons.shopping_bag),
              label: 'الطلبات',
            ),
            NavigationDestination(
              icon: Icon(Icons.notifications_outlined),
              selectedIcon: Icon(Icons.notifications),
              label: 'الإشعارات',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'حسابي',
            ),
          ],
        ),
      ),
    );
  }

  // ====================================================
  // الصفحة الرئيسية والكتب
  // ====================================================

  Widget buildHomePage() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: searchController,
            onChanged: (value) {
              setState(() => searchText = value.trim());
            },
            decoration: InputDecoration(
              hintText: 'ابحث عن كتاب أو مقرر...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  searchController.clear();
                  setState(() => searchText = '');
                },
              ),
            ),
          ),
        ),

        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              'الكتب المتاحة',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),

        const SizedBox(height: 8),

        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: db.collection('books')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text('حدث خطأ في تحميل الكتب'),
                );
              }

              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final books = snapshot.data!.docs.where((doc) {
                final data =
                    doc.data() as Map<String, dynamic>;

                final title = (data['title'] ?? '').toString();
                final course = (data['course'] ?? '').toString();
                final author = (data['author'] ?? '').toString();

                return title.contains(searchText) ||
                    course.contains(searchText) ||
                    author.contains(searchText);
              }).toList();

              if (books.isEmpty) {
                return const Center(
                  child: Text('لا توجد كتب متاحة حالياً'),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: books.length,
                itemBuilder: (context, index) {
                  final doc = books[index];
                  final book =
                      doc.data() as Map<String, dynamic>;

                  final isOwner =
                      book['ownerId'] == auth.currentUser!.uid;

                  final type = book['type'] ?? 'للبيع';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(14),

                      leading: Container(
                        width: 48,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.indigo.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.menu_book,
                          color: primaryColor,
                          size: 28,
                        ),
                      ),

                      title: Text(
                        book['title'] ?? '',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            if ((book['author'] ?? '')
                                .toString().isNotEmpty)
                              Text('المؤلف: ${book['author']}'),
                            Text('المقرر: ${book['course'] ?? ''}'),
                            Text('الحالة: ${book['condition'] ?? ''}'),
                            Text(
                              type == 'للبيع'
                                  ? 'السعر: ${book['price'] ?? 0} ريال'
                                  : 'متاح للتبادل',
                            ),
                            Text(
                              'الناشر: ${book['ownerName'] ?? 'طالب'}',
                            ),
                          ],
                        ),
                      ),

                      trailing: isOwner
                          ? IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () => deleteBook(doc.id),
                            )
                          : IconButton(
                              icon: const Icon(
                                Icons.shopping_bag_outlined,
                                color: primaryColor,
                              ),
                              tooltip: type == 'للبيع'
    ? 'طلب شراء'
    : 'طلب تبادل',
                              onPressed: () {
                                createBookRequest(doc.id, book);
                              },
                            ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // ====================================================
  // إضافة كتاب
  // ====================================================

  Future<void> addBook() async {
    final titleController = TextEditingController();
    final authorController = TextEditingController();
    final courseController = TextEditingController();
    final priceController = TextEditingController();

    String condition = 'ممتازة';
    String type = 'للبيع';

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              title: const Text('إضافة كتاب جديد'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'اسم الكتاب',
                      ),
                    ),
                    const SizedBox(height: 10),

                    TextField(
                      controller: authorController,
                      decoration: const InputDecoration(
                        labelText: 'اسم المؤلف',
                      ),
                    ),
                    const SizedBox(height: 10),

                    TextField(
                      controller: courseController,
                      decoration: const InputDecoration(
                        labelText: 'اسم المقرر',
                      ),
                    ),
                    const SizedBox(height: 10),

                    DropdownButtonFormField<String>(
                      value: type,
                      decoration: const InputDecoration(
                        labelText: 'نوع العرض',
                      ),
                      items: ['للبيع', 'للتبادل'].map((v) {
                        return DropdownMenuItem(
                          value: v,
                          child: Text(v),
                        );
                      }).toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setDialogState(() => type = v);
                        }
                      },
                    ),

                    if (type == 'للبيع') ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: priceController,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'السعر بالريال',
                        ),
                      ),
                    ],

                    const SizedBox(height: 10),

                    DropdownButtonFormField<String>(
                      value: condition,
                      decoration: const InputDecoration(
                        labelText: 'حالة الكتاب',
                      ),
                      items: [
                        'ممتازة',
                        'جيدة جداً',
                        'جيدة',
                      ].map((v) {
                        return DropdownMenuItem(
                          value: v,
                          child: Text(v),
                        );
                      }).toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setDialogState(() => condition = v);
                        }
                      },
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('إلغاء'),
                ),

                ElevatedButton(
                  onPressed: () async {
                    final title = titleController.text.trim();
                    final author = authorController.text.trim();
                    final course = courseController.text.trim();

                    final price = type == 'للبيع'
                        ? double.tryParse(
                            priceController.text.trim(),
                          )
                        : 0.0;

                    if (title.isEmpty ||
                        course.isEmpty ||
                        (type == 'للبيع' &&
                            (price == null || price < 0))) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تأكد من صحة البيانات'),
                        ),
                      );
                      return;
                    }

                    try {
                      final user = auth.currentUser!;

                      await db.collection('books').add({
                        'title': title,
                        'author': author,
                        'course': course,
                        'price': price,
                        'type': type,
                        'condition': condition,
                        'ownerId': user.uid,
                        'ownerName': user.displayName ?? 'طالب',
                        'imageUrl': null,
                        'createdAt':
                            FieldValue.serverTimestamp(),
                      });

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                      }

                      if (mounted) {
                        ScaffoldMessenger.of(this.context)
                            .showSnackBar(
                          const SnackBar(
                            content: Text('تم نشر الكتاب بنجاح'),
                          ),
                        );
                      }
                    } catch (e) {
                      if (dialogContext.mounted) {
                        ScaffoldMessenger.of(dialogContext)
                            .showSnackBar(
                          SnackBar(
                            content: Text('تعذر نشر الكتاب: $e'),
                          ),
                        );
                      }
                    }
                  },
                  child: const Text('نشر الكتاب'),
                ),
              ],
            ),
          );
        },
      ),
    );

    titleController.dispose();
    authorController.dispose();
    courseController.dispose();
    priceController.dispose();
  }

  // ====================================================
  // حذف كتاب
  // ====================================================

  Future<void> deleteBook(String bookId) async {
    try {
      final doc = await db.collection('books').doc(bookId).get();

      if (!doc.exists ||
          doc.data()?['ownerId'] != auth.currentUser!.uid) {
        throw Exception('لا يمكنك حذف هذا الكتاب');
      }

      await doc.reference.delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حذف الكتاب')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر حذف الكتاب: $e')),
        );
      }
    }
  }

  // ====================================================
  // إرسال طلب شراء أو تبادل
  // ====================================================

Future<void> createBookRequest(
  String bookId,
  Map<String, dynamic> book,
) async {
  final user = auth.currentUser;

  if (user == null) return;

  if (book['ownerId'] == user.uid) {
    return;
  }

  final requestId = '${user.uid}_$bookId';
  final requestRef = db.collection('orders').doc(requestId);

  try {
    final existing = await requestRef.get();

    if (existing.exists) {
      final oldStatus = existing.data()?['status'];

      if (oldStatus != 'rejected') {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('سبق أن أرسلت طلباً لهذا الكتاب'),
          ),
        );
        return;
      }
    }

    final batch = db.batch();
    final notificationRef = db.collection('notifications').doc();

    if (existing.exists) {
      // إعادة إرسال الطلب بعد رفضه
      batch.update(requestRef, {
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      // إنشاء طلب جديد
      batch.set(requestRef, {
        'bookId': bookId,
        'bookTitle': book['title'] ?? '',
        'bookType': book['type'] ?? 'للبيع',
        'price': book['price'] ?? 0,
        'ownerId': book['ownerId'],
        'ownerName': book['ownerName'] ?? 'طالب',
        'requesterId': user.uid,
        'requesterName': user.displayName ?? 'طالب',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    // إشعار صاحب الكتاب
    batch.set(notificationRef, {
      'recipientId': book['ownerId'],
      'senderId': user.uid,
      'senderName': user.displayName ?? 'طالب',
      'message': 'لديك طلب جديد على كتاب ${book['title']}',
      'type': 'request',
      'requestId': requestId,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم إرسال طلبك بنجاح'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تعذر إرسال الطلب: $e'),
      ),
    );
  }
}
}
// ======================================================
// صفحة الطلبات
// ======================================================

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  String statusText(String status) {
    switch (status) {
      case 'accepted':
        return 'تم قبول الطلب';
      case 'rejected':
        return 'تم رفض الطلب';
      default:
        return 'قيد الانتظار';
    }
  }

  Color statusColor(String status) {
    switch (status) {
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  Future<void> updateRequest(
    BuildContext context,
    String requestId,
    Map<String, dynamic> data,
    String status,
  ) async {
    try {
      final user = auth.currentUser!;

      if (data['ownerId'] != user.uid) {
        throw Exception('غير مسموح لك بتعديل هذا الطلب');
      }

      if (data['status'] != 'pending') {
        throw Exception('تمت معالجة هذا الطلب مسبقاً');
      }

      final batch = db.batch();

      final requestRef =
          db.collection('orders').doc(requestId);

      final notificationRef =
          db.collection('notifications').doc();

      batch.update(requestRef, {
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      batch.set(notificationRef, {
        'recipientId': data['requesterId'],
        'senderId': user.uid,
        'senderName': user.displayName ?? 'طالب',
        'message': status == 'accepted'
            ? 'تم قبول طلبك لكتاب ${data['bookTitle']}'
            : 'تم رفض طلبك لكتاب ${data['bookTitle']}',
        'type': 'request_update',
        'requestId': requestId,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == 'accepted'
                  ? 'تم قبول الطلب'
                  : 'تم رفض الطلب',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = auth.currentUser!.uid;

    return StreamBuilder<QuerySnapshot>(
      stream: db.collection('orders')
          .where('ownerId', isEqualTo: myId)
          .snapshots(),
      builder: (context, incomingSnapshot) {
        if (incomingSnapshot.hasError) {
          return const Center(
            child: Text('تعذر تحميل الطلبات'),
          );
        }

        if (!incomingSnapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        return StreamBuilder<QuerySnapshot>(
          stream: db.collection('orders')
              .where('requesterId', isEqualTo: myId)
              .snapshots(),
          builder: (context, outgoingSnapshot) {
            if (outgoingSnapshot.hasError) {
              return const Center(
                child: Text('تعذر تحميل طلباتك'),
              );
            }

            if (!outgoingSnapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final allorders =
                <String, QueryDocumentSnapshot>{};

            for (final doc in incomingSnapshot.data!.docs) {
              allorders[doc.id] = doc;
            }

            for (final doc in outgoingSnapshot.data!.docs) {
              allorders[doc.id] = doc;
            }

            final orders = allorders.values.toList();

            orders.sort((a, b) {
              final aData =
                  a.data() as Map<String, dynamic>;
              final bData =
                  b.data() as Map<String, dynamic>;

              final aTime = aData['createdAt'] as Timestamp?;
              final bTime = bData['createdAt'] as Timestamp?;

              return (bTime?.millisecondsSinceEpoch ?? 0)
                  .compareTo(
                aTime?.millisecondsSinceEpoch ?? 0,
              );
            });

            if (orders.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.shopping_bag_outlined,
                      size: 65,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'لا توجد طلبات حتى الآن',
                      style: TextStyle(
                        fontSize: 17,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final doc = orders[index];

                final data =
                    doc.data() as Map<String, dynamic>;

                final isOwner = data['ownerId'] == myId;
                final status =
                    (data['status'] ?? 'pending').toString();

                final isSale = data['bookType'] == 'للبيع';
                final canRespond =
                    isOwner && status == 'pending';

                return Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.menu_book,
                              color: primaryColor,
                              size: 30,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                data['bookTitle'] ?? 'كتاب',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        Text(
                          isSale
                              ? 'نوع الطلب: شراء'
                              : 'نوع الطلب: تبادل',
                        ),

                        if (isSale)
                          Text(
                            'السعر: ${data['price'] ?? 0} ريال',
                          ),

                        const SizedBox(height: 5),

                        Text(
                          isOwner
                              ? 'مقدم الطلب: ${data['requesterName'] ?? 'طالب'}'
                              : 'صاحب الكتاب: ${data['ownerName'] ?? 'طالب'}',
                        ),

                        const SizedBox(height: 12),

                        Row(
                          children: [
                            const Text('حالة الطلب: '),
                            Text(
                              statusText(status),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: statusColor(status),
                              ),
                            ),
                          ],
                        ),

                        if (canRespond) ...[
                          const SizedBox(height: 14),

                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () {
                                    updateRequest(
                                      context,
                                      doc.id,
                                      data,
                                      'accepted',
                                    );
                                  },
                                  icon: const Icon(Icons.check),
                                  label: const Text('قبول'),
                                ),
                              ),

                              const SizedBox(width: 10),

                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () {
                                    updateRequest(
                                      context,
                                      doc.id,
                                      data,
                                      'rejected',
                                    );
                                  },
                                  icon: const Icon(Icons.close),
                                  label: const Text('رفض'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

// ======================================================
// صفحة الإشعارات
// ======================================================

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final myId = auth.currentUser!.uid;

    return StreamBuilder<QuerySnapshot>(
      stream: db.collection('notifications')
          .where('recipientId', isEqualTo: myId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('تعذر تحميل الإشعارات'),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final notifications = snapshot.data!.docs.toList();

        notifications.sort((a, b) {
          final aTime =
              (a.data() as Map<String, dynamic>)['createdAt']
                  as Timestamp?;
          final bTime =
              (b.data() as Map<String, dynamic>)['createdAt']
                  as Timestamp?;

          return (bTime?.millisecondsSinceEpoch ?? 0)
              .compareTo(
            aTime?.millisecondsSinceEpoch ?? 0,
          );
        });

        if (notifications.isEmpty) {
          return const Center(
            child: Text('لا توجد إشعارات حالياً'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: notifications.length,
          itemBuilder: (context, index) {
            final doc = notifications[index];
            final data =
                doc.data() as Map<String, dynamic>;

            final isRead = data['read'] == true;

            return Card(
              color: isRead
                  ? Colors.white
                  : Colors.indigo.shade50,
              child: ListTile(
                leading: Icon(
                  Icons.notifications_active,
                  color: isRead ? Colors.grey : primaryColor,
                ),
                title: Text(
                  data['message'] ?? 'إشعار جديد',
                ),
                subtitle: Text(
                  isRead ? 'تمت القراءة' : 'جديد',
                ),
                onTap: () async {
                  try {
                    if (!isRead) {
                      await doc.reference.update({
                        'read': true,
                      });
                    }

                    if (!context.mounted) return;

                    if (data['type'] == 'request' ||
                        data['type'] == 'request_update') {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'يمكنك متابعة تفاصيل الطلب من صفحة الطلبات',
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('حدث خطأ: $e')),
                      );
                    }
                  }
                },
              ),
            );
          },
        );
      },
    );
  }
}

// ======================================================
// الملف الشخصي والموقع
// ======================================================

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final locationController = TextEditingController();

  Future<void> editProfile(
    Map<String, dynamic> data,
  ) async {
    final user = auth.currentUser!;

    final nameController = TextEditingController(
      text: data['name'] ?? user.displayName ?? '',
    );

    locationController.text =
        data['location'] ?? 'لم يتم تحديد الموقع';

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('تعديل الملف الشخصي'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'اسم الطالب',
                      prefixIcon: Icon(Icons.person),
                    ),
                  ),

                  const SizedBox(height: 12),

                  TextField(
                    controller: locationController,
                    decoration: const InputDecoration(
                      labelText: 'الموقع أو الجامعة',
                      prefixIcon: Icon(Icons.location_on),
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'اقتراحات للموقع:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Wrap(
                    spacing: 6,
                    children: [
                      'جامعة الملك فيصل',
                      'الكلية التقنية بالأحساء',
                      'المبرز - الراشدية',
                    ].map((location) {
                      return ActionChip(
                        label: Text(location),
                        onPressed: () {
                          locationController.text = location;
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('إلغاء'),
              ),

              ElevatedButton(
                onPressed: () async {
                  final name = nameController.text.trim();
                  final location =
                      locationController.text.trim();

                  if (name.isEmpty || location.isEmpty) return;

                  try {
                    await user.updateDisplayName(name);

                    await db.collection('users').doc(user.uid).set({
                      'name': name,
                      'email': user.email,
                      'location': location,
                    }, SetOptions(merge: true));

                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                    }

                    if (mounted) {
                      ScaffoldMessenger.of(this.context)
                          .showSnackBar(
                        const SnackBar(
                          content: Text(
                            'تم تحديث الملف الشخصي',
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    if (dialogContext.mounted) {
                      ScaffoldMessenger.of(dialogContext)
                          .showSnackBar(
                        SnackBar(content: Text('حدث خطأ: $e')),
                      );
                    }
                  }
                },
                child: const Text('حفظ'),
              ),
            ],
          ),
        );
      },
    );

    nameController.dispose();
  }

  @override
  void dispose() {
    locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = auth.currentUser!;

    return StreamBuilder<DocumentSnapshot>(
      stream: db.collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data()
            as Map<String, dynamic>? ?? {};

        final name =
            data['name'] ?? user.displayName ?? 'طالب';

        final location =
            data['location'] ?? 'لم يتم تحديد الموقع';

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 20),

            const Center(
              child: CircleAvatar(
                radius: 48,
                backgroundColor: Color(0xFFE8EAF6),
                child: Icon(
                  Icons.person,
                  size: 55,
                  color: primaryColor,
                ),
              ),
            ),

            const SizedBox(height: 15),

            Center(
              child: Text(
                name,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 5),

            Center(
              child: Text(
                user.email ?? '',
                style: const TextStyle(color: Colors.grey),
              ),
            ),

            const SizedBox(height: 25),

            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.location_on,
                  color: primaryColor,
                ),
                title: const Text('الموقع الجغرافي'),
                subtitle: Text(location),
                trailing: const Icon(Icons.edit),
                onTap: () => editProfile(data),
              ),
            ),

            const SizedBox(height: 10),

            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.email,
                  color: primaryColor,
                ),
                title: const Text('البريد الإلكتروني'),
                subtitle: Text(user.email ?? ''),
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(14),
              ),
              onPressed: () => editProfile(data),
              icon: const Icon(Icons.edit),
              label: const Text('تعديل الملف الشخصي'),
            ),

            const SizedBox(height: 10),

            OutlinedButton.icon(
              onPressed: () => auth.signOut(),
              icon: const Icon(Icons.logout),
              label: const Text('تسجيل الخروج'),
            ),
          ],
        );
      },
    );
  }
}