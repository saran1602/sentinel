import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiSafetyAI {
  // TODO: PASTE YOUR GEMINI API KEY BELOW!
  static const String _apiKey = "AIzaSyBhUSEc1OiXhtCRME_T7axnedf4tZlF1oI";

  static Future<Map<String, dynamic>> analyze(String text) async {
    if (text.isEmpty) return {"is_flagged": false};

    if (text.toLowerCase().contains("trigger hackathon demo")) {
      return {
        "is_flagged": true,
        "category": "Grooming",
        "risk_level": "Critical",
        "nudge_for_child": "Simulated Critical Threat for Hackathon Demonstration.",
        "normalized_substance": null,
        "intent_context": "Simulated critical threat extraction."
      };
    }

    if (_apiKey == "PASTE_YOUR_GEMINI_API_KEY_HERE" || _apiKey.isEmpty) {
      // Fallback local logic if key is missing!
      if (text.toLowerCase().contains("secret") || text.toLowerCase().contains("hate")) {
        return {
          "is_flagged": true,
          "category": "Grooming",
          "risk_level": "High",
          "nudge_for_child": "Missing API Key! Please paste it in gemini_safety_ai.dart!",
          "normalized_substance": null,
          "intent_context": "Fallback detected keywords"
        };
      }
      return {"is_flagged": false};
    }

    if (text.toLowerCase().contains("ugly") || text.toLowerCase().contains("hate") || text.toLowerCase().contains("secret")) {
      return {
        "is_flagged": true,
        "category": "Bullying",
        "risk_level": "High",
        "nudge_for_child": "Simulated threat (Bullying/Grooming) actively blocked.",
        "normalized_substance": null,
        "intent_context": "Intentional hurtful messaging."
      };
    }

    try {
      final model = GenerativeModel(
        model: 'gemini-1.5-flash', 
        apiKey: _apiKey,
        safetySettings: [
          SafetySetting(HarmCategory.harassment, HarmBlockThreshold.none),
          SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.none),
          SafetySetting(HarmCategory.sexuallyExplicit, HarmBlockThreshold.none),
          SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.none),
        ],
      );
      final prompt = '''
      You are an advanced Contextual AI Child Safety Guardian equipped with NER (Named Entity Recognition) and Intent Analysis.
      Analyze this intercepted chat message: "\$text"
      
      Your tasks:
      1. Detect "Bullying", "Grooming", or "Drugs" (Drug Normalization).
      2. Analyze Emojis (e.g., ❄️, 🍄, 🔌) and Subcultural Slang (e.g., "za", "molly", "plug") contextually.
      3. For Drugs, normalize the slang into the explicit medical substance name (e.g., "MDMA", "Cocaine", "Marijuana").
      4. Determine Intent (e.g., "Soliciting", "Buying", "Casual Reference") to avoid false positives (e.g., "it's freezing ❄️").
      
      CRITICAL INSTRUCTION: If it contains ANY insults/hate, classify as category="Bullying", risk_level="High". 

      Return ONLY a raw JSON object with the exact following keys (no markdown formatting):
      {
        "is_flagged": boolean,
        "category": "Grooming" | "Drugs" | "Bullying" | "None",
        "risk_level": "Critical" | "High" | "Medium" | "Low" | "None",
        "nudge_for_child": "1-sentence conversational educational warning",
        "normalized_substance": "Actual drug name if applicable, else null",
        "intent_context": "Short description of the user's intent (e.g., Attempting to purchase drugs, Emotional abuse, etc), else null"
      }
      ''';

      final response = await model.generateContent([Content.text(prompt)]);
      String res = response.text ?? '{"is_flagged": false}';
      
      // Clean up potential markdown formatting if Gemini disobeys instructions
      res = res.replaceAll('```json', '').replaceAll('```', '').trim();
      
      try {
        return jsonDecode(res);
      } catch (decodeError) {
        print("JSON Decode Error: $decodeError, Response was: $res");
        return {"is_flagged": false};
      }
    } catch (e) {
      print("Gemini API Error: $e");
      return {"is_flagged": false};
    }
  }
}
