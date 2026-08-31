import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/roast_event.dart';
import '../services/tostador_service.dart';
import '../theme/app_theme.dart';
import '../widgets/event_card.dart';
import 'active_roast_screen.dart';
import 'history_screen.dart';
import 'login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  final String profileId;
  final String fullName;
  const HomeScreen({super.key, required this.profileId, required this.fullName});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<RoastEvent> _events = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    debugPrint('[HomeScreen] _load profileId=${widget.profileId}');
    setState(() { _loading = true; _error = null; });
    try {
      final events = await TostadorService.getEvents(profileId: widget.profileId);
      debugPrint('[HomeScreen] loaded ${events.length} events — planned=${events.where((e) => e.isPlanned).length} inProgress=${events.where((e) => e.isInProgress).length}');
      if (mounted) setState(() { _events = events; _loading = false; });
    } catch (e) {
      debugPrint('[HomeScreen] _load ERROR: $e');
      if (mounted) setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  void _openEvent(RoastEvent event) async {
    final refresh = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ActiveRoastScreen(
          event: event, profileId: widget.profileId),
      ),
    );
    if (refresh == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final active  = _events.where((e) => e.isInProgress).toList();
    final planned = _events.where((e) => e.isPlanned).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: RefreshIndicator(
        onRefresh: _load,
        color: TColors.blue,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 110,
              pinned: true,
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              flexibleSpace: FlexibleSpaceBar(
                titlePadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                title: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bienvenido',
                        style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 11,
                            letterSpacing: 0.5)),
                    Text(widget.fullName,
                        style: const TextStyle(
                            color: TColors.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              actions: [
                IconButton(
                  icon: Icon(Icons.history_rounded,
                      color: Colors.grey.shade600),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          HistoryScreen(profileId: widget.profileId),
                    ),
                  ),
                  tooltip: 'Historial',
                ),
                IconButton(
                  icon: Icon(Icons.logout_rounded,
                      color: Colors.grey.shade500),
                  onPressed: _logout,
                  tooltip: 'Salir',
                ),
              ],
            ),

            if (_loading)
              const SliverFillRemaining(
                child: Center(
                    child: CircularProgressIndicator(color: TColors.blue)),
              )
            else if (_error != null)
              SliverFillRemaining(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.wifi_off_rounded,
                            color: Colors.grey.shade400, size: 56),
                        const SizedBox(height: 16),
                        Text(_error!,
                            style: TextStyle(color: Colors.grey.shade600),
                            textAlign: TextAlign.center),
                        const SizedBox(height: 20),
                        OutlinedButton(
                          onPressed: _load,
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else ...[
              if (active.isNotEmpty) ...[
                _SectionHeader(label: 'EN CURSO', count: active.length),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => EventCard(
                        event: active[i],
                        onTap: () => _openEvent(active[i])),
                    childCount: active.length,
                  ),
                ),
              ],

              if (planned.isNotEmpty) ...[
                _SectionHeader(label: 'PROGRAMADOS', count: planned.length),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => EventCard(
                        event: planned[i],
                        onTap: () => _openEvent(planned[i])),
                    childCount: planned.length,
                  ),
                ),
              ],

              if (_events.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.coffee_rounded,
                            color: Colors.grey.shade300, size: 64),
                        const SizedBox(height: 16),
                        Text('Sin tuestes pendientes',
                            style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 16,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text('Desliza hacia abajo para actualizar',
                            style: TextStyle(
                                color: Colors.grey.shade400, fontSize: 13)),
                      ],
                    ),
                  ),
                ),

              const SliverPadding(padding: EdgeInsets.only(bottom: 32)),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final int count;
  const _SectionHeader({required this.label, required this.count});

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
    sliver: SliverToBoxAdapter(
      child: Row(
        children: [
          Text(label,
              style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count',
                style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 11,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    ),
  );
}
