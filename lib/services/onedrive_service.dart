import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/azure_config.dart';

class OneDriveService {
  static const String _folderKey = 'onedrive_folder_path';
  
  // Get configured folder path
  Future<String?> getFolderPath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_folderKey);
  }
  
  // Set folder path
  Future<void> setFolderPath(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_folderKey, path);
  }
  
  // Upload file to OneDrive
  Future<bool> uploadFile({
    required String accessToken,
    required File file,
    required String fileName,
    String? folderPath,
  }) async {
    try {
      // Use configured folder or default
      final targetFolder = folderPath ?? await getFolderPath() ?? 'Frankscan/Inbox';
      
      // Build upload URL
      final uploadUrl = Uri.parse(
        '${AzureConfig.graphApiEndpoint}/me/drive/root:/$targetFolder/$fileName:/content'
      );
      
      // Read file bytes
      final fileBytes = await file.readAsBytes();
      
      // Upload
      final response = await http.put(
        uploadUrl,
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/pdf',
        },
        body: fileBytes,
      );
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        print('Upload successful: $fileName');
        return true;
      }
      
      print('Upload failed: ${response.statusCode} - ${response.body}');
      return false;
    } catch (e) {
      print('Upload error: $e');
      return false;
    }
  }
  
  // List folders (for folder picker - future feature)
  Future<List<Map<String, dynamic>>> listFolders(String accessToken) async {
    try {
      final response = await http.get(
        Uri.parse('${AzureConfig.graphApiEndpoint}/me/drive/root/children'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final folders = (data['value'] as List)
            .where((item) => item['folder'] != null)
            .toList();
        return List<Map<String, dynamic>>.from(folders);
      }
      
      return [];
    } catch (e) {
      print('List folders error: $e');
      return [];
    }
  }
}