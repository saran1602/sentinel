import 'package:google_generative_ai/google_generative_ai.dart';

void main() async {
  final apiKey = 'AIzaSyBhUSEc1OiXhtCRME_T7axnedf4tZlF1oI';
  
  // Test gemini-pro
  try {
    print("Testing gemini-pro...");
    final modelPro = GenerativeModel(model: 'gemini-pro', apiKey: apiKey);
    final responsePro = await modelPro.generateContent([Content.text('Hello')]);
    print('SUCCESS PRO: \${responsePro.text}');
  } catch(e) {
    print('ERROR PRO: $e');
  }

  // Test gemini-1.5-flash
  try {
    print("Testing gemini-1.5-flash...");
    final modelFlash = GenerativeModel(model: 'gemini-1.5-flash', apiKey: apiKey);
    final responseFlash = await modelFlash.generateContent([Content.text('Hello')]);
    print('SUCCESS FLASH: \${responseFlash.text}');
  } catch(e) {
    print('ERROR FLASH: $e');
  }
}
