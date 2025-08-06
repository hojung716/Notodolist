// import 'package:floating_bottom_navigation_bar/floating_bottom_navigation_bar.dart';
// import 'package:flutter/material.dart';
// import 'package:todo/screens/exploreScreen.dart';
// import 'package:todo/screens/homescreen.dart';

// class BottomNavScreen extends StatefulWidget {
//   const BottomNavScreen({super.key});

//   @override
//   State<BottomNavScreen> createState() => _BottomNavScreenState();
// }

// class _BottomNavScreenState extends State<BottomNavScreen> {
//   final List<Widget> _screens = [
//     const HomeScreen(),
//     const ExploreScreen(),
//     // const Center(child: Text('Chats')),
//     const Center(child: Text('Settings')),
//   ];
//   int _index = 0;
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//         resizeToAvoidBottomInset: false,
//       extendBody: true, 
//       body: _screens[_index],
//       bottomNavigationBar: SafeArea(
//         child: Padding(
//        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 0.0),
//           child: FloatingNavbar(
//             backgroundColor: Colors.brown.shade800,
//             selectedBackgroundColor: Colors.brown.shade200,
//             elevation: 500.0,
//             // margin: EdgeInsets.only(left: 4,right: 4,bottom: 0),
//             iconSize: 18,
//             fontSize: 10,
//             onTap: (int val) => setState(() => _index = val),
//             currentIndex: _index,
//             items: [
//                FloatingNavbarItem(icon: Icons.home, title: 'Home'),
//               FloatingNavbarItem(icon: Icons.explore, title: 'Explore'),
//               //  FloatingNavbarItem(icon: Icons.chat_bubble_outline, title: 'Chats'),
//                FloatingNavbarItem(icon: Icons.settings, title: 'Settings'),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
