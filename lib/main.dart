
import 'package:flutter/material.dart'; // Flutter core UI framework
import 'package:speech_to_text/speech_to_text.dart'; // Package that converts spoken words into text
import 'package:flutter_tts/flutter_tts.dart';// Package that converts text into spoken audio


// APPLICATION ENTRY POINT

// main() is the first function executed when the app starts
void main() {
  // runApp takes a Widget and attaches it to the screen
  runApp(const IHearYouApp());
}

/// ROOT APPLICATION WIDGET


// StatelessWidget = UI that does NOT change over time
class IHearYouApp extends StatelessWidget {
  const IHearYouApp({super.key});

  @override
  Widget build(BuildContext context) {
    // MaterialApp sets up global app configuration
    return MaterialApp(
      title: 'IHearYou', // App title (used by OS/task switcher)
      debugShowCheckedModeBanner: false, // Removes debug banner
      home: const HomePage(), // First screen shown
    );
  }
}

/// HOME PAGE WIDGET

// StatefulWidget = UI that CAN change (color, text, animations, etc.)
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  // Creates the mutable state object linked to this widget
  @override
  State<HomePage> createState() => _HomePageState();
}

/// HOME PAGE STATE

// This class holds all changing data and logic for HomePage
class _HomePageState extends State<HomePage>
    // Provides a ticker (clock signal) needed for animations
    with SingleTickerProviderStateMixin {

  
  /// SPEECH & AUDIO OBJECTS
  

  // Converts spoken words into text
  final SpeechToText _speech = SpeechToText();

  // Converts text into spoken audio
  final FlutterTts _tts = FlutterTts();

  /// STATE VARIABLES


  // Whether the app is currently listening to the microphone
  bool _isListening = false;

  // Background color of the screen (changes based on command)
  Color _backgroundColor = Colors.grey.shade900;

  // Text displayed to guide or inform the user
  String _statusText = 'Tap the mic and say "Blue" or "Red"';

  // Stores the words recognized from speech
  String _recognizedText = '';

  /// ANIMATION CONTROLLER

  // Controls the pulsing animation of the microphone button
  late AnimationController _pulseController;

  /// INITIALIZATION

  @override
  void initState() {
    super.initState();

    // Animation that continuously scales the button up and down
    _pulseController = AnimationController(
      vsync: this, // Prevents off-screen animations
      duration: const Duration(seconds: 1),
      lowerBound: 0.8, // Minimum scale
      upperBound: 1.2, // Maximum scale
    )..repeat(reverse: true); // Loops back and forth

    // Configure text-to-speech settings
    _initTts();
  }

  /// TEXT-TO-SPEECH SETUP

  // Asynchronous because it talks to native platform services
  Future<void> _initTts() async {
    await _tts.setLanguage("en-US"); // Set voice language
    await _tts.setSpeechRate(0.5);   // Slower speech for clarity
    await _tts.setPitch(1.0);        // Normal voice pitch
    await _tts.setVolume(1.0);       // Max volume
    await _tts.awaitSpeakCompletion(true); // Wait until speech finishes
  }

  /// CLEANUP

  @override
  void dispose() {
    // Free animation resources
    _pulseController.dispose();

    // Stop any ongoing speech
    _tts.stop();

    // Call parent cleanup
    super.dispose();
  }

  /// SPEECH LISTENING LOGIC

  // Starts speech recognition
  Future<void> _listen() async {
    // Initialize speech recognition engine
    bool available = await _speech.initialize(
      onStatus: (status) {
        // Called when speech recognition changes state
        if (status == 'done') {
          setState(() => _isListening = false);
        }
      },
      onError: (error) {
        // Handles speech recognition errors
        setState(() {
          _statusText = "Speech error: ${error.errorMsg}";
          _isListening = false;
        });
      },
    );

    // If speech recognition is not supported
    if (!available) {
      setState(() {
        _statusText = "Speech recognition unavailable";
      });
      return;
    }

    // Update UI to listening state
    setState(() {
      _isListening = true;
      _recognizedText = '';
      _statusText = 'Listening...';
    });

    // Start listening to the microphone
    await _speech.listen(
      listenMode: ListenMode.confirmation,
      onResult: (result) {
        // Update text as speech is recognized
        setState(() {
          _recognizedText = result.recognizedWords;
        });

        // When speech input is complete
        if (result.finalResult) {
          _speech.stop();
          _isListening = false;

          // Process the recognized command
          _handleCommand(_recognizedText.toLowerCase());
        }
      },
    );
  }

  /// COMMAND HANDLING

  // Interprets recognized words and performs actions
  Future<void> _handleCommand(String words) async {
    // Stop any ongoing speech before speaking again
    await _tts.stop();

    if (words.contains('blue')) {
      // Change screen to blue
      setState(() {
        _backgroundColor = Colors.blue;
        _statusText = "Blue screen activated";
      });
      await _tts.speak("Here is the blue screen");

    } else if (words.contains('red')) {
      // Change screen to red
      setState(() {
        _backgroundColor = Colors.red;
        _statusText = "Red screen activated";
      });
      await _tts.speak("Here is the red screen");

    } else {
      // Unrecognized command
      setState(() {
        _statusText = 'Try saying "Blue" or "Red"';
      });
      await _tts.speak("Please say blue or red");
    }
  }

  /// UI BUILD METHOD

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Background color changes dynamically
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

            // Column stacks UI elements vertically
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [

                // Status text (instructions / feedback)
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

                // Display recognized speech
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

                // Scales the mic button when listening
                ScaleTransition(
                  scale: _isListening
                      ? _pulseController
                      : const AlwaysStoppedAnimation(1),

                  child: FloatingActionButton(
                    backgroundColor:
                        _isListening ? Colors.redAccent : Colors.blueAccent,

                    // Disable button while listening
                    onPressed: _isListening ? null : _listen,

                    child: Icon(
                      _isListening ? Icons.mic : Icons.mic_none,
                      size: 30,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Recording status text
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
