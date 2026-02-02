import 'dart:math';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyA7BVQnqvo6Qrbfb7XnbcJQZtcwTfDy4c",
        authDomain: "chanda-71e31.firebaseapp.com",
        projectId: "chanda-71e31",
        storageBucket: "chanda-71e31.appspot.com",
        messagingSenderId: "801546538951",
        appId: "1:801546538951:web:a75890fd9a2146ffa853e2",
        measurementId: "G-C0J1MXBNGV",
      ),
    );
  } else {
    await Firebase.initializeApp();
  }

  runApp(const ChandaApp());
}

class ChandaApp extends StatelessWidget {
  const ChandaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Chanda Balance App',
      theme: ThemeData(primarySwatch: Colors.green),
      home: const ChandaHomePage(),
    );
  }
}

class ChandaHomePage extends StatefulWidget {
  const ChandaHomePage({super.key});

  @override
  State<ChandaHomePage> createState() => _ChandaHomePageState();
}

class _ChandaHomePageState extends State<ChandaHomePage> {
  bool showSearch = false;
  String searchText = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForUpdate();
    });
  }

  // ================= UPDATE CHECK =================

  Future<void> _checkForUpdate() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;

      final doc = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('update')
          .get();

      if (!doc.exists) return;

      final latestVersion = doc['version'];
      final apkUrl = doc['apk_url'];

      if (_isNewerVersion(latestVersion, currentVersion)) {
        _showUpdateDialog(apkUrl, latestVersion);
      }
    } catch (e) {
      debugPrint('Update check failed: $e');
    }
  }

  bool _isNewerVersion(String latest, String current) {
    final latestParts = latest.split('.').map(int.parse).toList();
    final currentParts = current.split('.').map(int.parse).toList();

    for (int i = 0; i < latestParts.length; i++) {
      if (latestParts[i] > currentParts[i]) return true;
      if (latestParts[i] < currentParts[i]) return false;
    }
    return false;
  }

  void _showUpdateDialog(String apkUrl, String latestVersion) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Update Available 🚀'),
        content: Text(
          'New version $latestVersion is available.\nPlease update to continue.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final uri = Uri.parse(apkUrl);
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            },
            child: const Text('Update Now'),
          ),
        ],
      ),
    );
  }

  // ================= PIN FLOW =================

  Future<void> _openPinFlow() async {
    final correctPin = await _getPinFromFirebase();
    if (correctPin == null) return;

    _showPinDialog(correctPin);
  }

  Future<String?> _getPinFromFirebase() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('app_settings')
          .doc('pin_data')
          .get();

      if (!doc.exists) return null;
      return doc['pin'].toString();
    } catch (e) {
      return null;
    }
  }

  void _showPinDialog(String correctPin) {
    final controller = TextEditingController();
    String error = "";

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Center(child: Text("Enter PIN")),
            content: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              style: const TextStyle(
                fontSize: 22,
                letterSpacing: 8,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                hintText: "Enter PIN",
                counterText: "",
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Colors.green, width: 2),
                ),
                errorText: error.isEmpty ? null : error,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () {
                  if (controller.text == correctPin) {
                    Navigator.pop(context);
                    _showEntryDialog();
                  } else {
                    setStateDialog(() => error = "Wrong PIN");
                  }
                },
                child: const Text("Enter"),
              ),
            ],
          );
        },
      ),
    );
  }

  // ================= ENTRY FORM =================

  void _showEntryDialog() {
    final nameController = TextEditingController();
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Add Entry"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              style: const TextStyle(fontSize: 18),
              decoration: const InputDecoration(labelText: "Name"),
            ),
            TextField(
              controller: amountController,
              style: const TextStyle(fontSize: 18),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Amount"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              final amount = int.tryParse(amountController.text.trim()) ?? 0;

              if (name.isEmpty) return;

              await FirebaseFirestore.instance
                  .collection('members')
                  .doc(name)
                  .set({
                'name': name,
                'amount': amount,
                'verified': false,
                'order': 999,
              });

              Navigator.pop(context);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  // ================= UI =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: showSearch
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: "Search member...",
                  border: InputBorder.none,
                ),
                onChanged: (value) {
                  setState(() {
                    searchText = value;
                  });
                },
              )
            : const Text("Chanda Balance App"),
        actions: [
          if (!showSearch)
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: _openPinFlow, // ✅ FIXED HERE
            ),
          IconButton(
            icon: Icon(showSearch ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                showSearch = !showSearch;
                searchText = '';
              });
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('members')
            .orderBy('order')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final members = snapshot.data!.docs.where((doc) {
            final name = doc['name'].toString().toLowerCase();
            return name.contains(searchText.toLowerCase());
          }).toList();

          final total =
              members.fold<int>(0, (sum, doc) => sum + (doc['amount'] as int));

          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(12),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  title: const Text(
                    "Total Balance",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: Text(
                    "₹$total",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: members.length,
                  itemBuilder: (_, i) {
                    final m = members[i];
                    final data = m.data() as Map<String, dynamic>;

                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        leading: CircleAvatar(
                          radius: 22,
                          child: Text(
                            "${i + 1}",
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                        title: Row(
                          children: [
                            Text(
                              data['name'],
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (data['verified'] == true)
                              Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: Image.asset(
                                  "assets/images/verificationtick.png",
                                  height: 26,
                                  width: 26,
                                ),
                              ),
                          ],
                        ),
                        trailing: Text(
                          "₹${data['amount']}",
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Developed by Bershik',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
