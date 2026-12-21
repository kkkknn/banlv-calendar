import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/home_shell.dart';
import 'state/app_controller.dart';
import 'state/app_scope.dart';
import 'theme/app_theme.dart';

class BanlvApp extends StatelessWidget {
  const BanlvApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: controller,
      child: MaterialApp(
        title: '班刻',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: const Locale('zh', 'CN'),
        supportedLocales: const <Locale>[Locale('zh', 'CN')],
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (BuildContext context, Widget? child) {
          final Widget app = child ?? const SizedBox.shrink();
          if (!kIsWeb) return app;
          final MediaQueryData media = MediaQuery.of(context);
          // Phones and narrow browser windows use the real responsive layout.
          // On a desktop browser, show the same app inside a comfortable
          // handset-sized stage so every screen and sheet stays easy to read.
          if (media.size.width <= 640) return app;
          final double frameWidth = math.min(440, media.size.width - 64);
          final double frameHeight = math.min(900, media.size.height - 32);
          final MediaQueryData previewMedia = media.copyWith(
            size: Size(frameWidth, frameHeight),
            padding: EdgeInsets.zero,
            viewPadding: EdgeInsets.zero,
            viewInsets: EdgeInsets.zero,
          );
          return DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[Color(0xFFECE4D7), Color(0xFFDDE8E0)],
              ),
            ),
            child: Stack(
              children: <Widget>[
                Positioned(
                  left: -110,
                  top: -130,
                  child: ExcludeSemantics(
                    child: Container(
                      width: 380,
                      height: 380,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.terra.withValues(alpha: 0.07),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -120,
                  bottom: -150,
                  child: ExcludeSemantics(
                    child: Container(
                      width: 420,
                      height: 420,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.forest.withValues(alpha: 0.07),
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Container(
                    width: frameWidth,
                    height: frameHeight,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: AppColors.paper,
                      borderRadius: BorderRadius.circular(34),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.72),
                        width: 1.2,
                      ),
                      boxShadow: const <BoxShadow>[
                        BoxShadow(
                          color: Color(0x33203B32),
                          blurRadius: 52,
                          spreadRadius: 2,
                          offset: Offset(0, 22),
                        ),
                      ],
                    ),
                    child: MediaQuery(data: previewMedia, child: app),
                  ),
                ),
                Positioned(
                  right: 30,
                  bottom: 22,
                  child: ExcludeSemantics(
                    child: Text(
                      '班刻 · 浏览器调试预览',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.inkSoft.withValues(alpha: 0.8),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        home: const HomeShell(),
      ),
    );
  }
}
