# VetHome

Aplicativo Flutter para gerenciar pets, vacinações, agendamentos e conversas
entre usuários e veterinárias. Os dados das contas conectadas são armazenados
no Supabase; o estado em memória é usado para apresentação e testes, não como
armazenamento permanente.

## Preparação do Supabase

Em um projeto novo, execute primeiro no SQL Editor
[`20261130000000_estrutura_inicial.sql`](supabase/migrations/20261130000000_estrutura_inicial.sql).
Se ela já foi aplicada, **não a execute novamente**. Em seguida, aplique as
migrações ainda pendentes, uma vez cada, nesta ordem:

1. [`20261130010000_leitura_mensagens.sql`](supabase/migrations/20261130010000_leitura_mensagens.sql)
2. [`20261130020000_versoes_perfis.sql`](supabase/migrations/20261130020000_versoes_perfis.sql)
3. [`20261130030000_fotos_privadas.sql`](supabase/migrations/20261130030000_fotos_privadas.sql)

Ative a confirmação de e-mail no Supabase Auth. Em **Authentication >
Email Templates > Confirm signup**, configure o conteúdo para exibir o token
`{{ .Token }}`. Por exemplo, substitua o conteúdo padrão que contém
`{{ .ConfirmationURL }}` por:

```html
<h2>Confirme seu cadastro</h2>
<p>Digite no aplicativo este código de confirmação:</p>
<p><strong>{{ .Token }}</strong></p>
```

Salve o template. O aplicativo espera um código de 8 dígitos; mantenha o
tamanho do código de e-mail configurado no Supabase compatível. O usuário
informa e-mail e senha, digita o código recebido no aplicativo e segue
diretamente para completar seu perfil.

Para autorizar uma veterinária, crie uma conta separada no Supabase Auth,
confirme seu e-mail e adicione manualmente uma linha em `public.veterinarias`
com o UUID dessa conta e seu nome, usando o painel administrativo. Depois,
ela pode entrar pela mesma tela de login. Nunca coloque chave `service_role`
ou senha administrativa no aplicativo.

## Executar

Copie `supabase.local.example.json` para `supabase.local.json` e preencha com
a URL do projeto e sua chave publicável (ou chave `anon` legada). O arquivo
local é ignorado pelo Git; não compartilhe credenciais no código nem no chat.

```shell
flutter run --dart-define-from-file=supabase.local.json
```

Reinicie o aplicativo para alterar os parâmetros. Sem a configuração ele
mostra uma mensagem de erro e não inicia em modo de demonstração.

## Funcionamento

- Pets, perfis, endereços, vacinas, agendamentos e mensagens são persistidos no
  banco. Fotos JPEG, PNG ou WebP de até 5 MB ficam em um bucket privado, com
  acesso conforme as políticas do Storage.
- A sessão pode ser mantida no dispositivo quando o usuário escolhe
  "Lembrar de mim". Sem essa opção, não é persistida para a próxima execução.
- Na lista de vacinação, a próxima data é informada conforme orientação
  veterinária; não é calculada automaticamente. Um agendamento ativo da
  mesma vacina tem prioridade na exibição e um atendimento concluído atualiza
  a data aplicada. Excluir uma vacina não altera agendamentos.
- Agendamentos usam o fuso `America/Sao_Paulo`. O cancelamento é permitido
  somente antes dos 30 minutos anteriores ao início; agendamentos cancelados
  permanecem no histórico. Atendimentos passam a concluídos uma hora após o
  início quando consultados. Um pet com agendamento ativo não pode ser
  excluído; seu nome e atendimentos permanecem no histórico.
- O chat consulta mensagens a cada cinco segundos enquanto aberto e marca
  somente as mensagens exibidas como lidas. A veterinária vê conversas
  iniciadas pelos usuários e sua agenda é atualizada periodicamente.

## Verificação

```shell
flutter analyze
flutter test
python test\supabase_schema_test.py
```

O teste SQL requer as dependências em `test/requirements-supabase.txt` e um
PostgreSQL temporário. Ele simula autenticação e Storage, portanto não
substitui testes no projeto Supabase real. Antes do lançamento, valide com
contas reais de usuário e veterinária em dispositivos diferentes, incluindo
confirmação de e-mail, fotos, exclusões, agendamento e chat; revise também a
configuração de produção, segurança, privacidade e distribuição do aplicativo.
