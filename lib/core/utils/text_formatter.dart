/// Text Formatter Utility
class TextFormatter {
  /// Capitalize first letter of each word
  /// Example: "nasi goreng" -> "Nasi Goreng"
  static String capitalizeWords(String text) {
    if (text.isEmpty) return text;
    
    return text.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }
  
  /// Capitalize first letter of sentence
  /// Example: "nasi goreng" -> "Nasi goreng"
  static String capitalizeSentence(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}
