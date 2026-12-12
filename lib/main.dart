import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

final db = FirebaseFirestore.instance;
final auth = FirebaseAuth.instance;

const primaryColor = Color(0xFF245B4A);
const backgroundColor = Color(0xFFF5F6F2);

const categories = [
  'غرف نوم',
  'كنب ومجالس',
  'طاولات',
  'كراسي',
  'خزائن',
  'أثاث مكتبي',
  'أجهزة منزلية',
  'أخرى',
];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const AthathiApp());
}

void msg(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(text)),
  );
}

// ======================= التطبيق =======================

class AthathiApp extends StatelessWidget {
  const AthathiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'أثاثي',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Arial',
        scaffoldBackgroundColor: backgroundColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          primary: primaryColor,
          surface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: backgroundColor,
          foregroundColor: Color(0xFF20352D),
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleTextStyle: TextStyle(
            color: Color(0xFF20352D),
            fontSize: 21,
            fontWeight: FontWeight.w800,
            fontFamily: 'Arial',
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Color(0xFFE8ECE7)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          hintStyle: const TextStyle(color: Color(0xFF9AA59E)),
          labelStyle: const TextStyle(color: Color(0xFF65736B)),
          prefixIconColor: primaryColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE4EAE4)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE4EAE4)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: primaryColor, width: 1.5),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, fontFamily: 'Arial'),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: primaryColor,
            side: const BorderSide(color: Color(0xFFD5E1D9)),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          elevation: 8,
          height: 72,
          indicatorColor: const Color(0xFFDCEBE2),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              color: selected ? primaryColor : const Color(0xFF89948D),
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? primaryColor : const Color(0xFF89948D),
          )),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

// ======================= التحقق من تسجيل الدخول =======================

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: auth.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return snapshot.hasData
            ? const MainNavigation()
            : const LoginScreen();
      },
    );
  }
}

