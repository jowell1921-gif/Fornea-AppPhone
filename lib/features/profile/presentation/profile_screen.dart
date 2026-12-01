import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/legal/legal_pages.dart';
import 'package:fornea/core/navigation/app_routes.dart';
import 'package:fornea/core/network/error_messages.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/core/widgets/section_heading.dart';
import 'package:fornea/features/auth/data/auth_repository.dart';
import 'package:fornea/features/auth/presentation/widgets/auth_form_parts.dart';
import 'package:fornea/features/orders/presentation/widgets/order_tile.dart';
import 'package:fornea/features/profile/domain/profile.dart';
import 'package:fornea/features/profile/presentation/account_providers.dart';
import 'package:fornea/features/profile/presentation/me_controller.dart';
import 'package:fornea/features/profile/presentation/widgets/account_header.dart';
import 'package:fornea/features/profile/presentation/widgets/points_card.dart';
import 'package:fornea/features/profile/presentation/widgets/profile_form.dart';
import 'package:fornea/features/profile/presentation/widgets/rewards_cards.dart';
import 'package:fornea/features/profile/presentation/widgets/sign_in_required.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// «Tu cuenta»: datos del cliente, puntos de FORNEA CLUB y últimos pedidos (con sesión), más
/// el acceso al club y a la información legal (siempre).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasAccount = ref.watch(hasAccountProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Tu cuenta')),
      // Deslizar hacia abajo vuelve a pedir el perfil, los puntos y los pedidos.
      body: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            if (hasAccount)
              const _AccountSections()
            else
              const SizedBox(
                height: 360,
                child: SignInRequired(
                  icon: Icons.person_outline,
                  message: 'Consulta tus puntos de FORNEA CLUB y tus pedidos.',
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            const _MoreSection(),
          ],
        ),
      ),
    );
  }

  Future<void> _refresh(WidgetRef ref) async {
    if (!ref.read(hasAccountProvider)) return;
    ref
      ..invalidate(meProvider)
      ..invalidate(loyaltyAccountProvider)
      ..invalidate(recentTransactionsProvider)
      ..invalidate(availableRedemptionsProvider)
      ..invalidate(myOrdersProvider);
    // Se espera a que lleguen para que el indicador no desaparezca antes de tiempo. Los
    // errores ya los muestra cada sección.
    await Future.wait([
      ref.read(meProvider.future),
      ref.read(loyaltyAccountProvider.future),
      ref.read(myOrdersProvider.future),
    ]).catchError((Object _) => <Object?>[]);
  }
}

/// Lo que exige sesión, según el perfil del backend (`GET /me`):
/// - incompleto (sin nombre de usuario o teléfono): «Completa tus datos», como la web;
/// - completo: cabecera, «Mis datos», puntos y últimos pedidos.
class _AccountSections extends ConsumerWidget {
  const _AccountSections();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);

    final Widget content = switch (me) {
      AsyncError(:final error) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormMessage(profileLoadErrorMessage(error), isError: true),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: () => ref.invalidate(meProvider),
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      ),
      AsyncData(value: final profile?) when !profile.profileComplete =>
        _CompleteProfile(profile: profile),
      AsyncData(value: final profile?) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AccountHeader(profile: profile),
          const SizedBox(height: AppSpacing.md),
          _MyDataCard(profile: profile),
          const SizedBox(height: AppSpacing.md),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.location_on_outlined),
              title: const Text('Mis direcciones'),
              subtitle: const Text('Para pedir a domicilio'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.addresses),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const _Activity(),
        ],
      ),
      _ => const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Cargando tu perfil',
          ),
        ),
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        content,
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: AppSpacing.sm,
          children: [
            // Google Play y App Store exigen poder eliminar la cuenta desde la app.
            TextButton.icon(
              onPressed: () => context.push(AppRoutes.deleteAccount),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Eliminar mi cuenta'),
            ),
            TextButton.icon(
              onPressed: () => _signOut(context, ref),
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(authRepositoryProvider)?.signOut();
    messenger.showSnackBar(
      const SnackBar(content: Text('Has cerrado la sesión.')),
    );
  }
}

