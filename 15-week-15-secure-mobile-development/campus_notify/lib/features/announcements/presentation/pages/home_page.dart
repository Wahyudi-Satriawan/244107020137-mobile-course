import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/telemetry_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../widgets/announcement_tile.dart';
import '../widgets/fcm_token_card.dart';

const bool _enableBetaTools =
    kDebugMode || bool.fromEnvironment('ENABLE_BETA_TOOLS', defaultValue: false);

enum _BetaMenuAction { feedback, nonFatalError, fatalCrash }

class HomePage extends ConsumerWidget {
  final String truncatedToken;

  const HomePage({super.key, required this.truncatedToken});

  Future<void> _handleBetaMenuAction(
    BuildContext context,
    WidgetRef ref,
    _BetaMenuAction action,
  ) async {
    if (!_enableBetaTools) return;

    final telemetry = ref.read(telemetryServiceProvider);
    final messenger = ScaffoldMessenger.of(context);

    switch (action) {
      case _BetaMenuAction.feedback:
        await telemetry.logBetaFeedback(screenName: 'home_page');
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Feedback beta terkirim ke Firebase Analytics.'),
          ),
        );
      case _BetaMenuAction.nonFatalError:
        await telemetry.recordNonFatalCheck();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Error non-fatal uji dikirim ke Crashlytics.'),
          ),
        );
      case _BetaMenuAction.fatalCrash:
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Simulasi Crash Fatal'),
            content: const Text(
              'Aplikasi akan ditutup paksa untuk menguji pelaporan crash di perangkat uji. Lanjutkan?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  telemetry.triggerTestCrash();
                },
                child: const Text('Picu Crash'),
              ),
            ],
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Pengumuman'),
        actions: [
          IconButton(
            icon: const Icon(Icons.smart_toy_outlined),
            tooltip: 'Tanya AI',
            onPressed: () => context.push('/chat'),
          ),
          IconButton(
            icon: const Icon(Icons.note_alt_outlined),
            tooltip: 'Catatan',
            onPressed: () => context.push('/notes'),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authStateProvider.notifier).logout(),
          ),
          if (_enableBetaTools)
            PopupMenuButton<_BetaMenuAction>(
              tooltip: 'Menu Uji Beta',
              onSelected: (action) =>
                  _handleBetaMenuAction(context, ref, action),
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: _BetaMenuAction.feedback,
                  child: Text('Kirim Feedback Beta (Analytics)'),
                ),
                PopupMenuItem(
                  value: _BetaMenuAction.nonFatalError,
                  child: Text('Kirim Error Non-Fatal (Crashlytics)'),
                ),
                PopupMenuItem(
                  value: _BetaMenuAction.fatalCrash,
                  child: Text('Simulasi Crash Fatal (Perangkat Uji)'),
                ),
              ],
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FcmTokenCard(token: truncatedToken),
            const SizedBox(height: 16),
            const Text(
              'Daftar Pengumuman Kampus',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: 10,
                physics: const AlwaysScrollableScrollPhysics(),
                addAutomaticKeepAlives: false,
                itemBuilder: (context, index) {
                  final id = index + 1;
                  // URL gambar thumbnail untuk optimasi CachedNetworkImage
                  final imageUrl = id % 2 == 0
                      ? 'https://images.unsplash.com/photo-1523050854058-8df90110c9f1?w=200&q=80'
                      : 'https://images.unsplash.com/photo-1541339907198-e08756dedf3f?w=200&q=80';
                  return AnnouncementTile(
                    id: id,
                    title: 'Pengumuman Kampus #$id',
                    subtitle: 'Klik untuk membaca detail pengumuman',
                    imageUrl: imageUrl,
                    onTap: () {
                      context.push('/pengumuman/$id');
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/chat'),
        icon: const Icon(Icons.chat_bubble_outline),
        label: const Text('Tanya AI'),
      ),
    );
  }
}
