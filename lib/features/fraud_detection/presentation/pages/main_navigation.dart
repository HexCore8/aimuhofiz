import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'home_page.dart';
import 'history_page.dart';
import '../bloc/detection_bloc.dart';
import '../bloc/call_history_bloc.dart';
import '../../../../injection_container.dart';
import '../../../../core/services/sip_service.dart';
import '../../../apk_protection/presentation/pages/apk_audit_page.dart';
import '../../../dialer/presentation/pages/incoming_call_page.dart';
import '../../../dialer/presentation/bloc/call_bloc.dart';
import '../../../dialer/presentation/bloc/sip_registration_bloc.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import 'package:sip_ua/sip_ua.dart' show CallStateEnum;

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

/// Bottom-bar tab order. AI Muhofiz is the primary identity, so it leads.
/// "Ilova Himoyasi" (APK audit) is the new third tab — replaces Telefon and
/// Kontaktlar which were removed when the app pivoted away from being a
/// full softphone.
enum _NavTab { home, history, apkProtection }

class _MainNavigationState extends State<MainNavigation> {
  _NavTab _currentTab = _NavTab.home;
  late final CallBloc _callBloc;
  late final SipRegistrationBloc _sipRegBloc;

  @override
  void initState() {
    super.initState();
    _callBloc = CallBloc(sipService: SipService());
    _sipRegBloc = SipRegistrationBloc(sipService: SipService());

    // Listen for incoming calls to show incoming call UI. We keep SIP
    // monitoring even though the outgoing dialer is gone — incoming-call
    // protection is the whole point of the app.
    SipService().callEventStream.listen((event) {
      if (event.state == CallStateEnum.CALL_INITIATION &&
          event.direction == 'INCOMING') {
        _showIncomingCallPage(event.remoteNumber);
      }
    });
  }

  @override
  void dispose() {
    _callBloc.close();
    _sipRegBloc.close();
    super.dispose();
  }

  void _showIncomingCallPage(String callerNumber) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: _callBloc),
            BlocProvider.value(value: _sipRegBloc),
          ],
          child: IncomingCallPage(callerNumber: callerNumber),
        ),
      ),
    );
  }

  void _navigateToChat() {
    setState(() {
      _currentTab = _NavTab.home;
    });
  }

  Widget _buildAIMuhofizCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                SvgPicture.asset(
                  'assets/icons/logo.svg',
                  width: 40,
                  height: 40,
                ),
                const SizedBox(width: 12),
                const Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'AI Muhofiz',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "Haqiqiy vaqtda qo'ng'iroqlarni himoya qilish",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _navigateToChat,
            child: Container(
              margin: const EdgeInsets.only(left: 8),
              child: CircleAvatar(
                backgroundColor: const Color(0xFF007AFF),
                radius: 20,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: SvgPicture.asset(
                    'assets/icons/logo.svg',
                    colorFilter: const ColorFilter.mode(
                      Colors.white,
                      BlendMode.srcIn,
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

  Widget _getAppBarTitle() {
    switch (_currentTab) {
      case _NavTab.home:
        return _buildAIMuhofizCard();
      case _NavTab.history:
        return const Text("Qo'ng'iroqlar Tarixi");
      case _NavTab.apkProtection:
        return const Text('Ilova Himoyasi');
    }
  }

  Widget _getBody() {
    switch (_currentTab) {
      case _NavTab.home:
        return BlocProvider(
          create: (_) => sl<DetectionBloc>(),
          child: const HomePageContent(),
        );
      case _NavTab.history:
        return BlocProvider(
          create: (_) =>
              sl<CallHistoryBloc>()..add(const LoadCallHistoryEvent()),
          child: const HistoryPageContent(),
        );
      case _NavTab.apkProtection:
        // Embedded mode strips the inner Scaffold/AppBar so the page renders
        // cleanly under MainNavigation's own AppBar.
        return const ApkAuditPage(embedded: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _getAppBarTitle(),
        backgroundColor: const Color(0xFF0F1720),
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => MultiBlocProvider(
                    providers: [
                      BlocProvider.value(value: _sipRegBloc),
                    ],
                    child: const SettingsPage(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: _getBody(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTab.index,
        backgroundColor: const Color(0xFF131d2b),
        onDestinationSelected: (index) {
          setState(() {
            _currentTab = _NavTab.values[index];
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.shield_outlined),
            selectedIcon: Icon(Icons.shield),
            label: 'AI Muhofiz',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Tarix',
          ),
          NavigationDestination(
            icon: Icon(Icons.apps_outlined),
            selectedIcon: Icon(Icons.apps),
            label: 'Ilova Himoyasi',
          ),
        ],
      ),
    );
  }
}
