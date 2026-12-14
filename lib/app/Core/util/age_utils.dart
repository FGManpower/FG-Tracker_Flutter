class AgeUtils {
  static int calculateAge(DateTime dob) {
    final now = DateTime.now();
    int age = now.year - dob.year;
    if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age;
  }
  static bool isUnder18(DateTime dob) => calculateAge(dob) < 18;
  static String formatAge(DateTime dob) {
    final age = calculateAge(dob);
    return age == 1 ? '1 year old' : '$age years old';
  }
  static String formatDate(DateTime dob) =>
      '${dob.day.toString().padLeft(2, '0')}/${dob.month.toString().padLeft(2, '0')}/${dob.year}';
}
