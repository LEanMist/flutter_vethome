import 'package:flutter/material.dart';
import 'package:flutter_inset_shadow/flutter_inset_shadow.dart' as inset;
import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:google_fonts/google_fonts.dart';

class ItemAgendamento extends StatelessWidget {
  const ItemAgendamento({
    super.key,
    required this.agendamento,
    required this.compacto,
    required this.onTap,
  });

  final Agendamento agendamento;
  final bool compacto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final data = agendamento.data;
    final dataFormatada =
        '${data.day.toString().padLeft(2, '0')}/'
        '${data.month.toString().padLeft(2, '0')}/${data.year}';
    final servico = agendamento.servicos.isEmpty
        ? 'Serviço não informado'
        : agendamento.servicos.first.nome;
    return Center(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: compacto ? 350 : 450, maxHeight: 65),
          child: Row(
            children: [
              SizedBox(
                width: compacto ? 100 : 150,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      alignment: Alignment.centerLeft,
                      fit: BoxFit.scaleDown,
                      child: Text(dataFormatada, style: GoogleFonts.montserratAlternates(
                        color: VetCores.marrom, fontSize: 14, fontWeight: FontWeight.w600,
                      )),
                    ),
                    Text(agendamento.horario, style: GoogleFonts.montserratAlternates(
                      color: VetCores.marrom, fontSize: 14, fontWeight: FontWeight.w600,
                    )),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 42),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: inset.BoxDecoration(
                    color: VetCores.rosaEscuro,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      inset.BoxShadow(
                        color: VetCores.sombra, blurRadius: 3, offset: Offset(2, 3), inset: true,
                      ),
                    ],
                  ),
                  child: Text(
                    servico,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.montserratAlternates(
                      color: VetCores.branco, fontSize: 16, fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SeparadorAgendamento extends StatelessWidget {
  const SeparadorAgendamento({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 9),
    child: Center(
      child: SizedBox(
        width: 350,
        height: 9,
        child: CustomPaint(
          key: ValueKey('separador-agendamentos'),
          painter: _SeparadorAgendamentoPainter(),
        ),
      ),
    ),
  );
}

class _SeparadorAgendamentoPainter extends CustomPainter {
  const _SeparadorAgendamentoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = VetCores.marrom;
    final centro = size.height / 2;
    canvas.drawCircle(Offset(2, centro), 2, paint);
    canvas.drawCircle(Offset(size.width - 2, centro), 2, paint);
    for (double x = 7; x < size.width - 5; x += 3) {
      canvas.drawCircle(Offset(x, centro), 0.6, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SeparadorAgendamentoPainter oldDelegate) => false;
}
