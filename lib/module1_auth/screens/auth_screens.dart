import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_config.dart';
import '../../core/theme.dart';
import '../../module2_donation/repositories/donation_repository.dart';
import '../../module2_donation/services/donation_service.dart';
import '../../module2_donation/screens/donation_screens.dart';
import '../../module3_tracking/screens/tracking_screens.dart';
import '../repositories/auth_repository.dart';
import '../repositories/ngo_repository.dart';
import '../services/auth_service.dart';
import '../services/ngo_service.dart';

/// Sign-in page that routes using the Firestore role.
class LoginScreen extends StatefulWidget {
  /// Creates the login screen.
  const LoginScreen({super.key});
  @override State<LoginScreen> createState() => _LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false, hidden = true;

  Future<void> _login() async {
    setState(() => busy = true);
    try {
      final user = await context.read<AuthService>().login(email.text, password.text);
      if (!mounted) return;
      final screen = switch (user['role']) {
        'admin' => AdminDashboard(user: user),
        'ngo' => NgoDashboard(user: user),
        _ => DonorHome(user: user),
      };
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => screen));
    } catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 430),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 64, height: 64,
                decoration: BoxDecoration(color: teal, borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.favorite_border, color: Colors.white, size: 34)),
              const SizedBox(height: 20),
              Text('Welcome back', style: Theme.of(context).textTheme.headlineMedium),
              const Text('Log in to continue. Donor, NGO and Admin all use this screen.', textAlign: TextAlign.center),
              const SizedBox(height: 24),
              TextField(controller: email, keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email')),
              const SizedBox(height: 12),
              TextField(controller: password, obscureText: hidden, decoration: InputDecoration(
                labelText: 'Password', suffixIcon: IconButton(
                  onPressed: () => setState(() => hidden = !hidden),
                  icon: Icon(hidden ? Icons.visibility : Icons.visibility_off)))),
              const SizedBox(height: 18),
              SizedBox(width: double.infinity, child: FilledButton(
                onPressed: busy ? null : _login, child: Text(busy ? 'Please wait…' : 'Login'))),
              TextButton(onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const RegisterScreen())),
                child: const Text("Don't have an account? Register")),
            ])),
        )),
      );
}

/// Donor and pending-NGO registration.
class RegisterScreen extends StatefulWidget {
  /// Creates registration screen.
  const RegisterScreen({super.key});
  @override State<RegisterScreen> createState() => _RegisterScreenState();
}
class _RegisterScreenState extends State<RegisterScreen> {
  final fields = List.generate(8, (_) => TextEditingController());
  bool isNgo = false, busy = false;
  String cause = 'Education';

  Widget _field(int index, String label, {bool secret = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(controller: fields[index], obscureText: secret,
          decoration: InputDecoration(labelText: label)),
      );

  Future<void> _submit() async {
    if (fields[2].text.isEmpty || fields[2].text != fields[3].text) {
      showError(context, Exception('Passwords must match.'));
      return;
    }
    final name = isNgo ? fields[4].text.trim() : fields[0].text.trim();
    if (name.isEmpty) {
      showError(context, Exception('Name is required.'));
      return;
    }
    final profile = <String, dynamic>{
      'name': name, 'email': fields[1].text.trim(), 'role': isNgo ? 'ngo' : 'donor',
      'cause': cause, 'description': fields[5].text.trim(), 'phone': fields[6].text.trim(),
      'city': fields[7].text.trim(), 'status': isNgo ? 'pending' : 'approved',
    };
    setState(() => busy = true);
    try {
      await context.read<AuthService>().register(profile, fields[2].text);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Register')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          SegmentedButton<bool>(segments: const [ButtonSegment(value: false, label: Text('Donor')),
            ButtonSegment(value: true, label: Text('NGO'))], selected: {isNgo},
            onSelectionChanged: (value) => setState(() => isNgo = value.first)),
          const SizedBox(height: 16), _field(0, 'Your name'), _field(1, 'Email'),
          _field(2, 'Password', secret: true), _field(3, 'Confirm password', secret: true),
          if (isNgo) ...[
            const Text('ORGANIZATION DETAILS (NGO ONLY)', style: TextStyle(fontWeight: FontWeight.bold)),
            _field(4, 'Organization name'), const Text('Cause'),
            Wrap(spacing: 6, children: AppConfig.instance.defaultCauses.map((item) => ChoiceChip(
              label: Text(item), selected: cause == item,
              onSelected: (_) => setState(() => cause = item))).toList()),
            _field(5, 'Description'),
            Row(children: [Expanded(child: _field(6, 'Phone')),
              const SizedBox(width: 8), Expanded(child: _field(7, 'City'))]),
          ],
          const SizedBox(height: 12),
          SizedBox(height: 48, child: FilledButton(onPressed: busy ? null : _submit,
            child: const Text('Create account'))),
        ]),
      );
}

