/// 4500 -> ₹4,500 (simple thousands grouping; Indian lakh grouping can come later)
String inr(int n) =>
    '₹${n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',')}';

String yesNo(bool? v) => v == true ? 'Yes' : 'No';

String prettyType(String type) {
  switch (type) {
    case 'HOSTEL':
      return 'Hostel / PG';
    case 'LIBRARY':
      return 'Library';
    case 'MESS':
      return 'Mess';
    default:
      return type;
  }
}