// ======================= تسجيل الدخول =======================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();

  bool register = false;
  bool loading = false;

  Future<void> submit() async {
    if (loading) return;

    if (email.text.trim().isEmpty ||
        password.text.isEmpty ||
        (register && name.text.trim().isEmpty)) {
      msg(context, 'يرجى تعبئة جميع الحقول');
      return;
    }

    setState(() => loading = true);

    try {
      if (register) {
        if (password.text.length < 6) {
          throw Exception(
            'كلمة المرور يجب أن تكون 6 أحرف على الأقل',
          );
        }

        final result = await auth.createUserWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        );

        await result.user!.updateDisplayName(name.text.trim());

        await db.collection('users').doc(result.user!.uid).set({
          'name': name.text.trim(),
          'email': email.text.trim(),
          'location': 'لم يتم تحديد الموقع',
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        await auth.signInWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
    } on FirebaseAuthException catch (e) {
      msg(context, authMessage(e.code));
    } catch (e) {
      msg(context, e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String authMessage(String code) {
    switch (code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'البريد الإلكتروني أو كلمة المرور غير صحيحة';
      case 'email-already-in-use':
        return 'البريد الإلكتروني مستخدم مسبقاً';
      case 'weak-password':
        return 'كلمة المرور ضعيفة';
      case 'invalid-email':
        return 'البريد الإلكتروني غير صحيح';
      default:
        return 'تعذر تسجيل الدخول، حاول مرة أخرى';
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFEAF2EC), backgroundColor, backgroundColor],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.78),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: const Color(0xFFE1EAE2)),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 92,
                              height: 92,
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCEBE2),
                                borderRadius: BorderRadius.circular(28),
                              ),
                              child: const Icon(Icons.chair_alt_rounded, size: 54, color: primaryColor),
                            ),
                            const SizedBox(height: 18),
                            const Text('أثاثي', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: primaryColor)),
                            const SizedBox(height: 7),
                            Text(
                              register ? 'أنشئ حسابك وابدأ رحلتك' : 'أثاثك يجد مكانه الجديد',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 14, color: Color(0xFF718078)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        register ? 'حساب جديد' : 'مرحباً بعودتك',
                        style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: Color(0xFF20352D)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        register ? 'أدخل بياناتك لإنشاء حساب في أثاثي.' : 'سجل دخولك لتصفح الإعلانات والطلبات.',
                        style: const TextStyle(color: Color(0xFF7D8981)),
                      ),
                      const SizedBox(height: 22),
                      if (register) ...[
                        TextField(
                          controller: name,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(labelText: 'الاسم الكامل', prefixIcon: Icon(Icons.person_outline_rounded)),
                        ),
                        const SizedBox(height: 13),
                      ],
                      TextField(
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.alternate_email_rounded)),
                      ),
                      const SizedBox(height: 13),
                      TextField(
                        controller: password,
                        obscureText: true,
                        onSubmitted: (_) => loading ? null : submit(),
                        decoration: const InputDecoration(labelText: 'كلمة المرور', prefixIcon: Icon(Icons.lock_outline_rounded)),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 54,
                        child: ElevatedButton(
                          onPressed: loading ? null : submit,
                          child: loading
                              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                              : Text(register ? 'إنشاء الحساب' : 'تسجيل الدخول'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: loading ? null : () => setState(() => register = !register),
                        child: Text(
                          register ? 'لديك حساب بالفعل؟ تسجيل الدخول' : 'مستخدم جديد؟ أنشئ حساباً',
                          style: const TextStyle(color: primaryColor, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ======================= التنقل الرئيسي والعدادات =======================

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser!.uid;

    final pages = [
      const FurniturePage(),
      const OrdersPage(),
      const ChatsPage(),
      const NotificationsPage(),
      const ProfilePage(),
    ];

    const titles = [
      'تصفح الأثاث',
      'الطلبات',
      'المحادثات',
      'الإشعارات',
      'حسابي',
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titles[index]),
              const Text(
                'أثاثي | بيع وتبادل الأثاث بسهولة',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Color(0xFF89948D)),
              ),
            ],
          ),
          actions: [
            IconButton(
              style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: primaryColor),
              icon: const Icon(Icons.logout_rounded, size: 20),
              tooltip: 'تسجيل الخروج',
              onPressed: () => auth.signOut(),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: pages[index],
        floatingActionButton: index == 0
            ? FloatingActionButton.extended(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                onPressed: () => addFurniture(context),
                icon: const Icon(Icons.add),
                label: const Text('إضافة إعلان'),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (v) {
            setState(() => index = v);
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.chair_outlined),
              selectedIcon: Icon(Icons.chair),
              label: 'الأثاث',
            ),
            const NavigationDestination(
              icon: Icon(Icons.shopping_bag_outlined),
              label: 'الطلبات',
            ),
            NavigationDestination(
              icon: StreamBuilder<QuerySnapshot>(
                stream: db.collection('chats')
                    .where('participants', arrayContains: uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  int count = 0;

                  if (snapshot.hasData) {
                    for (final doc in snapshot.data!.docs) {
                      final data =
                          doc.data() as Map<String, dynamic>;

                      final unreadCounts = Map<String, dynamic>.from(
                        data['unreadCounts'] ?? {},
                      );

                      count +=
                          (unreadCounts[uid] as num?)?.toInt() ?? 0;
                    }
                  }

                  return Badge(
                    isLabelVisible: count > 0,
                    label: Text('$count'),
                    child: const Icon(Icons.chat_bubble_outline),
                  );
                },
              ),
              label: 'المحادثات',
            ),
            NavigationDestination(
              icon: StreamBuilder<QuerySnapshot>(
                stream: db.collection('notifications')
                    .where('recipientId', isEqualTo: uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  int count = 0;

                  if (snapshot.hasData) {
                    count = snapshot.data!.docs.where((doc) {
                      final data =
                          doc.data() as Map<String, dynamic>;
                      return data['read'] != true;
                    }).length;
                  }

                  return Badge(
                    isLabelVisible: count > 0,
                    label: Text('$count'),
                    child: const Icon(
                      Icons.notifications_outlined,
                    ),
                  );
                },
              ),
              label: 'الإشعارات',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              label: 'حسابي',
            ),
          ],
        ),
      ),
    );
  }
}

