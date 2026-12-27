Não lançado
------
#### Changes
* Documentação em português com `@moduledoc`, `@doc` e `@spec`; README reescrito.
* `mix docs` configurado.
* Claude Skill em `skills/skeleton-query-lib`, incluída no pacote.
* Ambiente de desenvolvimento atualizado (Elixir 1.20, OTP 29, PostgreSQL 18 e dependências). Sem mudanças de comportamento ou de API.

#### Atenção
* A API do branch `master` (`compose/3`, `end_query/2`, opções `:allow` e `:deny`) é diferente da API da versão 1.5.0 publicada no Hex (`filter_by/3`, `sort_by/3`), apesar de o número de versão ser o mesmo.

1.5.0
------
#### Changes
* Added start query options

1.4.0
------
#### Changes
* Changed query matching.

1.3.0
------
#### Changes
* Implements new function build_query to be used with pagination, for example.

1.2.0
------
#### Changes
* Removed unused code
* Simplified query service

1.0.0
------
#### Changes
* First release.