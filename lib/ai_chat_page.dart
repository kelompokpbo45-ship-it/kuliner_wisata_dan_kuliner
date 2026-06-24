import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';

class AIChatPage extends StatefulWidget {
  const AIChatPage({super.key});

  @override
  State<AIChatPage> createState() => _AIChatPageState();
}

class _AIChatPageState extends State<AIChatPage> {
  final String apiKey = 'AIzaSyA3WpXqM3DOiIOF-yGLLpj1vde0afhnJB0';

  GenerativeModel? modelChat;
  GenerativeModel? modelVision;
  ChatSession? chat;

  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatBubble> _chatList = [];
  bool _loading = false;

  bool get _hasApiKey => apiKey.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _initializeModels();
  }

  void _initializeModels() {
    if (!_hasApiKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '⚠️ Perlu Google API Key untuk AI Chat. Dapatkan di console.cloud.google.com',
            ),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 6),
          ),
        );
      });
      return;
    }

    try {
      modelChat = GenerativeModel(model: 'gemini-1.5-flash', apiKey: apiKey);
      modelVision = GenerativeModel(model: 'gemini-1.5-flash', apiKey: apiKey);
      chat = modelChat!.startChat();
      print('AI models initialized successfully');
    } catch (e) {
      print('Error initializing AI models: $e');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error initializing AI: $e'),
            backgroundColor: Colors.red,
          ),
        );
      });
    }
  }

  void _showAiError(String errorMessage) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }

    setState(() {
      _chatList.add(ChatBubble(text: errorMessage, isUser: false));
      _loading = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _kirimPesan() async {
    final message = _controller.text.trim();
    if (message.isEmpty) return;

    if (chat == null) {
      _showAiError('AI belum siap. Periksa API key atau koneksi.');
      return;
    }

    _controller.clear();
    FocusScope.of(context).unfocus();

    setState(() {
      _chatList.add(ChatBubble(text: message, isUser: true));
      _loading = true;
    });
    _scrollToBottom();

    try {
      print('Sending message: $message');
      final response = await chat!.sendMessage(Content.text(message));
      print('Received response: ${response.text}');

      setState(() {
        _chatList.add(ChatBubble(
            text: response.text ?? 'Tidak ada jawaban dari AI', isUser: false));
        _loading = false;
      });
      _scrollToBottom();
    } catch (e) {
      print('Error in _kirimPesan: $e');
      String errorMessage = 'Terjadi kesalahan saat mengirim pesan';

      if (e.toString().contains('API_KEY')) {
        errorMessage = 'API Key tidak valid. Periksa konfigurasi API.';
      } else if (e.toString().contains('quota')) {
        errorMessage = 'Kuota API habis. Coba lagi nanti.';
      } else if (e.toString().contains('network')) {
        errorMessage = 'Masalah koneksi internet. Periksa koneksi Anda.';
      }

      _showAiError(errorMessage);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scanFoto() async {
    if (modelVision == null) {
      _showAiError('AI analisis gambar belum siap. Periksa API key.');
      return;
    }

    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.camera);

      if (image == null) {
        print('No image selected');
        return;
      }

      print('Image selected: ${image.path}');
      Uint8List bytes = await image.readAsBytes();
      print('Image bytes loaded: ${bytes.length} bytes');

      setState(() {
        _loading = true;
      });
      _scrollToBottom();

      final prompt = TextPart(
          'Apa makanan atau objek di foto ini? Jelaskan detailnya dalam bahasa Indonesia.');
      final imagePart = DataPart('image/jpeg', bytes);

      print('Sending image to AI for analysis...');
      final response = await modelVision!.generateContent([
        Content.multi([prompt, imagePart])
      ]);

      print('Received response from vision AI: ${response.text}');

      setState(() {
        _chatList.add(ChatBubble(
            text: response.text ?? 'Tidak dapat menganalisis gambar',
            isUser: false));
        _loading = false;
      });
      _scrollToBottom();
    } catch (e) {
      print('Error in _scanFoto: $e');
      String errorMessage = 'Terjadi kesalahan saat memproses foto';

      if (e.toString().contains('camera')) {
        errorMessage = 'Kamera tidak dapat diakses. Periksa izin kamera.';
      } else if (e.toString().contains('API_KEY')) {
        errorMessage = 'API Key tidak valid untuk analisis gambar.';
      } else if (e.toString().contains('network')) {
        errorMessage = 'Masalah koneksi internet saat menganalisis gambar.';
      }

      setState(() {
        _chatList.add(ChatBubble(text: errorMessage, isUser: false));
        _loading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFE3F2FD),
            Color(0xFFF5F5F5),
          ],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color.fromRGBO(255, 255, 255, 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.smart_toy,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              const Text('AI Asisten Jiput'),
            ],
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: _chatList.isEmpty
                    ? _buildWelcomeMessage()
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _chatList.length,
                        itemBuilder: (context, index) => _chatList[index],
                      ),
              ),
              if (_loading)
                Container(
                  padding: const EdgeInsets.all(16),
                  child: const LinearProgressIndicator(
                    backgroundColor: Colors.white30,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Color(0xFF2196F3)),
                  ),
                ),
              _buildInputArea(),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.camera_alt),
          label: const Text('Scan Foto'),
          backgroundColor: const Color(0xFF2196F3),
          foregroundColor: Colors.white,
          elevation: 6,
          onPressed: _scanFoto,
        ),
      ),
    );
  }

  Widget _buildWelcomeMessage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (!_hasApiKey)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.orange.withOpacity(0.2),
                    Colors.amber.withOpacity(0.2),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.orange.withOpacity(0.4),
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.warning_rounded,
                        color: Colors.orange,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'API Key Belum Diatur',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: Colors.orange.shade800,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Untuk menggunakan AI Chat, Anda perlu:\n\n1. Buka console.cloud.google.com\n2. Buat project baru\n3. Aktifkan Gemini API\n4. Buat API Key\n5. Paste di ai_chat_page.dart (line ~16)',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[700],
                          height: 1.6,
                        ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2196F3), Color(0xFF42A5F5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(50),
                boxShadow: [
                  BoxShadow(
                    color: const Color.fromRGBO(0, 0, 0, 0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.smart_toy,
                size: 48,
                color: Colors.white,
              ),
            ),
          const SizedBox(height: 24),
          Text(
            'Halo! Saya AI Asisten Jiput 🤖',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: const Color(0xFF1565C0),
                  fontWeight: FontWeight.w700,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            _hasApiKey
                ? 'Tanyakan apa saja tentang wisata, kuliner, atau informasi Kecamatan Jiput. Anda juga bisa mengambil foto untuk analisis.'
                : 'Setelah mengatur API Key, fitur AI Chat akan siap digunakan!',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: const Color(0xFF616161),
                  height: 1.6,
                ),
            textAlign: TextAlign.center,
          ),
          if (_hasApiKey) ...[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: const Color.fromRGBO(0, 0, 0, 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    'Contoh Pertanyaan:',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: const Color(0xFF2196F3),
                        ),
                  ),
                  const SizedBox(height: 12),
                  _suggestionChip('Tempat wisata terbaik di Jiput?'),
                  const SizedBox(height: 8),
                  _suggestionChip('Kuliner khas apa yang ada?'),
                  const SizedBox(height: 8),
                  _suggestionChip('Cara menuju Curug Cipeuteuy?'),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _suggestionChip(String text) {
    return InkWell(
      onTap: () {
        _controller.text = text;
        _kirimPesan();
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: const Color.fromRGBO(33, 150, 243, 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color.fromRGBO(33, 150, 243, 0.3),
          ),
        ),
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF1565C0),
              ),
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(
          color: const Color(0xFF2196F3).withOpacity(0.2),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              onSubmitted: (_) => _kirimPesan(),
              maxLines: null,
              textInputAction: TextInputAction.send,
              decoration: InputDecoration(
                hintText: 'Tanya tentang Jiput...',
                hintStyle: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 15,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
              ),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 15,
                  ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2196F3), Color(0xFF42A5F5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2196F3).withOpacity(0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _loading ? null : _kirimPesan,
                  borderRadius: BorderRadius.circular(28),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChatBubble extends StatelessWidget {
  final String text;
  final bool isUser;

  const ChatBubble({super.key, required this.text, required this.isUser});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(16),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          gradient: isUser
              ? const LinearGradient(
                  colors: [Color(0xFF2196F3), Color(0xFF42A5F5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : const LinearGradient(
                  colors: [Color(0xFFF5F5F5), Color(0xFFE0E0E0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft:
                isUser ? const Radius.circular(20) : const Radius.circular(4),
            bottomRight:
                isUser ? const Radius.circular(4) : const Radius.circular(20),
          ),
          boxShadow: [
            const BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.1),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isUser ? Colors.white : const Color(0xFF424242),
            fontSize: 16,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}