Widget _infoChip(IconData icon, String label) {
  return Flexible(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(color: const Color(0xFFF0F5F1), borderRadius: BorderRadius.circular(30)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: primaryColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(label, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Color(0xFF4D6256), fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    ),
  );
}

// ======================= الإعلانات =======================

class FurniturePage extends StatefulWidget {
  const FurniturePage({super.key});

  @override
  State<FurniturePage> createState() => _FurniturePageState();
}

class _FurniturePageState extends State<FurniturePage> {
  final search = TextEditingController();
  String query = '';

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(14, 12, 14, 4),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF245B4A), Color(0xFF39745F)],
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('جدّد مساحتك، بذكاء', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                    SizedBox(height: 7),
                    Text('اكتشف قطع أثاث مميزة للبيع أو التبادل', style: TextStyle(color: Color(0xFFE2EEE7), fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const Icon(Icons.weekend_rounded, color: Color(0xFFDCEBE2), size: 52),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
          child: TextField(
            controller: search,
            onChanged: (v) => setState(() => query = v.trim()),
            decoration: InputDecoration(
              hintText: 'ابحث عن قطعة أثاث أو تصنيف...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIconColor: primaryColor,
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  search.clear();
                  setState(() => query = '');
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
              'الإعلانات المتاحة',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: db.collection('furniture')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text('تعذر تحميل الإعلانات'),
                );
              }

              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final items = snapshot.data!.docs.where((doc) {
                final d = doc.data() as Map<String, dynamic>;

                return (d['title'] ?? '').toString().contains(query) ||
                    (d['category'] ?? '').toString().contains(query) ||
                    (d['description'] ?? '').toString().contains(query);
              }).toList();

              if (items.isEmpty) {
                return const Center(
                  child: Text('لا توجد إعلانات حالياً'),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final doc = items[i];
                  final d = doc.data() as Map<String, dynamic>;

                  final isOwner =
                      d['ownerId'] == auth.currentUser!.uid;
                  final isSale = d['type'] == 'للبيع';
                  final imageUrl =
                      (d['imageUrl'] ?? '').toString().trim();

                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (imageUrl.isNotEmpty)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                imageUrl,
                                height: 190,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (
                                  context,
                                  error,
                                  stackTrace,
                                ) {
                                  return Container(
                                    height: 190,
                                    width: double.infinity,
                                    color: const Color(0xFFE7EFEA),
                                    child: const Icon(
                                      Icons.broken_image,
                                      size: 55,
                                      color: primaryColor,
                                    ),
                                  );
                                },
                              ),
                            )
                          else
                            Container(
                              height: 175,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE7EFEA),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.chair_alt_rounded,
                                color: primaryColor,
                                size: 72,
                              ),
                            ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  d['title'] ?? 'قطعة أثاث',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (isOwner)
                                IconButton(
                                  onPressed: () =>
                                      deleteFurniture(context, doc.id),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              _infoChip(Icons.category_outlined, (d['category'] ?? '').toString()),
                              const SizedBox(width: 7),
                              _infoChip(Icons.verified_outlined, (d['condition'] ?? '').toString()),
                            ],
                          ),
                          if ((d['description'] ?? '').toString().isNotEmpty) ...[
                            const SizedBox(height: 9),
                            Text(
                              d['description'].toString(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Color(0xFF748078), height: 1.5),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Row(
                            children: const [
                              Icon(
                                Icons.straighten,
                                size: 18,
                                color: primaryColor,
                              ),
                              SizedBox(width: 5),
                              Text(
                                'أبعاد الأثاث:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Text('الطول: ${d['length'] ?? '-'} سم'),
                          Text('العرض: ${d['width'] ?? '-'} سم'),
                          Text('الارتفاع: ${d['height'] ?? '-'} سم'),
                          const SizedBox(height: 6),
                          Text(
                            isSale
                                ? 'السعر: ${d['price'] ?? 0} ريال'
                                : 'متاح للتبادل',
                          ),
                          Text('المعلن: ${d['ownerName'] ?? 'مستخدم'}'),
                          if (!isOwner) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () =>
                                    createFurnitureRequest(
                                  context,
                                  doc.id,
                                  d,
                                ),
                                icon: const Icon(Icons.shopping_bag),
                                label: Text(
                                  isSale ? 'طلب شراء' : 'طلب تبادل',
                                ),
                              ),
                            ),
                          ],
                        ],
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
}

// ======================= إضافة إعلان =======================

Future<void> addFurniture(BuildContext context) async {
  final title = TextEditingController();
  final description = TextEditingController();
  final price = TextEditingController();
  final imageUrl = TextEditingController();

  final length = TextEditingController();
  final width = TextEditingController();
  final height = TextEditingController();

  String category = categories.first;
  String condition = 'جيد';
  String type = 'للبيع';

  try {
    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('إضافة قطعة أثاث'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: title,
                    decoration: const InputDecoration(
                      labelText: 'اسم قطعة الأثاث',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: category,
                    decoration: const InputDecoration(
                      labelText: 'التصنيف',
                    ),
                    items: categories.map((v) {
                      return DropdownMenuItem<String>(
                        value: v,
                        child: Text(v),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: description,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'وصف الأثاث (اختياري)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: imageUrl,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'رابط صورة الأثاث (اختياري)',
                      hintText: 'https://example.com/image.jpg',
                      prefixIcon: Icon(Icons.image),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: length,
                    keyboardType:
                        const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'الطول (سم)',
                      prefixIcon: Icon(Icons.straighten),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: width,
                    keyboardType:
                        const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'العرض (سم)',
                      prefixIcon: Icon(Icons.straighten),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: height,
                    keyboardType:
                        const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'الارتفاع (سم)',
                      prefixIcon: Icon(Icons.height),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: type,
                    decoration: const InputDecoration(
                      labelText: 'نوع العرض',
                    ),
                    items: const ['للبيع', 'للتبادل'].map((v) {
                      return DropdownMenuItem<String>(
                        value: v,
                        child: Text(v),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => type = v);
                    },
                  ),
                  if (type == 'للبيع') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: price,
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
                      labelText: 'حالة الأثاث',
                    ),
                    items: const [
                      'جديد',
                      'ممتاز',
                      'جيد جداً',
                      'جيد',
                      'يحتاج إلى إصلاح',
                    ].map((v) {
                      return DropdownMenuItem<String>(
                        value: v,
                        child: Text(v),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => condition = v);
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
                  final itemName = title.text.trim();

                  final itemLength =
                      double.tryParse(length.text.trim());
                  final itemWidth =
                      double.tryParse(width.text.trim());
                  final itemHeight =
                      double.tryParse(height.text.trim());

                  final amount = type == 'للبيع'
                      ? double.tryParse(price.text.trim())
                      : 0.0;

                  final enteredImageUrl = imageUrl.text.trim();
                  final parsedImageUrl =
                      Uri.tryParse(enteredImageUrl);

                  final validImageUrl = enteredImageUrl.isEmpty ||
                      (parsedImageUrl != null &&
                          parsedImageUrl.hasAuthority &&
                          (parsedImageUrl.scheme == 'http' ||
                              parsedImageUrl.scheme == 'https'));

                  if (itemName.isEmpty ||
                      itemLength == null ||
                      itemLength <= 0 ||
                      itemWidth == null ||
                      itemWidth <= 0 ||
                      itemHeight == null ||
                      itemHeight <= 0 ||
                      (type == 'للبيع' &&
                          (amount == null || amount < 0)) ||
                      !validImageUrl) {
                    msg(
                      context,
                      'تحقق من الاسم والأبعاد والسعر ورابط الصورة',
                    );
                    return;
                  }

                  try {
                    final user = auth.currentUser!;

                    await db.collection('furniture').add({
                      'title': itemName,
                      'category': category,
                      'description': description.text.trim(),
                      'length': itemLength,
                      'width': itemWidth,
                      'height': itemHeight,
                      'price': amount,
                      'type': type,
                      'condition': condition,
                      'imageUrl': enteredImageUrl,
                      'ownerId': user.uid,
                      'ownerName': user.displayName ?? 'مستخدم',
                      'createdAt': FieldValue.serverTimestamp(),
                    });

                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                    }

                    if (context.mounted) {
                      msg(context, 'تم نشر الإعلان بنجاح');
                    }
                  } catch (e) {
                    if (dialogContext.mounted) {
                      msg(dialogContext, 'تعذر نشر الإعلان: $e');
                    }
                  }
                },
                child: const Text('نشر الإعلان'),
              ),
            ],
          ),
        ),
      ),
    );
  } finally {
    title.dispose();
    description.dispose();
    price.dispose();
    imageUrl.dispose();
    length.dispose();
    width.dispose();
    height.dispose();
  }
}

