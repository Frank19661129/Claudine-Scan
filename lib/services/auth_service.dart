import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import 'dart:async';
import 'package:app_links/app_links.dart';
import '../config/azure_config.dart';

class AuthService {
  static const String _tokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _expiryKey = 'token_expiry';
  
  final _appLinks = AppLinks();
  StreamSubscription? _sub;
  
  // Check if user is authenticated
Future<bool> isAuthenticated() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString(_tokenKey);
  
  if (token == null || token.isEmpty) {
    return false;
  }
  
  // Check if token is expired
  final expiryStr = prefs.getString(_expiryKey);
  if (expiryStr != null) {
    final expiry = DateTime.parse(expiryStr);
    if (DateTime.now().isAfter(expiry)) {
      print('Token expired, clearing...');
      await signOut();
      return false;
    }
  }
  
  return true;
}

  // Get stored access token
  Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }
  
  // Start OAuth flow
  Future<bool> signIn() async {
    try {
      // Build authorization URL
      final authUrl = Uri.https(
        'login.microsoftonline.com',
        '/common/oauth2/v2.0/authorize',
        {
          'client_id': AzureConfig.clientId,
          'response_type': 'code',
          'redirect_uri': AzureConfig.redirectUri,
          'response_mode': 'query',
          'scope': AzureConfig.scopes.join(' '),
          'state': '12345',
        },
      );

      // Launch browser
      await launchUrl(authUrl, mode: LaunchMode.externalApplication);
      
      // Wait for callback
      final code = await _listenForCallback();
      
      // Cancel subscription
      await _sub?.cancel();
      
      if (code != null) {
        // Exchange code for token
        return await _exchangeCodeForToken(code);
      }
      
      return false;
    } catch (e) {
      print('Sign in error: $e');
      return false;
    }
  }
  
  // Start listening for callback
  Future<String?> _listenForCallback() async {
    try {
      // Get initial link (if app was closed)
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        return _extractCode(initialUri.toString());
      }
      
      // Listen for links while app is open
      final completer = Completer<String?>();
      
      _sub = _appLinks.uriLinkStream.listen((Uri? uri) {
        if (uri != null) {
          final code = _extractCode(uri.toString());
          if (code != null) {
            completer.complete(code);
          }
        }
      });
      
      // Timeout after 2 minutes
      return await completer.future.timeout(
        const Duration(minutes: 2),
        onTimeout: () => null,
      );
    } catch (e) {
      print('Callback error: $e');
      return null;
    }
  }
  
  // Extract authorization code from URL
  String? _extractCode(String url) {
    final uri = Uri.parse(url);
    return uri.queryParameters['code'];
  }
  
  // Exchange code for token
  Future<bool> _exchangeCodeForToken(String code) async {
    try {
      final response = await http.post(
        Uri.parse('https://login.microsoftonline.com/common/oauth2/v2.0/token'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'client_id': AzureConfig.clientId,
          'scope': AzureConfig.scopes.join(' '),
          'code': code,
          'redirect_uri': AzureConfig.redirectUri,
          'grant_type': 'authorization_code',
        },
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        await _storeTokens(
          data['access_token'],
          data['refresh_token'],
        );
        return true;
      }
      
      print('Token exchange failed: ${response.body}');
      return false;
    } catch (e) {
      print('Token exchange error: $e');
      return false;
    }
  }
  
Future<void> _storeTokens(String accessToken, String? refreshToken) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_tokenKey, accessToken);
  
  // Store expiry time (tokens typically valid for 1 hour)
  final expiryTime = DateTime.now().add(const Duration(minutes: 55));
  await prefs.setString(_expiryKey, expiryTime.toIso8601String());
  
  if (refreshToken != null) {
    await prefs.setString(_refreshTokenKey, refreshToken);
  }
}
  
  // Sign out
Future<void> signOut() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_tokenKey);
  await prefs.remove(_refreshTokenKey);
  await prefs.remove(_expiryKey);  // ← Add this
}
  
  // Get user profile (test API call)
  Future<Map<String, dynamic>?> getUserProfile() async {
    final token = await getAccessToken();
    if (token == null) return null;
    
    try {
      final response = await http.get(
        Uri.parse('${AzureConfig.graphApiEndpoint}/me'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      
      return null;
    } catch (e) {
      print('Get profile error: $e');
      return null;
    }
  }
}