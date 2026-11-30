"""Exercise the migration against a temporary PostgreSQL, not a Supabase project."""

import json
import tempfile
from pathlib import Path

import psycopg
from embedded_postgres import get_server


ROOT = Path(__file__).resolve().parents[1]
IDS = [f"00000000-0000-0000-0000-{i:012}" for i in range(1, 5)]


def main():
    with tempfile.TemporaryDirectory(prefix="vethome-schema-test-") as temp:
        with get_server(Path(temp) / "database", cleanup_mode="delete") as server:
            with psycopg.connect(server.get_uri("postgres"), autocommit=True) as db:
                db.execute("""
                  create role anon;
                  create role authenticated;
                  create schema auth;
                  create table auth.users (
                    id uuid primary key,
                    email text,
                    email_confirmed_at timestamptz
                  );
                  create function auth.uid() returns uuid language sql stable
                    as $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
                  grant usage on schema auth to authenticated;
                  grant execute on function auth.uid() to authenticated;
                  create schema storage;
                  create table storage.buckets (
                    id text primary key, name text, public boolean,
                    file_size_limit bigint, allowed_mime_types text[]
                  );
                  create table storage.objects (
                    bucket_id text, name text, primary key (bucket_id, name)
                  );
                  create function storage.foldername(name text) returns text[]
                  language sql immutable as $$
                    select (string_to_array(name, '/'))[1:array_length(string_to_array(name, '/'), 1)-1]
                  $$;
                  alter table storage.objects enable row level security;
                  grant usage on schema storage to authenticated;
                  grant select, insert, delete on storage.objects to authenticated;
                  grant execute on function storage.foldername(text) to authenticated;
                """)
                migration = ROOT / "supabase" / "migrations" / "20261130000000_estrutura_inicial.sql"
                db.execute(migration.read_text(encoding="utf-8"))
                migration_leitura = ROOT / "supabase" / "migrations" / "20261130010000_leitura_mensagens.sql"
                db.execute(migration_leitura.read_text(encoding="utf-8"))
                migration_versoes = ROOT / "supabase" / "migrations" / "20261130020000_versoes_perfis.sql"
                db.execute(migration_versoes.read_text(encoding="utf-8"))
                migration_fotos = ROOT / "supabase" / "migrations" / "20261130030000_fotos_privadas.sql"
                db.execute(migration_fotos.read_text(encoding="utf-8"))
                for i, uid in enumerate(IDS):
                    db.execute(
                        "insert into auth.users values (%s, %s, case when %s then null else now() end)",
                        (uid, f"account{i}@example.test", i == 3),
                    )
                for i in range(2):
                    db.execute("""
                      insert into public.usuarios
                        (id, nome, data_nascimento, genero, cpf, telefone, cep, endereco, numero, cidade)
                      values (%s, %s, '1990-01-01', 'outro', %s, '11999999999', '01001000', 'Rua', '1', 'Cidade')
                    """, (IDS[i], f"Pessoa {i}", f"{i + 1:011}"))
                db.execute(
                    "insert into public.veterinarias (id, nome) values (%s, 'Veterinária')",
                    (IDS[2],),
                )

                def as_user(uid):
                    db.execute("reset role")
                    db.execute("set role authenticated")
                    db.execute("select set_config('request.jwt.claim.sub', %s, false)", (uid,))

                def denied(statement, params=(), expected="42501"):
                    try:
                        db.execute(statement, params)
                    except psycopg.Error as error:
                        assert error.sqlstate == expected, error
                        return
                    raise AssertionError("Operation unexpectedly permitted")

                as_user(IDS[0])
                assert db.execute("select count(*) from public.usuarios").fetchone()[0] == 1
                assert db.execute(
                    "update public.usuarios set nome = 'Pessoa atualizada' where id = %s and versao = 1 returning versao",
                    (IDS[0],),
                ).fetchone()[0] == 2
                assert db.execute(
                    "update public.usuarios set nome = 'Mudança antiga' where id = %s and versao = 1 returning versao",
                    (IDS[0],),
                ).fetchone() is None
                denied("insert into public.veterinarias (id, nome) values (%s, 'Intrusa')", (IDS[0],))
                denied("select * from public.listar_conversas_veterinaria()")
                pet_id = db.execute("""
                  insert into public.pets (usuario_id, tipo, nome, genero, peso, data_nascimento, raca)
                  values (%s, 'gato', 'Lua', 'femea', 4.5, '2020-01-01', 'Mista') returning id
                """, (IDS[0],)).fetchone()[0]
                foto_pet = f"{IDS[0]}/pets/{pet_id}/imagem.jpg"
                foto_perfil = f"{IDS[0]}/perfil/imagem.jpg"
                db.execute("insert into storage.objects values ('vethome-fotos', %s)", (foto_pet,))
                db.execute("insert into storage.objects values ('vethome-fotos', %s)", (foto_perfil,))
                service = json.dumps([{"id": "vacina", "nome": "Vacina", "categoria": "vacinas"}])
                schedule_id = db.execute("""
                  select (public.criar_agendamento(
                    %s, (timezone('America/Sao_Paulo', now()) + interval '3 days')::date,
                    '12:00'::time, %s::jsonb, 'particular', '', '')).id
                """, (pet_id, service)).fetchone()[0]
                denied("select public.arquivar_pet(%s)", (pet_id,), "P0001")
                denied("update public.agendamentos set status = 'cancelado' where id = %s", (schedule_id,))
                primeira_mensagem = db.execute(
                    "insert into public.mensagens (usuario_id, autor_id, texto) values (%s, %s, 'Olá') returning id",
                    (IDS[0], IDS[0]),
                ).fetchone()[0]
                as_user(IDS[1])
                assert db.execute("select count(*) from storage.objects").fetchone()[0] == 0
                denied("insert into storage.objects values ('vethome-fotos', %s)", (foto_perfil,))
                assert db.execute("select count(*) from public.mensagens").fetchone()[0] == 0
                assert db.execute("select count(*) from public.agendamentos_com_status").fetchone()[0] == 0
                assert db.execute("""
                  select count(*) from public.horarios_ocupados(
                    (timezone('America/Sao_Paulo', now()) + interval '3 days')::date)
                """).fetchone()[0] == 1
                denied("insert into public.mensagens (usuario_id, autor_id, texto) values (%s, %s, 'Invadir')", (IDS[0], IDS[1]))
                denied("select public.cancelar_agendamento(%s)", (schedule_id,), "P0001")
                as_user(IDS[3])
                assert db.execute("select count(*) from public.usuarios").fetchone()[0] == 0
                denied("insert into public.mensagens (usuario_id, autor_id, texto) values (%s, %s, 'Teste')", (IDS[0], IDS[3]))
                as_user(IDS[2])
                assert db.execute("select name from storage.objects").fetchall() == [(foto_pet,)]
                denied("insert into storage.objects values ('vethome-fotos', %s)", (f"{IDS[2]}/pets/{pet_id}/imagem.jpg",))
                conversations = db.execute("""
                  select usuario_id, nome, ultima_mensagem, nao_lidas
                  from public.listar_conversas_veterinaria()
                """).fetchall()
                assert len(conversations) == 1 and str(conversations[0][0]) == IDS[0]
                assert conversations[0][2:] == ("Olá", 1)
                denied("insert into public.mensagens (usuario_id, autor_id, texto) values (%s, %s, 'Sem conversa')", (IDS[1], IDS[2]))
                as_user(IDS[0])
                segunda_mensagem = db.execute(
                    "insert into public.mensagens (usuario_id, autor_id, texto) values (%s, %s, 'Chegou depois') returning id",
                    (IDS[0], IDS[0]),
                ).fetchone()[0]
                as_user(IDS[2])
                assert db.execute("select public.marcar_mensagens_visualizadas(%s, %s)", (IDS[0], [])).fetchone()[0] == 0
                assert db.execute("select public.marcar_mensagens_visualizadas(%s, %s)", (IDS[0], [primeira_mensagem])).fetchone()[0] == 1
                assert db.execute(
                    "select lida_em is null from public.mensagens where id = %s",
                    (segunda_mensagem,),
                ).fetchone()[0]
                db.execute(
                    "insert into public.mensagens (usuario_id, autor_id, texto) values (%s, %s, 'Resposta')",
                    (IDS[0], IDS[2]),
                )
                assert db.execute("select public.marcar_mensagens_lidas(%s)", (IDS[0],)).fetchone()[0] == 1
                as_user(IDS[0])
                assert db.execute("select public.marcar_mensagens_lidas(%s)", (IDS[0],)).fetchone()[0] == 1
                denied("select public.marcar_mensagens_visualizadas(%s, %s)", (IDS[1], [primeira_mensagem]))
                db.execute("select public.cancelar_agendamento(%s)", (schedule_id,))
                db.execute("select public.arquivar_pet(%s)", (pet_id,))
                with db.transaction():
                    db.execute("reset role")
                    boundary_id = db.execute("""
                      insert into public.agendamentos
                        (usuario_id, pet_id, data, horario, servicos, convenio)
                      values (%s, %s,
                        (timezone('America/Sao_Paulo', now()) + interval '30 minutes')::date,
                        (timezone('America/Sao_Paulo', now()) + interval '30 minutes')::time,
                        %s::jsonb, 'particular') returning id
                    """, (IDS[0], pet_id, service)).fetchone()[0]
                    as_user(IDS[0])
                    try:
                        with db.transaction():
                            db.execute("select public.cancelar_agendamento(%s)", (boundary_id,))
                    except psycopg.Error as error:
                        assert error.sqlstate == "P0001"
                        assert "prazo de cancelamento" in str(error)
                    else:
                        raise AssertionError("Cancellation at the 30-minute boundary was permitted")
                print("Migration, isolation, booking and chat checks passed.")


if __name__ == "__main__":
    main()
