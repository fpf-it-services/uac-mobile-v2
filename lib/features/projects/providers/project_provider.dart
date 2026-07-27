import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/projects/data/project_service.dart';
import 'package:uac_app/features/projects/models/project.dart';
import 'package:uac_app/shared/models/pagination.dart';
import 'package:uac_app/shared/providers/user_scope_provider.dart';

final projectServiceProvider = Provider<ProjectService>(
  (ref) => ProjectService(ref.watch(httpClientProvider)),
);

class ProjectFilter {
  const ProjectFilter({this.status, this.search, this.page = 1});

  final String? status;
  final String? search;
  final int page;

  ProjectFilter copyWith({
    String? status,
    String? search,
    int? page,
    bool clearStatus = false,
    bool clearSearch = false,
  }) =>
      ProjectFilter(
        status: clearStatus ? null : status ?? this.status,
        search: clearSearch ? null : search ?? this.search,
        page: page ?? this.page,
      );
}

final projectFilterProvider =
    NotifierProvider<ProjectFilterNotifier, ProjectFilter>(
  ProjectFilterNotifier.new,
);

class ProjectFilterNotifier extends Notifier<ProjectFilter> {
  @override
  ProjectFilter build() => const ProjectFilter();

  void setStatus(String? status) =>
      state = state.copyWith(status: status, clearStatus: status == null, page: 1);

  void setSearch(String? search) =>
      state = state.copyWith(search: search, clearSearch: search == null, page: 1);

  void reset() => state = const ProjectFilter();
}

final projectsProvider =
    AsyncNotifierProvider<ProjectsNotifier, PaginatedResponse<Project>>(
  ProjectsNotifier.new,
);

class ProjectsNotifier extends AsyncNotifier<PaginatedResponse<Project>> {
  @override
  Future<PaginatedResponse<Project>> build() {
    final filter = ref.watch(projectFilterProvider);
    
    // TODO: Le filtrage par scope nécessite que le backend API supporte
    // le paramètre 'cooperation_scope' ou que le modèle Project inclue
    // le scope du partenariat parent.
    // 
    // Pour l'instant, les projets ne sont PAS filtrés par scope.
    // Les chargés de coopération verront TOUS les projets.
    //
    // Solution backend recommandée :
    // - Ajouter un paramètre ?cooperation_scope=national|international à l'API /api/v1/projects/
    // - L'API filtre les projets dont le partnership.cooperation_scope correspond
    
    final userScope = ref.watch(userCooperationScopeProvider);
    
    return ref.read(projectServiceProvider).getProjects(
          page: filter.page,
          status: filter.status,
          search: filter.search,
          // cooperationScope: userScope, // À activer quand l'API le supporte
        );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      final filter = ref.read(projectFilterProvider);
      final userScope = ref.read(userCooperationScopeProvider);
      
      return ref.read(projectServiceProvider).getProjects(
            page: filter.page,
            status: filter.status,
            search: filter.search,
            // cooperationScope: userScope, // À activer quand l'API le supporte
          );
    });
  }
}

final projectDetailProvider =
    FutureProvider.family<Project, String>((ref, slug) {
  return ref.read(projectServiceProvider).getProject(slug);
});
