import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/onedrive_service.dart';
import 'camera_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService _authService = AuthService();
  final OneDriveService _oneDriveService = OneDriveService();
  bool _isAuthenticated = false;
  bool _isLoading = true;
  String? _userName;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final isAuth = await _authService.isAuthenticated();
    
    if (isAuth) {
      final profile = await _authService.getUserProfile();
      setState(() {
        _isAuthenticated = isAuth;
        _userName = profile?['displayName'];
        _isLoading = false;
      });
    } else {
      setState(() {
        _isAuthenticated = false;
        _isLoading = false;
      });
    }
  }

  Future<void> _handleSignIn() async {
    setState(() => _isLoading = true);

    final success = await _authService.signIn();

    if (success && mounted) {
      await _checkAuth();

      // Check if folder path is configured (first time login)
      final folderPath = await _oneDriveService.getFolderPath();

      if (folderPath == null && mounted) {
        // First time login - show folder selection dialog
        await _showFolderSelectionDialog();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Succesvol ingelogd!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Login mislukt'),
          backgroundColor: Colors.red,
        ),
      );
    }

    setState(() => _isLoading = false);
  }

  Future<void> _showFolderSelectionDialog() async {
    final TextEditingController folderController = TextEditingController(
      text: 'Frankscan/Inbox',
    );

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('OneDrive Map Kiezen'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kies de OneDrive map waar je PDFs wilt opslaan:',
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: folderController,
                  decoration: const InputDecoration(
                    labelText: 'Map pad',
                    hintText: 'bijv. Frankscan/Inbox',
                    helperText: 'De map wordt automatisch aangemaakt als deze niet bestaat',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Voorbeelden:\n• Frankscan/Inbox\n• Documenten/Scans\n• Werk/Administratie',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(null);
              },
              child: const Text('Later'),
            ),
            ElevatedButton(
              onPressed: () {
                final path = folderController.text.trim();
                if (path.isNotEmpty) {
                  Navigator.of(context).pop(path);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0066CC),
                foregroundColor: Colors.white,
              ),
              child: const Text('Opslaan'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      await _oneDriveService.setFolderPath(result);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('OneDrive map ingesteld: $result'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _handleSignOut() async {
    await _authService.signOut();
    setState(() {
      _isAuthenticated = false;
      _userName = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FrankScan'),
        backgroundColor: const Color(0xFF0066CC),
        actions: [
          if (_isAuthenticated)
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: _showFolderSelectionDialog,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0066CC),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Center(
                        child: Text(
                          'FS',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                    
                    const Text(
                      'FrankScan',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    if (_isAuthenticated && _userName != null)
                      Text(
                        'Welkom, $_userName!',
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.green,
                        ),
                      )
                    else
                      const Text(
                        'OneDrive koppeling vereist',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                        ),
                      ),
                    
                    const SizedBox(height: 40),
                    
                    if (!_isAuthenticated)
                      ElevatedButton.icon(
                        onPressed: _handleSignIn,
                        icon: const Icon(Icons.cloud),
                        label: const Text(
                          'OneDrive Koppelen',
                          style: TextStyle(fontSize: 18),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0066CC),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 16,
                          ),
                        ),
                      )
                    else
                      Column(
                        children: [
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const CameraScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.camera_alt),
                            label: const Text(
                              'Start Scannen',
                              style: TextStyle(fontSize: 18),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0066CC),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 32,
                                vertical: 16,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextButton(
                            onPressed: _handleSignOut,
                            child: const Text('Uitloggen'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}