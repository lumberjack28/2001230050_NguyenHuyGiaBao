import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:path/path.dart' as p;

import '../main.dart';
import '../storage_helper.dart';

/// Bài tập 2 (Mục 5.2): Firebase Storage Upload
/// - Giao diện giống hình mẫu trang 10
/// - Upload file bằng UploadTask và EventListener (snapshotEvents)
/// - Hiển thị danh sách file đã và đang upload
/// - Hiện tiến trình (%), quản lý Pause / Resume / Stop
class Bai2StorageScreen extends StatefulWidget {
  const Bai2StorageScreen({super.key});

  @override
  State<Bai2StorageScreen> createState() => _Bai2StorageScreenState();
}

enum _UploadStatus { running, paused, success, canceled, error }

class _UploadItem {
  final String id;
  final String fileName;
  final String extensionLabel;
  final int totalBytes;
  UploadTask? task;
  StreamSubscription<TaskSnapshot>? subscription;
  double progress = 0.0; // 0.0 -> 1.0
  _UploadStatus status;
  String? downloadUrl;
  String? errorMessage;

  _UploadItem({
    required this.id,
    required this.fileName,
    required this.extensionLabel,
    required this.totalBytes,
    this.task,
    this.status = _UploadStatus.running,
  });
}

class _Bai2StorageScreenState extends State<Bai2StorageScreen> {
  static const Color _skyBlue = Color(0xFF4FC3F7);
  final Logger _logger = Logger();
  final List<_UploadItem> _items = [];
  bool _isEditMode = false;

