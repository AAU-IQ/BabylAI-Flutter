import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:babylai_flutter/babylai_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:babylai_flutter/models/theme_config.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

late final String? _screenId;

// History finds the user from the token, so this object goes to get-token and to userInfo.
const Map<String, dynamic> demoUser = {'id': 'babylai-example-user-1'};

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');

  final apiKey = dotenv.env['API_KEY'];
  final tenantId = dotenv.env['TENANT_ID'];
  _screenId = dotenv.env['SCREEN_ID'];

  if (apiKey == null ||
      apiKey.isEmpty ||
      tenantId == null ||
      tenantId.isEmpty ||
      _screenId == null ||
      _screenId?.isEmpty == true) {
    throw Exception(
      'Missing API_KEY or TENANT_ID or SCREEN_ID in .env.\n'
      'Create example/.env based on example/.env.example and add your credentials.',
    );
  }

  Future<String> getAuthToken() async {
    // Example: Fetch token from your backend
    final response = await http.post(
      Uri.parse(
        'https://babylai-be.dev.kvm.creativeadvtech.ml/Auth/client/get-token',
      ),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'apiKey': apiKey, 'tenantId': tenantId, 'user': demoUser}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['token'] as String;
    }

    throw Exception('Failed to get token');
  }

  // Initialize BabylAI
  await BabylaiFlutter.initialize(
    environmentConfig: EnvironmentConfig.development(
      enableLogging:
          true, // Enable logging for debugging (set to false in production)
    ),
    locale: BabylAILocale.english,
    userInfo: demoUser,
    enableHistory: true,
    themeConfig: const ThemeConfig(
      primaryColorHex: '#F05A28',
      secondaryColorHex: '#283238',
      primaryColorDarkHex: '#F05A28',
      secondaryColorDarkHex: '#ffffff',
      headerLogo: 'meta',
      logoSymbol: 'oxc'//Optional: Custom logo configuration:
      // - iOS: Add to Assets.xcassets as 'meta' OR use Flutter asset path 'assets/svgs/meta.svg'
      // - Android: Add meta.png to android/app/src/main/res/drawable/
      // See CUSTOM_LOGO.md for detailed setup instructions
    ),
    tokenCallback: () async {
      return getAuthToken();
    },
    onMessageReceived: (message) {
      debugPrint('📨 New message received: $message');
    },
    onError: (code, message, details) {
      print('❌ Error [$code]: $message - $details');
    },
  );

  runApp(const MyApp());
}

// no helpers needed; jsonDecode used in tokenCallback

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BabylAI Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const BabylAIDemo(),
    );
  }
}

class BabylAIDemo extends StatefulWidget {
  const BabylAIDemo({super.key});

  @override
  State<BabylAIDemo> createState() => _BabylAIDemoState();
}

class _BabylAIDemoState extends State<BabylAIDemo> {
  String _platformVersion = 'Unknown';
  BabylAILocale _currentLocale = BabylAILocale.english;
  BabylAITheme _currentTheme = BabylAITheme.light;
  bool _isInitialized = false;
  final _conversationIdController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initPlatformState();
  }

  @override
  void dispose() {
    _conversationIdController.dispose();
    super.dispose();
  }

  Future<void> _initPlatformState() async {
    String platformVersion;
    try {
      platformVersion = await BabylaiFlutter.getPlatformVersion() ?? 'Unknown';
    } on PlatformException {
      platformVersion = 'Failed to get platform version.';
    }

    if (!mounted) return;

    setState(() {
      _platformVersion = platformVersion;
      _isInitialized = BabylaiFlutter.isInitialized;
    });

    // Get current locale
    if (_isInitialized) {
      _currentLocale = await BabylaiFlutter.getLocale();
      setState(() {});
    }
  }

  Future<void> _toggleTheme() async {
    final newTheme = _currentTheme == BabylAITheme.light
        ? BabylAITheme.dark
        : BabylAITheme.light;

    await BabylaiFlutter.updateTheme(newTheme);
    setState(() {
      _currentTheme = newTheme;
    });
  }

  Future<void> _toggleLocale() async {
    final newLocale = _currentLocale == BabylAILocale.english
        ? BabylAILocale.arabic
        : BabylAILocale.english;

    await BabylaiFlutter.updateLocale(newLocale);
    setState(() {
      _currentLocale = newLocale;
    });
  }

  Future<void> _launchChat() async {
    try {
      await BabylaiFlutter.launchChat(
        screenId: _screenId,
        theme: _currentTheme,
        onMessageReceived: (message) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('New message: $message')));
        },
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error launching chat: $e')));
    }
  }

  Future<void> _openConversation() async {
    final messenger = ScaffoldMessenger.of(context);

    await BabylaiFlutter.openConversation(
      conversationId: _conversationIdController.text.trim(),
      theme: _currentTheme,
      onOpened: (conversationId, isClosed) {
        debugPrint('Conversation $conversationId opened, closed: $isClosed');
      },
      onFailed: (conversationId, failure) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Could not open the conversation: ${failure.name}'),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('BabylAI Flutter Demo'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Status Section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Text(
                        'Platform',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(_platformVersion),
                      const SizedBox(height: 16),
                      Text(
                        'SDK Status',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _isInitialized ? Icons.check_circle : Icons.error,
                            color: _isInitialized ? Colors.green : Colors.red,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isInitialized ? 'Initialized' : 'Not Initialized',
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Theme: ${_currentTheme.name}'),
                      Text('Locale: ${_currentLocale.name}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Main Actions
              ElevatedButton.icon(
                onPressed: _isInitialized ? _launchChat : null,
                icon: const Icon(Icons.chat),
                label: const Text('Launch BabylAI Chat'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(200, 50),
                ),
              ),
              const SizedBox(height: 16),

              // A notification tap calls openConversation with the id from the push; this field stands in for the tap.
              TextField(
                controller: _conversationIdController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _openConversation(),
                decoration: const InputDecoration(
                  labelText: 'Conversation ID',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _isInitialized ? _openConversation : null,
                icon: const Icon(Icons.forum),
                label: const Text('Open conversation by ID'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(200, 50),
                ),
              ),
              const SizedBox(height: 16),

              // ElevatedButton.icon(
              //   onPressed: _isInitialized ? _launchActiveChat : null,
              //   icon: const Icon(Icons.chat_bubble),
              //   label: const Text('Launch Active Chat'),
              //   style: ElevatedButton.styleFrom(
              //     minimumSize: const Size(200, 50),
              //   ),
              // ),
              // const SizedBox(height: 32),

              // Settings
              Text('Settings', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),

              ElevatedButton.icon(
                onPressed: _isInitialized ? _toggleTheme : null,
                icon: Icon(
                  _currentTheme == BabylAITheme.light
                      ? Icons.dark_mode
                      : Icons.light_mode,
                ),
                label: Text(
                  'Switch to ${_currentTheme == BabylAITheme.light ? 'Dark' : 'Light'} Theme',
                ),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(200, 50),
                ),
              ),
              const SizedBox(height: 16),

              ElevatedButton.icon(
                onPressed: _isInitialized ? _toggleLocale : null,
                icon: const Icon(Icons.language),
                label: Text(
                  'Switch to ${_currentLocale == BabylAILocale.english ? 'Arabic' : 'English'}',
                ),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(200, 50),
                ),
              ),
              const SizedBox(height: 32),

              // Reset Button
              OutlinedButton.icon(
                onPressed: _isInitialized
                    ? () async {
                        await BabylaiFlutter.reset();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('SDK Reset')),
                        );
                      }
                    : null,
                icon: const Icon(Icons.refresh),
                label: const Text('Reset SDK'),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
