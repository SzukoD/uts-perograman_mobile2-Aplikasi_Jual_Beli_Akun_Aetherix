/// Format angka ke Rupiah, contoh 950000 -> "Rp 950.000".
String rupiah(num value) {
  final s = value.round().abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    b.write(s[i]);
    final remaining = s.length - i - 1;
    if (remaining > 0 && remaining % 3 == 0) b.write('.');
  }
  return '${value < 0 ? '-' : ''}Rp $b';
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
];

String two(int n) => n.toString().padLeft(2, '0');

String timeHM(DateTime d) {
  final l = d.toLocal();
  return '${two(l.hour)}:${two(l.minute)}';
}

String dateLabel(DateTime d) {
  final l = d.toLocal();
  return '${l.day} ${_months[l.month - 1]} ${l.year}';
}

String dateTimeLabel(DateTime d) => '${dateLabel(d)}, ${timeHM(d)}';

/// Label waktu relatif untuk notifikasi / chat list.
String relativeTime(DateTime d) {
  final diff = DateTime.now().difference(d.toLocal());
  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays < 7) return '${diff.inDays} hari lalu';
  return dateLabel(d);
}
