import 'package:flutter/material.dart';
import '../services/repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_states.dart';
import '../widgets/offline_banner.dart';
import '../widgets/responsive_content.dart';
import '../widgets/ui_kit.dart';
import 'matieres_screen.dart';

/// Après le choix de la classe : liste des séries (A4, C, D, TI).
class SeriesScreen extends StatefulWidget {
  final String classeNom;
  final int classeId;

  const SeriesScreen({super.key, required this.classeNom, required this.classeId});

  @override
  State<SeriesScreen> createState() => _SeriesScreenState();
}

class _SeriesScreenState extends State<SeriesScreen> {
  late Future<CachedResult<List<dynamic>>> _seriesFuture;

  @override
  void initState() {
    super.initState();
    _seriesFuture = Repository.getSeries();
  }

  Future<void> _refresh() async {
    final f = Repository.getSeries();
    setState(() => _seriesFuture = f);
    try {
      await f;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: AppBarTitle("Choisis ta série", subtitle: widget.classeNom)),
      body: FutureBuilder<CachedResult<List<dynamic>>>(
        future: _seriesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState();
          }
          if (snapshot.hasError) {
            return ErrorState(error: snapshot.error.toString(), onRetry: _refresh);
          }
          final result = snapshot.data!;
          final series = result.data;
          if (series.isEmpty) {
            return EmptyState(
              title: "Aucune série",
              message: "Aucune série n'est encore disponible.",
              onRetry: _refresh,
            );
          }
          return Column(
            children: [
              if (result.fromCache) const OfflineBanner(),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: ResponsiveContent(
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(vertical: Space.md),
                      itemCount: series.length,
                      itemBuilder: (context, index) {
                        final serie = series[index];
                        return ListCard(
                          icon: Icons.category_outlined,
                          title: "Série ${serie["code"]}",
                          subtitle: serie["nom"],
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => MatieresScreen(
                                  classeId: widget.classeId,
                                  classeNom: widget.classeNom,
                                  serieId: serie["id"],
                                  serieCode: serie["code"],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
