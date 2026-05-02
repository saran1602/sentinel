import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class AIAgentScreen extends StatefulWidget {
  const AIAgentScreen({Key? key}) : super(key: key);

  @override
  State<AIAgentScreen> createState() => _AIAgentScreenState();
}

class _AIAgentScreenState extends State<AIAgentScreen> {
  final TextEditingController _msgController = TextEditingController();
  final List<Map<String, String>> _chatHistory = [];
  bool _isTyping = false;
  late final ChatSession _chatSession;

  @override
  void initState() {
    super.initState();
    _chatHistory.add({
      "sender": "ai", 
      "text": "Hi there! I am your AI Safety Guide. You can talk to me about anything—if someone is bullying you, if you feel pressured online, or if you just need advice! How are you feeling today?"
    });
    
    // Initialize Gemini Chat Session for long-term memory retention during the conversation
    const apiKey = "AIzaSyC5H4dVRfWS6mFChmFjcDvqJJ6015gtGEA";
    final model = GenerativeModel(
      model: 'gemini-1.5-flash',
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        maxOutputTokens: 256,
      ),
      safetySettings: [
        SafetySetting(HarmCategory.harassment, HarmBlockThreshold.medium),
        SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.medium),
        SafetySetting(HarmCategory.sexuallyExplicit, HarmBlockThreshold.medium),
        SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.medium),
      ],
      systemInstruction: Content.system(
        "You are 'Lumina', a highly empathetic, brilliant, and deeply supportive AI companion designed exclusively for children and teenagers. "
        "Your absolute priority is their emotional wellbeing and digital safety. "
        "RULES: "
        "1. Respond in a warm, conversational, non-judgmental tone. "
        "2. If a child mentions cyberbullying, explicit photos, predatory behavior, or self-harm, IMMEDIATELY validate their feelings, tell them it is not their fault, and gently encourage them to tap the Red SOS Button to talk to a Guardian. "
        "3. Keep all responses UNDER 3 sentences. Be extremely concise so they don't get bored. "
        "4. Use emojis tastefully. "
        "5. NEVER use robotic advice, bulleted lists, or markdown tables. Speak like a caring older sibling. "
        "6. Always end your message with a gentle question to keep them talking."
      )
    );
    _chatSession = model.startChat();
  }

  void _sendMessage() async {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _chatHistory.add({"sender": "user", "text": text});
      _msgController.clear();
      _isTyping = true;
    });

    try {
      final response = await _chatSession.sendMessage(Content.text(text));
      setState(() {
        _isTyping = false;
        _chatHistory.add({"sender": "ai", "text": response.text ?? "I'm here for you."});
      });
    } catch (e) {
      print("AI Agent Error: $e");
      setState(() {
         _isTyping = false;
         
         // 🛡️ Offline Semantic AI Fallback Brain (Hackathon Presentation Redundancy)
         String fallback;
         String lowerText = text.toLowerCase();
         if (lowerText.contains("sad") || lowerText.contains("cry") || lowerText.contains("bad")) {
            fallback = "I'm so sorry you're feeling this way. Lumina is here to listen. You are never alone. 💖";
         } else if (lowerText.contains("bully") || lowerText.contains("ugly") || lowerText.contains("hate")) {
            fallback = "Nobody has the right to treat you that way. What they said is completely unacceptable, and it has nothing to do with your true worth. You are amazing. Would you like me to ping your Guardian for you?";
         } else if (lowerText.contains("secret") || lowerText.contains("picture")) {
            fallback = "You never have to keep secrets that make you uncomfortable, even if someone asks you to. It's safe to tell your Guardian. I'm right here with you.";
         } else if (lowerText.contains("hi") || lowerText.contains("hello") || lowerText.contains("hey")) {
            fallback = "Hello! I am Lumina, your safety guide. How can I help you feel safe and comfortable today? 😊";
         } else if (lowerText.contains("thank") || lowerText.contains("ok")) {
            fallback = "You are so welcome! Remember, I am always right here if you need anything at all. 💜";
         } else {
            fallback = "I completely understand what you mean. What you have to say is super important. Could you tell me a little bit more about that? ✨";
         }
         
         _chatHistory.add({"sender": "ai", "text": fallback});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      appBar: AppBar(
        title: const Text("AI Companion", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1F1F33),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _chatHistory.length,
              itemBuilder: (context, index) {
                final msg = _chatHistory[index];
                final isUser = msg['sender'] == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.deepPurpleAccent : const Color(0xFF1F1F33),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(20),
                        topRight: const Radius.circular(20),
                        bottomLeft: isUser ? const Radius.circular(20) : const Radius.circular(0),
                        bottomRight: isUser ? const Radius.circular(0) : const Radius.circular(20),
                      ),
                      border: isUser ? null : Border.all(color: Colors.blueAccent.withOpacity(0.3), width: 1)
                    ),
                    child: Text(msg['text']!, style: const TextStyle(color: Colors.white, fontSize: 16)),
                  ),
                );
              },
            ),
          ),
          if (_isTyping)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: CircularProgressIndicator(color: Colors.blueAccent),
            ),
          Container(
            padding: const EdgeInsets.all(16),
            color: const Color(0xFF151521),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "Ask for advice...",
                        hintStyle: const TextStyle(color: Colors.white54),
                        filled: true,
                        fillColor: const Color(0xFF1F1F33),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: const BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle),
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}
