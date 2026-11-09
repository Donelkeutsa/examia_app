import 'package:flutter/material.dart';
import '../main.dart' show RootShell;
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../utils/erreurs.dart';
import '../widgets/app_logo.dart';
import '../widgets/app_states.dart';

/// Connexion et inscription (email + mot de passe). Un compte est
/// nécessaire pour utiliser l'application.
class ConnexionScreen extends StatefulWidget {
  const ConnexionScreen({super.key});

  @override
  State<ConnexionScreen> createState() => _ConnexionScreenState();
}

class _ConnexionScreenState extends State<ConnexionScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _modeInscription = false;
  bool _enCours = false;
  String? _erreur;
  String? _messageSucces;
  bool _motDePasseVisible = false;

  Future<void> _valider() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() => _erreur = "Renseigne ton email et ton mot de passe.");
      return;
    }

    setState(() {
      _enCours = true;
      _erreur = null;
      _messageSucces = null;
    });

    try {
      if (_modeInscription) {
        await AuthService.inscription(email: email, password: password);
        if (!mounted) return;
        setState(() {
          // Le compte n'est utilisable qu'après confirmation de l'email.
          _modeInscription = false;
          _messageSucces =
              "Compte créé ! Ouvre l'email reçu (pense aux spams) et clique sur le lien, "
              "puis reviens te connecter ici.";
        });
      } else {
        await AuthService.connexion(email: email, password: password);
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const RootShell()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) setState(() => _erreur = messageErreurLisible(e));
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  void _basculerMode() {
    setState(() {
      _modeInscription = !_modeInscription;
      _erreur = null;
      _messageSucces = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: AppLogo(height: 56)),
                    const SizedBox(height: Space.lg),
                    Text(
                      _modeInscription ? "Créer ton compte" : "Bon retour !",
                      textAlign: TextAlign.center,
                      style: text.headlineSmall,
                    ),
                    const SizedBox(height: Space.xs),
                    Text(
                      _modeInscription
                          ? "Un email de confirmation te sera envoyé."
                          : "Connecte-toi pour reprendre tes révisions.",
                      textAlign: TextAlign.center,
                      style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: Space.xxl),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: "Email",
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: Space.lg),
                    TextField(
                      controller: _passwordController,
                      obscureText: !_motDePasseVisible,
                      textInputAction: TextInputAction.done,
                      autofillHints: [_modeInscription ? AutofillHints.newPassword : AutofillHints.password],
                      decoration: InputDecoration(
                        labelText: "Mot de passe",
                        helperText: _modeInscription ? "Au moins 6 caractères." : null,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _motDePasseVisible ? "Masquer" : "Afficher",
                          icon: Icon(
                            _motDePasseVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          ),
                          onPressed: () => setState(() => _motDePasseVisible = !_motDePasseVisible),
                        ),
                      ),
                      onSubmitted: (_) => _valider(),
                    ),
                    if (_messageSucces != null) ...[
                      const SizedBox(height: Space.lg),
                      InlineMessage(message: _messageSucces!, kind: MessageKind.success),
                    ],
                    if (_erreur != null) ...[
                      const SizedBox(height: Space.lg),
                      InlineMessage(message: _erreur!, kind: MessageKind.error),
                    ],
                    const SizedBox(height: Space.xl),
                    FilledButton(
                      onPressed: _enCours ? null : _valider,
                      child: _enCours
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: scheme.onPrimary),
                            )
                          : Text(_modeInscription ? "Créer mon compte" : "Se connecter"),
                    ),
                    const SizedBox(height: Space.sm),
                    TextButton(
                      onPressed: _enCours ? null : _basculerMode,
                      child: Text(
                        _modeInscription ? "J'ai déjà un compte — me connecter" : "Pas encore de compte ? S'inscrire",
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}
