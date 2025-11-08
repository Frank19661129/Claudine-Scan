import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../services/auth_service.dart';
import '../services/onedrive_service.dart';
import '../services/pdf_service.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final ImagePicker _picker = ImagePicker();
  final List<String> _capturedImages = [];

  Future<void> _captureImage() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );

      if (photo != null) {
        setState(() {
          _capturedImages.add(photo.path);
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Pagina ${_capturedImages.length} vastgelegd'),
              duration: const Duration(seconds: 1),
            ),
          );
        }
      }
    } catch (e) {
      print('Capture error: $e');
    }
  }

  void _showPreview() {
    if (_capturedImages.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PreviewScreen(
          imagePaths: _capturedImages,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FrankScan'),
        backgroundColor: const Color(0xFF0066CC),
        actions: [
          if (_capturedImages.isNotEmpty)
            TextButton(
              onPressed: _showPreview,
              child: Text(
                '${_capturedImages.length} pagina${_capturedImages.length > 1 ? "'s" : ""}',
                style: const TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // FS Logo
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: const Color(0xFF0066CC),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Center(
                child: Text(
                  'FS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 40),
            
            Text(
              _capturedImages.isEmpty
                  ? 'Geen pagina\'s gescand'
                  : '${_capturedImages.length} pagina${_capturedImages.length > 1 ? "'s" : ""} gescand',
              style: const TextStyle(fontSize: 18),
            ),
            
            const SizedBox(height: 40),
            
            // Scan button
            ElevatedButton.icon(
              onPressed: _captureImage,
              icon: const Icon(Icons.camera_alt, size: 30),
              label: const Text(
                'Scan Pagina',
                style: TextStyle(fontSize: 20),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0066CC),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 20,
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Preview button (if images)
            if (_capturedImages.isNotEmpty)
              OutlinedButton.icon(
                onPressed: _showPreview,
                icon: const Icon(Icons.preview),
                label: Text(
                  'Bekijk & Upload (${_capturedImages.length})',
                  style: const TextStyle(fontSize: 18),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0066CC),
                  side: const BorderSide(color: Color(0xFF0066CC)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 15,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Preview Screen
class PreviewScreen extends StatefulWidget {
  final List<String> imagePaths;

  const PreviewScreen({
    super.key,
    required this.imagePaths,
  });

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  bool _isUploading = false;

  Future<void> _handleUpload() async {
    setState(() => _isUploading = true);

    try {
      print('Starting upload process...');
      
      // Get services
      final authService = AuthService();
      final oneDriveService = OneDriveService();
      final pdfService = PdfService();

      // Get access token
      final token = await authService.getAccessToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }
      print('Got access token');

      // Generate PDF
      print('Generating PDF from ${widget.imagePaths.length} images...');
      final pdfFile = await pdfService.generatePdf(widget.imagePaths);
      print('PDF generated: ${pdfFile.path}');

      // Upload to OneDrive
      print('Uploading to OneDrive...');
      final success = await oneDriveService.uploadFile(
        accessToken: token,
        file: pdfFile,
        fileName: pdfFile.path.split('/').last,
      );

      if (success && mounted) {
        print('Upload successful!');
        
        // Success - go back to home
        Navigator.popUntil(context, (route) => route.isFirst);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Document geüpload naar OneDrive!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      } else {
        throw Exception('Upload failed');
      }
    } catch (e) {
      print('Upload error: $e');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload mislukt: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.imagePaths.length} Pagina${widget.imagePaths.length > 1 ? "'s" : ""}'),
        backgroundColor: const Color(0xFF0066CC),
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              itemCount: widget.imagePaths.length,
              itemBuilder: (context, index) {
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Pagina ${index + 1} van ${widget.imagePaths.length}',
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: Image.file(
                        File(widget.imagePaths[index]),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.all(20),
            child: _isUploading
                ? const Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 10),
                      Text('PDF maken en uploaden...'),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            side: const BorderSide(color: Color(0xFF0066CC)),
                            foregroundColor: const Color(0xFF0066CC),
                          ),
                          child: const Text(
                            'Terug',
                            style: TextStyle(fontSize: 18),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _handleUpload,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0066CC),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          child: const Text(
                            'Uploaden',
                            style: TextStyle(fontSize: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}