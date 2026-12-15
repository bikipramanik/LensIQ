import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'cubit/lens_cubit.dart';
import 'screens/lens_home_screen.dart';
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
  const LensIQApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LensCubit(),
      child: MaterialApp(
        title: 'LensIQ',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        darkTheme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: LensIQColors.bgDeep,
          colorScheme: ColorScheme.fromSeed(
            seedColor: LensIQColors.neonViolet,
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        home: const LensHomeScreen(),
      ),
    );
  }
}
