import 'dart:async';



import 'package:borascan/screens/app_lock_screen.dart';

import 'package:borascan/screens/home_screen.dart';

import 'package:borascan/screens/onboarding_screen.dart';

import 'package:borascan/services/security_service.dart';

import 'package:borascan/services/storage_service.dart';

import 'package:flutter/material.dart';



class SplashScreen extends StatefulWidget {

  const SplashScreen({super.key});



  @override

  State<SplashScreen> createState() => _SplashScreenState();

}



class _SplashScreenState extends State<SplashScreen> {

  final StorageService _storageService = StorageService();

  final SecurityService _security = SecurityService.instance;

  bool _visible = false;



  @override

  void initState() {

    super.initState();

    _runFlow();

  }



  Future<void> _runFlow() async {

    await Future<void>.delayed(const Duration(milliseconds: 120));

    if (!mounted) return;

    setState(() => _visible = true);



    await Future<void>.delayed(const Duration(milliseconds: 2200));

    if (!mounted) return;

    setState(() => _visible = false);



    await Future<void>.delayed(const Duration(milliseconds: 450));

    if (!mounted) return;



    final hasSeen = await _storageService.hasSeenOnboarding();

    if (!mounted) return;



    final Widget next;

    if (!hasSeen) {

      next = const OnboardingScreen();

    } else if (_security.shouldLockOnStartup) {

      next = const AppLockScreen();

    } else {

      next = const HomeScreen();

    }



    Navigator.of(context).pushReplacement(

      MaterialPageRoute(builder: (_) => next),

    );

  }



  @override

  Widget build(BuildContext context) {

    return Scaffold(

      backgroundColor: Colors.white,

      body: AnimatedOpacity(

        duration: const Duration(milliseconds: 500),

        curve: Curves.easeInOut,

        opacity: _visible ? 1 : 0,

        child: SizedBox.expand(

          child: Image.asset(

            'assets/images/onboarding_1.png',

            fit: BoxFit.cover,

          ),

        ),

      ),

    );

  }

}

