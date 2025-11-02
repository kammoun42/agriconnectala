import 'package:chat_gpt_sdk/chat_gpt_sdk.dart';
import 'package:flutter/material.dart';
import 'package:velocity_x/velocity_x.dart';
import 'chatmessage.dart';
import 'threedots.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<ChatMessage> _messages = [];
  OpenAI? chatGPT;
  bool _isImageSearch = false;
  bool _isTyping = false;
  bool _isInitializing = true;

  @override
  void initState() {
    super.initState();
    _initChatGPT();
  }

  Future<void> _initChatGPT() async {
    try {
      chatGPT = OpenAI.instance.build(
        token: "", // <-- Mets ta clé OpenAI ici
        baseOption: HttpSetup(receiveTimeout: 60000),
      );
    } catch (e) {
      Vx.log("Erreur initialisation ChatGPT: $e");
    } finally {
      setState(() {
        _isInitializing = false;
      });
    }
  }

  @override
  void dispose() {
    chatGPT?.close();
    chatGPT?.genImgClose();
    super.dispose();
  }

  void _sendMessage() async {
    if (_controller.text.isEmpty || chatGPT == null) return;

    final userMessage = ChatMessage(
      text: _controller.text,
      sender: "user",
      isImage: false,
    );

    setState(() {
      _messages.insert(0, userMessage);
      _isTyping = true;
    });

    _controller.clear();

    try {
      if (_isImageSearch) {
        final request = GenerateImage(userMessage.text, 1, size: "256x256");
        final response = await chatGPT!.generateImage(request);
        final imageUrl = response?.data?.last?.url ?? "Erreur génération image";
        insertNewData(imageUrl, isImage: true);
      } else {
        final request = CompleteText(
          prompt: userMessage.text,
          model: "gpt-3.5-turbo",
        );
        final response = await chatGPT!.onCompleteText(request: request);
        final botReply = response?.choices?[0].text ?? "Pas de réponse";
        insertNewData(botReply, isImage: false);
      }
    } catch (e) {
      insertNewData("Erreur API: $e", isImage: false);
    }
  }

  void insertNewData(String response, {bool isImage = false}) {
    final botMessage = ChatMessage(
      text: response,
      sender: "bot",
      isImage: isImage,
    );

    setState(() {
      _isTyping = false;
      _messages.insert(0, botMessage);
    });
  }

  Widget _buildTextComposer() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            onSubmitted: (_) => _sendMessage(),
            decoration: const InputDecoration.collapsed(
                hintText: "Question / description"),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.send),
          onPressed: () {
            _isImageSearch = false;
            _sendMessage();
          },
        ),
        TextButton(
          onPressed: () {
            _isImageSearch = true;
            _sendMessage();
          },
          child: const Text("Generate Image"),
        ),
      ],
    ).px16();
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitializing) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator.adaptive(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("ChatGPT")),
      body: SafeArea(
        child: Column(
          children: [
            Flexible(
              child: ListView.builder(
                reverse: true,
                padding: Vx.m8,
                itemCount: _messages.length,
                itemBuilder: (context, index) => _messages[index],
              ),
            ),
            if (_isTyping) const ThreeDots(),
            const Divider(height: 1.0),
            Container(
              decoration: BoxDecoration(color: context.cardColor),
              child: _buildTextComposer(),
            ),
          ],
        ),
      ),
    );
  }
}
