import 'package:flutter/material.dart';

enum AppFlavor {
  dev(
    name: 'dev',
    appTitle: 'InviteMe',
    bannerLabel: '',
    bannerColor: Colors.transparent,
    showBanner: false,
  ),
  staging(
    name: 'staging',
    appTitle: 'InviteMe',
    bannerLabel: '',
    bannerColor: Colors.transparent,
    showBanner: false,
  ),
  prod(
    name: 'prod',
    appTitle: 'InviteMe',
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
