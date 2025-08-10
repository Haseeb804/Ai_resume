import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  User? _user;
  GoogleSignInAccount? _googleUser;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isGoogleSignInInitialized = false;
  
  User? get user => _user;
  GoogleSignInAccount? get googleUser => _googleUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _user != null;
  
  AuthService() {
    _initializeGoogleSignIn();
    _auth.authStateChanges().listen((User? user) {
      _user = user;
      notifyListeners();
    });
  }
  
  // Initialize Google Sign-In (required for v7+)
  Future<void> _initializeGoogleSignIn() async {
    try {
      await _googleSignIn.initialize();
      _isGoogleSignInInitialized = true;
    } catch (e) {
      debugPrint('Failed to initialize Google Sign-In: $e');
      _isGoogleSignInInitialized = false;
    }
  }
  
  // Ensure Google Sign-In is initialized
  Future<void> _ensureGoogleSignInInitialized() async {
    if (!_isGoogleSignInInitialized) {
      await _initializeGoogleSignIn();
    }
  }
  
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
  
  void _setError(String? error) {
    _errorMessage = error;
    notifyListeners();
  }
  
  void _updateGoogleUser(GoogleSignInAccount? user) {
    _googleUser = user;
    notifyListeners();
  }
  
  // Email and Password Sign Up - FIXED
  Future<bool> signUpWithEmailPassword(String email, String password, String fullName) async {
    try {
      _setLoading(true);
      _setError(null);
      
      UserCredential credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      if (credential.user != null) {
        // Update display name
        await credential.user!.updateDisplayName(fullName);
        
        // Generate a default profile picture URL using initials
        String profilePictureUrl = _generateDefaultProfilePicture(fullName);
        
        // Update profile with generated picture
        await credential.user!.updatePhotoURL(profilePictureUrl);
        
        // Reload user to get updated info
        await credential.user!.reload();
        _user = _auth.currentUser;
        
        // Create user document in Firestore
        await _createUserDocument(credential.user!, fullName, profilePictureUrl);
        
        return true;
      }
      return false;
    } on FirebaseAuthException catch (e) {
      _setError(_getFirebaseErrorMessage(e));
      return false;
    } catch (e) {
      _setError('An unexpected error occurred. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  // Generate default profile picture URL using a service like UI Avatars or Gravatar
  String _generateDefaultProfilePicture(String fullName) {
    // Extract initials
    List<String> nameParts = fullName.trim().split(' ');
    String initials = '';
    if (nameParts.isNotEmpty) {
      initials = nameParts.first.substring(0, 1).toUpperCase();
      if (nameParts.length > 1) {
        initials += nameParts.last.substring(0, 1).toUpperCase();
      }
    }
    
    // Use UI Avatars service to generate profile picture
    return 'https://ui-avatars.com/api/?name=${Uri.encodeComponent(initials)}&background=6366f1&color=ffffff&size=200&font-size=0.6&rounded=true';
  }
  
  // Email and Password Sign In
  Future<bool> signInWithEmailPassword(String email, String password) async {
    try {
      _setLoading(true);
      _setError(null);
      
      UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      return credential.user != null;
    } on FirebaseAuthException catch (e) {
      _setError(_getFirebaseErrorMessage(e));
      return false;
    } catch (e) {
      _setError('An unexpected error occurred. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  // Google Sign In - Compatible with v7.x
  Future<bool> signInWithGoogle() async {
    try {
      _setLoading(true);
      _setError(null);
      
      if (kIsWeb) {
        // Web implementation using Firebase Auth directly
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();
        googleProvider.addScope('email');
        googleProvider.addScope('profile');
        
        final UserCredential userCredential = await _auth.signInWithPopup(googleProvider);
        
        if (userCredential.user != null) {
          await _createUserDocument(
            userCredential.user!, 
            userCredential.user!.displayName ?? '',
            userCredential.user!.photoURL
          );
          return true;
        }
        return false;
      } else {
        // Mobile implementation with v7 API
        await _ensureGoogleSignInInitialized();
        
        if (!_googleSignIn.supportsAuthenticate()) {
          throw UnsupportedError('Platform does not support Google Sign-In authentication');
        }

        // Use authenticate() method instead of signIn()
        final GoogleSignInAccount googleUser = await _googleSignIn.authenticate(
          scopeHint: ['email', 'profile'],
        );
        
        _updateGoogleUser(googleUser);
        
        // For Firebase integration with v7, we use idToken only approach
        // or get access token from authorization client
        final GoogleSignInAuthentication googleAuth = googleUser.authentication;
        
        // Try to get access token using authorizationClient
        String? accessToken;
        try {
          final authClient = _googleSignIn.authorizationClient;
          final authorization = await authClient.authorizationForScopes(['email', 'profile']);
          accessToken = authorization?.accessToken;
        } catch (e) {
          debugPrint('Could not get access token from authorizationClient: $e');
          // Continue with idToken only approach
        }
        
        final OAuthCredential credential = GoogleAuthProvider.credential(
          accessToken: accessToken, // Can be null, Firebase will work with idToken only
          idToken: googleAuth.idToken,
        );

        final UserCredential userCredential = await _auth.signInWithCredential(credential);
        
        if (userCredential.user != null) {
          await _createUserDocument(
            userCredential.user!, 
            userCredential.user!.displayName ?? googleUser.displayName ?? '',
            userCredential.user!.photoURL ?? googleUser.photoUrl
          );
          return true;
        }
        return false;
      }
    } on GoogleSignInException catch (e) {
      debugPrint('Google Sign-In Exception: ${e.code.name} - ${e.description}');
      _setError(_getGoogleSignInErrorMessage(e));
      return false;
    } on FirebaseAuthException catch (e) {
      debugPrint('Firebase Auth Error: ${e.code} - ${e.message}');
      _setError(_getFirebaseErrorMessage(e));
      return false;
    } catch (e) {
      debugPrint('Google Sign-In Error: $e');
      _setError('Google sign-in failed. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  // Silent Sign-In using v7 API
  Future<bool> attemptSilentSignIn() async {
    try {
      await _ensureGoogleSignInInitialized();
      
      if (kIsWeb) {
        // Web doesn't support silent sign-in the same way
        return false;
      }
      
      // Use attemptLightweightAuthentication() instead of signInSilently()
      final result = _googleSignIn.attemptLightweightAuthentication();
      
      GoogleSignInAccount? googleUser;
      if (result is Future<GoogleSignInAccount?>) {
        googleUser = await result;
      } else {
        googleUser = result as GoogleSignInAccount?;
      }
      
      if (googleUser != null) {
        _updateGoogleUser(googleUser);
        
        // Get authentication tokens
        final GoogleSignInAuthentication googleAuth = googleUser.authentication;
        
        // Try to get access token using authorizationClient
        String? accessToken;
        try {
          final authClient = _googleSignIn.authorizationClient;
          final authorization = await authClient.authorizationForScopes(['email', 'profile']);
          accessToken = authorization?.accessToken;
        } catch (e) {
          debugPrint('Could not get access token from authorizationClient: $e');
        }
        
        final OAuthCredential credential = GoogleAuthProvider.credential(
          accessToken: accessToken,
          idToken: googleAuth.idToken,
        );

        final UserCredential userCredential = await _auth.signInWithCredential(credential);
        return userCredential.user != null;
      }
      
      return false;
    } catch (e) {
      debugPrint('Silent sign-in failed: $e');
      return false;
    }
  }
  
  // Sign Out
  Future<void> signOut() async {
    try {
      _setLoading(true);
      _setError(null);
      
      // Sign out from Google
      if (!kIsWeb && _googleUser != null) {
        await _googleSignIn.signOut();
        _updateGoogleUser(null);
      }
      
      // Sign out from Firebase
      await _auth.signOut();
    } catch (e) {
      debugPrint('Sign out error: $e');
      _setError('Sign out failed. Please try again.');
    } finally {
      _setLoading(false);
    }
  }
  
  // Reset Password
  Future<bool> resetPassword(String email) async {
    try {
      _setLoading(true);
      _setError(null);
      
      await _auth.sendPasswordResetEmail(email: email);
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_getFirebaseErrorMessage(e));
      return false;
    } catch (e) {
      _setError('Failed to send reset email. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  // Create User Document in Firestore - FIXED
  Future<void> _createUserDocument(User user, String fullName, [String? customPhotoURL]) async {
    try {
      final userDoc = _firestore.collection('users').doc(user.uid);
      final docSnapshot = await userDoc.get();
      
      // Use custom photo URL if provided, otherwise use user's photoURL
      String? profilePictureUrl = customPhotoURL ?? user.photoURL;
      
      if (!docSnapshot.exists) {
        await userDoc.set({
          'uid': user.uid,
          'email': user.email,
          'fullName': fullName.isNotEmpty ? fullName : user.displayName ?? 'User',
          'photoURL': profilePictureUrl,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'profileCompleted': false,
          'resumes': [],
          'preferences': {
            'notifications': true,
            'theme': 'light',
          },
          // Additional fields for completeness
          'phone': null,
          'location': null,
          'linkedinUrl': null,
          'githubUrl': null,
          'summary': null,
          'skills': [],
          'experience': [],
          'education': [],
          'projects': [],
          'languages': [],
          'certifications': [],
        });
        
        debugPrint('Created new user document for ${user.uid}');
      } else {
        // Update existing document with latest info
        await userDoc.update({
          'updatedAt': FieldValue.serverTimestamp(),
          'photoURL': profilePictureUrl,
          'email': user.email,
          'fullName': fullName.isNotEmpty ? fullName : user.displayName ?? 'User',
        });
        
        debugPrint('Updated existing user document for ${user.uid}');
      }
    } catch (e) {
      debugPrint('Error creating/updating user document: $e');
      // Don't throw error here as authentication was successful
    }
  }
  
  // Update User Profile
  Future<bool> updateUserProfile({
    String? displayName,
    String? photoURL,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      _setLoading(true);
      _setError(null);
      
      if (_user == null) return false;
      
      // Update Firebase Auth profile
      if (displayName != null || photoURL != null) {
        await _user!.updateProfile(
          displayName: displayName,
          photoURL: photoURL,
        );
        // Reload user to get updated info
        await _user!.reload();
        _user = _auth.currentUser;
      }
      
      // Update Firestore document
      Map<String, dynamic> updateData = {
        'updatedAt': FieldValue.serverTimestamp(),
      };
      
      if (displayName != null) updateData['fullName'] = displayName;
      if (photoURL != null) updateData['photoURL'] = photoURL;
      if (additionalData != null) updateData.addAll(additionalData);
      
      await _firestore.collection('users').doc(_user!.uid).update(updateData);
      
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error updating profile: $e');
      _setError('Failed to update profile. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  // Get User Data from Firestore
  Future<Map<String, dynamic>?> getUserData() async {
    try {
      if (_user == null) return null;
      
      final doc = await _firestore.collection('users').doc(_user!.uid).get();
      return doc.data();
    } catch (e) {
      debugPrint('Error getting user data: $e');
      _setError('Failed to load user data.');
      return null;
    }
  }
  
  // Stream User Data from Firestore
  Stream<DocumentSnapshot<Map<String, dynamic>>?> getUserDataStream() {
    if (_user == null) return Stream.value(null);
    return _firestore.collection('users').doc(_user!.uid).snapshots();
  }
  
  // Get Access Token for Additional Scopes (v7 API)
  Future<String?> getAccessTokenForScopes(List<String> scopes) async {
    try {
      await _ensureGoogleSignInInitialized();
      
      if (kIsWeb) {
        // Web implementation would be different
        return null;
      }
      
      final authClient = _googleSignIn.authorizationClient;
      
      // Try to get existing authorization
      var authorization = await authClient.authorizationForScopes(scopes);
      
      if (authorization == null) {
        // Request new authorization from user
        authorization = await authClient.authorizeScopes(scopes);
      }
      
      return authorization?.accessToken;
    } catch (e) {
      debugPrint('Failed to get access token for scopes: $e');
      return null;
    }
  }
  
  // Delete Account
  Future<bool> deleteAccount() async {
    try {
      _setLoading(true);
      _setError(null);
      
      if (_user == null) return false;
      
      final String uid = _user!.uid;
      
      // Delete user document from Firestore
      await _firestore.collection('users').doc(uid).delete();
      
      // Sign out from Google if signed in
      if (_googleUser != null && !kIsWeb) {
        await _googleSignIn.signOut();
        _updateGoogleUser(null);
      }
      
      // Delete Firebase Auth account
      await _user!.delete();
      
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        _setError('Please sign in again before deleting your account.');
      } else {
        _setError(_getFirebaseErrorMessage(e));
      }
      return false;
    } catch (e) {
      debugPrint('Error deleting account: $e');
      _setError('Failed to delete account. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  // Reauthenticate user (useful before sensitive operations)
  Future<bool> reauthenticateWithPassword(String password) async {
    try {
      if (_user == null || _user!.email == null) return false;
      
      final credential = EmailAuthProvider.credential(
        email: _user!.email!,
        password: password,
      );
      
      await _user!.reauthenticateWithCredential(credential);
      return true;
    } catch (e) {
      debugPrint('Reauthentication error: $e');
      _setError('Invalid password. Please try again.');
      return false;
    }
  }
  
  // Clear error message
  void clearError() {
    _setError(null);
  }
  
  // Get Google Sign-In Error Message (v7 specific)
  String _getGoogleSignInErrorMessage(GoogleSignInException e) {
    switch (e.code) {
      case GoogleSignInExceptionCode.canceled:
        return 'Sign-in was cancelled. Please try again if you want to continue.';
      case GoogleSignInExceptionCode.interrupted:
        return 'Sign-in was interrupted. Please try again.';
      case GoogleSignInExceptionCode.clientConfigurationError:
        return 'There is a configuration issue with Google Sign-In. Please contact support.';
      case GoogleSignInExceptionCode.providerConfigurationError:
        return 'Google Sign-In is currently unavailable. Please try again later.';
      case GoogleSignInExceptionCode.uiUnavailable:
        return 'Google Sign-In interface is currently unavailable. Please try again later.';
      case GoogleSignInExceptionCode.userMismatch:
        return 'There was an issue with your account. Please sign out and try again.';
      case GoogleSignInExceptionCode.unknownError:
      default:
        return 'An unexpected error occurred during Google Sign-In. Please try again.';
    }
  }
  
  // Get Firebase Error Message
  String _getFirebaseErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No user found with this email address.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'email-already-in-use':
        return 'An account already exists with this email address.';
      case 'weak-password':
        return 'Password is too weak. Please choose a stronger password.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please try again later.';
      case 'operation-not-allowed':
        return 'This operation is not allowed.';
      case 'requires-recent-login':
        return 'Please sign in again to perform this action.';
      case 'invalid-credential':
        return 'The provided credentials are invalid.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with the same email but different credentials.';
      case 'popup-closed-by-user':
        return 'Sign-in popup was closed before completion.';
      case 'popup-blocked':
        return 'Sign-in popup was blocked by the browser.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }
}