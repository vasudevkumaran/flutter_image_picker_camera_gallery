import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Image Uploader',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const ImageUploaderScreen(),
    );
  }
}

class ImageUploaderScreen extends StatefulWidget {
  const ImageUploaderScreen({super.key});

  @override
  State<ImageUploaderScreen> createState() => _ImageUploaderScreenState();
}

class _ImageUploaderScreenState extends State<ImageUploaderScreen> {
  File? _imageFile;
  String _status = 'No Image Selected';
  String? _imageUrl;
  bool _isLoading = false;
  final ImagePicker _picker = ImagePicker();

  /// Shows a dialog to let the user choose between camera and gallery.
  Future<void> _showImageSourceDialog() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text('Select Image Source'),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                GestureDetector(
                  child: const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: Text('Gallery'),
                  ),
                  onTap: () {
                    _pickImage(ImageSource.gallery);
                    Navigator.of(context).pop();
                  },
                ),
                const Padding(padding: EdgeInsets.all(8.0)),
                GestureDetector(
                  child: const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: Text('Camera'),
                  ),
                  onTap: () {
                    _pickImage(ImageSource.camera);
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Picks an image from the specified source.
  Future<void> _pickImage(ImageSource source) async {
    try {
      final pickedFile = await _picker.pickImage(source: source);
      if (pickedFile != null) {
        setState(() {
          _imageFile = File(pickedFile.path);
          _status = 'Image selected. Ready to upload.';
          _imageUrl = null; // Reset previous URL
        });
      } else {
        setState(() {
          _status = 'No image selected.';
        });
      }
    } catch (e) {
      setState(() {
        _status = 'Error picking image: $e';
      });
    }
  }

  /// Converts the image to Base64 and uploads it to the server.
  Future<void> _uploadImage() async {
    if (_imageFile == null) {
      setState(() {
        _status = 'Please select an image first.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _status = 'Uploading...';
    });

    try {
      // Read image bytes
      List<int> imageBytes = await _imageFile!.readAsBytes();
      // Convert to Base64
      String base64Image = base64Encode(imageBytes);

      // Prepare the request
      final uri = Uri.parse('https://accesscontrolone.com/itrv4/index.php/clients/get_photo_save');
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'photo': base64Image,
        }),
      );

      // Handle the response
      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        setState(() {
          _status = 'Upload successful!';
          // Assuming the server responds with a JSON object containing the URL
          _imageUrl = 'https://accesscontrolone.com/itrv4/uploads/$responseData["data.file_name"]';
        });
      } else {
        setState(() {
          _status = 'Upload failed. Server responded with ${response.statusCode}';
          _imageUrl = null;
        });
      }
    } catch (e) {
      setState(() {
        _status = 'An error occurred during upload: $e';
        _imageUrl = null;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Image Uploader'),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                // Image preview container
                Container(
                  width: double.infinity,
                  height: 250,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    border: Border.all(color: Colors.grey.shade400),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _imageFile != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            _imageFile!,
                            fit: BoxFit.cover,
                          ),
                        )
                      : const Center(
                          child: Text(
                            'Image Preview',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                ),
                const SizedBox(height: 20),

                // Status text
                Text(
                  _status,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 20),

                // Loading indicator
                if (_isLoading)
                  const CircularProgressIndicator()
                else
                  // Take Picture button
                  ElevatedButton.icon(
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Take Picture'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                      textStyle: const TextStyle(fontSize: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _showImageSourceDialog,
                  ),
                const SizedBox(height: 10),

                // Upload button
                if (_imageFile != null && !_isLoading)
                  ElevatedButton.icon(
                    icon: const Icon(Icons.cloud_upload),
                    label: const Text('Upload Image'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                      textStyle: const TextStyle(fontSize: 16),
                       shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _uploadImage,
                  ),
                const SizedBox(height: 20),

                // Display server response URL
                if (_imageUrl != null)
                  Column(
                    children: [
                      const Text(
                        'Server Response (Image URL):',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        _imageUrl!,
                        style: const TextStyle(color: Colors.blue, decoration: TextDecoration.underline),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
