class Note {
  final String id;
  final String title;
  final String content;
  final int imageCount; // Menyimpan jumlah lampiran gambar (0-3)

  const Note({
    required this.id,
    required this.title,
    required this.content,
    this.imageCount = 0,
  });
}