import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/exceptions.dart';
import '../../core/theme.dart';
import '../repositories/donation_repository.dart';
import '../services/donation_service.dart';

/// Form for one-time and monthly simulated donations.
class MakeDonationScreen extends StatefulWidget {
  /// Creates checkout for the selected NGO and donor.
  const MakeDonationScreen({super.key, required this.ngo, required this.donor});
  /// Receiving organization.
  final Map<String, dynamic> ngo;
  /// Donor profile.
  final Map<String, dynamic> donor;
  @override State<MakeDonationScreen> createState() => _MakeDonationScreenState();
}
class _MakeDonationScreenState extends State<MakeDonationScreen> {
  final amount = TextEditingController(text: '500');
  bool monthly = false, busy = false;
  String method = 'Easypaisa';

  Future<void> _submit() async {
    setState(() => busy = true);
    try {
      final receipt = await context.read<DonationService>().donate(
        ngo: widget.ngo,
        donor: widget.donor,
        amount: double.tryParse(amount.text) ?? 0,
        method: method,
        monthly: monthly,
      );
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (_) => AlertDialog(
        title: const Text('Donation successful'),
        content: Text('${formatPkr(receipt['amount'] as num)} to ${receipt['ngoName']}\nReceipt: ${receipt['receipt']}'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))]));
    } catch (error) {
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
        title: const Text('Payment failed'),
        content: Text(error is AppException ? error.message : 'Something went wrong.'),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close')),
          TextButton(onPressed: () { Navigator.pop(dialogContext); _submit(); }, child: const Text('Try again'))]));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Make a Donation')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      Card(child: ListTile(title: const Text('You are donating to'), subtitle: Text(widget.ngo['name'] ?? ''),
        trailing: const Chip(label: Text('Verified'), avatar: Icon(Icons.verified, color: green)))),
      SegmentedButton<bool>(segments: const [ButtonSegment(value: false, label: Text('One-time')),
        ButtonSegment(value: true, label: Text('Monthly'))], selected: {monthly},
        onSelectionChanged: (value) => setState(() => monthly = value.first)),
      if (monthly) const Padding(padding: EdgeInsets.all(8), child: Text('Next charge is due in 30 days.')),
      Wrap(spacing: 8, children: [500, 1000, 2500, 5000].map((value) => ActionChip(
        label: Text(formatPkr(value).replaceFirst('PKR ', '')),
        onPressed: () => setState(() => amount.text = value.toString()))).toList()),
      TextField(controller: amount, keyboardType: TextInputType.number,
        onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Custom PKR amount')),
      const SizedBox(height: 14), const Text('Payment method', style: TextStyle(fontWeight: FontWeight.bold)),
      RadioGroup<String>(
        groupValue: method,
        onChanged: (value) { if (value != null) setState(() => method = value); },
        child: Column(children: ['Easypaisa', 'JazzCash', 'Debit / Credit Card'].map(
          (value) => Card(child: RadioListTile<String>(value: value, title: Text(value))),
        ).toList()),
      ),
      const Text('ⓘ Demo mode – payment is simulated.', style: TextStyle(color: amber)),
      const SizedBox(height: 12), SizedBox(width: double.infinity, child: FilledButton(
        onPressed: busy ? null : _submit,
        child: Text('♡ Donate ${formatPkr(double.tryParse(amount.text) ?? 0)}'))),
    ]),
  );
}

/// Donor's recurring monthly plans.
class MonthlyPlansScreen extends StatefulWidget {
  /// Creates the plan list.
  const MonthlyPlansScreen({super.key, required this.user});
  /// Donor profile.
  final Map<String, dynamic> user;
  @override State<MonthlyPlansScreen> createState() => _MonthlyPlansScreenState();
}
class _MonthlyPlansScreenState extends State<MonthlyPlansScreen> {
  final repository = FirestoreDonationRepository();
  late Future<List<Map<String, dynamic>>> data = repository.plans(widget.user['uid'].toString());
  void _reload() => setState(() => data = repository.plans(widget.user['uid'].toString()));

  Future<void> _change(Map<String, dynamic> plan, String next) async {
    final label = next == 'paused' ? 'Pause' : next == 'cancelled' ? 'Cancel' : '';
    if (label.isNotEmpty) {
      final confirmed = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
        title: Text('$label plan?'), actions: [TextButton(onPressed: () => Navigator.pop(context, false),
          child: const Text('No')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirm'))]));
      if (confirmed != true) return;
    }
    try { await repository.updatePlan(plan['id'].toString(), {'status': next}); _reload(); }
    catch (error) { if (mounted) showError(context, error); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Monthly Plans')),
    body: LoadState<List<Map<String, dynamic>>>(future: data, retry: _reload, builder: (rows) {
      final active = rows.where((plan) => plan['status'] == 'active').fold<num>(
        0, (sum, plan) => sum + ((plan['amount'] ?? 0) as num));
      return ListView(padding: const EdgeInsets.all(14), children: [
        Card(color: darkTeal, child: ListTile(title: const Text('Active per month',
          style: TextStyle(color: Colors.white)), subtitle: Text(formatPkr(active),
          style: const TextStyle(color: Colors.white, fontSize: 24)))),
        ...rows.map((plan) {
          final status = plan['status'] ?? 'active';
          final color = status == 'active' ? green : status == 'paused' ? amber : red;
          return Card(child: ListTile(title: Text(plan['ngoName'] ?? 'NGO'),
            subtitle: Text('${formatPkr(plan['amount'] ?? 0)} · ${plan['nextDue'] ?? status}'),
            leading: Chip(label: Text(status, style: TextStyle(color: color)),
              backgroundColor: color.withValues(alpha: .12)),
            trailing: status == 'cancelled' ? null : Wrap(children: [
              TextButton(onPressed: () => _change(plan, status == 'active' ? 'paused' : 'active'),
                child: Text(status == 'active' ? 'Pause' : 'Resume')),
              OutlinedButton(onPressed: () => _change(plan, 'cancelled'),
                style: OutlinedButton.styleFrom(foregroundColor: red), child: const Text('× Cancel')),
            ])));
        }),
      ]);
    }));
}
