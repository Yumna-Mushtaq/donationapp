import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/exceptions.dart';
import '../../core/theme.dart';
import '../../module1_auth/repositories/auth_repository.dart';
import '../../module1_auth/repositories/ngo_repository.dart';
import '../../module1_auth/screens/auth_screens.dart';
import '../../module2_donation/repositories/donation_repository.dart';
import '../../module2_donation/services/donation_service.dart';
import '../../module2_donation/screens/donation_screens.dart';
import '../repositories/tracking_repository.dart';
import '../services/notification_service.dart';
import '../services/report_service.dart';

/// Details, utilization reports and donation entry for an approved NGO.
class NgoDetailsScreen extends StatefulWidget {
  /// Creates NGO details.
  const NgoDetailsScreen({super.key, required this.ngo, required this.donor});
  /// Organization record.
  final Map<String, dynamic> ngo;
  /// Donor profile.
  final Map<String, dynamic> donor;
  @override State<NgoDetailsScreen> createState() => _NgoDetailsScreenState();
}
class _NgoDetailsScreenState extends State<NgoDetailsScreen> {
  final repo = FirestoreTrackingRepository();
  late Future<List<Map<String, dynamic>>> reports = repo.reports((widget.ngo['id'] ?? widget.ngo['uid']).toString());
  void _reload() => setState(() => reports = repo.reports((widget.ngo['id'] ?? widget.ngo['uid']).toString()));
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('NGO Details')),
    body: ListView(padding: const EdgeInsets.all(16), children: [Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [const CircleAvatar(child: Icon(Icons.volunteer_activism)),
        const SizedBox(width: 12), Expanded(child: Text(widget.ngo['name'] ?? '', style: Theme.of(context).textTheme.titleLarge))]),
        const Wrap(spacing: 8, children: [Chip(label: Text('Verified'), avatar: Icon(Icons.verified, color: green)),]),
        Chip(label: Text(widget.ngo['cause'] ?? '')), Text(widget.ngo['description'] ?? ''),
        Text('${widget.ngo['city'] ?? ''} · ${widget.ngo['phone'] ?? ''}')]))),
      const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('Utilization reports', style: TextStyle(fontWeight: FontWeight.bold))),
      LoadState<List<Map<String, dynamic>>>(future: reports, retry: _reload, builder: (rows) => Column(children: rows.map((r) => Card(child: ListTile(
        title: Text(r['title'] ?? ''), subtitle: Text('${r['createdAt'] ?? ''}\n${r['description'] ?? ''}'),
        trailing: Chip(label: Text('${formatPkr(r['amount'] ?? 0)} used'), backgroundColor: const Color(0xFFE6F5EE)))).toList())),
      const SizedBox(height: 70)]),
    bottomNavigationBar: Padding(padding: const EdgeInsets.all(12), child: FilledButton(onPressed: () => Navigator.push(context,
      MaterialPageRoute(builder: (_) => MakeDonationScreen(ngo: widget.ngo, donor: widget.donor))), child: const Text('♡ Donate Now'))));
}

/// Donation history filtered by status with a receipt sheet.
class DonationHistoryScreen extends StatefulWidget {
  /// Creates the donation history screen.
  const DonationHistoryScreen({super.key, required this.user});
  /// Donor profile.
  final Map<String, dynamic> user;
  @override State<DonationHistoryScreen> createState() => _DonationHistoryScreenState();
}
class _DonationHistoryScreenState extends State<DonationHistoryScreen> {
  final repository = FirestoreDonationRepository();
  String filter = 'All';
  late Future<List<Map<String, dynamic>>> data = repository.donorDonations(widget.user['uid'].toString());
  void _reload() => setState(() => data = repository.donorDonations(widget.user['uid'].toString()));
  void _receipt(Map<String, dynamic> item) => showModalBottomSheet<void>(context: context, builder: (_) => Padding(
    padding: const EdgeInsets.all(22), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
      children: [Text('Receipt ${item['receipt'] ?? item['id'] ?? ''}', style: Theme.of(context).textTheme.titleLarge),
        for (final key in ['ngoName', 'donorName', 'createdAt', 'type', 'paymentMethod', 'status'])
          Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('${key == 'createdAt' ? 'Date' : key}: ${item[key] ?? ''}')),
        _StatusBar(status: item['status'] ?? 'received')])));
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('My Donations')),
    body: Column(children: [Wrap(spacing: 4, children: ['All', 'Received', 'Allocated', 'Utilized'].map((s) => FilterChip(
      label: Text(s), selected: filter == s, onSelected: (_) => setState(() => filter = s))).toList()),
      Expanded(child: LoadState<List<Map<String, dynamic>>>(future: data, retry: _reload, builder: (all) {
        final rows = filter == 'All' ? all : all.where((d) => d['status'] == filter.toLowerCase()).toList();
        if (rows.isEmpty) return const Center(child: Text('No donations match this filter.'));
        return ListView(children: rows.map((d) => Card(child: ListTile(onTap: () => _receipt(d),
          title: Text(d['ngoName'] ?? ''), subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${d['createdAt'] ?? ''} · ${d['type'] ?? ''}'), _StatusBar(status: d['status'] ?? 'received'),
            Text('Tap for receipt · ${d['status'] ?? ''}')]), trailing: Text(formatPkr(d['amount'] ?? 0),
            style: const TextStyle(color: teal, fontWeight: FontWeight.bold)))).toList());
      }))]));
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) {
    final count = {'received': 1, 'allocated': 2, 'utilized': 3}[status] ?? 1;
    final color = count == 1 ? blue : count == 2 ? amber : green;
    return Row(children: List.generate(3, (i) => Expanded(child: Container(height: 5,
      margin: const EdgeInsets.all(2), color: i < count ? color : Colors.black12))));
  }
}

