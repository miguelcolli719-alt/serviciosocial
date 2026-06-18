import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:serviciosocial/controllers/auth_controller.dart';
import 'package:serviciosocial/controllers/home_controller.dart';
import 'package:serviciosocial/utils/app_textstyles.dart';

class HistorialScreen extends StatefulWidget {
  const HistorialScreen({super.key});

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  String _filtroSensor = 'todos';
  DateTime? _filtroFecha;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final uid = Get.find<AuthController>().user?.uid ?? '';
    final sensores = Get.find<HomeController>().sensores;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          'Historial',
          style: AppTextStyle.withColor(
            AppTextStyle.h3,
            isDark ? Colors.white : Colors.black,
          ),
        ),
        actions: [
          // ── Filtro por fecha ──────────────────────
          IconButton(
            icon: Icon(
              _filtroFecha != null
                  ? Icons.calendar_today
                  : Icons.calendar_today_outlined,
              color: _filtroFecha != null
                  ? Theme.of(context).primaryColor
                  : null,
            ),
            onPressed: () async {
              final fecha = await showDatePicker(
                context: context,
                initialDate: _filtroFecha ?? DateTime.now(),
                firstDate: DateTime(2024),
                lastDate: DateTime.now(),
              );
              setState(() => _filtroFecha = fecha);
            },
          ),
          // ── Limpiar filtros ───────────────────────
          if (_filtroFecha != null || _filtroSensor != 'todos')
            IconButton(
              icon: const Icon(Icons.filter_alt_off_outlined),
              onPressed: () => setState(() {
                _filtroFecha = null;
                _filtroSensor = 'todos';
              }),
            ),
        ],
      ),
      body: StreamBuilder(
        stream: FirebaseDatabase.instance
            .ref('usuarios/$uid/dispositivos')
            .onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data?.snapshot.value;
          if (data == null) {
            return _EmptyState(isDark: isDark);
          }

          final dispositivosMap = Map<String, dynamic>.from(data as Map);

          // ── Recopilar todos los sismos ────────────
          final todosSismos = <Map<String, dynamic>>[];

          dispositivosMap.forEach((deviceId, deviceData) {
            final device = Map<String, dynamic>.from(deviceData as Map);
            final info = device.containsKey('info')
                ? Map<String, dynamic>.from(device['info'] as Map)
                : <String, dynamic>{};
            final nombreSensor = info['nombre'] ?? deviceId;

            if (!device.containsKey('sismos')) return;

            final sismosMap = Map<String, dynamic>.from(
              device['sismos'] as Map,
            );

            sismosMap.forEach((tsKey, sismoData) {
              final sismo = Map<String, dynamic>.from(sismoData as Map);
              todosSismos.add({
                'id': tsKey,
                'deviceId': deviceId,
                'nombre': nombreSensor,
                'magnitud': (sismo['magnitud_g'] ?? 0).toDouble(),
                'timestamp': sismo['timestamp'] ?? 0,
                'fecha': sismo['fecha'] ?? '',
                'confirmado': sismo['confirmado'] ?? false,
                'origen': sismo['origen'] ?? 'directo',
              });
            });
          });

          // ── Ordenar por timestamp descendente ─────
          todosSismos.sort(
            (a, b) => (b['timestamp'] as int).compareTo(a['timestamp'] as int),
          );

          // ── Aplicar filtros ───────────────────────
          final sismosFiltrados = todosSismos.where((s) {
            // Filtro por sensor
            if (_filtroSensor != 'todos' && s['deviceId'] != _filtroSensor) {
              return false;
            }
            // Filtro por fecha
            if (_filtroFecha != null) {
              final ts = s['timestamp'] as int;
              final fecha = DateTime.fromMillisecondsSinceEpoch(ts * 1000);
              if (fecha.year != _filtroFecha!.year ||
                  fecha.month != _filtroFecha!.month ||
                  fecha.day != _filtroFecha!.day) {
                return false;
              }
            }
            return true;
          }).toList();

          if (todosSismos.isEmpty) {
            return _EmptyState(isDark: isDark);
          }

          // ── Estadísticas ──────────────────────────
          final magnitudes = todosSismos
              .map((s) => s['magnitud'] as double)
              .toList();
          final maxMag = magnitudes.reduce((a, b) => a > b ? a : b);

          // Sensor más activo
          final conteoSensores = <String, int>{};
          for (final s in todosSismos) {
            final nombre = s['nombre'] as String;
            conteoSensores[nombre] = (conteoSensores[nombre] ?? 0) + 1;
          }
          final sensorMasActivo = conteoSensores.entries
              .reduce((a, b) => a.value > b.value ? a : b)
              .key;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── Estadísticas ────────────────────────
              _Estadisticas(
                total: todosSismos.length,
                maxMag: maxMag,
                sensorMasActivo: sensorMasActivo,
              ),
              const SizedBox(height: 20),

              // ── Filtro por sensor ───────────────────
              _FiltroSensor(
                sensores: sensores,
                filtroActual: _filtroSensor,
                onChanged: (valor) => setState(() => _filtroSensor = valor),
              ),
              const SizedBox(height: 8),

              // ── Filtro fecha activo ─────────────────
              if (_filtroFecha != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 14,
                        color: Theme.of(context).primaryColor,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Filtrando: ${_filtroFecha!.day.toString().padLeft(2, '0')}/'
                        '${_filtroFecha!.month.toString().padLeft(2, '0')}/'
                        '${_filtroFecha!.year}',
                        style: AppTextStyle.bodySmall.copyWith(
                          color: Theme.of(context).primaryColor,
                          fontSize: 12,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => setState(() => _filtroFecha = null),
                        child: Icon(
                          Icons.close,
                          size: 16,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],

              // ── Lista de sismos ─────────────────────
              if (sismosFiltrados.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      'Sin resultados para los filtros aplicados',
                      style: AppTextStyle.bodySmall.copyWith(
                        color: Colors.grey,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                ...sismosFiltrados.map(
                  (s) => _SismoItem(sismo: s, isDark: isDark),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  ESTADÍSTICAS
// ─────────────────────────────────────────────────────────────
class _Estadisticas extends StatelessWidget {
  final int total;
  final double maxMag;
  final String sensorMasActivo;

  const _Estadisticas({
    required this.total,
    required this.maxMag,
    required this.sensorMasActivo,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatCard(
          label: 'Total',
          valor: '$total',
          icono: Icons.crisis_alert,
          color: const Color(0xFF0066FF),
        ),
        _StatCard(
          label: 'Máxima',
          valor: '${maxMag.toStringAsFixed(2)}g',
          icono: Icons.arrow_upward_rounded,
          color: Colors.red,
        ),
        _StatCard(
          label: 'Más activo',
          valor: sensorMasActivo,
          icono: Icons.sensors,
          color: Colors.orange,
          small: true,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String valor;
  final IconData icono;
  final Color color;
  final bool small;

  const _StatCard({
    required this.label,
    required this.valor,
    required this.icono,
    required this.color,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: isDark ? color.withOpacity(0.12) : color.withOpacity(0.07),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icono, color: color, size: 22),
            const SizedBox(height: 8),
            Text(
              valor,
              style: small
                  ? AppTextStyle.bodySmall.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    )
                  : AppTextStyle.h3.copyWith(color: color),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTextStyle.bodySmall.copyWith(
                color: Colors.grey,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  FILTRO POR SENSOR
// ─────────────────────────────────────────────────────────────
class _FiltroSensor extends StatelessWidget {
  final List<Map<String, dynamic>> sensores;
  final String filtroActual;
  final Function(String) onChanged;

  const _FiltroSensor({
    required this.sensores,
    required this.filtroActual,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          // ── Chip "Todos" ──────────────────────────
          _Chip(
            label: 'Todos',
            activo: filtroActual == 'todos',
            color: primaryColor,
            onTap: () => onChanged('todos'),
          ),
          // ── Chip por sensor ───────────────────────
          ...sensores.map(
            (s) => _Chip(
              label: s['nombre'] ?? s['id'],
              activo: filtroActual == s['id'],
              color: primaryColor,
              onTap: () => onChanged(s['id']),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool activo;
  final Color color;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.activo,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8, bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: activo ? color : color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: AppTextStyle.bodySmall.copyWith(
            color: activo ? Colors.white : color,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  ITEM DE SISMO
// ─────────────────────────────────────────────────────────────
class _SismoItem extends StatelessWidget {
  final Map<String, dynamic> sismo;
  final bool isDark;

  const _SismoItem({required this.sismo, required this.isDark});

  Color _colorMagnitud(double mag) {
    if (mag >= 1.5) return Colors.red;
    if (mag >= 1.3) return Colors.orange;
    return Colors.amber[700]!;
  }

  String _nivelMagnitud(double mag) {
    if (mag >= 1.5) return 'Fuerte';
    if (mag >= 1.3) return 'Moderado';
    return 'Leve';
  }

  String _formatoFecha(dynamic ts) {
    if (ts == null || ts == 0) return 'Sin fecha';
    final t = DateTime.fromMillisecondsSinceEpoch((ts as int) * 1000);
    return '${t.day.toString().padLeft(2, '0')}/'
        '${t.month.toString().padLeft(2, '0')}/'
        '${t.year}  '
        '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}:'
        '${t.second.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final mag = sismo['magnitud'] as double;
    final color = _colorMagnitud(mag);
    final esOffline = sismo['origen'] == 'offline_sync';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.15)
                : Colors.grey.withOpacity(0.07),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // ── Círculo magnitud ──────────────────────
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                mag.toStringAsFixed(1),
                style: AppTextStyle.labelMedium.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),

          // ── Info ──────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      sismo['nombre'] ?? 'Sensor',
                      style: AppTextStyle.bodyMedium.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (esOffline) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'offline',
                          style: AppTextStyle.bodySmall.copyWith(
                            color: Colors.orange,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _formatoFecha(sismo['timestamp']),
                  style: AppTextStyle.bodySmall.copyWith(
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          // ── Magnitud + nivel ──────────────────────
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${mag.toStringAsFixed(3)} g',
                style: AppTextStyle.bodyMedium.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _nivelMagnitud(mag),
                  style: AppTextStyle.bodySmall.copyWith(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  EMPTY STATE
// ─────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final bool isDark;
  const _EmptyState({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.history,
              size: 56,
              color: Colors.blue.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 20),
          Text('Sin historial', style: AppTextStyle.h3),
          const SizedBox(height: 8),
          Text(
            'Los sismos detectados\naparecerán aquí',
            style: AppTextStyle.bodySmall.copyWith(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
