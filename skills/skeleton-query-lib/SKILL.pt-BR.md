---
name: skeleton-query-lib
description: Referência completa da biblioteca skeleton_query (Skeleton.Query) para instalar, configurar e usar queries Ecto compostas a partir de parâmetros. Use quando o usuário disser "instala o skeleton_query", "configura o Skeleton.Query", "cria um módulo de query", "adiciona um filtro", "adiciona ordenação sort_by", "usa allow/deny", "pagina com build_query", "como testo essa query", "o filtro não está sendo aplicado", "Repo required", ou quando o código contiver `use Skeleton.Query`, `use App.Query`, `compose/3`, `start_query/1` ou `end_query/2`.
---

[English](SKILL.md) | [Português (Brasil)](SKILL.pt-BR.md)

# Skeleton Query

Cada módulo de query descreve o que fazer com cada parâmetro (`compose/3`); a biblioteca
encadeia as cláusulas e executa o resultado no `Ecto.Repo`.

Arquivos de apoio, carregue conforme a necessidade:

| Arquivo | Conteúdo |
|---|---|
| [references/api.pt-BR.md](references/api.pt-BR.md) | Todas as funções, macros, opções, callbacks e configurações |
| [references/examples-and-testing.pt-BR.md](references/examples-and-testing.pt-BR.md) | Exemplo completo (schemas, queries, paginação, multi-tenant) e testes |
| [references/troubleshooting.pt-BR.md](references/troubleshooting.pt-BR.md) | Erros comuns, diagnóstico e limitações conhecidas |

## 0. Confira qual API o projeto tem

O branch `master` e a versão **1.5.0 do Hex** têm o mesmo número e APIs diferentes.
Esta skill vale para o **`master`**. Verifique antes de escrever código:

```sh
grep -c "def compose" deps/skeleton_query/lib/skeleton/query.ex
```

Se o resultado for `0`, o projeto está com a versão do Hex, que usa
`filter_by(query, {chave, valor}, params)` e `sort_by(query, valor, params)`, sem
`end_query/2`, `allow` e `deny`. Não troque a dependência de um projeto existente sem
combinar com o usuário: os módulos de query teriam de ser reescritos.

## 1. Instalação

```elixir
# mix.exs
defp deps do
  [
    {:skeleton_query, github: "skeleton-elixir/skeleton_query"},
    {:postgrex, ">= 0.0.0"}
  ]
end
```

`ecto_sql` vem junto. `postgrex` precisa ser declarado: no `master` ele só é
dependência dos testes da própria biblioteca. Depois rode `mix deps.get`.

Pré-requisito: a aplicação já tem um `Ecto.Repo` configurado e supervisionado.

## 2. Configuração

```elixir
# config/config.exs
config :skeleton_query,
  repo: App.Repo,
  sort_param: "sort_by"
```

* `repo` é o Repo padrão, lido na **compilação** de cada módulo de query. Depois de
  alterá-lo, rode `mix compile --force`.
* `sort_param` é opcional (padrão `"sort_by"`).

## 3. Macro da aplicação

```elixir
# lib/app/query.ex
defmodule App.Query do
  defmacro __using__(opts) do
    quote do
      use Skeleton.Query, unquote(opts)

      import Ecto.Query
      import App.Query
    end
  end
end
```

Coloque nele os helpers compartilhados entre as queries. `import App.Query` torna as
funções públicas de `App.Query` disponíveis em todos os módulos.

## 4. Módulo de query

```elixir
defmodule App.Accounts.UserQuery do
  use App.Query

  alias App.Accounts.User

  def start_query(_params), do: from(u in User, as: :user)

  def compose(query, {"name", name}, _params), do: where(query, [user: u], u.name == ^name)

  def compose(query, {"sort_by", "name"}, _params), do: order_by(query, [user: u], asc: u.name)

  def end_query(query, _params), do: order_by(query, [user: u], asc: u.id)
end

App.Accounts.UserQuery.all(%{"name" => "Ana", "sort_by" => ["name"]}, allow: [:name, :sort_by])
```

## Como a query é montada

1. Chaves de primeiro nível viram string.
2. `:allow` e `:deny` filtram os parâmetros.
3. `start_query(params)` cria a base (ou usa-se a opção `:start_query`).
4. `compose(query, {chave, valor}, params)` para cada parâmetro, inclusive
   `{"sort_by", lista}` com a lista inteira.
5. `compose(query, {"sort_by", item}, params)` para cada item, na ordem da lista.
6. `end_query(query, params)`.

Parâmetro sem cláusula é ignorado em silêncio.

## Convenções

* Um módulo por schema, `App.Contexto.SchemaQuery`, em `lib/app/contexto/schema_query.ex`.
* Cláusulas com chave **string**: `{"name", name}`, nunca `{:name, name}`.
* Nomeie o binding em `start_query/1` (`as: :user`) e refira-se a ele pelo nome.
* Joins ficam em um helper protegido por `has_named_binding?/2`.
* Ordenação: `"campo"` para crescente e `"campo_desc"` para decrescente.
* `end_query/2` para desempate estável e o que vale para toda consulta.
* Todas as cláusulas de `compose/3` juntas. Não escreva uma cláusula genérica
  `compose(query, _, _)`: a biblioteca já adiciona uma.
* Com parâmetros vindos de requisição, informe sempre `:allow`.
* Restrições obrigatórias (tenant, dono do registro) vão em `:start_query`, não em um
  parâmetro que `:allow` ou o chamador possam remover.

## Erros que mais acontecem

| Erro | Correção |
|---|---|
| `sort_by: "name"` | Use lista: `["name"]` |
| `sort_by: [:name]` | Os itens precisam ser strings; átomos não casam |
| `allow: [:name]` e a ordenação some | Inclua `:sort_by` no `allow` |
| `deny: [sort_by: [:name]]` | Remove toda a ordenação; use `allow` |
| `where(query, name: ^nil)` | Crie uma cláusula para `nil` com `is_nil/1` |
| `timeout:` ou `preload:` em `all/2` | Ignorados; use `build_query/2` e chame o Repo |

Detalhes e outros casos em [references/troubleshooting.pt-BR.md](references/troubleshooting.pt-BR.md).