/// NGO dashboard with approval state, donations, profile and reports.
class NgoDashboard extends StatefulWidget {
  /// Creates the NGO dashboard.
  const NgoDashboard({super.key, required this.user});
  /// Signed-in NGO profile.
  final Map<String, dynamic> user;
  @override State<NgoDashboard> createState() => _NgoDashboardState();
}
class _NgoDashboardState extends State<NgoDashboard> with SingleTickerProviderStateMixin {
  late final TabController tabs = TabController(length: 3, vsync: this);
  final donationRepo = FirestoreDonationRepository();
  final tracking = FirestoreTrackingRepository();
  late Future<List<Map<String, dynamic>>> donations = _loadDonations();
  Future<List<Map<String, dynamic>>> _loadDonations() async =>
      (await FirebaseFirestore.instance.collection('donations').where('ngoId', isEqualTo: widget.user['uid']).get())
        .docs.map((d) => {...d.data(), 'id': d.id}).toList();
  void _reload() => setState(() => donations = _loadDonations());
  String get status => (widget.user['status'] ?? 'pending').toString();
  Color get _statusColor => status == 'approved' ? green : status == 'rejected' ? red : amber;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text('NGO dashboard · ${widget.user['name'] ?? ''}'),
    actions: [IconButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) =>
      NotificationsScreen(uid: widget.user['uid'] ?? ''))), icon: const Icon(Icons.notifications)),
      IconButton(onPressed: () async { await context.read<AuthService>().logout(); if (context.mounted) {
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
      } }, icon: const Icon(Icons.logout))],
    bottom: TabBar(controller: tabs, tabs: const [Tab(text: 'Profile'), Tab(text: 'Donations'), Tab(text: 'Reports')])),
    body: Column(children: [Container(width: double.infinity, padding: const EdgeInsets.all(12),
      color: _statusColor.withOpacity(.12), child: Text(status.toUpperCase(), style: TextStyle(color: _statusColor))),
      Expanded(child: TabBarView(controller: tabs, children: [_profile(), _donations(), _reports()]))]));
  Widget _profile() => ListView(padding: const EdgeInsets.all(16), children: [
    Text(widget.user['name'] ?? '', style: Theme.of(context).textTheme.titleLarge),
    Text('${widget.user['cause'] ?? ''} · ${widget.user['city'] ?? ''}'),
    Text(widget.user['description'] ?? ''), Text(widget.user['phone'] ?? ''),
    FilledButton(onPressed: _edit, child: const Text('Edit profile'))]);
  Widget _donations() => status != 'approved' ? const Center(child: Text('Donations available after approval.')) :
    LoadState<List<Map<String, dynamic>>>(future: donations, retry: _reload, builder: (rows) => ListView(padding: const EdgeInsets.all(12),
      children: [Card(color: darkTeal, child: ListTile(title: const Text('Total received', style: TextStyle(color: Colors.white)),
        subtitle: Text(formatPkr(rows.fold<num>(0, (s, d) => s + ((d['amount'] ?? 0) as num))),
          style: const TextStyle(color: Colors.white, fontSize: 22)))),
        ...rows.map((d) => Card(child: ListTile(title: Text(d['donorName'] ?? 'Donor'),
          subtitle: Text('${formatPkr(d['amount'] ?? 0)} · ${d['status']}'), trailing: TextButton(
            onPressed: d['status'] == 'utilized' ? null : () async { try {
              await context.read<DonationService>().advance(d); _reload();
            } catch (error) { if (mounted) showError(context, error); } },
            child: Text(d['status'] == 'received' ? 'Mark Allocated' : 'Mark Utilized')))))]));
  Widget _reports() => status != 'approved' ? const Center(child: Text('Reports available after approval.')) :
    Column(children: [Expanded(child: _ReportList(ngoId: widget.user['uid'].toString())),
      FilledButton(onPressed: _postReport, child: const Text('+ Post utilization report'))]);
  Future<void> _edit() async {
    final name = TextEditingController(text: widget.user['name']);
    final cause = TextEditingController(text: widget.user['cause']);
    final description = TextEditingController(text: widget.user['description']);
    final phone = TextEditingController(text: widget.user['phone']);
    await showDialog<void>(context: context, builder: (_) => AlertDialog(title: const Text('Edit profile'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final pair in {'Name': name, 'Cause': cause, 'Description': description, 'Phone': phone}.entries)
          TextField(controller: pair.value, decoration: InputDecoration(labelText: pair.key))])),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: () async { if (name.text.trim().isEmpty || cause.text.trim().isEmpty) {
          showError(context, const AppException('Name and cause are required.')); return;
        }
        try { await context.read<NgoService>().repository.updateProfile(widget.user['uid'], {
          'name': name.text.trim(), 'cause': cause.text.trim(), 'description': description.text.trim(), 'phone': phone.text.trim()});
          widget.user.addAll({'name': name.text.trim(), 'cause': cause.text.trim(),
            'description': description.text.trim(), 'phone': phone.text.trim()});
          if (mounted) { Navigator.pop(context); setState(() {}); }
        } catch (error) { if (mounted) showError(context, error); }
        }, child: const Text('Save'))]));
  }
  Future<void> _postReport() async {
    final title = TextEditingController(), description = TextEditingController(), amount = TextEditingController();
    await showDialog<void>(context: context, builder: (_) => AlertDialog(title: const Text('Post utilization report'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')),
        TextField(controller: description, decoration: const InputDecoration(labelText: 'Description')),
        TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount used'))]),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: () async { try {
          await context.read<ReportService>().post(widget.user['uid'].toString(), title: title.text,
            description: description.text, amount: double.tryParse(amount.text) ?? 0);
          if (mounted) { Navigator.pop(context); setState(() {}); }
        } catch (error) { if (mounted) showError(context, error); }
        }, child: const Text('Post'))]));
  }
}

