[English](CHANGELOG.md) | [Português (Brasil)](CHANGELOG.pt-BR.md)

Não lançado
------
#### Changes
* Documentação em inglês, com versões em português do Brasil; `@moduledoc`, `@doc` e `@spec` adicionados; README reescrito.
* `mix docs` configurado.
* Claude Skill em `skills/skeleton-query-lib`, incluída no pacote.
* Ambiente de desenvolvimento atualizado (Elixir 1.20, OTP 29, PostgreSQL 18 e dependências). Sem mudanças de comportamento ou de API.

#### Atenção
* A API do branch `master` (`compose/3`, `end_query/2`, opções `:allow` e `:deny`) é diferente da API da versão 1.5.0 publicada no Hex (`filter_by/3`, `sort_by/3`), apesar de o número de versão ser o mesmo.

1.5.0
------
#### Changes
* Adicionadas as opções de start query.

1.4.0
------
#### Changes
* Alterado o casamento das queries.

1.3.0
------
#### Changes
* Implementada a nova função build_query, para ser usada com paginação, por exemplo.

1.2.0
------
#### Changes
* Removido código não utilizado.
* Serviço de query simplificado.

1.0.0
------
#### Changes
* Primeiro lançamento.
