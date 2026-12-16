import 'package:flutter/material.dart';

enum AppFlavor {
  dev(
    name: 'dev',
    appTitle: 'InviteME Dev',
    bannerLabel: 'DEV',
    bannerColor: Color(0xFFD97706),
    showBanner: true,
  ),
  staging(
    name: 'staging',
    appTitle: 'InviteME Stg',
    bannerLabel: 'STG',
    bannerColor: Color(0xFF2563EB),
    showBanner: true,
  ),
  prod(
    name: 'prod',
    appTitle: 'InviteME',
    bannerLabel: '',
    bannerColor: Colors.transparent,
    showBanner: false,
  );

  const AppFlavor({
    required this.name,
    required this.appTitle,
    required this.bannerLabel,
    required this.bannerColor,
    required this.showBanner,
  });

  final String name;
  final String appTitle;
  final String bannerLabel;
  final Color bannerColor;
  final bool showBanner;

  bool get isDev => this == AppFlavor.dev;
  bool get isStaging => this == AppFlavor.staging;
  bool get isProd => this == AppFlavor.prod;
}