class _ReportList extends StatefulWidget {
  const _ReportList({required this.ngoId});
  final String ngoId;
  @override State<_ReportList> createState() => _ReportListState();
}
class _ReportListState extends State<_ReportList> {
  final repository = FirestoreTrackingRepository();
  late Future<List<Map<String, dynamic>>> data = repository.reports(widget.ngoId);
  void _reload() => setState(() => data = repository.reports(widget.ngoId));
  @override
  Widget build(BuildContext context) => LoadState<List<Map<String, dynamic>>>(future: data, retry: _reload,
    builder: (rows) => ListView(children: rows.map((r) => ListTile(title: Text(r['title'] ?? ''),
      subtitle: Text('${r['createdAt'] ?? ''} · ${r['description'] ?? ''}'), trailing: Text(formatPkr(r['amount'] ?? 0),
        style: const TextStyle(color: green)))).toList()));
}

/// Notifications for the currently authenticated user.
class NotificationsScreen extends StatefulWidget {
  /// Creates the notification inbox.
  const NotificationsScreen({super.key, this.uid});
  /// Optional account ID; otherwise the current Firebase user is used.
  final String? uid;
  @override State<NotificationsScreen> createState() => _NotificationsScreenState();
}
class _NotificationsScreenState extends State<NotificationsScreen> {
  String get uid => widget.uid ?? FirebaseAuth.instance.currentUser?.uid ?? '';
  late Future<List<Map<String, dynamic>>> data;
  @override
  void initState() { super.initState(); data = context.read<NotificationService>().load(uid); }
  void _reload() => setState(() => data = context.read<NotificationService>().load(uid));
  @override
  Widget build(BuildContext context) {
    final service = context.watch<NotificationService>();
    return Scaffold(appBar: AppBar(title: const Text('Notifications'), actions: [TextButton(
      onPressed: () async { try { await service.markAllRead(uid); _reload(); }
        catch (error) { if (mounted) showError(context, error); } }, child: const Text('Mark all read'))]),
      body: LoadState<List<Map<String, dynamic>>>(future: data, retry: _reload, builder: (rows) => ListView(
        children: rows.map((n) => Card(color: n['read'] == true ? Colors.white : const Color(0xFFE6F5EE),
          child: ListTile(leading: Icon(n['read'] == true ? Icons.notifications_none : Icons.notifications, color: teal),
            title: Row(children: [Expanded(child: Text(n['title'] ?? 'Notification')),
              if (n['read'] != true) const Icon(Icons.circle, size: 10, color: teal)]),
            subtitle: Text('${n['message'] ?? ''}\n${_time(n['createdAt'])}', maxLines: 3))))).toList())));
  }
  String _time(dynamic raw) {
    final date = DateTime.tryParse(raw?.toString() ?? '');
    if (date == null) return '';
    final age = DateTime.now().difference(date);
    if (age.inDays > 0) return '${age.inDays}d ago';
    if (age.inHours > 0) return '${age.inHours}h ago';
    if (age.inMinutes > 0) return '${age.inMinutes}m ago';
    return 'Just now';
  }
}