/// Approved NGO directory and donor navigation.
class DonorHome extends StatefulWidget {
  /// Creates the donor home.
  const DonorHome({super.key, required this.user});
  /// Signed-in donor profile.
  final Map<String, dynamic> user;
  @override State<DonorHome> createState() => _DonorHomeState();
}
class _DonorHomeState extends State<DonorHome> {
  late final NgoService service = context.read<NgoService>();
  String cause = 'All', search = '';
  late Future<List<Map<String, dynamic>>> rows = service.approved();
  late Future<List<String>> causes = service.causes();

  void _reload() => setState(() => rows = service.approved(
      cause: cause == 'All' ? '' : cause, search: search));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DonationService>().chargeDuePlans(widget.user);
    });
  }

  Future<void> _logout() async {
    await context.read<AuthService>().logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context,
      MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Assalam o Alaikum,'), Text('${widget.user['name'] ?? 'Donor'} 👋',
            style: const TextStyle(fontWeight: FontWeight.bold))]),
          actions: [IconButton(onPressed: _logout, icon: const Icon(Icons.logout))]),
        body: Column(children: [
          Padding(padding: const EdgeInsets.all(14), child: TextField(decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search), hintText: 'Search verified NGOs', filled: true),
            onChanged: (value) { search = value; _reload(); })),
          SizedBox(height: 46, child: FutureBuilder<List<String>>(future: causes,
            builder: (context, snapshot) => ListView(scrollDirection: Axis.horizontal,
              children: ['All', ...(snapshot.data ?? AppConfig.instance.defaultCauses)].map((item) =>
                Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: FilterChip(
                  label: Text(item), selected: cause == item,
                  onSelected: (_) { cause = item; _reload(); }))).toList()))),
          Expanded(child: LoadState<List<Map<String, dynamic>>>(future: rows, retry: _reload,
            builder: (data) => ListView(children: data.map((ngo) => Card(
              margin: const EdgeInsets.fromLTRB(14, 5, 14, 5), child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFE6F5EE),
                  child: Icon(Icons.volunteer_activism, color: teal)),
                title: Row(children: [Expanded(child: Text(ngo['name'] ?? '',
                  style: const TextStyle(fontWeight: FontWeight.bold))),
                  const Icon(Icons.verified, color: green, size: 18)]),
                subtitle: Text('${ngo['city'] ?? ''} · ${ngo['cause'] ?? ''}\n${ngo['description'] ?? ''}',
                  maxLines: 3, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => NgoDetailsScreen(ngo: ngo, donor: widget.user))),
              ))).toList()))),
        ]),
        bottomNavigationBar: BottomNavigationBar(currentIndex: 0, type: BottomNavigationBarType.fixed,
          items: const [BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.calendar_month), label: 'Plans'),
            BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
            BottomNavigationBarItem(icon: Icon(Icons.notifications), label: 'Alerts')],
          onTap: (index) {
            final page = [null, MonthlyPlansScreen(user: widget.user),
              DonationHistoryScreen(user: widget.user),
              NotificationsScreen(uid: widget.user['uid']?.toString() ?? '')][index];
            if (page != null) Navigator.push(context, MaterialPageRoute(builder: (_) => page));
          }),
      );
}

/// Admin approvals, cause management, and donations.
class AdminDashboard extends StatefulWidget {
  /// Creates the admin dashboard.
  const AdminDashboard({super.key, required this.user});
  /// Signed-in administrator profile.
  final Map<String, dynamic> user;
  @override State<AdminDashboard> createState() => _AdminDashboardState();
}
class _AdminDashboardState extends State<AdminDashboard> with SingleTickerProviderStateMixin {
  late final TabController tabs = TabController(length: 3, vsync: this);
  late final NgoService ngos = context.read<NgoService>();
  final donations = FirestoreDonationRepository();
  late Future<List<Map<String, dynamic>>> pending = ngos.pending();
  void _reload() => setState(() => pending = ngos.pending());

