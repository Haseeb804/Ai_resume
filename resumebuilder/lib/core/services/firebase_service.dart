import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  bool _isLoading = false;
  String? _errorMessage;
  
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  
  void _setLoading(bool loading) {
    _isLoading = loading;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.idle || phase == SchedulerPhase.postFrameCallbacks) {
      notifyListeners();
    } else {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        notifyListeners();
      });
    }
  }
  
  void _setError(String? error) {
    _errorMessage = error;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.idle || phase == SchedulerPhase.postFrameCallbacks) {
      notifyListeners();
    } else {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        notifyListeners();
      });
    }
  }
  
  String? get currentUserId => _auth.currentUser?.uid;
  
  // User Profile Operations
  Future<bool> updateUserProfile(Map<String, dynamic> data) async {
    try {
      _setLoading(true);
      _setError(null);
      
      if (currentUserId == null) {
        _setError('User not authenticated');
        return false;
      }
      
      data['updatedAt'] = FieldValue.serverTimestamp();
      
      await _firestore.collection('users').doc(currentUserId).update(data);
      return true;
    } catch (e) {
      _setError('Failed to update profile: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      _setLoading(true);
      _setError(null);
      
      if (currentUserId == null) {
        _setError('User not authenticated');
        return null;
      }
      
      final doc = await _firestore.collection('users').doc(currentUserId).get();
      return doc.data();
    } catch (e) {
      _setError('Failed to load profile: ${e.toString()}');
      return null;
    } finally {
      _setLoading(false);
    }
  }
  
  // Resume Operations
  Future<String?> saveResume(Map<String, dynamic> resumeData) async {
    try {
      _setLoading(true);
      _setError(null);
      
      if (currentUserId == null) {
        _setError('User not authenticated');
        return null;
      }
      
      resumeData['userId'] = currentUserId;
      resumeData['createdAt'] = FieldValue.serverTimestamp();
      resumeData['updatedAt'] = FieldValue.serverTimestamp();
      
      DocumentReference docRef = await _firestore.collection('resumes').add(resumeData);
      
      // Update user's resume list
      await _firestore.collection('users').doc(currentUserId).update({
        'resumes': FieldValue.arrayUnion([docRef.id])
      });
      
      return docRef.id;
    } catch (e) {
      _setError('Failed to save resume: ${e.toString()}');
      return null;
    } finally {
      _setLoading(false);
    }
  }
  
  Future<bool> updateResume(String resumeId, Map<String, dynamic> resumeData) async {
    try {
      _setLoading(true);
      _setError(null);
      
      if (currentUserId == null) {
        _setError('User not authenticated');
        return false;
      }
      
      resumeData['updatedAt'] = FieldValue.serverTimestamp();
      
      await _firestore.collection('resumes').doc(resumeId).update(resumeData);
      return true;
    } catch (e) {
      _setError('Failed to update resume: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  Future<List<Map<String, dynamic>>> getUserResumes() async {
    try {
      _setLoading(true);
      _setError(null);
      
      if (currentUserId == null) {
        _setError('User not authenticated');
        return [];
      }
      
      final querySnapshot = await _firestore
          .collection('resumes')
          .where('userId', isEqualTo: currentUserId)
          .orderBy('updatedAt', descending: true)
          .get();
      
      return querySnapshot.docs.map((doc) => {
        'id': doc.id,
        ...doc.data(),
      }).toList();
    } catch (e) {
      _setError('Failed to load resumes: ${e.toString()}');
      return [];
    } finally {
      _setLoading(false);
    }
  }
  
  Future<Map<String, dynamic>?> getResume(String resumeId) async {
    try {
      _setLoading(true);
      _setError(null);
      
      final doc = await _firestore.collection('resumes').doc(resumeId).get();
      
      if (doc.exists) {
        return {'id': doc.id, ...doc.data()!};
      }
      return null;
    } catch (e) {
      _setError('Failed to load resume: ${e.toString()}');
      return null;
    } finally {
      _setLoading(false);
    }
  }
  
  Future<bool> deleteResume(String resumeId) async {
    try {
      _setLoading(true);
      _setError(null);
      
      if (currentUserId == null) {
        _setError('User not authenticated');
        return false;
      }
      
      await _firestore.collection('resumes').doc(resumeId).delete();
      
      // Remove from user's resume list
      await _firestore.collection('users').doc(currentUserId).update({
        'resumes': FieldValue.arrayRemove([resumeId])
      });
      
      return true;
    } catch (e) {
      _setError('Failed to delete resume: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  // Template Operations
  Future<List<Map<String, dynamic>>> getTemplates() async {
    try {
      _setLoading(true);
      _setError(null);
      
      final querySnapshot = await _firestore
          .collection('templates')
          .where('isActive', isEqualTo: true)
          .orderBy('popularity', descending: true)
          .get();
      
      return querySnapshot.docs.map((doc) => {
        'id': doc.id,
        ...doc.data(),
      }).toList();
    } catch (e) {
      _setError('Failed to load templates: ${e.toString()}');
      return [];
    } finally {
      _setLoading(false);
    }
  }
  
  // Analytics and Usage Tracking
  Future<void> trackResumeGeneration(String templateId, String jobRole) async {
    try {
      await _firestore.collection('analytics').add({
        'userId': currentUserId,
        'action': 'resume_generated',
        'templateId': templateId,
        'jobRole': jobRole,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Analytics tracking failed: $e');
    }
  }
  
  Future<void> trackTemplateUsage(String templateId) async {
    try {
      await _firestore.collection('templates').doc(templateId).update({
        'usageCount': FieldValue.increment(1),
      });
    } catch (e) {
      debugPrint('Template usage tracking failed: $e');
    }
  }
  
  // User Preferences
  Future<bool> updateUserPreferences(Map<String, dynamic> preferences) async {
    try {
      _setLoading(true);
      _setError(null);
      
      if (currentUserId == null) {
        _setError('User not authenticated');
        return false;
      }
      
      await _firestore.collection('users').doc(currentUserId).update({
        'preferences': preferences,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      return true;
    } catch (e) {
      _setError('Failed to update preferences: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  // Real-time listeners
  Stream<DocumentSnapshot> getUserProfileStream() {
    if (currentUserId == null) {
      return const Stream.empty();
    }
    return _firestore.collection('users').doc(currentUserId).snapshots();
  }
  
  Stream<QuerySnapshot> getUserResumesStream() {
    if (currentUserId == null) {
      return const Stream.empty();
    }
    return _firestore
        .collection('resumes')
        .where('userId', isEqualTo: currentUserId)
        .orderBy('updatedAt', descending: true)
        .snapshots();
  }
  
  // Error handling
  void clearError() {
    _setError(null);
  }
  
  // Batch operations for better performance
  Future<bool> batchUpdateResumes(List<Map<String, dynamic>> updates) async {
    try {
      _setLoading(true);
      _setError(null);
      
      WriteBatch batch = _firestore.batch();
      
      for (var update in updates) {
        if (update['id'] != null) {
          DocumentReference docRef = _firestore.collection('resumes').doc(update['id']);
          batch.update(docRef, {
            ...update,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }
      
      await batch.commit();
      return true;
    } catch (e) {
      _setError('Failed to batch update resumes: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }
}