/// «Completa tus datos»: el backend no deja pedir sin nombre de usuario y teléfono.
class _CompleteProfile extends StatelessWidget {
  const _CompleteProfile({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FormMessage(
          title: 'Completa tus datos',
          'Para poder hacer pedidos necesitamos un nombre de usuario y un teléfono de '
          'contacto.',
        ),
        const SizedBox(height: AppSpacing.lg),
        ProfileForm(
          profile: profile,
          onSaved: () => ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('¡Datos guardados!'))),
        ),
      ],
    );
  }
}

/// «Mis datos», como en la web, con acceso a editarlos.
class _MyDataCard extends StatelessWidget {
  const _MyDataCard({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = [
      ('Nombre completo', profile.fullName),
      ('Nombre de usuario', profile.username ?? '—'),
      ('Correo electrónico', profile.email),
      ('Teléfono', profile.phone ?? '—'),
      (
        'Ofertas y novedades por correo',
        profile.marketingConsent ? 'Activadas' : 'Desactivadas',
      ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mis datos', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(value, style: theme.textTheme.bodyLarge),
                  ],
                ),
              ),
            OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.editProfile),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Editar mis datos'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Puntos de FORNEA CLUB y últimos pedidos del cliente, desde la API.
class _Activity extends ConsumerWidget {
  const _Activity();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(loyaltyAccountProvider);
    final transactions = ref.watch(recentTransactionsProvider);
    final orders = ref.watch(myOrdersProvider);

    final error = account.error ?? orders.error;
    if (error != null) {
      return Column(
        children: [
          Text(loadErrorMessage(error)),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: () => ref
              ..invalidate(loyaltyAccountProvider)
              ..invalidate(recentTransactionsProvider)
              ..invalidate(myOrdersProvider),
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      );
    }

    return switch ((account.value, orders.value)) {
      (final account?, final orders?) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PointsCard(
            account: account,
            transactions: transactions.value ?? const [],
            onOpenClub: () => context.push(AppRoutes.club),
            onOpenHistory: () => context.push(AppRoutes.pointsHistory),
          ),
          const SizedBox(height: AppSpacing.md),
          RedeemRewardsCard(balance: account.balance),
          const SizedBox(height: AppSpacing.md),
          const MyRewardsCard(),
          const SizedBox(height: AppSpacing.lg),
          SectionHeading(
            title: 'Mis pedidos',
            action: TextButton(
              onPressed: () => context.go(AppRoutes.orders),
              child: const Text('Ver todos'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (orders.orders.isEmpty)
            const Text(
              'Todavía no has hecho ningún pedido. Cuando hagas el primero, aquí verás '
              'su estado.',
            )
          else
            // Los tres más recientes; el historial completo está en la pestaña Pedidos.
            for (final order in orders.orders.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: OrderTile(order: order),
              ),
        ],
      ),
      _ => const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(
          child: CircularProgressIndicator(semanticsLabel: 'Cargando'),
        ),
      ),
    };
  }
}

/// Accesos que no dependen de la sesión.
class _MoreSection extends StatelessWidget {
  const _MoreSection();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.card_giftcard),
            title: const Text('FORNEA CLUB'),
            subtitle: const Text('Cómo funciona y recompensas'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(AppRoutes.club),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: const Text('El local'),
            subtitle: const Text('Horario, reparto y contacto'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(AppRoutes.store),
          ),
          const Divider(height: 1),
          for (final page in LegalPage.values) ...[
            ListTile(
              leading: const Icon(Icons.gavel_outlined),
              title: Text(page.title),
              trailing: const Icon(Icons.open_in_new),
              onTap: () => openLegalPage(context, page),
            ),
            const Divider(height: 1),
          ],
          // Las licencias OFL de las tipografías deben quedar accesibles desde la app.
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Licencias de código abierto'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showLicensePage(context: context),
          ),
          if (kDebugMode) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.widgets_outlined),
              title: const Text('Componentes (desarrollo)'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.devComponents),
            ),
          ],
        ],
      ),
    );
  }
}
