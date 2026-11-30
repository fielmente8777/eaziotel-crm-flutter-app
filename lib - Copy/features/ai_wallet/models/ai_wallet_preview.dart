import 'ai_wallet_models.dart';

/// Snapshot of web components/AiCredits/aiCreditsDemo.js, used only on 404.
/// Never use these package IDs for checkout or these credits as live funds.
AiWalletData aiWalletPreview() => AiWalletData.fromJson({
  'inProgress': true,
  'wallet': {
    'availableCredits': 532,
    'totalPurchased': 4000,
    'totalUsed': 0,
    'status': 'active',
  },
  'thresholds': {'low': 1000, 'critical': 250},
  'packages': [
    {'id': 'starter', 'name': 'Starter', 'credits': 1000, 'price': 999},
    {
      'id': 'growth',
      'name': 'Growth',
      'credits': 5000,
      'price': 4499,
      'popular': true,
    },
    {'id': 'business', 'name': 'Business', 'credits': 15000, 'price': 11999},
    {
      'id': 'enterprise',
      'name': 'Enterprise',
      'credits': 50000,
      'price': 34999,
    },
  ],
});
