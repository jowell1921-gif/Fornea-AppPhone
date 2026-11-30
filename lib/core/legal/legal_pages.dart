import 'package:fornea/core/config/app_config.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Textos legales. Están en la web (`/legal/{slug}`) y la app los abre allí, para que siempre
/// coincidan con los publicados. La política de cookies no aplica a la app.
enum LegalPage {
  privacy('privacidad', 'Política de privacidad'),
  purchaseTerms('condiciones-de-compra', 'Condiciones de compra'),
  legalNotice('aviso-legal', 'Aviso legal');

  const LegalPage(this.slug, this.title);

  final String slug;
  final String title;

  Uri get url => Uri.parse('${AppConfig.webBaseUrl}/legal/$slug');
}

/// Abre la página en el navegador. Si no se puede, lo avisa.
Future<void> openLegalPage(BuildContext context, LegalPage page) async {
  final messenger = ScaffoldMessenger.of(context);
  final opened = await launchUrl(
    page.url,
    mode: LaunchMode.externalApplication,
  );
  if (!opened) {
    messenger.showSnackBar(
      SnackBar(content: Text('No se pudo abrir «${page.title}».')),
    );
  }
}

/// Enlace en línea a una página legal, para frases como «Al confirmar aceptas las …».
class LegalLink extends StatelessWidget {
  const LegalLink({required this.page, required this.label, super.key});

  final LegalPage page;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: InkWell(
      onTap: () => openLegalPage(context, page),
      child: Padding(
        // Zona táctil algo mayor que el texto.
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            decoration: TextDecoration.underline,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}
