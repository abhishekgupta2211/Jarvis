import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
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
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_contacts/flutter_contacts.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
        home: const SplashScreen(),
      ),
    );
  }
}

// ── Palette ──────────────────────────────────────────────
const kCyan = Color(0xFF00FFFF);
const kCyanFaint = Color(0x1500FFFF);
const kOrange = Color(0xFFFF6600);
const kBg = Color(0xFF020B10);
const kGrid = Color(0xFF071520);
const kBorder = Color(0xFF0B2E40);

// ==================== SPLASH ====================
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;
  String loadingText = "INITIALIZING CORE...";

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
    _ctrl.forward();

    final seqs = [
      "LOADING SYSTEM MODULES...",
      "ESTABLISHING SECURE CONNECTION...",
      "SYNCING AI NEURAL NETWORK...",
      "JARVIS ONLINE",
    ];
    int i = 0;
    Timer.periodic(const Duration(milliseconds: 800), (t) {
      if (i < seqs.length) {
        setState(() => loadingText = seqs[i++]);
      } else {
        t.cancel();
      }
    });
    Timer(const Duration(seconds: 5), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const JarvisScreen()),
      );
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _anim,
              child: Container(
                width: 140.w,
                height: 140.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: kCyan, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: kCyan.withOpacity(0.25),
                      blurRadius: 30,
                      spreadRadius: 6,
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    RotationTransition(
                      turns: _ctrl,
                      child: Image.asset(
                        'assets/icon/logo.png',
                        width: 90.w,
                        height: 90.w,
                      ),
                    ),
                    const CircularProgressIndicator(
                      color: kCyan,
                      strokeWidth: 1,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 36.h),
            Text(
              "J.A.R.V.I.S",
              style: TextStyle(
                color: kCyan,
                fontSize: 28.sp,
                fontWeight: FontWeight.w200,
                letterSpacing: 10,
                fontFamily: 'monospace',
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              "JUST A RATHER VERY INTELLIGENT SYSTEM",
              style: TextStyle(
                color: kCyan.withOpacity(0.4),
                fontSize: 6.5.sp,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: 18.h),
            Text(
              loadingText,
              style: TextStyle(
                color: kCyan.withOpacity(0.6),
                fontSize: 8.sp,
                letterSpacing: 2,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== MAIN SCREEN ====================
class JarvisScreen extends StatefulWidget {
  const JarvisScreen({super.key});

  @override
  State<JarvisScreen> createState() => _JarvisScreenState();
}

class _JarvisScreenState extends State<JarvisScreen>
    with TickerProviderStateMixin {
  final SpeechToText speech = SpeechToText();
  final FlutterTts flutterTts = FlutterTts();
  final Battery battery = Battery();

  bool isListening = false;
  bool isProcessing = false;
  bool isHindi = false;
  String text = "What Can I Search For You, Sir?";
  String status = "ONLINE";
  String geminiApiKey = "";
  GenerativeModel? model;
  final List<String> chatHistory = [];

  double cpuUsage = 31;
  double ramUsage = 63;
  double swapUsage = 61;
  int batteryLevel = 100;
  String connectionType = "WiFi";
  String deviceModel = "STARK DEVICE";
  Timer? _statTimer;

  late AnimationController _radarCtrl;
  late AnimationController _pulseCtrl;

  final List<Map<String, dynamic>> quickApps = [
    {'name': 'Chrome', 'pkg': 'com.android.chrome', 'icon': Icons.language},
    {
      'name': 'Control Panel',
      'pkg': 'com.android.settings',
      'icon': Icons.settings,
    },
    {
      'name': 'Steam',
      'pkg': 'com.valvesoftware.android.steam',
      'icon': Icons.sports_esports,
    },
    {'name': 'WhatsApp', 'pkg': 'com.whatsapp', 'icon': Icons.chat},
    {'name': 'uTorrent', 'pkg': 'com.utorrent.client', 'icon': Icons.download},
    {'name': 'Skype', 'pkg': 'com.skype.raider', 'icon': Icons.video_call},
  ];

  final List<String> centerLinks = [
    'GOOGLE',
    'GMAIL',
    'FACEBOOK',
    'YOUTUBE',
    'IMDB',
    'RAI',
    'WEB',
    '9GAG',
    'PIRATE BAY',
    'STUMBLE UPON',
    'YAHOO',
    'PUPIL POD',
    'WIKIPEDIA',
  ];

  final List<String> suggestionsEn = [
    "System Status",
    "Tell a Joke",
    "Search for Mars",
    "Open WhatsApp",
    "Flip a Coin",
    "Motivational Quote",
    "Calculate 25*85",
    "Navigate to Mumbai",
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
    "बैटरी बताओ",
  ];

  @override
  void initState() {
    super.initState();
    initTTS();
    requestPermissions();
    loadApiKey();
    _loadSystemInfo();

    _radarCtrl = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat();
    _pulseCtrl = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _statTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted)
        setState(() {
          cpuUsage = 20 + Random().nextDouble() * 60;
          ramUsage = 50 + Random().nextDouble() * 30;
          swapUsage = 40 + Random().nextDouble() * 30;
        });
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => _autoStart());
  }

  @override
  void dispose() {
    _radarCtrl.dispose();
    _pulseCtrl.dispose();
    _statTimer?.cancel();
    super.dispose();
  }

  // ── helpers ──────────────────────────────────────────
  Future<void> _loadSystemInfo() async {
    try {
      batteryLevel = await battery.batteryLevel;
      var cr = await Connectivity().checkConnectivity();
      connectionType = cr.contains(ConnectivityResult.wifi)
          ? "WiFi"
          : "Mobile Data";
      if (Platform.isAndroid) {
        AndroidDeviceInfo ai = await DeviceInfoPlugin().androidInfo;
        deviceModel = ai.model;
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _autoStart() async {
    await Future.delayed(const Duration(milliseconds: 1500));
    await speak("Hello Abhishek sir, मैं आपकी क्या मदद कर सकता हूँ?");
    await Future.delayed(const Duration(milliseconds: 300));
    if (mounted) startListening();
  }

  Future<void> loadApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      geminiApiKey = prefs.getString('gemini_api_key') ?? "";
      if (geminiApiKey.isNotEmpty)
        model = GenerativeModel(
          model: 'gemini-1.5-flash',
          apiKey: geminiApiKey,
        );
    });
  }

  Future<void> saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('gemini_api_key', key);
    setState(() {
      geminiApiKey = key;
      if (key.isNotEmpty)
        model = GenerativeModel(
          model: 'gemini-1.5-flash',
          apiKey: geminiApiKey,
        );
    });
    if (key.isNotEmpty)
      await speak(
        isHindi
            ? "ए पी आई की सेट हो गई।"
            : "API key configured. At your service, Sir.",
      );
  }

  Future<void> askGemini(String prompt) async {
    if (model == null) {
      await speak(
        isHindi ? "पहले API key सेट करें" : "Please set Gemini API Key first.",
      );
      return;
    }
    setState(() {
      status = "THINKING...";
      isProcessing = true;
    });
    try {
      final r = await model!.generateContent([
        Content.text(
          "You are JARVIS, witty AI by Abhishek. Address user as 'Sir'. Be concise. Query: $prompt",
        ),
      ]);
      if (r.text != null) {
        setState(() => text = r.text!);
        await speak(r.text!);
      }
    } catch (_) {
      await speak(
        isHindi ? "नेटवर्क समस्या है" : "Network trouble. Check internet, Sir.",
      );
    } finally {
      setState(() {
        isProcessing = false;
        status = "ONLINE";
      });
    }
  }

  Future<void> getSystemReport() async {
    await _loadSystemInfo();
    await speak(
      isHindi
          ? "सिस्टम: बैटरी $batteryLevel%, $connectionType से जुड़े।"
          : "Battery $batteryLevel%. Connected via $connectionType. Device: $deviceModel. All nominal.",
    );
  }

  Future<void> saveNote(String note) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> notes = prefs.getStringList('jarvis_notes') ?? [];
    notes.add("${DateFormat('d MMM, hh:mm a').format(DateTime.now())}: $note");
    await prefs.setStringList('jarvis_notes', notes);
    await speak(isHindi ? "नोट सहेजा।" : "Note saved, sir.");
  }

  Future<void> readNotes() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> notes = prefs.getStringList('jarvis_notes') ?? [];
    if (notes.isEmpty) {
      await speak(isHindi ? "कोई नोट नहीं" : "No notes, sir.");
      return;
    }
    await speak(isHindi ? "आपके नोट:" : "Your notes:");
    for (var n in notes.reversed.take(3)) await speak(n);
  }

  Future<void> requestPermissions() async {
    await Permission.microphone.request();
    await Permission.contacts.request();
    await Permission.phone.request();
  }

  Future<void> initTTS() async {
    await flutterTts.setLanguage("en-GB");
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.setPitch(0.7);
  }

  Future<void> changeLanguage(bool hindi) async {
    isHindi = hindi;
    await flutterTts.setLanguage(hindi ? "hi-IN" : "en-GB");
    await flutterTts.setPitch(hindi ? 0.9 : 0.7);
  }

  Future<void> speak(String message) async {
    setState(() {
      status = "SPEAKING";
      chatHistory.add("Jarvis: $message");
      text = message;
    });
    await flutterTts.stop();
    await flutterTts.speak(message);
    await Future.delayed(const Duration(milliseconds: 300));
    setState(() => status = "ONLINE");
  }

  bool containsAny(String t, List<String> words) =>
      words.any((w) => t.contains(w));

  Future<void> startListening() async {
    if (isListening) return;
    try {
      bool ok = await speech.initialize(
        onError: (e) => setState(() {
          isListening = false;
          status = "ERROR";
        }),
        onStatus: (s) {
          if (s == 'done' || s == 'notListening')
            setState(() {
              isListening = false;
              if (!isProcessing) status = "ONLINE";
            });
        },
      );
      if (ok) {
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
            setState(() => text = result.recognizedWords);
            if (result.finalResult && !isProcessing) {
              setState(() => isProcessing = true);
              String cmd = result.recognizedWords
                  .toLowerCase()
                  .trim()
                  .replaceAll(RegExp(r'[.?!]'), '');
              setState(() => chatHistory.add("You: $cmd"));
              await checkCommand(cmd);
              Future.delayed(const Duration(milliseconds: 500), () {
                if (mounted)
                  setState(() {
                    isProcessing = false;
                    status = "ONLINE";
                    text = "What Can I Search For You, Sir?";
                  });
              });
            }
          },
        );
      }
    } catch (_) {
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
      status = "ONLINE";
    });
  }

  Future<void> makeCall(String query) async {
    String target = query
        .replaceAll(RegExp(r'call|phone|ko call karo|jarvis|assis'), '')
        .trim();
    if (target.isEmpty) {
      await speak(isHindi ? "किसे कॉल करना है?" : "To whom, Sir?");
      return;
    }
    if (RegExp(r'^[0-9 ]+$').hasMatch(target)) {
      final url = Uri.parse('tel:${target.replaceAll(' ', '')}');
      if (await canLaunchUrl(url)) {
        await speak("Calling $target, Sir.");
        await launchUrl(url);
      }
    } else {
      if (await FlutterContacts.requestPermission()) {
        List<Contact> contacts = await FlutterContacts.getContacts(
          withProperties: true,
        );
        Contact? found = contacts
            .where(
              (c) => c.displayName.toLowerCase().contains(
                target.replaceAll('sir', '').trim().toLowerCase(),
              ),
            )
            .firstOrNull;
        if (found != null && found.phones.isNotEmpty) {
          await speak("Calling ${found.displayName}, Sir.");
          await launchUrl(Uri.parse('tel:${found.phones.first.number}'));
        } else {
          await speak(
            isHindi ? "$target नहीं मिला" : "Contact $target not found, Sir.",
          );
        }
      }
    }
  }

  Future<void> sendWhatsAppMessage(String query) async {
    String clean = query
        .replaceAll(RegExp(r'whatsapp message|message|bhejo|jarvis|assis'), '')
        .trim();
    if (await FlutterContacts.requestPermission()) {
      List<Contact> contacts = await FlutterContacts.getContacts(
        withProperties: true,
      );
      Contact? found;
      String message = "Hello from JARVIS";
      for (var c in contacts) {
        if (clean.toLowerCase().contains(c.displayName.toLowerCase())) {
          found = c;
          message = clean
              .toLowerCase()
              .replaceAll(c.displayName.toLowerCase(), '')
              .replaceAll('to', '')
              .trim();
          break;
        }
      }
      if (found != null && found.phones.isNotEmpty) {
        String number = found.phones.first.number.replaceAll(
          RegExp(r'[ -]'),
          '',
        );
        if (!number.startsWith('+')) number = '91$number';
        await speak("Sending WhatsApp to ${found.displayName}, Sir.");
        await launchUrl(
          Uri.parse(
            "https://wa.me/$number?text=${Uri.encodeComponent(message.isEmpty ? 'Hello' : message)}",
          ),
          mode: LaunchMode.externalApplication,
        );
      } else {
        await speak(
          isHindi ? "कॉन्टैक्ट नहीं मिला" : "Contact not identified, Sir.",
        );
      }
    }
  }

  Future<void> openApp(String package) async {
    try {
      await AndroidIntent(
        action: 'android.intent.action.MAIN',
        package: package,
      ).launch();
    } catch (_) {
      await speak(isHindi ? "ऐप नहीं मिला" : "App not found, Sir.");
    }
  }

  Future<void> launchAppByName(String appName) async {
    setState(() => status = "SEARCHING...");
    List<AppInfo> apps = await InstalledApps.getInstalledApps();
    AppInfo? target;
    for (var a in apps) {
      if (a.name.toLowerCase().contains(appName.toLowerCase())) {
        target = a;
        break;
      }
    }
    if (target != null) {
      await speak(
        isHindi ? "${target.name} खोल रहा हूं" : "Opening ${target.name}",
      );
      await InstalledApps.startApp(target.packageName);
    } else {
      await speak(
        isHindi ? "$appName ऐप नहीं मिला" : "App $appName not found.",
      );
    }
  }

  Future<void> tellJoke() async {
    final en = [
      "Why don't scientists trust atoms? Because they make up everything!",
      "I told my wife she drew her eyebrows too high. She looked surprised.",
    ];
    final hi = [
      "Doctor: Aapka weight badh gaya. Patient: Nahi, meri height kam ho gayi!",
    ];
    await speak(
      isHindi
          ? hi[Random().nextInt(hi.length)]
          : en[Random().nextInt(en.length)],
    );
  }

  Future<void> tellBattery() async {
    int level = await battery.batteryLevel;
    await speak(
      isHindi ? "बैटरी $level प्रतिशत।" : "Battery at $level percent, Sir.",
    );
  }

  Future<void> flipCoin() async {
    bool h = Random().nextBool();
    await speak(
      isHindi ? (h ? "चित आया" : "पट आया") : (h ? "Heads, Sir" : "Tails, Sir"),
    );
  }

  Future<void> rollDice() async {
    int n = Random().nextInt(6) + 1;
    await speak(isHindi ? "पासे पर $n" : "You rolled $n, Sir");
  }

  Future<void> playRPS(String choice) async {
    List<String> opts = ["rock", "paper", "scissors"];
    String ai = opts[Random().nextInt(3)];
    String result;
    if (choice == ai)
      result = isHindi ? "बराबरी! मैंने $ai चुना" : "Tie! I chose $ai";
    else if ((choice == "rock" && ai == "scissors") ||
        (choice == "paper" && ai == "rock") ||
        (choice == "scissors" && ai == "paper"))
      result = isHindi ? "आप जीते! मैंने $ai चुना" : "You win! I chose $ai";
    else
      result = isHindi ? "मैं जीता! मैंने $ai चुना" : "I win! I chose $ai";
    await speak(result);
  }

  Future<void> openUrl(String url) async {
    try {
      await AndroidIntent(action: 'action_view', data: url).launch();
    } catch (_) {}
  }

  Future<void> checkCommand(String command) async {
    if (containsAny(command, ["hindi"])) {
      await changeLanguage(true);
      await speak("अब हिंदी में बात करूंगा");
    } else if (containsAny(command, ["english"])) {
      await changeLanguage(false);
      await speak("Speaking in English now.");
    } else if (command.contains("call ") ||
        command.startsWith("call") ||
        command.contains("ko call karo")) {
      await makeCall(command);
    } else if (command.contains("whatsapp") || command.contains("message")) {
      await sendWhatsAppMessage(command);
    } else if (command.contains("navigate to") ||
        command.contains("ka rasta") ||
        command.contains("raasta")) {
      String loc = command
          .split("to")
          .last
          .split("dikhao")
          .last
          .replaceAll("jarvis", "")
          .replaceAll("assis", "")
          .trim();
      if (loc.isEmpty) {
        await speak("Where to, Sir?");
        return;
      }
      await speak(
        isHindi ? "$loc का रास्ता दिखा रहा हूं" : "Navigating to $loc",
      );
      await AndroidIntent(
        action: 'action_view',
        data: 'google.navigation:q=$loc',
      ).launch();
    } else if (command.contains("who am i") || command.contains("pehchano")) {
      await speak(
        isHindi ? "आप अभिषेक हैं।" : "You are my creator, Mr. Abhishek.",
      );
    } else if (containsAny(command, ["hello", "jarvis", "wake up", "hey"])) {
      await speak("At your service, Sir.");
    } else if (containsAny(command, ["flip", "sikka", "toss"])) {
      await flipCoin();
    } else if (containsAny(command, ["dice", "pasa", "ludo"])) {
      await rollDice();
    } else if (command.contains("rock") ||
        command.contains("paper") ||
        command.contains("scissors")) {
      String c = command.contains("rock")
          ? "rock"
          : command.contains("paper")
          ? "paper"
          : "scissors";
      await playRPS(c);
    } else if (containsAny(command, ["status", "report", "system"])) {
      await getSystemReport();
    } else if (command.contains("note")) {
      if (containsAny(command, ["read", "dikhao", "sunao"])) {
        await readNotes();
      } else {
        String n = command.split("note").last.trim();
        if (n.isEmpty)
          await speak("What to note?");
        else
          await saveNote(n);
      }
    } else if (containsAny(command, ["joke", "chutkula"])) {
      await tellJoke();
    } else if (command.contains("open") || command.contains("kholo")) {
      String app = command
          .split("open")
          .last
          .split("kholo")
          .first
          .replaceAll("jarvis", "")
          .trim();
      if (app.isEmpty)
        await speak("Which app?");
      else
        await launchAppByName(app);
    } else if (command.contains("battery")) {
      await tellBattery();
    } else if (containsAny(command, ["stop", "chup", "bye"])) {
      await speak("Goodbye Sir");
      await stopListening();
    } else {
      await askGemini(command);
    }
  }

  // ── Dialogs ────────────────────────────────────────────
  void _showHistoryDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kGrid,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: kCyan, width: 1),
          borderRadius: BorderRadius.circular(4),
        ),
        title: Text(
          "INTERACTION LOG",
          style: TextStyle(
            color: kCyan,
            fontSize: 11.sp,
            letterSpacing: 2,
            fontFamily: 'monospace',
          ),
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 300.h,
          child: chatHistory.isEmpty
              ? Text(
                  "No history yet.",
                  style: TextStyle(color: Colors.white54, fontSize: 10.sp),
                )
              : ListView.builder(
                  itemCount: chatHistory.length,
                  itemBuilder: (_, i) => Padding(
                    padding: EdgeInsets.symmetric(vertical: 2.h),
                    child: Text(
                      chatHistory[i],
                      style: TextStyle(
                        color: chatHistory[i].startsWith("You:")
                            ? kCyan
                            : Colors.white70,
                        fontSize: 9.sp,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              "CLOSE",
              style: TextStyle(color: kCyan, fontSize: 9.sp),
            ),
          ),
          TextButton(
            onPressed: () {
              setState(() => chatHistory.clear());
              Navigator.pop(ctx);
            },
            child: Text(
              "CLEAR",
              style: TextStyle(color: kOrange, fontSize: 9.sp),
            ),
          ),
        ],
      ),
    );
  }

  void _showSettingsDialog() {
    TextEditingController ctrl = TextEditingController(text: geminiApiKey);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kGrid,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: kCyan, width: 1),
          borderRadius: BorderRadius.circular(4),
        ),
        title: Text(
          "SYSTEM SETTINGS",
          style: TextStyle(color: kCyan, fontSize: 11.sp, letterSpacing: 2),
        ),
        content: TextField(
          controller: ctrl,
          style: TextStyle(color: Colors.white, fontSize: 10.sp),
          decoration: InputDecoration(
            hintText: "Gemini API Key",
            hintStyle: TextStyle(color: Colors.white38, fontSize: 10.sp),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: kCyan),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: kCyan, width: 2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              "CANCEL",
              style: TextStyle(color: Colors.white54, fontSize: 9.sp),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kCyan,
              foregroundColor: Colors.black,
            ),
            onPressed: () {
              saveApiKey(ctrl.text);
              Navigator.pop(ctx);
            },
            child: Text(
              "SAVE",
              style: TextStyle(fontSize: 9.sp, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════ BUILD ═══════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // LEFT - fixed width
                  SizedBox(width: 88.w, child: _buildLeftPanel()),
                  // CENTER - takes remaining space
                  Expanded(child: _buildCenterPanel()),
                  // RIGHT - fixed width
                  SizedBox(width: 95.w, child: _buildRightPanel()),
                ],
              ),
            ),
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  // ── TOP BAR ────────────────────────────────────────────
  Widget _buildTopBar() {
    return Container(
      height: 38.h,
      color: const Color(0xFF050F18),
      padding: EdgeInsets.symmetric(horizontal: 6.w),
      child: Row(
        children: [
          // Badge
          Container(
            width: 26.w,
            height: 26.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: kCyan.withOpacity(0.5)),
              color: const Color(0xFF0A1A28),
            ),
            child: ClipOval(
              child: Image.asset('assets/icon/logo.png', fit: BoxFit.cover),
            ),
          ),
          SizedBox(width: 4.w),
          // Title col
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "Ironman JARVIS",
                style: TextStyle(
                  color: kCyan,
                  fontSize: 7.sp,
                  letterSpacing: 1,
                ),
              ),
              Text(
                "Created By Abhishek",
                style: TextStyle(
                  color: kCyan.withOpacity(0.4),
                  fontSize: 5.5.sp,
                ),
              ),
            ],
          ),
          SizedBox(width: 6.w),
          // RAM stat
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "RAM USAGE",
                style: TextStyle(
                  color: kCyan.withOpacity(0.5),
                  fontSize: 5.sp,
                  letterSpacing: 1,
                ),
              ),
              Text(
                "${ramUsage.toInt()}%",
                style: TextStyle(
                  color: kCyan,
                  fontSize: 8.5.sp,
                  fontFamily: 'monospace',
                ),
              ),
              SizedBox(height: 1.h),
              SizedBox(
                width: 32.w,
                child: LinearProgressIndicator(
                  value: ramUsage / 100,
                  color: kCyan,
                  backgroundColor: kBorder,
                  minHeight: 2.h,
                ),
              ),
            ],
          ),
          SizedBox(width: 4.w),
          Container(width: 1, height: 20.h, color: kBorder),
          SizedBox(width: 4.w),
          // Action buttons
          _topBtn(
            "SHUTDOWN",
            Icons.power_off,
            () => speak("Shutdown sequence initiated."),
          ),
          _topBtn("RESTART", Icons.refresh, () => speak("Restarting systems.")),
          _topBtn(
            "LOG OFF",
            Icons.logout,
            () => speak("Logging off. Goodbye Sir."),
          ),
          const Spacer(),
          // Date box
          Container(
            padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.h),
            decoration: BoxDecoration(
              border: Border.all(color: kBorder),
              color: const Color(0xFF050F18),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  DateFormat('d').format(DateTime.now()),
                  style: TextStyle(
                    color: kCyan,
                    fontSize: 13.sp,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  DateFormat('MMMM').format(DateTime.now()).toUpperCase(),
                  style: TextStyle(
                    color: kCyan.withOpacity(0.6),
                    fontSize: 5.sp,
                  ),
                ),
                Text(
                  DateFormat('EEEE').format(DateTime.now()).toUpperCase(),
                  style: TextStyle(
                    color: kCyan.withOpacity(0.4),
                    fontSize: 4.5.sp,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBtn(String label, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 2.w),
        padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 3.h),
        decoration: BoxDecoration(
          border: Border.all(color: kBorder),
          color: const Color(0xFF050F18),
        ),
        child: Row(
          children: [
            Icon(icon, color: kCyan.withOpacity(0.6), size: 7.5.sp),
            SizedBox(width: 2.w),
            Text(
              label,
              style: TextStyle(
                color: kCyan.withOpacity(0.7),
                fontSize: 6.5.sp,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── LEFT PANEL ─────────────────────────────────────────
  Widget _buildLeftPanel() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: kBorder)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _hdr("NETWORK"),
          Padding(
            padding: EdgeInsets.all(5.w),
            child: Column(
              children: [
                _netRow("IP Address", "192.168.1.1"),
                _netRow("Upload", "0.0 B/s"),
                _netRow("Download", "0.0 B/s"),
              ],
            ),
          ),
          _hdr("BRIDGE CONTROL"),
          Expanded(
            child: ListView(
              padding: EdgeInsets.all(4.w),
              children: quickApps
                  .map(
                    (a) =>
                        _leftBtn(a['name'], a['icon'], () => openApp(a['pkg'])),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hdr(String title) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 3.h),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: kBorder)),
      ),
      child: Text(
        title,
        style: TextStyle(
          color: kCyan.withOpacity(0.8),
          fontSize: 6.5.sp,
          letterSpacing: 1.5,
          fontFamily: 'monospace',
        ),
      ),
    );
  }

  Widget _netRow(String k, String v) {
    return Padding(
      padding: EdgeInsets.only(bottom: 2.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            k,
            style: TextStyle(color: kCyan.withOpacity(0.4), fontSize: 5.5.sp),
          ),
          Flexible(
            child: Text(
              v,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: kCyan,
                fontSize: 5.5.sp,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _leftBtn(String name, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: 4.h),
        padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 5.h),
        decoration: BoxDecoration(
          border: Border.all(color: kBorder),
          color: kCyanFaint,
        ),
        child: Row(
          children: [
            Icon(icon, color: kCyan, size: 9.sp),
            SizedBox(width: 4.w),
            Expanded(
              child: Text(
                name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: kCyan, fontSize: 6.5.sp),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── CENTER PANEL ───────────────────────────────────────
  Widget _buildCenterPanel() {
    return Column(
      children: [
        // Header text
        Padding(
          padding: EdgeInsets.symmetric(vertical: 4.h),
          child: Column(
            children: [
              Text(
                "J.A.R.V.I.S.",
                style: TextStyle(
                  color: kCyan,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w200,
                  letterSpacing: 5,
                  fontFamily: 'monospace',
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.w),
                child: Text(
                  text.length > 55 ? "${text.substring(0, 55)}..." : text,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: kCyan.withOpacity(0.5),
                    fontSize: 6.5.sp,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ],
          ),
        ),

        // Main expandable area
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Bg glow
              Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [kCyan.withOpacity(0.07), kBg],
                    radius: 0.7,
                  ),
                ),
              ),

              // Links list - left aligned
              Positioned(
                left: 8.w,
                top: 8.h,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: centerLinks
                      .map(
                        (l) => GestureDetector(
                          onTap: () => openUrl(
                            "https://www.${l.toLowerCase().replaceAll(' ', '')}.com",
                          ),
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 1.8.h),
                            child: Text(
                              l,
                              style: TextStyle(
                                color: kCyan.withOpacity(0.7),
                                fontSize: 7.5.sp,
                                letterSpacing: 1,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),

              // Arc reactor (bottom center)
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (_, __) => Positioned(
                  bottom: 100.h,
                  child: Container(
                    width: 52.w + _pulseCtrl.value * 6,
                    height: 52.w + _pulseCtrl.value * 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: kCyan.withOpacity(0.25 + _pulseCtrl.value * 0.2),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: kCyan.withOpacity(
                            0.15 + _pulseCtrl.value * 0.15,
                          ),
                          blurRadius: 16,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.trip_origin,
                      color: kCyan.withOpacity(0.5),
                      size: 24.sp,
                    ),
                  ),
                ),
              ),

              // Radar mic - center
              AnimatedBuilder(
                animation: _radarCtrl,
                builder: (_, __) => _radarMic(),
              ),
            ],
          ),
        ),

        // Suggestions chips
        SizedBox(
          height: 28.h,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 4.w),
            itemCount: (isHindi ? suggestionsHi : suggestionsEn).length,
            itemBuilder: (_, i) {
              final s = (isHindi ? suggestionsHi : suggestionsEn)[i];
              return GestureDetector(
                onTap: () => checkCommand(s.toLowerCase()),
                child: Container(
                  margin: EdgeInsets.only(right: 5.w),
                  padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    border: Border.all(color: kCyan.withOpacity(0.3)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    s,
                    style: TextStyle(
                      color: kCyan.withOpacity(0.7),
                      fontSize: 6.5.sp,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(height: 4.h),
      ],
    );
  }

  Widget _radarMic() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 120.w,
          height: 120.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: kCyan.withOpacity(0.15), width: 1),
          ),
        ),
        Transform.rotate(
          angle: _radarCtrl.value * 2 * pi,
          child: Container(
            width: 110.w,
            height: 110.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                colors: [Colors.transparent, kCyan.withOpacity(0.35)],
                stops: const [0.75, 1.0],
              ),
            ),
          ),
        ),
        Container(
          width: 90.w,
          height: 90.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: kCyan.withOpacity(0.1), width: 1),
          ),
        ),
        GestureDetector(
          onTap: () => isListening ? stopListening() : startListening(),
          child: Container(
            width: 62.w,
            height: 62.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kBg,
              border: Border.all(
                color: isListening ? kCyan : kCyan.withOpacity(0.4),
                width: 1.5,
              ),
              boxShadow: isListening
                  ? [
                      BoxShadow(
                        color: kCyan.withOpacity(0.3),
                        blurRadius: 14,
                        spreadRadius: 3,
                      ),
                    ]
                  : [],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isListening ? Icons.mic : Icons.mic_none,
                  color: isListening ? kCyan : kCyan.withOpacity(0.5),
                  size: 20.sp,
                ),
                Text(
                  "JARVIS",
                  style: TextStyle(
                    color: kCyan.withOpacity(0.6),
                    fontSize: 5.5.sp,
                    letterSpacing: 2,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── RIGHT PANEL ────────────────────────────────────────
  Widget _buildRightPanel() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: kBorder)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _hdr("SYSTEM"),
          Padding(
            padding: EdgeInsets.all(5.w),
            child: Column(
              children: [
                _statBar("CPU Usage", cpuUsage),
                SizedBox(height: 4.h),
                _statBar("RAM Usage", ramUsage),
                SizedBox(height: 4.h),
                _statBar("SWAP Usage", swapUsage),
              ],
            ),
          ),
          _hdr("WEATHER"),
          Padding(
            padding: EdgeInsets.all(5.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.wb_cloudy,
                      color: kCyan.withOpacity(0.6),
                      size: 12.sp,
                    ),
                    SizedBox(width: 4.w),
                    Flexible(
                      child: Text(
                        "Mostly Cloudy",
                        style: TextStyle(
                          color: kCyan.withOpacity(0.7),
                          fontSize: 6.5.sp,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 3.h),
                Text(
                  "Today  30°",
                  style: TextStyle(
                    color: kCyan,
                    fontSize: 7.sp,
                    fontFamily: 'monospace',
                  ),
                ),
                Text(
                  "Tomorrow  27°",
                  style: TextStyle(
                    color: kCyan.withOpacity(0.6),
                    fontSize: 6.5.sp,
                  ),
                ),
              ],
            ),
          ),
          _hdr("CONTROLS"),
          Expanded(child: _ctrlList()),
        ],
      ),
    );
  }

  Widget _statBar(String label, double value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(color: kCyan.withOpacity(0.5), fontSize: 5.5.sp),
            ),
            Text(
              "${value.toInt()}%",
              style: TextStyle(
                color: kCyan,
                fontSize: 5.5.sp,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
        SizedBox(height: 2.h),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: value / 100,
            color: value > 80 ? kOrange : kCyan,
            backgroundColor: kBorder,
            minHeight: 3.5.h,
          ),
        ),
      ],
    );
  }

  Widget _ctrlList() {
    final btns = [
      {"label": "AUTO STARTUP", "icon": Icons.power_settings_new},
      {"label": "LOCKDOWN", "icon": Icons.lock},
      {"label": "DIAGNOSTIC", "icon": Icons.science},
      {"label": "POWER SAVE", "icon": Icons.battery_saver},
      {"label": "SELF DESTRUCT", "icon": Icons.warning_amber},
      {"label": "FEEDBACK", "icon": Icons.feedback},
      {"label": "VOICES", "icon": Icons.record_voice_over},
      {"label": "SYSTEM", "icon": Icons.computer},
    ];
    return ListView.separated(
      padding: EdgeInsets.all(4.w),
      itemCount: btns.length,
      separatorBuilder: (_, __) => SizedBox(height: 3.h),
      itemBuilder: (_, i) =>
          _ctrlBtn(btns[i]['label'] as String, btns[i]['icon'] as IconData),
    );
  }

  Widget _ctrlBtn(String label, IconData icon) {
    return GestureDetector(
      onTap: () {
        switch (label) {
          case "AUTO STARTUP":
            speak("Auto startup initiated.");
            break;
          case "LOCKDOWN":
            speak("Lockdown engaged.");
            break;
          case "DIAGNOSTIC":
            getSystemReport();
            break;
          case "POWER SAVE":
            speak("Power save activated.");
            break;
          case "SELF DESTRUCT":
            speak("Self destruct requires voice auth. Kidding, Sir.");
            break;
          case "FEEDBACK":
            speak("Feedback systems online.");
            break;
          case "VOICES":
            speak("Voice modulation active.");
            break;
          case "SYSTEM":
            getSystemReport();
            break;
        }
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 5.h),
        decoration: BoxDecoration(
          border: Border.all(color: kBorder),
          color: kCyanFaint,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: kCyan, size: 8.5.sp),
            SizedBox(width: 4.w),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: kCyan,
                  fontSize: 6.sp,
                  letterSpacing: 0.5,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── BOTTOM BAR ─────────────────────────────────────────
  Widget _buildBottomBar() {
    return Container(
      height: 38.h,
      color: const Color(0xFF050F18),
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: Row(
        children: [
          // Clock
          Text(
            getCurrentTime(),
            style: TextStyle(
              color: kCyan,
              fontSize: 15.sp,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w100,
            ),
          ),
          SizedBox(width: 6.w),
          // Date + battery line
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('d MMM, EEEE').format(DateTime.now()),
                  style: TextStyle(
                    color: kCyan.withOpacity(0.5),
                    fontSize: 5.5.sp,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  "Currently power level is at $batteryLevel percent and holding steady.",
                  style: TextStyle(
                    color: kCyan.withOpacity(0.7),
                    fontSize: 5.5.sp,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          SizedBox(width: 6.w),
          // Status dot
          Container(
            padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
            decoration: BoxDecoration(border: Border.all(color: kBorder)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _pulseCtrl,
                  builder: (_, __) => Container(
                    width: 5.w,
                    height: 5.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isProcessing
                          ? kOrange.withOpacity(0.5 + _pulseCtrl.value * 0.5)
                          : isListening
                          ? kCyan.withOpacity(0.5 + _pulseCtrl.value * 0.5)
                          : Colors.green,
                    ),
                  ),
                ),
                SizedBox(width: 3.w),
                Text(
                  status,
                  style: TextStyle(
                    color: kCyan.withOpacity(0.7),
                    fontSize: 6.sp,
                    letterSpacing: 1,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 6.w),
          _iconBtn(Icons.history, _showHistoryDialog),
          SizedBox(width: 8.w),
          _iconBtn(isHindi ? Icons.language : Icons.translate, () async {
            await changeLanguage(!isHindi);
            setState(() {});
          }),
          SizedBox(width: 8.w),
          _iconBtn(Icons.settings_outlined, _showSettingsDialog),
        ],
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Icon(icon, color: kCyan.withOpacity(0.7), size: 15.sp),
  );

  String getCurrentTime() => DateFormat('HH:mm').format(DateTime.now());
}