  Future<void> _decide(Map<String, dynamic> ngo, bool approve) async {
    if (!approve) {
      final confirmed = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
        title: const Text('Reject NGO?'), actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reject'))]));
      if (confirmed != true) return;
    }
    try { await ngos.decide(ngo['id'].toString(), approve); _reload(); }
    catch (error) { if (mounted) showError(context, error); }
  }

  Future<void> _logout() async {
    await context.read<AuthService>().logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context,
      MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text('Admin panel'), Text('Dashboard', style: TextStyle(fontWeight: FontWeight.bold))]),
          actions: [IconButton(onPressed: _logout, icon: const Icon(Icons.logout))],
          bottom: TabBar(controller: tabs, tabs: const [Tab(text: 'NGO Approvals'),
            Tab(text: 'Manage Causes'), Tab(text: 'All Donations')])),
        body: TabBarView(controller: tabs, children: [
          LoadState<List<Map<String, dynamic>>>(future: pending, retry: _reload,
            builder: (rows) => ListView(children: rows.map((ngo) => Card(child: ListTile(
              title: Text(ngo['name'] ?? ''),
              subtitle: Text('${ngo['cause'] ?? ''} · ${ngo['city'] ?? ''}\n${ngo['description'] ?? ''}'),
              isThreeLine: true, trailing: Wrap(children: [
                OutlinedButton(onPressed: () => _decide(ngo, false),
                  style: OutlinedButton.styleFrom(foregroundColor: red), child: const Text('Reject')),
                FilledButton(onPressed: () => _decide(ngo, true),
                  style: FilledButton.styleFrom(backgroundColor: green), child: const Text('Approve')),
              ])))).toList())),
          _CauseManager(service: ngos), _AllDonations(repository: donations),
        ]),
      );
}

class _CauseManager extends StatefulWidget {
  const _CauseManager({required this.service});
  final NgoService service;
  @override State<_CauseManager> createState() => _CauseManagerState();
}
class _CauseManagerState extends State<_CauseManager> {
  late Future<List<String>> data = widget.service.causes();
  void _reload() => setState(() => data = widget.service.causes());

  Future<void> _add() async {
    final input = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      title: const Text('Add cause'), content: TextField(controller: input,
        decoration: const InputDecoration(labelText: 'Cause')),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Add'))]));
    if (ok != true) return;
    try { await widget.service.addCause(input.text); _reload(); }
    catch (error) { if (mounted) showError(context, error); }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
    Expanded(child: LoadState<List<String>>(future: data, retry: _reload,
      builder: (rows) => Wrap(spacing: 8, children: rows.map((cause) => InputChip(
        backgroundColor: const Color(0xFFE6F5EE), label: Text(cause),
        onDeleted: () async { await widget.service.removeCause(cause); _reload(); })).toList()))),
    Padding(padding: const EdgeInsets.all(12), child: FilledButton.icon(
      onPressed: _add, icon: const Icon(Icons.add), label: const Text('Add cause'))),
  ]);
}

class _AllDonations extends StatefulWidget {
  const _AllDonations({required this.repository});
  final DonationRepository repository;
  @override State<_AllDonations> createState() => _AllDonationsState();
}
class _AllDonationsState extends State<_AllDonations> {
  late Future<List<Map<String, dynamic>>> data = widget.repository.allDonations();
  void _reload() => setState(() => data = widget.repository.allDonations());

  @override
  Widget build(BuildContext context) => LoadState<List<Map<String, dynamic>>>(
    future: data, retry: _reload, builder: (rows) {
      final total = rows.fold<num>(0, (sum, item) => sum + ((item['amount'] ?? 0) as num));
      return ListView(padding: const EdgeInsets.all(12), children: [
        Text('${rows.length} · ${formatPkr(total)}', textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold)),
        ...rows.map((item) => ListTile(title: Text(item['ngoName'] ?? 'NGO'),
          subtitle: Text(item['status'] ?? ''), trailing: Text(formatPkr(item['amount'] ?? 0)))),
      ]);
    });
}
