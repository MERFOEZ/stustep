import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:animate_do/animate_do.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/auth_service.dart';
import '../../features/auth/login_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/courses/colleges_screen.dart';
import '../../features/chat/chat_groups_screen.dart';
import '../../features/downloads/downloads_screen.dart';
import '../../features/settings/settings_screen.dart';

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 2;
  final AuthService _authService = AuthService();
  String _userName = '';
  String _userEmail = '';

  final List<Widget> _pages = [
    const DownloadsScreen(),
    const CollegesScreen(),
    const HomeScreen(),
    const ChatGroupsScreen(),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _userName = 'loading'.tr();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final currentUser = _authService.currentUser;
    if (currentUser != null) {
      setState(() {
        _userEmail = currentUser.email ?? '';
        _userName = currentUser.displayName ?? 'Student';
      });

      final firestoreData = await _authService.getUserData(currentUser.uid);
      if (firestoreData != null && firestoreData['name'] != null) {
        if (mounted) {
          setState(() {
            _userName = firestoreData['name'] as String;
          });
        }
      }
    }
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient(context),
          ),
        ),
        title: Text(
          _getPageTitle(_currentIndex),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        actions: const [],
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: Drawer(
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              currentAccountPicture: ShakeY(
                infinite: true,
                duration: const Duration(seconds: 10),
                child: const CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, size: 40, color: Color(0xFF6200EE)),
                ),
              ),
              accountName: Text(_userName),
              accountEmail: Text(_userEmail),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient(context),
              ),
            ),
            _buildDrawerItem(Icons.settings, 'settings'.tr(), () {
              Navigator.pop(context); // Close drawer
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            }),
            _buildDrawerItem(Icons.calculate, 'academic_tools'.tr(), () {}),
            _buildDrawerItem(Icons.help_outline, 'support'.tr(), () {}),
            const Spacer(),
            const Divider(),
            _buildDrawerItem(
              Icons.logout,
              'logout'.tr(),
              () async {
                final navigator = Navigator.of(context);
                await _authService.signOut();
                navigator.pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              },
              isDestructive: true,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: BottomAppBar(
        color: Theme.of(context).cardColor,
        child: Row(
          children: [
            Expanded(
              child: _buildNavItem(0, Icons.download_rounded, 'downloads'.tr()),
            ),
            Expanded(
              child: _buildNavItem(
                1,
                Icons.account_balance_rounded,
                'colleges'.tr(),
              ),
            ),
            Expanded(child: _buildNavItem(2, Icons.home_rounded, 'home'.tr())),
            Expanded(
              child: _buildNavItem(3, Icons.chat_bubble_rounded, 'groups'.tr()),
            ),
            Expanded(
              child: _buildNavItem(4, Icons.person_rounded, 'profile'.tr()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    bool isSelected = _currentIndex == index;
    return InkWell(
      onTap: () => _onTabTapped(index),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: isSelected ? Theme.of(context).primaryColor : Colors.grey,
            size: isSelected ? 26 : 22,
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: TextStyle(
              color: isSelected ? Theme.of(context).primaryColor : Colors.grey,
              fontSize: 10,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(
    IconData icon,
    String title,
    VoidCallback onTap, {
    bool isDestructive = false,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: isDestructive ? Colors.red : Theme.of(context).primaryColor,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isDestructive ? Colors.red : null,
          fontWeight: FontWeight.bold,
        ),
      ),
      onTap: onTap,
    );
  }

  String _getPageTitle(int index) {
    switch (index) {
      case 0:
        return 'downloads'.tr();
      case 1:
        return 'colleges'.tr();
      case 2:
        return 'home'.tr();
      case 3:
        return 'groups'.tr();
      case 4:
        return 'profile'.tr();
      default:
        return 'app_name'.tr();
    }
  }
}
