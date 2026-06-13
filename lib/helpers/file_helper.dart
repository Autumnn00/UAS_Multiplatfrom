import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import '../models/note.dart';

class FileHelper {
  // Singleton instance
  static final FileHelper instance = FileHelper._internal();
  factory FileHelper() => instance;
  FileHelper._internal();

  // Mendapatkan direktori dasar utama 'notes'
  Future<Directory> getNotesDirectory() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final notesDir = Directory(join(docsDir.path, 'notes'));
    if (!await notesDir.exists()) {
      await notesDir.create(recursive: true);
    }
    return notesDir;
  }

  // Membuat string ID berbasis stempel waktu unik
  String generateNoteId() {
    return 'note_${DateTime.now().millisecondsSinceEpoch}';
  }

  // Menyimpan data teks teks (Judul di baris 1, konten di baris berikutnya)
  Future<void> saveNote(String noteId, String title, String content) async {
    final notesDir = await getNotesDirectory();
    final noteDir = Directory(join(notesDir.path, noteId));
    if (!await noteDir.exists()) {
      await noteDir.create(recursive: true);
    }
    final file = File(join(noteDir.path, 'content.txt'));
    await file.writeAsString('$title\n$content');
  }

  // Membaca satu objek catatan beserta kalkulasi jumlah gambarnya
  Future<Note?> readNote(String noteId) async {
    final notesDir = await getNotesDirectory();
    final file = File(join(notesDir.path, noteId, 'content.txt'));
    if (!await file.exists()) return null;

    final rawContent = await file.readAsString();
    final lines = rawContent.split('\n');
    final title = lines.first;
    final content = lines.length > 1 ? lines.sublist(1).join('\n') : '';

    // Tantangan: Hitung berapa banyak file image_x.jpg yang eksis di folder ini
    int count = 0;
    for (int i = 1; i <= 3; i++) {
      final imgFile = File(join(notesDir.path, noteId, 'image_$i.jpg'));
      if (await imgFile.exists()) {
        count++;
      }
    }

    return Note(
      id: noteId,
      title: title,
      content: content,
      imageCount: count,
    );
  }

  // Memindai dan mengambil semua koleksi catatan
  Future<List<Note>> getAllNotes() async {
    final notesDir = await getNotesDirectory();
    final List<String> noteIds = [];

    await for (final entity in notesDir.list()) {
      if (entity is Directory) {
        noteIds.add(entity.path.split(Platform.pathSeparator).last);
      }
    }

    // Urutkan dari yang paling baru
    noteIds.sort((a, b) => b.compareTo(a));

    final List<Note> notes = [];
    for (final id in noteIds) {
      final note = await readNote(id);
      if (note != null) notes.add(note);
    }
    return notes;
  }

  // Tantangan: Menyimpan dan mengompresi gambar berdasarkan nomor indeks
  Future<void> saveNoteImage(String noteId, int index, String sourcePath) async {
    final notesDir = await getNotesDirectory();
    final noteDir = Directory(join(notesDir.path, noteId));
    if (!await noteDir.exists()) {
      await noteDir.create(recursive: true);
    }

    final originalBytes = await File(sourcePath).readAsBytes();
    final compressedBytes = await FlutterImageCompress.compressWithList(
      originalBytes,
      quality: 70,
      minWidth: 1080,
      minHeight: 1080,
      format: CompressFormat.jpeg,
    );

    final imageFile = File(join(noteDir.path, 'image_$index.jpg'));
    if (compressedBytes != null) {
      await imageFile.writeAsBytes(compressedBytes);
    }
  }

  // Tantangan: Menghapus satu file gambar pada indeks spesifik
  Future<void> deleteNoteImage(String noteId, int index) async {
    final notesDir = await getNotesDirectory();
    final imageFile = File(join(notesDir.path, noteId, 'image_$index.jpg'));
    if (await imageFile.exists()) {
      await imageFile.delete();
    }
  }

  // Mengambil referensi objek berkas gambar fisik berdasarkan indeks (untuk UI)
  Future<File?> getNoteImageFileByIndex(String noteId, int index) async {
    final notesDir = await getNotesDirectory();
    final imageFile = File(join(notesDir.path, noteId, 'image_$index.jpg'));
    if (!await imageFile.exists()) return null;
    return imageFile;
  }

  // Menghapus folder catatan secara rekursif (bersama isi berkas di dalamnya)
  Future<void> deleteNote(String noteId) async {
    final notesDir = await getNotesDirectory();
    final noteDir = Directory(join(notesDir.path, noteId));
    if (await noteDir.exists()) {
      await noteDir.delete(recursive: true);
    }
  }
}