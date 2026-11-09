import 'package:flutter/material.dart';
import '../screens/connexion_screen.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'account_avatar.dart';

/// Tiroir commun à tous les onglets : compte connecté, mode sombre et
/// déconnexion au même endroit, quel que soit l'onglet ouvert.
/// [extra] ajoute une section propre à l'écran (ex. conversations IA).
class AppDrawer extends StatelessWidget {
  final Widget? extra;

  const AppDrawer({super.key, this.extra});

  Future<void> _seDeconnecter(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Se déconnecter ?"),
        content: const Text("Tu devras saisir à nouveau ton email et ton mot de passe."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Annuler")),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Se déconnecter")),
        ],
      ),
    );
    if (ok != true) return;
    await AuthService.deconnexion();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const ConnexionScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.page, Space.xl, Space.page, Space.lg),
              child: FutureBuilder<String?>(
                future: AuthService.getEmail(),
                builder: (context, snapshot) {
                  final email = snapshot.data;
                  return Row(
                    children: [
                      AccountAvatar(email: email, radius: 24),
                      const SizedBox(width: Space.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Mon compte", style: text.titleMedium),
                            if (email != null)
                              Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const Divider(),
            if (extra != null) Expanded(child: extra!) else const Spacer(),
            const Divider(),
            ValueListenableBuilder<ThemeMode>(
              valueListenable: themeModeNotifier,
              builder: (context, mode, _) {
                final isDark = mode == ThemeMode.dark;
                return SwitchListTile(
                  secondary: Icon(isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined),
                  title: const Text("Mode sombre"),
                  value: isDark,
                  onChanged: (v) => themeModeNotifier.value = v ? ThemeMode.dark : ThemeMode.light,
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text("Se déconnecter"),
              onTap: () => _seDeconnecter(context),
            ),
            const SizedBox(height: Space.sm),
          ],
        ),
      ),
    );
  }
}
