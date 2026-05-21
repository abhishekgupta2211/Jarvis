import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:avatar_glow/avatar_glow.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:intl/intl.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io';
import 'package:flutter_background/flutter_background.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_contacts/flutter_contacts.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Background Service Setup
  final androidConfig = FlutterBackgroundAndroidConfig(
    notificationTitle: "JARVIS ACTIVE",
    notificationText: "All systems operational. Sir.",
    notificationIcon: const AndroidResource(
      name: 'ic_launcher',
      defType: 'mipmap',
    ),
  );

  bool success = await FlutterBackground.initialize(
    androidConfig: androidConfig,
  );
  if (success) await FlutterBackground.enableBackgroundExecution();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.cyan,
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  String loadingText = "INITIALIZING CORE...";

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _controller.forward();

    // Jarvis Loading Sequence Text
    List<String> sequences = [
      "LOADING SYSTEM MODULES...",
      "ESTABLISHING SECURE CONNECTION...",
      "SYNCING AI NEURAL NETWORK...",
      "JARVIS ONLINE",
    ];

    int i = 0;
    Timer.periodic(const Duration(milliseconds: 800), (timer) {
      if (i < sequences.length) {
        setState(() {
          loadingText = sequences[i];
        });
        i++;
      } else {
        timer.cancel();
      }
    });

    Timer(const Duration(seconds: 5), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const JarvisScreen()),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Background Grid Effect
          Opacity(
            opacity: 0.1,
            child: Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: NetworkImage(
                    "https://www.transparenttextures.com/patterns/carbon-fibre.png",
                  ),
                  repeat: ImageRepeat.repeat,
                ),
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: _animation,
                  child: Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.redAccent, width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.redAccent.withValues(alpha: 0.2),
                          blurRadius: 30,
                          spreadRadius: 10,
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        RotationTransition(
                          turns: _controller,
                          child: const Icon(
                            Icons.radar,
                            size: 100,
                            color: Colors.redAccent,
                          ),
                        ),
                        const CircularProgressIndicator(
                          color: Colors.redAccent,
                          strokeWidth: 1,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 50),
                const Text(
                  "JARVIS",
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontSize: 45,
                    fontWeight: FontWeight.w100,
                    letterSpacing: 15,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  loadingText,
                  style: TextStyle(
                    color: Colors.redAccent.withValues(alpha: 0.5),
                    fontSize: 10,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class JarvisScreen extends StatefulWidget {
  const JarvisScreen({super.key});

  @override
  State<JarvisScreen> createState() => _JarvisScreenState();
}

class _JarvisScreenState extends State<JarvisScreen> with TickerProviderStateMixin {
  final SpeechToText speech = SpeechToText();
  final FlutterTts flutterTts = FlutterTts();
  final Battery battery = Battery();

  bool isListening = false;
  bool isProcessing = false;
  bool isHindi = false;
  String text = "Tap mic and start talking";
  String status = "JARVIS ACTIVE";
  String geminiApiKey = "";
  GenerativeModel? model;
  final List<String> chatHistory = [];

  late AnimationController _bgController;

  final List<String> suggestionsEn = [
    "System Status",
    "Tell a Joke",
    "Search for Mars",
    "Open WhatsApp",
    "Flip a Coin",
    "Motivational Quote",
    "Calculate 25*85",
    "Navigate to Delhi",
    "Battery Level",
  ];

  final List<String> suggestionsHi = [
    "सिस्टम स्टेटस",
    "चुटकुला सुनाओ",
    "गूगल पर सर्च करो",
    "व्हाट्सएप खोलो",
    "सिक्का उछालो",
    "कोई सुविचार",
    "ताज़ा खबरें",
    "हिसाब करो",
    "रास्ता दिखाओ",
    "बैटरी बताओ",
  ];

  @override
  void initState() {
    super.initState();
    initTTS();
    requestPermissions();
    loadApiKey();

    _bgController = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _autoStartSequence();
    });
  }

  @override
  void dispose() {
    _bgController.dispose();
    super.dispose();
  }

  Future<void> _autoStartSequence() async {
    await Future.delayed(const Duration(milliseconds: 1500));
    String greeting = "Hello Abhishek sir, मैं आपकी क्या मदद कर सकता हूँ?";
    await speak(greeting);
    await Future.delayed(const Duration(milliseconds: 300));
    if (mounted) startListening();
  }

  Future<void> loadApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      geminiApiKey = prefs.getString('gemini_api_key') ?? "";
      if (geminiApiKey.isNotEmpty) {
        model = GenerativeModel(
          model: 'gemini-1.5-flash',
          apiKey: geminiApiKey,
        );
      }
    });
  }

  Future<void> saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('gemini_api_key', key);
    setState(() {
      geminiApiKey = key;
      if (key.isNotEmpty) {
        model = GenerativeModel(
          model: 'gemini-1.5-flash',
          apiKey: geminiApiKey,
        );
      }
    });

    if (key.isNotEmpty) {
      await speak(
        isHindi
            ? "ए पी आई की सफलतापूर्वक सेट हो गई है। अब मैं आपकी सेवा में हाज़िर हूँ।"
            : "API key successfully configured. Now I am in your service, Sir.",
      );
    }
  }

  Future<void> askGemini(String prompt) async {
    if (model == null) {
      await speak(
        isHindi
            ? "कृपया पहले सेटिंग्स में जेमिनी ए पी आई की सेट करें"
            : "Please set Gemini API Key in settings first",
      );
      return;
    }

    setState(() {
      status = "JARVIS THINKING...";
      isProcessing = true;
    });

    try {
      String systemPrompt =
          "You are JARVIS, a highly advanced, witty, and sophisticated AI assistant. "
          "You were created by Abhishek. Always address the user as 'Sir' or 'Abhishek'. "
          "Your responses should be concise, helpful, and have a touch of British elegance. "
          "User query: $prompt";

      final content = [Content.text(systemPrompt)];
      final response = await model!.generateContent(content);
      String? answer = response.text;

      if (answer != null) {
        setState(() {
          text = answer;
        });
        await speak(answer);
      }
    } catch (e) {
      debugPrint("Gemini Error: $e");
      String errorMessage = e.toString();
      if (errorMessage.contains("not found")) {
        await speak(isHindi ? "माफ कीजिये, जेमिनी मॉडल नहीं मिला।" : "Sir, the AI model was not found. I'm trying a different configuration.");
        // Try fallback to gemini-pro if flash is failing
        try {
           model = GenerativeModel(model: 'gemini-pro', apiKey: geminiApiKey);
           final content = [Content.text("You are JARVIS. Say hello.")];
           await model!.generateContent(content);
           await speak(isHindi ? "अब ठीक है सर।" : "Connection restored with pro model, Sir.");
           return;
        } catch (_) {}
      }
      await speak(
        isHindi
            ? "नेटवर्क में कुछ समस्या है, कृपया इंटरनेट चेक करें"
            : "I'm having trouble connecting to my neural network. Please check your internet, Sir.",
      );
    } finally {
      setState(() {
        isProcessing = false;
        status = "JARVIS ACTIVE";
      });
    }
  }

  Future<void> getSystemReport() async {
    int level = await battery.batteryLevel;
    var connectivityResult = await (Connectivity().checkConnectivity());
    String connectionType = connectivityResult.contains(ConnectivityResult.wifi)
        ? "WiFi"
        : "Mobile Data";

    DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    String deviceName = "";
    if (Platform.isAndroid) {
      AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
      deviceName = androidInfo.model;
    }

    String report = isHindi
        ? "सिस्टम रिपोर्ट: बैटरी $level प्रतिशत है। आप $connectionType से जुड़े हैं। डिवाइस मॉडल $deviceName है। सभी सिस्टम सामान्य रूप से काम कर रहे हैं।"
        : "System Report: Battery is at $level percent. Connected via $connectionType. Device model is $deviceName. All systems are functioning within normal parameters.";

    await speak(report);
  }

  Future<void> saveNote(String note) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> notes = prefs.getStringList('jarvis_notes') ?? [];
    notes.add("${DateFormat('d MMM, hh:mm a').format(DateTime.now())}: $note");
    await prefs.setStringList('jarvis_notes', notes);
    await speak(
      isHindi ? "नोट सहेज लिया गया है" : "Note saved successfully, sir.",
    );
  }

  Future<void> readNotes() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> notes = prefs.getStringList('jarvis_notes') ?? [];
    if (notes.isEmpty) {
      await speak(
        isHindi ? "कोई नोट नहीं मिला" : "You have no saved notes, sir.",
      );
    } else {
      await speak(
        isHindi ? "आपके नोट इस प्रकार हैं:" : "Here are your notes, sir:",
      );
      for (var note in notes.reversed.take(3)) {
        await speak(note);
      }
    }
  }

  String getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) return isHindi ? "शुभ प्रभात" : "Good Morning";
    if (hour < 17) return isHindi ? "शुभ दोपहर" : "Good Afternoon";
    return isHindi ? "शुभ संध्या" : "Good Evening";
  }

  Future<void> requestPermissions() async {
    await Permission.microphone.request();
    await Permission.camera.request();
    await Permission.contacts.request();
    await Permission.phone.request();
  }

  Future<void> initTTS() async {
    await flutterTts.setLanguage("en-GB");
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.setPitch(0.7);

    var voices = await flutterTts.getVoices;
    for (var voice in voices) {
      if (voice["name"].toString().toLowerCase().contains("male") ||
          voice["name"].toString().toLowerCase().contains("gb-language")) {
        await flutterTts.setVoice({
          "name": voice["name"],
          "locale": voice["locale"],
        });
        break;
      }
    }
  }

  Future<void> changeLanguage(bool hindi) async {
    isHindi = hindi;
    if (isHindi) {
      await flutterTts.setLanguage("hi-IN");
      await flutterTts.setPitch(0.9);
    } else {
      await flutterTts.setLanguage("en-GB");
      await flutterTts.setPitch(0.7);
    }
  }

  Future<void> speak(String message) async {
    setState(() {
      status = "JARVIS SPEAKING";
      chatHistory.add("Jarvis: $message");
    });
    await flutterTts.stop();
    await flutterTts.speak(message);
    await Future.delayed(const Duration(milliseconds: 300));
    setState(() {
      status = "JARVIS ACTIVE";
    });
  }

  bool containsAny(String text, List<String> words) {
    for (String word in words) {
      if (text.contains(word)) return true;
    }
    return false;
  }

  Future<void> startListening() async {
    if (isListening) return;
    try {
      bool available = await speech.initialize(
        onError: (error) => setState(() {
          isListening = false;
          status = "ERROR";
        }),
        onStatus: (s) {
          if (s == 'done' || s == 'notListening') {
            setState(() {
              isListening = false;
              if (!isProcessing) status = "JARVIS ACTIVE";
            });
          }
        },
      );

      if (available) {
        setState(() {
          isListening = true;
          status = "LISTENING...";
        });
        speech.listen(
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: false,
          listenFor: const Duration(minutes: 60),
          pauseFor: const Duration(seconds: 3),
          onResult: (result) async {
            setState(() {
              text = result.recognizedWords;
            });
            if (result.finalResult && !isProcessing) {
              setState(() {
                isProcessing = true;
              });
              String command = result.recognizedWords.toLowerCase().trim();
              command = command
                  .replaceAll(".", "")
                  .replaceAll("?", "")
                  .replaceAll("!", "");
              
              setState(() {
                chatHistory.add("You: $command");
              });

              await checkCommand(command);
              
              Future.delayed(const Duration(milliseconds: 500), () {
                if (mounted) {
                  setState(() {
                    isProcessing = false;
                    status = "JARVIS ACTIVE";
                    text = "Tap mic and start talking"; // Reset text after processing
                  });
                }
              });
            }
          },
        );
      }
    } catch (e) {
      setState(() {
        isListening = false;
        status = "FAILED";
      });
    }
  }

  Future<void> stopListening() async {
    await speech.stop();
    setState(() {
      isListening = false;
      status = "STOPPED";
    });
  }

  Future<void> makeCall(String query) async {
    debugPrint("Making call for: $query");
    String target = query
        .replaceAll("call", "")
        .replaceAll("phone", "")
        .replaceAll("ko call karo", "")
        .replaceAll("jarvis", "")
        .replaceAll("assis", "")
        .trim();

    if (target.isEmpty) {
      await speak(
        isHindi ? "किसे कॉल करना है?" : "To whom should I call, Sir?",
      );
      return;
    }

    if (RegExp(r'^[0-9]+$').hasMatch(target.replaceAll(" ", ""))) {
      final Uri url = Uri.parse('tel:${target.replaceAll(" ", "")}');
      if (await canLaunchUrl(url)) {
        await speak(
          isHindi ? "$target पर कॉल कर रहा हूँ" : "Calling $target, Sir.",
        );
        await launchUrl(url);
      }
    } else {
      if (await FlutterContacts.requestPermission()) {
        List<Contact> contacts = await FlutterContacts.getContacts(
          withProperties: true,
        );
        String cleanTarget = target.replaceAll("sir", "").trim();
        debugPrint("Searching contact: $cleanTarget");
        Contact? found = contacts
            .where(
              (c) => c.displayName.toLowerCase().contains(
                cleanTarget.toLowerCase(),
              ),
            )
            .firstOrNull;

        if (found != null && found.phones.isNotEmpty) {
          String number = found.phones.first.number;
          final Uri url = Uri.parse('tel:$number');
          await speak(
            isHindi
                ? "${found.displayName} को कॉल कर रहा हूँ"
                : "Calling ${found.displayName}, Sir.",
          );
          await launchUrl(url);
        } else {
          debugPrint("Contact not found: $cleanTarget");
          await speak(
            isHindi
                ? "$target का नंबर नहीं मिला"
                : "I couldn't find a contact named $target, Sir.",
          );
        }
      } else {
        debugPrint("Permission denied for contacts");
        await speak(isHindi ? "कॉन्टैक्ट परमिशन नहीं है" : "Permission denied for contacts, Sir.");
      }
    }
  }

  Future<void> sendWhatsAppMessage(String query) async {
    String cleanQuery = query
        .replaceAll("whatsapp message", "")
        .replaceAll("message", "")
        .replaceAll("bhejo", "")
        .replaceAll("jarvis", "")
        .replaceAll("assis", "")
        .trim();

    if (await FlutterContacts.requestPermission()) {
      List<Contact> contacts = await FlutterContacts.getContacts(
        withProperties: true,
      );
      Contact? found;
      String message = "Hello from JARVIS";

      for (var contact in contacts) {
        String name = contact.displayName.toLowerCase();
        if (cleanQuery.toLowerCase().contains(name)) {
          found = contact;
          message = cleanQuery
              .toLowerCase()
              .replaceAll(name, "")
              .replaceAll("to", "")
              .trim();
          break;
        }
      }

      if (found != null && found.phones.isNotEmpty) {
        String number = found.phones.first.number
            .replaceAll(" ", "")
            .replaceAll("-", "");
        if (!number.startsWith("+")) number = "91$number";
        String url =
            "https://wa.me/$number?text=${Uri.encodeComponent(message.isEmpty ? "Hello" : message)}";
        await speak(
          isHindi
              ? "${found.displayName} को व्हाट्सएप मैसेज भेज रहा हूँ"
              : "Sending WhatsApp message to ${found.displayName}, Sir.",
        );
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      } else {
        await speak(
          isHindi
              ? "कॉन्टैक्ट नहीं मिला। कृपया नाम साफ़ बोलें।"
              : "I couldn't identify the contact for WhatsApp, Sir.",
        );
      }
    }
  }

  Future<void> answerCall() async {
    await speak(
      isHindi
          ? "सर, सुरक्षा कारणों से मैं सीधे कॉल नहीं उठा सकता, लेकिन मैंने डायलर खोल दिया है।"
          : "Sir, for security reasons I can't answer directly, but I've opened the dialer.",
    );
    final intent = AndroidIntent(action: 'action_dial');
    await intent.launch();
  }

  Future<void> openApp(String package) async {
    try {
      final intent = AndroidIntent(
        action: 'android.intent.action.MAIN',
        package: package,
      );
      await intent.launch();
    } catch (e) {
      await speak(
        isHindi
            ? "माफ कीजिये, यह ऐप नहीं मिल रहा है"
            : "Sorry, I couldn't find this app",
      );
    }
  }

  Future<void> launchAppByName(String appName) async {
    setState(() {
      status = "SEARCHING APP...";
    });
    List<AppInfo> apps = await InstalledApps.getInstalledApps();
    AppInfo? targetApp;
    for (var app in apps) {
      if (app.name.toLowerCase().contains(appName.toLowerCase())) {
        targetApp = app;
        break;
      }
    }
    if (targetApp != null) {
      await speak(
        isHindi ? "${targetApp.name} खोल रहा हूं" : "Opening ${targetApp.name}",
      );
      await InstalledApps.startApp(targetApp.packageName);
    } else {
      await speak(
        isHindi ? "मुझे $appName ऐप नहीं मिला" : "I couldn't find $appName",
      );
    }
  }

  String getCurrentTime() => DateFormat('hh:mm a').format(DateTime.now());

  String getCurrentDate() =>
      DateFormat('EEEE, d MMMM yyyy').format(DateTime.now());

  Future<void> openUrl(String url) async {
    final intent = AndroidIntent(action: 'action_view', data: url);
    await intent.launch();
  }

  Future<void> tellJoke() async {
    List<String> en = [
      "Why don't scientists trust atoms? Because they make up everything!",
    ];
    List<String> hi = [
      "Doctor: Aapka weight badh gaya hai. Patient: Nahi doctor, meri height kam ho gayi hai!",
    ];
    await speak(
      isHindi
          ? hi[Random().nextInt(hi.length)]
          : en[Random().nextInt(en.length)],
    );
  }

  Future<void> tellFact() async {
    List<String> en = ["Honey never spoils. You can eat 3000-year-old honey!"];
    List<String> hi = ["शहद कभी खराब नहीं होता।"];
    await speak(
      isHindi
          ? hi[Random().nextInt(hi.length)]
          : en[Random().nextInt(en.length)],
    );
  }

  Future<void> showHelp() async {
    await speak(
      isHindi
          ? "आप मुझसे कॉल करने, मैसेज भेजने, रास्ता पूछने या कोई भी सवाल करने के लिए कह सकते हैं।"
          : "You can ask me to make calls, send messages, navigate, or ask any question.",
    );
  }

  Future<void> tellBattery() async {
    int level = await battery.batteryLevel;
    String report = isHindi
        ? "आपकी बैटरी $level प्रतिशत है।"
        : "Sir, the battery is at $level percent.";
    await speak(report);
  }

  Future<void> flipCoin() async {
    bool isHeads = Random().nextBool();
    if (isHindi) {
      await speak(isHeads ? "चित आया है" : "पट आया है");
    } else {
      await speak(isHeads ? "It's Heads, Sir" : "It's Tails, Sir");
    }
  }

  Future<void> rollDice() async {
    int number = Random().nextInt(6) + 1;
    if (isHindi) {
      await speak("पासे पर $number आया है");
    } else {
      await speak("You rolled a $number, Sir");
    }
  }

  Future<void> playRPS(String playerChoice) async {
    List<String> choices = ["rock", "paper", "scissors"];
    String assistantChoice = choices[Random().nextInt(3)];

    String result = "";
    if (playerChoice == assistantChoice) {
      result = isHindi ? "बराबरी रही! मैंने भी $assistantChoice चुना था" : "It's a tie! I also chose $assistantChoice";
    } else if ((playerChoice == "rock" && assistantChoice == "scissors") ||
        (playerChoice == "paper" && assistantChoice == "rock") ||
        (playerChoice == "scissors" && assistantChoice == "paper")) {
      result = isHindi ? "आप जीत गए! मैंने $assistantChoice चुना था" : "You win! I chose $assistantChoice";
    } else {
      result = isHindi ? "मैं जीत गया! मैंने $assistantChoice चुना था" : "I win! I chose $assistantChoice";
    }
    await speak(result);
  }

  Future<void> checkCommand(String command) async {
    if (containsAny(command, ["hindi", "hindi me", "hindi bolo"])) {
      await changeLanguage(true);
      await speak("अब मैं हिंदी में बात करूंगा");
    } else if (containsAny(command, [
      "english",
      "english me",
      "english bolo",
    ])) {
      await changeLanguage(false);
      await speak("Now I will speak in English");
    } else if (command.contains("call ") ||
        command.contains("phone ") ||
        command.contains("ko call karo") ||
        command.startsWith("call") ||
        command.startsWith("phone")) {
      await makeCall(command);
    } else if (command.contains("whatsapp") || command.contains("message")) {
      await sendWhatsAppMessage(command);
    } else if (containsAny(command, [
      "receive call",
      "pick up",
      "call uthao",
    ])) {
      await answerCall();
    } else if (command.contains("navigate to") ||
        command.contains("ka rasta") ||
        command.contains("raasta dikhao")) {
      String loc = command
          .split("to")
          .last
          .split("dikhao")
          .last
          .split("rasta")
          .first
          .replaceAll("jarvis", "")
          .replaceAll("assis", "")
          .trim();
      if (loc.isEmpty) {
        await speak(isHindi ? "कहाँ जाना है सर?" : "Where to, Sir?");
        return;
      }
      await speak(
        isHindi ? "$loc का रास्ता दिखा रहा हूं" : "Navigating to $loc",
      );
      await openUrl("google.navigation:q=$loc");
    } else if (command.contains("who am i") || command.contains("pehchano")) {
      await speak(
        isHindi
            ? "आप मेरे बॉस, अभिषेक हैं।"
            : "You are my creator, Mr. Abhishek.",
      );
    } else if (containsAny(command, ["hello", "jarvis", "wake up", "hey"])) {
      await speak("At your service, Sir. How can I assist you?");
    } else if (containsAny(command, ["flip a coin", "sikka uchhalo", "toss"])) {
      await flipCoin();
    } else if (containsAny(command, ["roll a dice", "dice", "pasa", "ludo"])) {
      await rollDice();
    } else if (command.contains("rock") || command.contains("paper") || command.contains("scissors")) {
      String choice = "";
      if (command.contains("rock")) choice = "rock";
      if (command.contains("paper")) choice = "paper";
      if (command.contains("scissors")) choice = "scissors";
      await playRPS(choice);
    } else if (containsAny(command, ["status", "report", "system check"])) {
      await getSystemReport();
    } else if (command.contains("note")) {
      if (containsAny(command, ["read", "dikhao", "sunao"])) {
        await readNotes();
      } else {
        String n = command.split("note").last.trim();
        if (n.isEmpty) {
          await speak("What should I note?");
        } else {
          await saveNote(n);
        }
      }
    } else if (containsAny(command, ["joke", "chutkula"])) {
      await tellJoke();
    } else if (command.contains("open") || command.contains("kholo")) {
      String app = command.split("open").last.split("kholo").first.trim();
      if (app.isEmpty) {
        await speak("Which app?");
      } else {
        await launchAppByName(app);
      }
    } else if (command.contains("battery")) {
      await tellBattery();
    } else if (containsAny(command, ["stop", "chup", "bye"])) {
      await speak("Goodbye Sir");
      await stopListening();
    } else {
      await askGemini(command);
    }
  }

  void _showHistoryDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text("Interaction History", style: TextStyle(color: Colors.cyan)),
        content: SizedBox(
          width: double.maxFinite,
          child: chatHistory.isEmpty 
            ? const Text("No history yet.", style: TextStyle(color: Colors.white70))
            : ListView.builder(
                shrinkWrap: true,
                itemCount: chatHistory.length,
                itemBuilder: (context, index) {
                  bool isUser = chatHistory[index].startsWith("You:");
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Text(
                      chatHistory[index],
                      style: TextStyle(
                        color: isUser ? Colors.cyanAccent : Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  );
                },
              ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Close"),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                chatHistory.clear();
              });
              Navigator.pop(ctx);
            },
            child: const Text("Clear All", style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  void _showSettingsDialog() {
    TextEditingController controller = TextEditingController(
      text: geminiApiKey,
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text("Settings", style: TextStyle(color: Colors.cyan)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: "Gemini API Key",
                  hintStyle: TextStyle(color: Colors.white38),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.cyan),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              saveApiKey(controller.text);
              Navigator.pop(ctx);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: AnimatedBuilder(
        animation: _bgController,
        builder: (context, child) {
          return Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.5,
                colors: [
                  Color.lerp(
                    const Color(0xFF002222).withValues(alpha: 0.4),
                    const Color(0xFF001133).withValues(alpha: 0.4),
                    _bgController.value,
                  )!,
                  Colors.black,
                ],
              ),
            ),
            child: child,
          );
        },
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: Row(
                  children: [
                    // Digital Clock Section
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          getCurrentTime(),
                          style: const TextStyle(
                            color: Colors.cyan,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                            letterSpacing: 1,
                          ),
                        ),
                        Text(
                          DateFormat('EEE, MMM d').format(DateTime.now()),
                          style: TextStyle(
                            color: Colors.cyan.withValues(alpha: 0.5),
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    // Animated Status Capsule
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.cyan.withValues(alpha: 0.3),
                          width: 0.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: isProcessing ? Colors.orange : Colors.green,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: (isProcessing ? Colors.orange : Colors.green).withValues(alpha: 0.4),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            status,
                            style: const TextStyle(
                              color: Colors.cyan,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // Clean Action Buttons
                    Row(
                      children: [
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(Icons.history, color: Colors.cyan, size: 20),
                          onPressed: _showHistoryDialog,
                        ),
                        const SizedBox(width: 15),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: Icon(
                            isHindi ? Icons.language : Icons.translate,
                            color: Colors.cyan,
                            size: 20,
                          ),
                          onPressed: () => changeLanguage(!isHindi),
                        ),
                        const SizedBox(width: 15),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(Icons.settings_outlined, color: Colors.cyan, size: 20),
                          onPressed: _showSettingsDialog,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Spacer(),
              AvatarGlow(
                glowColor: Colors.cyan,
                animate: isListening || isProcessing,
                child: GestureDetector(
                  onTap: () => isListening ? stopListening() : startListening(),
                  child: Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.cyan, width: 1.5),
                    ),
                    child: Center(
                      child: isProcessing
                          ? const CircularProgressIndicator(color: Colors.cyan)
                          : Icon(
                              isListening ? Icons.graphic_eq : Icons.mic,
                              size: 80,
                              color: Colors.cyan,
                            ),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              SizedBox(
                height: 40,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: isHindi
                      ? suggestionsHi.length
                      : suggestionsEn.length,
                  itemBuilder: (ctx, idx) => GestureDetector(
                    onTap: () => checkCommand(
                      (isHindi ? suggestionsHi : suggestionsEn)[idx]
                          .toLowerCase(),
                    ),
                    child: Container(
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.cyan.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: Colors.cyan.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        (isHindi ? suggestionsHi : suggestionsEn)[idx],
                        style: const TextStyle(
                          color: Colors.cyan,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Container(
                  margin: const EdgeInsets.all(20),
                  padding: const EdgeInsets.all(20),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.cyan.withValues(alpha: 0.02),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: Colors.cyan.withValues(alpha: 0.1),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Text(
                  "JARVIS AT YOUR SERVICE",
                  style: TextStyle(
                    color: Colors.cyan,
                    fontSize: 10,
                    letterSpacing: 4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
