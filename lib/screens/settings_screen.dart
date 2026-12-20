import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/theme_provider.dart';
import '../services/notification_service.dart';
import '../services/haptic_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _minutesBefore = 15;
  bool _loadingNotif = true;
  bool _hapticsEnabled = AppHaptics.isEnabled;

  @override
  void initState() {
    super.initState();
    _loadNotifPref();
  }

  Future<void> _loadNotifPref() async {
    final value = await NotificationService().getMinutesBefore();
    if (!mounted) return;
    setState(() {
      _minutesBefore = value;
      _loadingNotif = false;
    });
  }

  Future<void> _setMinutes(int minutes) async {
    setState(() => _minutesBefore = minutes);
    await NotificationService().setMinutesBefore(minutes);
  }

  String _labelFor(int minutes) {
    if (minutes < 0) return 'Desactivadas';
    if (minutes == 0) return 'Al momento';
    return '$minutes min antes';
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Configuración',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
          const Text('Apariencia', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode), label: Text('Claro')),
              ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode), label: Text('Oscuro')),
              ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.phone_android), label: Text('Sistema')),
            ],
            selected: {themeProvider.themeMode},
            onSelectionChanged: (s) => themeProvider.setThemeMode(s.first),
          ),
          const SizedBox(height: 28),
          const Text('Color de la app', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          Text(
            'Elige el color del acento o desactívalo.',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.55), fontSize: 12),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Botón 1: Sin color (Monocromático / Desactivado)
              _buildMonochromeButton(context, themeProvider),
              // Paleta de colores seleccionables
              ...ThemeProvider.presetColors.map((color) {
                final isSelected = !themeProvider.isMonochrome &&
                    !themeProvider.isRainbow &&
                    themeProvider.seedColor.toARGB32() == color.toARGB32();
                return GestureDetector(
                  onTap: () => themeProvider.setSeedColor(color),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: isSelected ? Border.all(color: Colors.white, width: 3) : null,
                      boxShadow: isSelected
                          ? [BoxShadow(color: color.withOpacity(0.55), blurRadius: 10, spreadRadius: 1)]
                          : null,
                    ),
                    child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 22) : null,
                  ),
                );
              }),
            ],
          ),
          const SizedBox(height: 28),
          const Text('Notificaciones', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          Text(
            'Avisa antes de que se cumpla el límite de un hábito con hora.',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), fontSize: 12),
          ),
          const SizedBox(height: 12),
          if (_loadingNotif)
            const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
          else
            Column(
              children: kNotificationOffsetOptions.map((minutes) {
                final selected = _minutesBefore == minutes;
                return RadioListTile<int>(
                  value: minutes,
                  groupValue: _minutesBefore,
                  onChanged: (v) => _setMinutes(v!),
                  title: Text(_labelFor(minutes)),
                  secondary: Icon(
                    minutes < 0 ? Icons.notifications_off_outlined : Icons.notifications_active_outlined,
                    color: selected ? Theme.of(context).colorScheme.primary : null,
                  ),
                  contentPadding: EdgeInsets.zero,
                );
              }).toList(),
            ),
          const SizedBox(height: 28),
          const Text('Respuesta Háptica', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          Text(
            'Controla la vibración táctil al interactuar con gráficos, botones y hábitos.',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.55), fontSize: 12),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white.withOpacity(0.04)
                  : Colors.black.withOpacity(0.03),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white.withOpacity(0.08)
                    : Colors.black.withOpacity(0.06),
              ),
            ),
            child: SwitchListTile(
              value: _hapticsEnabled,
              onChanged: (val) async {
                setState(() => _hapticsEnabled = val);
                await AppHaptics.setEnabled(val);
              },
              title: const Text('Vibración táctil', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Text(
                _hapticsEnabled ? 'Activada (pulsos y confirmaciones táctiles)' : 'Desactivada (sin vibración)',
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5)),
              ),
              secondary: Icon(
                _hapticsEnabled ? Icons.vibration_rounded : Icons.smartphone_rounded,
                color: _hapticsEnabled ? Theme.of(context).colorScheme.primary : null,
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }

  Widget _buildMonochromeButton(BuildContext context, ThemeProvider themeProvider) {
    final isSelected = themeProvider.isMonochrome;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Tooltip(
      message: 'Sin color (Monocromático)',
      child: GestureDetector(
        onTap: () => themeProvider.disableColor(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E22) : const Color(0xFFE2E8F0),
            shape: BoxShape.circle,
            border: isSelected
                ? Border.all(color: isDark ? Colors.white : Colors.black, width: 2.5)
                : Border.all(color: Theme.of(context).dividerColor.withOpacity(0.3), width: 1),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: (isDark ? Colors.white : Colors.black).withOpacity(0.25),
                      blurRadius: 8,
                    ),
                  ]
                : null,
          ),
          child: Icon(
            isSelected ? Icons.check : Icons.format_color_reset_outlined,
            size: 20,
            color: isSelected
                ? (isDark ? Colors.white : Colors.black)
                : Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
      ),
    );
  }

}