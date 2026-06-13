import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/note.dart';
import '../helpers/file_helper.dart';

class NoteEditorScreen extends StatefulWidget {
  final Note? note;
  const NoteEditorScreen({super.key, this.note});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final FileHelper _fileHelper = FileHelper();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  bool _isSaving = false;

  // Tantangan: Melacak 3 slot gambar lewat List berpanjang 3 (Indeks 0, 1, 2)
  final List<File?> _imageFiles = [null, null, null];
  final List<bool> _hasExistingImages = [false, false, false];

  bool get isEditMode => widget.note != null;
  late final String _resolvedNoteId;

  @override
  void initState() {
    super.initState();
    _resolvedNoteId = widget.note?.id ?? _fileHelper.generateNoteId();
    if (isEditMode) {
      _titleController.text = widget.note!.title;
      _contentController.text = widget.note!.content;
      _loadAllExistingImages();
    }
  }

  Future<void> _loadAllExistingImages() async {
    for (int i = 1; i <= 3; i++) {
      final img = await _fileHelper.getNoteImageFileByIndex(_resolvedNoteId, i);
      if (mounted && img != null) {
        setState(() {
          _imageFiles[i - 1] = img;
          _hasExistingImages[i - 1] = true;
        });
      }
    }
  }

  // Memasukkan gambar baru ke slot kosong pertama yang ditemukan
  Future<void> _pickImage() async {
    int emptySlotIndex = _imageFiles.indexOf(null);
    if (emptySlotIndex == -1) return; // Keamanan tambahan jika kuota penuh

    final picker = ImagePicker();
    final xFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 100);

    if (xFile != null && mounted) {
      setState(() {
        _imageFiles[emptySlotIndex] = File(xFile.path);
      });
    }
  }

  // Mengosongkan status gambar pada indeks terpilih
  void _removeImage(int index) {
    setState(() {
      _imageFiles[index] = null;
      _hasExistingImages[index] = false;
    });
  }

  Future<void> _saveNote() async {
    if (_titleController.text.trim().isEmpty && _contentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Judul atau isi catatan tidak boleh kosong.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      // 1. Amankan penulisan berkas teks utama
      await _fileHelper.saveNote(_resolvedNoteId, _titleController.text.trim(), _contentController.text.trim());

      // 2. Evaluasi status sinkronisasi 3 slot gambar fisik
      for (int i = 0; i < 3; i++) {
        final currentFile = _imageFiles[i];
        final targetIndex = i + 1; // Representasi nomor file image_1, image_2, image_3

        if (currentFile != null) {
          // Lakukan kompresi dan simpan hanya jika jalurnya adalah file baru di luar sandbox
          if (!currentFile.path.contains(_resolvedNoteId)) {
            await _fileHelper.saveNoteImage(_resolvedNoteId, targetIndex, currentFile.path);
          }
        } else {
          // Jika slot kosong di memori tetapi sebelumnya ada file fisik terdeteksi, hapus file tersebut
          await _fileHelper.deleteNoteImage(_resolvedNoteId, targetIndex);
        }
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  int get _activeImageCount => _imageFiles.where((element) => element != null).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditMode ? 'Edit Catatan' : 'Catatan Baru'),
        actions: [
          _isSaving
              ? const Padding(padding: EdgeInsets.all(16), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
              : IconButton(icon: const Icon(Icons.save), onPressed: _saveNote),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(hintText: 'Judul catatan', border: InputBorder.none),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            TextField(
              controller: _contentController,
              decoration: const InputDecoration(hintText: 'Tulis catatanmu di sini...', border: InputBorder.none),
              maxLines: null,
              minLines: 8,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 20),

            // TANTANGAN: Merender daftar gambar secara horizontal jika ada komponen aktif
            if (_activeImageCount > 0)
              SizedBox(
                height: 160,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: 3,
                  itemBuilder: (context, index) {
                    final file = _imageFiles[index];
                    if (file == null) return const SizedBox.shrink();

                    return Container(
                      margin: const EdgeInsets.only(right: 12),
                      width: 120,
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(file, width: 120, height: 160, fit: BoxFit.cover),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: CircleAvatar(
                              backgroundColor: Colors.black54,
                              radius: 14,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: const Icon(Icons.close, size: 16, color: Colors.white),
                                onPressed: () => _removeImage(index),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 6,
                            left: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(4)),
                              child: Text('Slot ${index + 1}', style: const TextStyle(color: Colors.white, fontSize: 10)),
                            ),
                          )
                        ],
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 16),

            // TANTANGAN: Tombol penambah gambar dinonaktifkan secara otomatis jika kuota penuh
            OutlinedButton.icon(
              onPressed: _activeImageCount < 3 ? _pickImage : null,
              icon: const Icon(Icons.image),
              label: Text(_activeImageCount < 3 ? 'Lampirkan Gambar ($_activeImageCount/3)' : 'Kuota Penuh (3/3)'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }
}