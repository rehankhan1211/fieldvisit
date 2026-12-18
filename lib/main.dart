import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'features/visits/bloc/visit_bloc.dart';
import 'features/visits/bloc/visit_event.dart';
import 'features/visits/data/fake_sync_service.dart';
import 'features/visits/data/visit_database.dart';
import 'features/visits/data/visit_repository.dart';
import 'features/visits/presentation/today_visits_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  VisitDatabase.initializeForDesktop();

  final database = VisitDatabase();
  final syncService = FakeSyncService();
  final repository = VisitRepository(
    localDataSource: database,
    syncService: syncService,
  );

  runApp(FieldVisitApp(repository: repository));
}

class FieldVisitApp extends StatelessWidget {
  const FieldVisitApp({super.key, required this.repository});

  final VisitRepository repository;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0F766E),
      brightness: Brightness.light,
    );

    return BlocProvider(
      create: (_) =>
          VisitBloc(repository: repository)..add(const LoadTodayVisits()),
      child: MaterialApp(
        title: 'FieldVisit',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: colorScheme,
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF8FAFC),
          appBarTheme: const AppBarTheme(
            centerTitle: false,
            scrolledUnderElevation: 1,
          ),
        ),
        home: const TodayVisitsScreen(),
      ),
    );
  }
}
