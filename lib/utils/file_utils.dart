String formatFileSize(int bytes) {
  if (bytes <= 0) {
    return '0 B';
  }
  const suffixes = ['B', 'KB', 'MB', 'GB'];
  double size = bytes.toDouble();
  int index = 0;
  while (size >= 1024 && index < suffixes.length - 1) {
    size /= 1024;
    index++;
  }
  return '${size.toStringAsFixed(size >= 10 || index == 0 ? 0 : 1)} ${suffixes[index]}';
}
