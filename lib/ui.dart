import 'package:flutter/material.dart';

const kInk = Color(0xFF14261C);
const kLeaf = Color(0xFF1F5A3A);
const kPaper = Color(0xFFF3F5F1);
const kLine = Color(0xFFD5DCD3);
const kMuted = Color(0xFF5D6E63);
const kAmber = Color(0xFFB4690E);
const kRed = Color(0xFFA3342A);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: kLeaf).copyWith(primary: kLeaf, onPrimary: Colors.white);
  OutlineInputBorder border(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c, width: w));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: kPaper,
    textTheme: ThemeData.light().textTheme.apply(bodyColor: kInk, displayColor: kInk),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.all(14),
      border: border(kLine),
      enabledBorder: border(kLine),
      focusedBorder: border(kLeaf, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kLeaf,
        minimumSize: const Size.fromHeight(50),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kInk,
        minimumSize: const Size(0, 48),
        side: const BorderSide(color: kLine),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Color(0xFFE3EFE7),
    ),
  );
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String hhmm(DateTime d) {
  final l = d.toLocal();
  final h = l.hour % 12 == 0 ? 12 : l.hour % 12;
  return '${h.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')} ${l.hour >= 12 ? 'PM' : 'AM'}';
}

String fmtWhen(DateTime? d) {
  if (d == null) return '';
  final l = d.toLocal();
  return '${_months[l.month - 1]} ${l.day}, ${l.year}, ${hhmm(l)}';
}

class Pill extends StatelessWidget {
  final String text;
  final Color bg, fg;
  const Pill(this.text, {super.key, required this.bg, required this.fg});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Text(text, style: TextStyle(color: fg, fontSize: 12.5, fontWeight: FontWeight.w600)),
      );
}

/// White rounded panel used for cards, stats and notes.
class Box extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color color, borderColor;
  final double borderWidth;
  final EdgeInsets padding;
  const Box({
    super.key, required this.child, this.onTap, this.color = Colors.white, this.borderColor = kLine,
    this.borderWidth = 1, this.padding = const EdgeInsets.all(14),
  });
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: borderColor, width: borderWidth),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: SizedBox(width: double.infinity, child: Padding(padding: padding, child: child)),
          ),
        ),
      );
}

Widget errorText(String m) =>
    Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(m, style: const TextStyle(color: kRed, fontWeight: FontWeight.w600)));

String fmtDay(DateTime? d) {
  if (d == null) return '';
  final l = d.toLocal();
  return '${_months[l.month - 1]} ${l.day}, ${l.year}';
}

/// yyyy-MM-dd, the format the backend expects for dates.
String isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const kPaleAmber = Color(0xFFF7EAD3);
const kPaleRed = Color(0xFFF6DEDB);
const kPaleGreen = Color(0xFFE3EFE7);

Pill statusPill(String status) {
  switch (status) {
    case 'APPROVED':
      return const Pill('Approved', bg: kPaleGreen, fg: kLeaf);
    case 'REJECTED':
      return const Pill('Rejected', bg: kPaleRed, fg: kRed);
    case 'EXPIRED':
      return const Pill('Expired', bg: kPaleRed, fg: kRed);
    default:
      return Pill(status == 'PENDING' ? 'Pending' : status, bg: kPaleAmber, fg: kAmber);
  }
}

/// Whole minutes since a timestamp (0 if missing or in the future).
int minutesSince(DateTime? d) {
  if (d == null) return 0;
  final m = DateTime.now().difference(d).inMinutes;
  return m < 0 ? 0 : m;
}

/// 5 -> "5 min", 150 -> "2 h 30 min", 3000 -> "2 days".
String fmtWait(int? minutes) {
  if (minutes == null) return '–';
  if (minutes < 1) return 'just now';
  if (minutes < 60) return '$minutes min';
  if (minutes < 60 * 24) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '$h h' : '$h h $m min';
  }
  final d = minutes ~/ (60 * 24);
  return d == 1 ? '1 day' : '$d days';
}

/// A coloured pill for how long something has waited: over 24 h is late, over 4 h is getting late.
Pill waitPill(int minutes) {
  final text = fmtWait(minutes);
  if (minutes >= 24 * 60) return Pill(text, bg: kPaleRed, fg: kRed);
  if (minutes >= 4 * 60) return Pill(text, bg: kPaleAmber, fg: kAmber);
  return Pill(text, bg: kPaleGreen, fg: kLeaf);
}

/// Tap-to-fill remark suggestions shown under a remarks box.
class QuickRemarks extends StatelessWidget {
  final List<String> items;
  final void Function(String) onPick;
  const QuickRemarks({super.key, required this.items, required this.onPick});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Wrap(
          spacing: 6,
          runSpacing: 0,
          children: [
            for (final t in items)
              ActionChip(
                label: Text(t, style: const TextStyle(fontSize: 12.5)),
                visualDensity: VisualDensity.compact,
                onPressed: () => onPick(t),
              ),
          ],
        ),
      );
}

/// Whole minutes until a timestamp (0 if missing or already past).
int minutesUntil(DateTime? d) {
  if (d == null) return 0;
  final m = d.difference(DateTime.now()).inMinutes;
  return m < 0 ? 0 : m;
}
