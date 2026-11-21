import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logger/logger.dart';
import 'package:path/path.dart' as p;

import '../storage_helper.dart';

/// Form nhập sản phẩm mới (Bài tập 3 - Mục 5.3)
/// Upload ảnh lên Firebase Storage -> Lưu tên, giá, imageUrl vào Firestore
class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  static const Color _purple = Color(0xFF6200EE);

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final Logger _logger = Logger();

  XFile? _pickedImage;
  Uint8List? _webImageBytes;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = kIsWeb ? await file.readAsBytes() : null;
      setState(() {
        _pickedImage = file;
        _webImageBytes = bytes;
      });
    } catch (e) {
      _logger.e('Lỗi chọn ảnh: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể chọn ảnh: $e')),
        );
      }
    }
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      String imageUrl = '';
      String? imagePath;

      // 1. Upload ảnh lên Firebase Storage nếu người dùng đã chọn ảnh
      if (_pickedImage != null) {
        final String ext = p.extension(_pickedImage!.name).isNotEmpty
            ? p.extension(_pickedImage!.name)
            : '.jpg';
        imagePath = 'products/prod-${DateTime.now().millisecondsSinceEpoch}$ext';
        final Reference ref = getAppStorage().ref().child(imagePath);

        if (kIsWeb) {
          final bytes = _webImageBytes ?? await _pickedImage!.readAsBytes();
          await ref.putData(bytes);
        } else {
          await ref.putFile(File(_pickedImage!.path));
        }

        imageUrl = await ref.getDownloadURL();
        _logger.i('Uploaded product image: $imageUrl');
      }

      // 2. Lưu thông tin sản phẩm vào Firestore Database
      final double price = double.parse(_priceController.text.trim());
      await FirebaseFirestore.instance.collection('products').add({
        'name': _nameController.text.trim(),
        'price': price,
        'imageUrl': imageUrl,
        'imagePath': imagePath,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Thêm sản phẩm thành công!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      _logger.e('Lỗi lưu sản phẩm: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi thêm sản phẩm: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: _purple,
        foregroundColor: Colors.white,
        title: const Text('Thêm sản phẩm mới'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Khung chọn ảnh sản phẩm
              GestureDetector(
                onTap: _isSaving ? null : () => _pickImage(ImageSource.gallery),
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F0FA),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _purple.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _pickedImage == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 52,
                              color: _purple,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Nhấn để chọn hình ảnh sản phẩm',
                              style: TextStyle(
                                color: _purple,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        )
                      : (kIsWeb && _webImageBytes != null
                          ? Image.memory(_webImageBytes!, fit: BoxFit.cover)
                          : Image.file(
                              File(_pickedImage!.path),
                              fit: BoxFit.cover,
                            )),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: _isSaving
                        ? null
                        : () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Thư viện'),
                  ),
                  const SizedBox(width: 12),
                  TextButton.icon(
                    onPressed: _isSaving
                        ? null
                        : () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Chụp ảnh'),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Tên sản phẩm
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Tên sản phẩm',
                  hintText: 'Ví dụ: Instinct, Stumpjumper...',
                  prefixIcon: const Icon(Icons.shopping_bag_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập tên sản phẩm';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Giá sản phẩm
              TextFormField(
                controller: _priceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Giá sản phẩm (USD)',
                  hintText: 'Ví dụ: 6999.99',
                  prefixIcon: const Icon(Icons.attach_money),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập giá sản phẩm';
                  }
                  final parsed = double.tryParse(value.trim());
                  if (parsed == null || parsed < 0) {
                    return 'Giá sản phẩm không hợp lệ';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 28),

              // Nút lưu
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveProduct,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.cloud_upload_outlined),
                  label: Text(
                    _isSaving ? 'Đang lưu...' : 'Lưu sản phẩm',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _purple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
