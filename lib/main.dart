import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';

void main() {
  runApp(const IHearYouApp());
}

class IHearYouApp extends StatelessWidget {
  const IHearYouApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IHearYou',
      debugShowCheckedModeBanner: false,
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _isListening = false;
  Color _backgroundColor = Colors.grey.shade900;
  String _statusText = 'Tap the mic and say "Blue" or "Red"';
  String _recognizedText = '';

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
      lowerBound: 0.8,
      upperBound: 1.2,
    )..repeat(reverse: true);

    _initTts();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage("en-US");
    await _tts.setSpeechRate(0.5);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);
    await _tts.awaitSpeakCompletion(true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _listen() async {
    bool available = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done') {
          setState(() => _isListening = false);
        }
      },
      onError: (error) {
        setState(() {
          _statusText = "Speech error: ${error.errorMsg}";
          _isListening = false;
        });
      },
    );

    if (!available) {
      setState(() {
        _statusText = "Speech recognition unavailable";
      });
      return;
    }

    setState(() {
      _isListening = true;
      _recognizedText = '';
      _statusText = 'Listening...';
    });

    await _speech.listen(
      listenMode: ListenMode.confirmation,
      onResult: (result) {
        setState(() {
          _recognizedText = result.recognizedWords;
        });

        if (result.finalResult) {
          _speech.stop();
          _isListening = false;
          _handleCommand(_recognizedText.toLowerCase());
        }
      },
    );
  }

  Future<void> _handleCommand(String words) async {
    await _tts.stop();

    if (words.contains('blue')) {
      setState(() {
        _backgroundColor = Colors.blue;
        _statusText = "Blue screen activated";
      });
      await _tts.speak("Here is the blue screen");
    } else if (words.contains('red')) {
      setState(() {
        _backgroundColor = Colors.red;
        _statusText = "Red screen activated";
      });
      await _tts.speak("Here is the red screen");
    } else {
      setState(() {
        _statusText = 'Try saying "Blue" or "Red"';
      });
      await _tts.speak("Please say blue or red");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text('IHearYou'),
        backgroundColor: Colors.black,
      ),
      body: Center(
        child: Card(
          color: Colors.black.withOpacity(0.6),
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _statusText,
                  style: const TextStyle(
                    fontSize: 20,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  _recognizedText.isEmpty
                      ? 'Say a color...'
                      : 'Heard: $_recognizedText',
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 30),
                ScaleTransition(
                  scale: _isListening
                      ? _pulseController
                      : const AlwaysStoppedAnimation(1),
                  child: FloatingActionButton(
                    backgroundColor:
                        _isListening ? Colors.redAccent : Colors.blueAccent,
                    onPressed: _isListening ? null : _listen,
                    child: Icon(
                      _isListening ? Icons.mic : Icons.mic_none,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _isListening ? 'Recording...' : 'Tap to speak',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
