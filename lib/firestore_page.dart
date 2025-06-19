import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'auth_page.dart';

class FirestorePage extends StatefulWidget {
  @override
  State<FirestorePage> createState() => _FirestorePageState();
}

class _FirestorePageState extends State<FirestorePage> {
  final noteController = TextEditingController();
  final user = FirebaseAuth.instance.currentUser;

  void addNote() async {
    final text = noteController.text.trim();
    if (text.isEmpty) return;
    await FirebaseFirestore.instance.collection('notes').add({
      'text': text,
      'timestamp': Timestamp.now(),
      'uid': user!.uid,
    });
    noteController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final notesQuery = FirebaseFirestore.instance
        .collection('notes')
        .where('uid', isEqualTo: user!.uid)
        .orderBy('timestamp', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: Text('My Notes'),
        actions: [
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => AuthPage()),
                (route) => false,
              );
            },
          )
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: noteController,
                    decoration: InputDecoration(labelText: 'New Note'),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.add),
                  onPressed: addNote,
                )
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: notesQuery.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Text('Error: ${snapshot.error}');
                if (!snapshot.hasData) return CircularProgressIndicator();

                final notes = snapshot.data!.docs;
                return ListView.builder(
                  itemCount: notes.length,
                  itemBuilder: (context, index) {
                    final doc = notes[index];
                    final text = doc['text'];
                    final docId = doc.id;

                    return ListTile(
                      title: Text(text),
                      trailing: IconButton(
                        icon: Icon(Icons.delete, color: Colors.red),
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: Text('Delete Note'),
                              content: Text(
                                  'Are you sure you want to delete this note?'),
                              actions: [
                                TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: Text('Cancel')),
                                TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    child: Text('Delete')),
                              ],
                            ),
                          );

                          if (confirmed == true) {
                            await FirebaseFirestore.instance
                                .collection('notes')
                                .doc(docId)
                                .delete();
                          }
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
