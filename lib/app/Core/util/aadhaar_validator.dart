/// Aadhaar validation: 12 digits + Verhoeff checksum (UIDAI algorithm).
/// Extracted from the screen so it is testable & reusable.
/// NOTE: Never store the full Aadhaar number. Use only for input validation.
class AadhaarValidator {
  static String? validate(String? value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) return 'Please enter your Aadhaar number';
    if (!RegExp(r'^\d{12}$').hasMatch(input)) {
      return 'Aadhaar number must contain exactly 12 digits';
    }
    if (!_isValidChecksum(input)) return 'Please enter a valid Aadhaar number';
    return null;
  }

  static bool _isValidChecksum(String number) {
    const d = [
      [0,1,2,3,4,5,6,7,8,9],[1,2,3,4,0,6,7,8,9,5],[2,3,4,0,1,7,8,9,5,6],
      [3,4,0,1,2,8,9,5,6,7],[4,0,1,2,3,9,5,6,7,8],[5,9,8,7,6,0,4,3,2,1],
      [6,5,9,8,7,1,0,4,3,2],[7,6,5,9,8,2,1,0,4,3],[8,7,6,5,9,3,2,1,0,4],
      [9,8,7,6,5,4,3,2,1,0],
    ];
    const p = [
      [0,1,2,3,4,5,6,7,8,9],[1,5,7,6,2,8,3,0,9,4],[5,8,0,3,7,9,6,1,4,2],
      [8,9,1,6,0,4,3,5,2,7],[9,4,5,3,1,2,6,8,7,0],[4,2,8,6,5,7,3,9,0,1],
      [2,7,9,3,8,0,6,4,1,5],[7,0,4,6,9,1,3,2,5,8],
    ];
    int checksum = 0;
    final reversed = number.split('').reversed.toList();
    for (int i = 0; i < reversed.length; i++) {
      checksum = d[checksum][p[i % 8][int.parse(reversed[i])]];
    }
    return checksum == 0;
  }
}