  @override
  void dispose() {
    for (final item in _items) {
      item.subscription?.cancel();
    }
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.blueGrey.shade800,
      ),
    );
  }

  Future<void> _chooseAndUploadFile() async {
    if (!isFirebaseConnected) {
      _showSnackBar(
        'Chưa cấu hình Firebase. Hãy chạy "flutterfire configure" trước.',
        isError: true,
      );
      return;
    }

    try {
      final List<PlatformFile> files = await FilePicker.pickFiles();
      if (files.isEmpty) return;

      for (final PlatformFile picked in files) {
        await _startUpload(picked);
      }
    } catch (e) {
      _logger.e('Lỗi chọn file: $e');
      _showSnackBar('Không thể chọn file: $e', isError: true);
    }
  }

  Future<void> _startUpload(PlatformFile picked) async {
    final String ext = p.extension(picked.name);
    final String cleanExt =
        ext.replaceFirst('.', '').toUpperCase().padRight(2).substring(0, 2).trim();
    final String refName =
        'uploads/file-${DateTime.now().millisecondsSinceEpoch}_${picked.name}';
    final Reference storageRef = getAppStorage().ref().child(refName);

    final int fileSize = (await picked.length()) ?? 0;

    UploadTask uploadTask;
    if (!kIsWeb && picked.path != null) {
      uploadTask = storageRef.putFile(File(picked.path!));
    } else {
      final bytes = await picked.readAsBytes();
      uploadTask = storageRef.putData(bytes);
    }

    final item = _UploadItem(
      id: '${DateTime.now().microsecondsSinceEpoch}_${picked.name}',
      fileName: picked.name,
      extensionLabel: cleanExt.isEmpty ? 'FL' : cleanExt,
      totalBytes: fileSize,
      task: uploadTask,
      status: _UploadStatus.running,
    );

    setState(() => _items.insert(0, item));

    // EventListener theo dõi tiến trình UploadTask (Mục 5.2)
    item.subscription = uploadTask.snapshotEvents.listen(
      (TaskSnapshot snapshot) async {
        final double pct = snapshot.totalBytes > 0
            ? snapshot.bytesTransferred / snapshot.totalBytes
            : 0.0;

        _UploadStatus nextStatus;
        switch (snapshot.state) {
          case TaskState.running:
            nextStatus = _UploadStatus.running;
            break;
          case TaskState.paused:
            nextStatus = _UploadStatus.paused;
            break;
          case TaskState.success:
            nextStatus = _UploadStatus.success;
            break;
          case TaskState.canceled:
            nextStatus = _UploadStatus.canceled;
            break;
          case TaskState.error:
            nextStatus = _UploadStatus.error;
            break;
        }

        if (mounted) {
          setState(() {
            item.progress = pct;
            item.status = nextStatus;
          });
        }

        if (snapshot.state == TaskState.success) {
          try {
            final url = await snapshot.ref.getDownloadURL();
            _logger.i('File uploaded, download URL: $url');
            if (mounted) {
              setState(() => item.downloadUrl = url);
            }
          } catch (e) {
            _logger.e('Lỗi lấy download URL: $e');
          }
        }
      },
      onError: (Object error) {
        _logger.e('Error uploading file: $error');
        if (mounted) {
          setState(() {
            item.status = _UploadStatus.error;
            item.errorMessage = error.toString();
          });
        }
      },
    );
  }

  Future<void> _pauseUpload(_UploadItem item) async {
    await item.task?.pause();
  }

  Future<void> _resumeUpload(_UploadItem item) async {
    await item.task?.resume();
  }

  Future<void> _stopUpload(_UploadItem item) async {
    await item.task?.cancel();
    if (mounted) {
      setState(() => item.status = _UploadStatus.canceled);
    }
  }

  Future<void> _removeItem(_UploadItem item) async {
    if (item.status == _UploadStatus.running ||
        item.status == _UploadStatus.paused) {
      await item.task?.cancel();
    }
    await item.subscription?.cancel();
    setState(() => _items.remove(item));
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)}KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }

  Color _badgeColor(String ext) {
    switch (ext) {
      case 'AE':
      case 'MP':
        return const Color(0xFF9C7CF4);
      case 'PS':
      case 'PN':
      case 'JP':
        return const Color(0xFF5382F7);
      case 'AI':
      case 'PD':
        return const Color(0xFFF37D59);
      default:
        return const Color(0xFF26A69A);
    }
  }

  Color _progressColor(_UploadStatus status) {
    switch (status) {
      case _UploadStatus.success:
        return const Color(0xFF66D19E);
      case _UploadStatus.paused:
        return const Color(0xFFFFCA28);
      case _UploadStatus.canceled:
      case _UploadStatus.error:
        return const Color(0xFFEF5350);
      case _UploadStatus.running:
        return _skyBlue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.close, color: _skyBlue),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: const Text(
          'Upload',
          style: TextStyle(
            color: Color(0xFF9E9E9E),
            fontSize: 17,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          if (_items.isNotEmpty)
            TextButton(
              onPressed: () => setState(() => _isEditMode = !_isEditMode),
              child: Text(
                _isEditMode ? 'Done' : 'Edit',
                style: const TextStyle(
                  color: _skyBlue,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _items.isEmpty ? _buildEmptyState() : _buildUploadList(),
          ),
          // Nút Choose File ở đáy màn hình giống mẫu
          SizedBox(
            width: double.infinity,
            height: 58,
            child: ElevatedButton(
              onPressed: _chooseAndUploadFile,
              style: ElevatedButton.styleFrom(
                backgroundColor: _skyBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                ),
              ),
              child: const Text(
                'Choose File',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 180,
            height: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.rotate(
                  angle: -0.25,
                  child: Container(
                    width: 68,
                    height: 82,
                    margin: const EdgeInsets.only(right: 54, bottom: 26),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFECB3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                Transform.rotate(
                  angle: 0.25,
                  child: Container(
                    width: 68,
                    height: 82,
                    margin: const EdgeInsets.only(left: 54, bottom: 26),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE1BEE7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                Container(
                  width: 112,
                  height: 76,
                  margin: const EdgeInsets.only(top: 26),
                  decoration: BoxDecoration(
                    color: _skyBlue,
                    borderRadius: BorderRadius.circular(40),
                    boxShadow: [
                      BoxShadow(
                        color: _skyBlue.withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.arrow_upward_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Chưa có tệp nào được tải lên',
            style: TextStyle(color: Colors.black45, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadList() {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      itemCount: _items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 20),
      itemBuilder: (context, index) {
        final item = _items[index];
        final int pctInt = (item.progress * 100).clamp(0, 100).round();

        return Row(
          children: [
            // Biểu tượng loại file (AE, PS, AI, ...)
            Container(
              width: 44,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _badgeColor(item.extensionLabel),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                item.extensionLabel,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Tên file, dung lượng, thanh tiến trình %
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF424242),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_formatSize(item.totalBytes)} · $pctInt%',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black45,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: item.progress,
                      minHeight: 4,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _progressColor(item.status),
                      ),
                    ),
                  ),
                  if (item.status == _UploadStatus.canceled)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Đã dừng (Stopped)',
                        style: TextStyle(fontSize: 11, color: Colors.redAccent),
                      ),
                    ),
                  if (item.status == _UploadStatus.error)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Lỗi: ${item.errorMessage ?? "Upload thất bại"}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.redAccent,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // Nút điều khiển: Pause / Resume / Stop / Checkmark / Delete
            _buildTrailingControls(item),
          ],
        );
      },
    );
  }

  Widget _buildTrailingControls(_UploadItem item) {
    if (_isEditMode) {
      return IconButton(
        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
        tooltip: 'Xóa khỏi danh sách',
        onPressed: () => _removeItem(item),
      );
    }

    switch (item.status) {
      case _UploadStatus.success:
        return IconButton(
          icon: const Icon(Icons.check, color: Color(0xFF66D19E)),
          tooltip: 'Đã tải lên thành công',
          onPressed: () {
            if (item.downloadUrl != null) {
              _showSnackBar('URL: ${item.downloadUrl}');
            }
          },
        );
      case _UploadStatus.running:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.pause, color: _skyBlue, size: 22),
              tooltip: 'Tạm dừng (Pause)',
              onPressed: () => _pauseUpload(item),
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              padding: EdgeInsets.zero,
            ),
            IconButton(
              icon: const Icon(Icons.stop, color: Colors.redAccent, size: 22),
              tooltip: 'Dừng hẳn (Stop)',
              onPressed: () => _stopUpload(item),
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              padding: EdgeInsets.zero,
            ),
          ],
        );
      case _UploadStatus.paused:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(
                Icons.play_arrow,
                color: Color(0xFFFFCA28),
                size: 24,
              ),
              tooltip: 'Tiếp tục (Resume)',
              onPressed: () => _resumeUpload(item),
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              padding: EdgeInsets.zero,
            ),
            IconButton(
              icon: const Icon(Icons.stop, color: Colors.redAccent, size: 22),
              tooltip: 'Dừng hẳn (Stop)',
              onPressed: () => _stopUpload(item),
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              padding: EdgeInsets.zero,
            ),
          ],
        );
      case _UploadStatus.canceled:
      case _UploadStatus.error:
        return IconButton(
          icon: const Icon(Icons.close, color: Colors.redAccent),
          tooltip: 'Xóa mục này',
          onPressed: () => _removeItem(item),
        );
    }
  }
}
