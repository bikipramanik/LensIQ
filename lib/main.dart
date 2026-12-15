import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'cubit/lens_cubit.dart';
import 'screens/splash_screen.dart';
import 'theme/lensiq_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );
  runApp(const LensIQApp());
}

class LensIQApp extends StatelessWidget {
  const LensIQApp({
    super.key,
    this.cubit,
    this.home,
  });

  final LensCubit? cubit;
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    final child = MaterialApp(
      title: 'LensIQ',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: LensIQColors.bgDeep,
        canvasColor: LensIQColors.bgDeep,
        colorScheme: ColorScheme.fromSeed(
          seedColor: LensIQColors.neonViolet,
          brightness: Brightness.dark,
        ),
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: LensIQColors.neonCyan,
          selectionColor: LensIQColors.neonViolet.withValues(alpha: 0.35),
          selectionHandleColor: LensIQColors.neonCyan,
        ),
        useMaterial3: true,
      ),
      home: home ?? const SplashScreen(),
    );

    if (cubit != null) {
      return BlocProvider<LensCubit>.value(
        value: cubit!,
        child: child,
      );
    }

    return BlocProvider(
      create: (_) => LensCubit(),
      child: child,
    );
  }
}
