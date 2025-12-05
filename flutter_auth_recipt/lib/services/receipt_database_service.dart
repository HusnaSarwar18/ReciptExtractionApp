import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/saved_receipt_model.dart';

class ReceiptDatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collectionName = 'saved_receipts';

  // Save a receipt for the current user
  Future<String> saveReceipt(SavedReceipt receipt) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final receiptData = receipt.toJson();
      final docRef = await _firestore
          .collection(_collectionName)
          .add(receiptData);

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to save receipt: $e');
    }
  }

  // Update an existing receipt
  Future<void> updateReceipt(String receiptId, SavedReceipt receipt) async {
    try {
      final receiptData = receipt.copyWith(updatedAt: DateTime.now()).toJson();
      receiptData.remove('id'); // Remove id from update
      
      await _firestore
          .collection(_collectionName)
          .doc(receiptId)
          .update(receiptData);
    } catch (e) {
      throw Exception('Failed to update receipt: $e');
    }
  }

  // Get all saved receipts for current user
  Stream<List<SavedReceipt>> getSavedReceipts() {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        return Stream.value([]);
      }

      return _firestore
          .collection(_collectionName)
          .where('userId', isEqualTo: user.uid)
          .orderBy('savedAt', descending: true)
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => SavedReceipt.fromJson(doc.data(), doc.id))
              .toList());
    } catch (e) {
      return Stream.value([]);
    }
  }

  // Get a single saved receipt by ID
  Future<SavedReceipt?> getReceiptById(String receiptId) async {
    try {
      final doc = await _firestore
          .collection(_collectionName)
          .doc(receiptId)
          .get();

      if (doc.exists) {
        return SavedReceipt.fromJson(doc.data()!, doc.id);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Find a receipt by serverId (backend PostgreSQL ID)
  Future<String?> findReceiptByServerId(int serverId) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        return null;
      }

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('userId', isEqualTo: user.uid)
          .where('serverId', isEqualTo: serverId)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs.first.id;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Delete a receipt
  Future<void> deleteReceipt(String receiptId) async {
    try {
      await _firestore
          .collection(_collectionName)
          .doc(receiptId)
          .delete();
    } catch (e) {
      throw Exception('Failed to delete receipt: $e');
    }
  }

  // Get total count of saved receipts for current user
  Future<int> getReceiptCount() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return 0;

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('userId', isEqualTo: user.uid)
          .get();

      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }
}
