import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:image/image.dart' as img;

class PdfService {
  // Constants for 200 DPI on A4 paper
  // A4 = 210x297mm, 200 DPI = ~1654x2339 pixels
  static const int maxWidthAt200Dpi = 1654;
  static const int maxHeightAt200Dpi = 2339;

  // Resize image to 200 DPI for A4
  img.Image _resizeToMaxDpi(img.Image image) {
    // Calculate aspect ratio
    final aspectRatio = image.width / image.height;

    int targetWidth;
    int targetHeight;

    // Determine orientation and resize accordingly
    if (aspectRatio > 1) {
      // Landscape - limit by height
      targetHeight = maxWidthAt200Dpi; // Swap for landscape
      targetWidth = maxHeightAt200Dpi;
    } else {
      // Portrait - limit by width
      targetWidth = maxWidthAt200Dpi;
      targetHeight = maxHeightAt200Dpi;
    }

    // Only resize if image is larger than target
    if (image.width > targetWidth || image.height > targetHeight) {
      print('Resizing from ${image.width}x${image.height} to max ${targetWidth}x${targetHeight} (200 DPI)');
      return img.copyResize(
        image,
        width: targetWidth,
        height: targetHeight,
        interpolation: img.Interpolation.average,
      );
    }

    print('Image already within 200 DPI limits: ${image.width}x${image.height}');
    return image;
  }

  // Generate multi-page PDF from images
  Future<File> generatePdf(List<String> imagePaths) async {
    final pdf = pw.Document();

    try {
      // Add each image as a page
      for (final imagePath in imagePaths) {
        print('Processing image: $imagePath');

        final imageFile = File(imagePath);
        if (!await imageFile.exists()) {
          print('Image file not found: $imagePath');
          continue;
        }

        // Read and decode image
        final imageBytes = await imageFile.readAsBytes();

        // Decode image to ensure it's valid
        var decodedImage = img.decodeImage(imageBytes);
        if (decodedImage == null) {
          print('Failed to decode image: $imagePath');
          continue;
        }

        // Resize to 200 DPI max
        decodedImage = _resizeToMaxDpi(decodedImage);

        // Re-encode as JPEG with optimized quality for 200 DPI
        final jpegBytes = img.encodeJpg(decodedImage, quality: 85);
        final image = pw.MemoryImage(jpegBytes);

        print('Image size after compression: ${jpegBytes.length ~/ 1024} KB');

        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            build: (context) {
              return pw.Center(
                child: pw.Image(image, fit: pw.BoxFit.contain),
              );
            },
          ),
        );

        print('Added page to PDF');
      }
      
      if (pdf.document.pdfPageList.pages.isEmpty) {
        throw Exception('No valid images to create PDF');
      }
      
      // Save to temp directory
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'FrankScan_$timestamp.pdf';
      final file = File('${tempDir.path}/$fileName');
      
      print('Saving PDF to: ${file.path}');
      await file.writeAsBytes(await pdf.save());
      
      print('PDF saved successfully: ${file.path}');
      return file;
    } catch (e) {
      print('PDF generation error: $e');
      rethrow;
    }
  }
}