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
    setState(() { _loading = true; _error = null; });
    try {
      final events = await TostadorService.getEvents(profileId: widget.profileId);
      if (mounted) setState(() { _events = events; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _loading = false; });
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
          event: event,
          profileId: widget.profileId,
        ),
      ),
    );
    if (refresh == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final active   = _events.where((e) => e.isInProgress).toList();
    final planned  = _events.where((e) => e.isPlanned).toList();

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        color: TColors.orange,
        backgroundColor: TColors.surface,
        child: CustomScrollView(
          slivers: [
            // App bar
            SliverAppBar(
              expandedHeight: 120,
              pinned: true,
              backgroundColor: TColors.bg,
              flexibleSpace: FlexibleSpaceBar(
                titlePadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                title: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bienvenido',
                        style: TextStyle(color: TColors.muted, fontSize: 11, letterSpacing: 1)),
                    Text(widget.fullName,
                        style: TextStyle(
                            color: TColors.cream, fontSize: 17, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              actions: [
                IconButton(
                  icon: Icon(Icons.history_rounded, color: TColors.golden),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => HistoryScreen(profileId: widget.profileId),
                    ),
                  ),
                  tooltip: 'Historial',
                ),
                IconButton(
                  icon: Icon(Icons.logout_rounded, color: TColors.muted),
                  onPressed: _logout,
                  tooltip: 'Salir',
                ),
              ],
            ),

            if (_loading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator(color: TColors.orange)),
              )
            else if (_error != null)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.wifi_off_rounded, color: TColors.muted, size: 48),
                      const SizedBox(height: 12),
                      Text(_error!, style: TextStyle(color: TColors.muted),
                          textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: _load,
                        child: Text('Reintentar', style: TextStyle(color: TColors.orange)),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              // Active events
              if (active.isNotEmpty) ...[
                _SectionHeader(label: 'EN CURSO  •  ${active.length}'),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => EventCard(event: active[i], onTap: () => _openEvent(active[i])),
                    childCount: active.length,
                  ),
                ),
              ],

              // Planned events
              if (planned.isNotEmpty) ...[
                _SectionHeader(label: 'PROGRAMADOS  •  ${planned.length}'),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => EventCard(event: planned[i], onTap: () => _openEvent(planned[i])),
                    childCount: planned.length,
                  ),
                ),
              ],

              // Empty
              if (_events.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.coffee_rounded, color: TColors.muted, size: 56),
                        const SizedBox(height: 16),
                        Text('Sin tuestes pendientes',
                            style: TextStyle(color: TColors.muted, fontSize: 16,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text('Desliza hacia abajo para actualizar',
                            style: TextStyle(color: TColors.muted.withOpacity(0.6), fontSize: 13)),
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
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
    sliver: SliverToBoxAdapter(
      child: Text(label,
          style: TextStyle(
              color: TColors.muted, fontSize: 11,
              fontWeight: FontWeight.w700, letterSpacing: 1.5)),
    ),
  );
}