// ======================= حذف إعلان =======================

Future<void> deleteFurniture(
  BuildContext context,
  String id,
) async {
  try {
    final ref = db.collection('furniture').doc(id);
    final doc = await ref.get();

    if (!doc.exists ||
        doc.data()?['ownerId'] != auth.currentUser!.uid) {
      throw Exception('لا يمكنك حذف هذا الإعلان');
    }

    await ref.delete();

    if (context.mounted) {
      msg(context, 'تم حذف الإعلان');
    }
  } catch (e) {
    if (context.mounted) {
      msg(context, 'تعذر الحذف: $e');
    }
  }
}

// ======================= إنشاء الطلبات =======================

Future<void> createFurnitureRequest(
  BuildContext context,
  String furnitureId,
  Map<String, dynamic> item,
) async {
  final user = auth.currentUser!;

  if (item['ownerId'] == user.uid) return;

  final requestId = '${user.uid}_$furnitureId';
  final ref = db.collection('orders').doc(requestId);

  try {
    final old = await ref.get();

    if (old.exists && old.data()?['status'] != 'rejected') {
      msg(context, 'سبق أن أرسلت طلباً لهذا الإعلان');
      return;
    }

    final batch = db.batch();

    if (old.exists) {
      batch.update(ref, {
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      batch.set(ref, {
        'furnitureId': furnitureId,
        'furnitureTitle': item['title'] ?? '',
        'furnitureType': item['type'] ?? 'للبيع',
        'price': item['price'] ?? 0,
        'ownerId': item['ownerId'],
        'ownerName': item['ownerName'] ?? 'مستخدم',
        'requesterId': user.uid,
        'requesterName': user.displayName ?? 'مستخدم',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    final notification =
        db.collection('notifications').doc();

    batch.set(notification, {
      'recipientId': item['ownerId'],
      'senderId': user.uid,
      'senderName': user.displayName ?? 'مستخدم',
      'message': 'لديك طلب جديد على ${item['title']}',
      'type': 'request',
      'requestId': requestId,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();

    if (context.mounted) {
      msg(context, 'تم إرسال الطلب');
    }
  } catch (e) {
    if (context.mounted) {
      msg(context, 'تعذر إرسال الطلب: $e');
    }
  }
}

// ======================= الطلبات =======================

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  Future<void> updateOrder(
    BuildContext context,
    String id,
    Map<String, dynamic> data,
    String status,
  ) async {
    try {
      final user = auth.currentUser!;

      if (data['ownerId'] != user.uid ||
          data['status'] != 'pending') {
        throw Exception('لا يمكن تعديل هذا الطلب');
      }

      final batch = db.batch();

      batch.update(db.collection('orders').doc(id), {
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final notification =
          db.collection('notifications').doc();

      batch.set(notification, {
        'recipientId': data['requesterId'],
        'senderId': user.uid,
        'senderName': user.displayName ?? 'مستخدم',
        'message': status == 'accepted'
            ? 'تم قبول طلبك على ${data['furnitureTitle']}'
            : 'تم رفض طلبك على ${data['furnitureTitle']}',
        'type': 'request_update',
        'requestId': id,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (context.mounted) {
        msg(
          context,
          status == 'accepted'
              ? 'تم قبول الطلب'
              : 'تم رفض الطلب',
        );
      }
    } catch (e) {
      if (context.mounted) {
        msg(context, 'حدث خطأ: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser!.uid;

    return StreamBuilder<QuerySnapshot>(
      stream: db.collection('orders')
          .where('ownerId', isEqualTo: uid)
          .snapshots(),
      builder: (context, incoming) {
        if (incoming.hasError) {
          return const Center(
            child: Text('تعذر تحميل الطلبات'),
          );
        }

        if (!incoming.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        return StreamBuilder<QuerySnapshot>(
          stream: db.collection('orders')
              .where('requesterId', isEqualTo: uid)
              .snapshots(),
          builder: (context, outgoing) {
            if (outgoing.hasError) {
              return const Center(
                child: Text('تعذر تحميل طلباتك'),
              );
            }

            if (!outgoing.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final combined =
                <String, QueryDocumentSnapshot>{};

            for (final d in incoming.data!.docs) {
              combined[d.id] = d;
            }

            for (final d in outgoing.data!.docs) {
              combined[d.id] = d;
            }

            final orders = combined.values.toList();

            orders.sort((a, b) {
              final at =
                  (a.data() as Map<String, dynamic>)['createdAt']
                      as Timestamp?;
              final bt =
                  (b.data() as Map<String, dynamic>)['createdAt']
                      as Timestamp?;

              return (bt?.millisecondsSinceEpoch ?? 0)
                  .compareTo(at?.millisecondsSinceEpoch ?? 0);
            });

            if (orders.isEmpty) {
              return const Center(
                child: Text('لا توجد طلبات حتى الآن'),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              itemBuilder: (context, i) {
                final doc = orders[i];
                final d = doc.data() as Map<String, dynamic>;

                final owner = d['ownerId'] == uid;
                final status = d['status'] ?? 'pending';
                final pending = status == 'pending';

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d['furnitureTitle'] ?? 'أثاث',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'نوع الطلب: ${d['furnitureType'] == 'للبيع' ? 'شراء' : 'تبادل'}',
                        ),
                        if (d['furnitureType'] == 'للبيع')
                          Text('السعر: ${d['price'] ?? 0} ريال'),
                        Text(
                          owner
                              ? 'مقدم الطلب: ${d['requesterName'] ?? 'مستخدم'}'
                              : 'صاحب الإعلان: ${d['ownerName'] ?? 'مستخدم'}',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          status == 'accepted'
                              ? 'تم قبول الطلب'
                              : status == 'rejected'
                                  ? 'تم رفض الطلب'
                                  : 'قيد الانتظار',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: status == 'accepted'
                                ? Colors.green
                                : status == 'rejected'
                                    ? Colors.red
                                    : Colors.orange,
                          ),
                        ),
                        if (owner && pending) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () => updateOrder(
                                    context,
                                    doc.id,
                                    d,
                                    'accepted',
                                  ),
                                  child: const Text('قبول'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => updateOrder(
                                    context,
                                    doc.id,
                                    d,
                                    'rejected',
                                  ),
                                  child: const Text('رفض'),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (!owner && status == 'accepted') ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                              onPressed: () {
                                openChat(
                                  context,
                                  d['furnitureId'].toString(),
                                  {
                                    'ownerId': d['ownerId'],
                                    'ownerName':
                                        d['ownerName'] ?? 'مستخدم',
                                    'title':
                                        d['furnitureTitle'] ?? 'أثاث',
                                  },
                                );
                              },
                              icon: const Icon(Icons.chat),
                              label: const Text('التواصل مع البائع'),
                            ),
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

// ======================= المحادثات =======================

String chatIdFor(String itemId, String a, String b) {
  final ids = [a, b]..sort();
  return '${itemId}${ids[0]}${ids[1]}';
}

// ======================= فتح المحادثة بعد قبول الطلب =======================

Future<void> openChat(
  BuildContext context,
  String furnitureId,
  Map<String, dynamic> item,
) async {
  final user = auth.currentUser;

  if (user == null) {
    msg(context, 'يرجى تسجيل الدخول أولاً');
    return;
  }

  final ownerId = (item['ownerId'] ?? '').toString();

  if (ownerId.isEmpty || ownerId == user.uid) {
    msg(context, 'لا يمكنك التواصل مع نفسك');
    return;
  }

  final orderId = '${user.uid}_$furnitureId';
  final orderRef = db.collection('orders').doc(orderId);

  final id = chatIdFor(furnitureId, user.uid, ownerId);
  final chatRef = db.collection('chats').doc(id);

  try {
    // التحقق من وجود الطلب
    final orderSnapshot = await orderRef.get();

    if (!orderSnapshot.exists) {
      msg(context, 'لم يتم العثور على الطلب');
      return;
    }

    final orderData = orderSnapshot.data()!;

    // يجب أن يكون الطلب مقبولاً
    if (orderData['status'] != 'accepted') {
      msg(context, 'يجب قبول الطلب أولاً');
      return;
    }

    // التأكد من أن الطلب يخص المستخدم والإعلان الصحيح
    if (orderData['requesterId'] != user.uid ||
        orderData['ownerId'] != ownerId ||
        orderData['furnitureId'] != furnitureId) {
      msg(context, 'بيانات الطلب غير صحيحة');
      return;
    }

    // إنشاء المحادثة أو التحقق من المحادثة الموجودة
    await db.runTransaction((transaction) async {
      final existing = await transaction.get(chatRef);

      if (!existing.exists) {
        transaction.set(chatRef, {
          'participants': [user.uid, ownerId],
          'participantNames': {
            user.uid: user.displayName ?? 'مستخدم',
            ownerId: orderData['ownerName'] ?? 'مستخدم',
          },
          'requesterId': user.uid,
          'ownerId': ownerId,
          'furnitureId': furnitureId,
          'furnitureTitle':
              orderData['furnitureTitle'] ??
              item['title'] ??
              'أثاث',
          'lastMessage': '',
          'lastSenderId': '',
          'unreadCounts': {
            user.uid: 0,
            ownerId: 0,
          },
          'updatedAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        final data =
            existing.data() as Map<String, dynamic>;

        final participants =
            List<String>.from(data['participants'] ?? []);

        if (!participants.contains(user.uid) ||
            !participants.contains(ownerId)) {
          throw Exception(
            'لا تملك صلاحية الوصول إلى هذه المحادثة',
          );
        }

        if (data['furnitureId'] != furnitureId) {
          throw Exception(
            'المحادثة مرتبطة بإعلان مختلف',
          );
        }

        final counts = Map<String, dynamic>.from(
          data['unreadCounts'] ?? {},
        );

        counts.putIfAbsent(user.uid, () => 0);
        counts.putIfAbsent(ownerId, () => 0);

        transaction.update(chatRef, {
          'unreadCounts': counts,
        });
      }
    });

    if (!context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatRoomPage(chatId: id),
      ),
    );
  } catch (e) {
    if (context.mounted) {
      msg(context, 'تعذر فتح المحادثة: $e');
    }
  }
}

// ======================= قائمة المحادثات =======================

class ChatsPage extends StatelessWidget {
  const ChatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser!.uid;

    return StreamBuilder<QuerySnapshot>(
      stream: db.collection('chats')
          .where('participants', arrayContains: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('تعذر تحميل المحادثات'),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final chats = snapshot.data!.docs.toList();

        chats.sort((a, b) {
          final at =
              (a.data() as Map<String, dynamic>)['updatedAt']
                  as Timestamp?;
          final bt =
              (b.data() as Map<String, dynamic>)['updatedAt']
                  as Timestamp?;

          return (bt?.millisecondsSinceEpoch ?? 0)
              .compareTo(at?.millisecondsSinceEpoch ?? 0);
        });

        if (chats.isEmpty) {
          return const Center(
            child: Text('لا توجد محادثات حالياً'),
          );
        }

        return ListView.builder(
          itemCount: chats.length,
          itemBuilder: (context, i) {
            final doc = chats[i];
            final d = doc.data() as Map<String, dynamic>;

            final names = Map<String, dynamic>.from(
              d['participantNames'] ?? {},
            );

            final participants =
                List<String>.from(d['participants'] ?? []);

            final otherId = participants.firstWhere(
              (v) => v != uid,
            );

            final otherName = names[otherId] ?? 'مستخدم';

            final unreadCounts = Map<String, dynamic>.from(
              d['unreadCounts'] ?? {},
            );

            final unread =
                (unreadCounts[uid] as num?)?.toInt() ?? 0;

            return ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE7EFEA),
                child: Icon(
                  Icons.person,
                  color: primaryColor,
                ),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      otherName.toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (unread > 0)
                    Badge(label: Text('$unread')),
                ],
              ),
              subtitle: Text(
                '${d['furnitureTitle'] ?? 'أثاث'} • ${d['lastMessage'] ?? ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_left),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatRoomPage(chatId: doc.id),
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

// ======================= غرفة المحادثة =======================

class ChatRoomPage extends StatefulWidget {
  final String chatId;

  const ChatRoomPage({
    super.key,
    required this.chatId,
  });

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final messageController = TextEditingController();
  bool sending = false;

  @override
  void initState() {
    super.initState();
    markChatRead();
  }

  // تصفير عداد الرسائل عند فتح المحادثة
  Future<void> markChatRead() async {
    final uid = auth.currentUser!.uid;
    final chatRef = db.collection('chats').doc(widget.chatId);

    try {
      await db.runTransaction((transaction) async {
        final snapshot = await transaction.get(chatRef);

        if (!snapshot.exists) return;

        final data =
            snapshot.data() as Map<String, dynamic>;

        final counts = Map<String, dynamic>.from(
          data['unreadCounts'] ?? {},
        );

        counts[uid] = 0;

        transaction.update(chatRef, {
          'unreadCounts': counts,
        });
      });
    } catch (e) {
      debugPrint('تعذر تحديث قراءة المحادثة: $e');
    }
  }

  // إرسال رسالة وزيادة عداد المستلم
  Future<void> sendMessage() async {
    final text = messageController.text.trim();
    final user = auth.currentUser!;

    if (text.isEmpty || sending) return;

    setState(() => sending = true);
    messageController.clear();

    try {
      final chatRef = db.collection('chats').doc(widget.chatId);
      final messageRef = chatRef.collection('messages').doc();

      await db.runTransaction((transaction) async {
        final chatSnapshot = await transaction.get(chatRef);

        if (!chatSnapshot.exists) {
          throw Exception('المحادثة غير موجودة');
        }

        final data =
            chatSnapshot.data() as Map<String, dynamic>;

        final participants =
            List<String>.from(data['participants'] ?? []);

        if (!participants.contains(user.uid) ||
            participants.length != 2) {
          throw Exception('لا تملك صلاحية إرسال الرسائل');
        }

        final receiverId = participants.firstWhere(
          (id) => id != user.uid,
        );

        final counts = Map<String, dynamic>.from(
          data['unreadCounts'] ?? {},
        );

        counts[user.uid] = counts[user.uid] ?? 0;

        counts[receiverId] =
            ((counts[receiverId] as num?)?.toInt() ?? 0) + 1;

        transaction.set(messageRef, {
          'senderId': user.uid,
          'senderName': user.displayName ?? 'مستخدم',
          'text': text,
          'createdAt': FieldValue.serverTimestamp(),
        });

        transaction.update(chatRef, {
          'lastMessage': text,
          'lastSenderId': user.uid,
          'unreadCounts': counts,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      messageController.text = text;

      if (mounted) {
        msg(context, 'تعذر إرسال الرسالة: $e');
      }
    } finally {
      if (mounted) {
        setState(() => sending = false);
      }
    }
  }

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser!.uid;
    final chatRef = db.collection('chats').doc(widget.chatId);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: StreamBuilder<DocumentSnapshot>(
            stream: chatRef.snapshots(),
            builder: (context, snapshot) {
              final d = snapshot.data?.data()
                      as Map<String, dynamic>? ??
                  {};

              return Text(d['furnitureTitle'] ?? 'المحادثة');
            },
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: chatRef.collection('messages')
                    .orderBy('createdAt')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('تعذر تحميل الرسائل'),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final messages = snapshot.data!.docs;

                  if (messages.isEmpty) {
                    return const Center(
                      child: Text('ابدأ المحادثة بإرسال رسالة'),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: messages.length,
                    itemBuilder: (context, i) {
                      final d = messages[i].data()
                          as Map<String, dynamic>;

                      final mine = d['senderId'] == uid;

                      return Align(
                        alignment: mine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: const BoxConstraints(
                            maxWidth: 290,
                          ),
                          margin: const EdgeInsets.symmetric(
                            vertical: 5,
                          ),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: mine
                                ? const Color(0xFFDCEBE2)
                                : Colors.white,
                            borderRadius: BorderRadius.only(
                               topLeft: const Radius.circular(18),
                               topRight: const Radius.circular(18),
                               bottomLeft: Radius.circular(mine ? 18 : 5),
                               bottomRight: Radius.circular(mine ? 5 : 18),
                             ),
                          ),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              if (!mine)
                                Text(
                                  d['senderName'] ?? 'مستخدم',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: primaryColor,
                                  ),
                                ),
                              Text(d['text'] ?? ''),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: messageController,
                        minLines: 1,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'اكتب رسالتك...',
                        ),
                        onSubmitted: (_) => sendMessage(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: sending ? null : sendMessage,
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================= الإشعارات =======================

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser!.uid;

    return StreamBuilder<QuerySnapshot>(
      stream: db.collection('notifications')
          .where('recipientId', isEqualTo: uid)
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

        final docs = snapshot.data!.docs.toList();

        docs.sort((a, b) {
          final at =
              (a.data() as Map<String, dynamic>)['createdAt']
                  as Timestamp?;
          final bt =
              (b.data() as Map<String, dynamic>)['createdAt']
                  as Timestamp?;

          return (bt?.millisecondsSinceEpoch ?? 0)
              .compareTo(at?.millisecondsSinceEpoch ?? 0);
        });

        if (docs.isEmpty) {
          return const Center(
            child: Text('لا توجد إشعارات'),
          );
        }

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final doc = docs[i];
            final d = doc.data() as Map<String, dynamic>;
            final read = d['read'] == true;

            return Card(
              child: ListTile(
                leading: Icon(
                  Icons.notifications,
                  color: read ? Colors.grey : primaryColor,
                ),
                title: Text(d['message'] ?? 'إشعار جديد'),
                subtitle: Text(read ? 'تمت القراءة' : 'جديد'),
                onTap: () async {
                  if (!read) {
                    try {
                      await doc.reference.update({'read': true});
                    } catch (e) {
                      if (context.mounted) {
                        msg(context, 'تعذر تحديث الإشعار');
                      }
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

// ======================= الملف الشخصي =======================

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Future<void> editProfile(Map<String, dynamic> data) async {
    final user = auth.currentUser!;

    final name = TextEditingController(
      text: data['name'] ?? user.displayName ?? '',
    );

    final location = TextEditingController(
      text: data['location'] ?? '',
    );

    try {
      await showDialog(
        context: context,
        builder: (dialogContext) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('تعديل الملف الشخصي'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'الاسم',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: location,
                  decoration: const InputDecoration(
                    labelText: 'المدينة أو الحي',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (name.text.trim().isEmpty) {
                    msg(dialogContext, 'أدخل الاسم');
                    return;
                  }

                  try {
                    await user.updateDisplayName(name.text.trim());

                    await db.collection('users').doc(user.uid).set({
                      'name': name.text.trim(),
                      'email': user.email,
                      'location': location.text.trim(),
                    }, SetOptions(merge: true));

                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                    }

                    if (mounted) {
                      msg(this.context, 'تم تحديث الملف الشخصي');
                    }
                  } catch (e) {
                    if (dialogContext.mounted) {
                      msg(dialogContext, 'تعذر التحديث: $e');
                    }
                  }
                },
                child: const Text('حفظ'),
              ),
            ],
          ),
        ),
      );
    } finally {
      name.dispose();
      location.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = auth.currentUser!;

    return StreamBuilder<DocumentSnapshot>(
      stream: db.collection('users').doc(user.uid).snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data()
                as Map<String, dynamic>? ??
            {};

        final name = data['name'] ?? user.displayName ?? 'مستخدم';
        final location =
            data['location'] ?? 'لم يتم تحديد الموقع';

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 20),
            const CircleAvatar(
              radius: 52,
              backgroundColor: Color(0xFFDCEBE2),
              child: Icon(
                Icons.person,
                size: 58,
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: Text(
                name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Center(
              child: Text(
                user.email ?? '',
                style: const TextStyle(color: Colors.grey),
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.location_on,
                  color: primaryColor,
                ),
                title: const Text('الموقع'),
                subtitle: Text(location),
                trailing: const Icon(Icons.edit),
                onTap: () => editProfile(data),
              ),
            ),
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
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () => editProfile(data),
              icon: const Icon(Icons.edit),
              label: const Text('تعديل الملف الشخصي'),
            ),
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