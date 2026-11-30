import 'package:flutter/material.dart';
import 'package:flutter_inset_shadow/flutter_inset_shadow.dart' as inset;
import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:google_fonts/google_fonts.dart';

class CartaoHistoricoAgendamento extends StatelessWidget {
  const CartaoHistoricoAgendamento({
    super.key,
    required this.agendamento,
    required this.pet,
    required this.compacto,
  });

  final Agendamento agendamento;
  final String pet;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final data = agendamento.data;
    final dataFormatada =
        '${data.day.toString().padLeft(2, '0')}/'
        '${data.month.toString().padLeft(2, '0')}/${data.year}';
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: Container(
          width: double.infinity,
          constraints: BoxConstraints(minHeight: compacto ? 170 : 250),
          padding: const EdgeInsets.all(20),
          decoration: inset.BoxDecoration(
            color: VetCores.rosaEscuro50,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              inset.BoxShadow(
                color: Color.fromARGB(55, 0, 0, 0),
                blurRadius: 2,
                offset: Offset(3, 3),
                inset: true,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _linha('Data:', dataFormatada),
              _linha('Horário:', agendamento.horario),
              _linha('Pet:', pet),
              _linha(
                'Serviços:',
                agendamento.servicos.map((s) => s.nome).join(', '),
              ),
              _linha(
                'Endereço:',
                agendamento.endereco.trim().isEmpty
                    ? 'Endereço não informado'
                    : agendamento.endereco,
                ultima: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _linha(String titulo, String valor, {bool ultima = false}) => Padding(
    padding: EdgeInsets.only(bottom: ultima ? 0 : 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            titulo,
            style: GoogleFonts.comfortaa(
              color: VetCores.marrom,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Expanded(
          child: Text(
            valor,
            style: GoogleFonts.comfortaa(
              color: VetCores.marrom,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
  );
}
