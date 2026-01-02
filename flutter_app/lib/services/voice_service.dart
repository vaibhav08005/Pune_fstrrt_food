/// Voice Service
/// 
/// Handles speech-to-text functionality for voice ordering.

import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';

class VoiceService {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal();
  
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isInitialized = false;
  bool _isListening = false;
  
  /// Check if voice input is available
  bool get isAvailable => _isInitialized;
  
  /// Check if currently listening
  bool get isListening => _isListening;
  
  /// Request microphone permission
  Future<bool> _requestMicrophonePermission() async {
    final status = await Permission.microphone.status;
    
    if (status.isGranted) {
      return true;
    }
    
    if (status.isDenied) {
      final result = await Permission.microphone.request();
      return result.isGranted;
    }
    
    if (status.isPermanentlyDenied) {
      // Show app settings so user can enable manually
      await openAppSettings();
      return false;
    }
    
    return false;
  }
  
  /// Initialize speech recognition
  Future<bool> initialize() async {
    if (_isInitialized) return true;
    
    try {
      // First, request microphone permission
      final hasPermission = await _requestMicrophonePermission();
      if (!hasPermission) {
        return false;
      }
      
      _isInitialized = await _speech.initialize(
        onStatus: (status) {
          _isListening = status == 'listening';
        },
        onError: (error) {
          _isListening = false;
        },
      );
      return _isInitialized;
    } catch (e) {
      _isInitialized = false;
      return false;
    }
  }
  
  /// Start listening for voice input
  /// 
  /// [onResult] - Callback with transcribed text
  /// [onError] - Callback for errors
  /// [language] - Language code (en_US, hi_IN, mr_IN)
  Future<void> startListening({
    required Function(String) onResult,
    required Function(String) onError,
    String language = 'en_US',
  }) async {
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) {
        onError('Voice input not available on this device');
        return;
      }
    }
    
    if (_isListening) {
      await stopListening();
    }
    
    try {
      await _speech.listen(
        onResult: (result) {
          if (result.finalResult) {
            onResult(result.recognizedWords);
          }
        },
        localeId: language,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        partialResults: false,
        cancelOnError: true,
      );
      _isListening = true;
    } catch (e) {
      _isListening = false;
      onError('Failed to start listening: $e');
    }
  }
  
  /// Stop listening
  Future<void> stopListening() async {
    if (_isListening) {
      await _speech.stop();
      _isListening = false;
    }
  }
  
  /// Cancel current listening session
  Future<void> cancel() async {
    await _speech.cancel();
    _isListening = false;
  }
  
  /// Get available locales for speech recognition
  Future<List<stt.LocaleName>> getLocales() async {
    if (!_isInitialized) {
      await initialize();
    }
    return await _speech.locales();
  }
  
  /// Map app language code to speech locale
  static String getLocaleForLanguage(String language) {
    switch (language) {
      case 'hi':
        return 'hi_IN';
      case 'mr':
        return 'mr_IN';
      default:
        return 'en_IN'; // Using Indian English
    }
  }
}
