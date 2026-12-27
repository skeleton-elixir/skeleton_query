[English](api.md) | [Português (Brasil)](api.pt-BR.md)

# Referência da API

## `use Skeleton.Query, opts`

| Opção | Efeito |
|---|---|
| `:repo` | Repo usado pelo módulo. Padrão: `config :skeleton_query, repo:` |

Sem nenhum dos dois, a compilação falha com `Repo required`. O macro declara o
behaviour `Skeleton.Query`, define os atributos `@module` e `@repo` (não os reutilize)
e gera as funções abaixo.

## Funções geradas no módulo de query

| Função | Retorno |
|---|---|
| `all(params \\ %{}, opts \\ [])` | Lista, via `repo.all` |
| `one(params \\ %{}, opts \\ [])` | Registro ou `nil`, via `repo.one`; levanta `Ecto.MultipleResultsError` |
| `aggregate(params, aggregate, field, opts \\ [])` | Via `repo.aggregate`; `params` é obrigatório |
| `build_query(params, opts \\ [])` | A query, sem executar; `params` é obrigatório |
| `compose(query, {chave, valor}, params)` | Cláusulas do usuário e, por último, a genérica que devolve a query |
| `end_query(query, params)` | Devolve a query; pode ser sobrescrita |

`params` é um mapa ou keyword list, com chaves átomo ou string.

## Opções de consulta

| Opção | `all`/`one`/`aggregate` | `build_query` | Efeito |
|---|---|---|---|
| `:allow` | sim | sim | Mantém apenas os parâmetros listados |
| `:deny` | sim | sim | Descarta os parâmetros listados |
| `:start_query` | sim | sim | Substitui `start_query/1`, que não é chamada |
| `:prefix` | sim | não | Prefix repassado ao Repo; padrão `"public"` |

Qualquer outra opção é ignorada.

### `:allow`

```elixir
allow: [:id, :name]                        # só id e name
allow: ["id", "name"]                      # strings também servem
allow: [:id, :sort_by]                     # qualquer ordenação
allow: [:id, sort_by: [:name, :name_desc]] # só esses valores de ordenação
```

A forma `sort_by: [...]` precisa vir no fim da lista (sintaxe do Elixir) e usa o nome
configurado em `sort_param`. Com ela, `params` passa a conter `"sort_by" => []` mesmo
quando o chamador não enviou ordenação.

### `:deny`

```elixir
deny: [:admin]
deny: [:sort_by]             # remove a ordenação
deny: [sort_by: [:name]]     # ATENÇÃO: também remove a ordenação inteira
```

### `:start_query`

```elixir
UserQuery.all(%{}, start_query: from(u in User, as: :user, where: u.admin))
```

A query informada precisa oferecer os bindings que os composes e `end_query/2` usam.

### `:prefix`

`"public"` é sempre enviado quando a opção é omitida, inclusive no lugar de um prefix
definido em `default_options/1` do Repo. Em aplicações que usam outro schema do
PostgreSQL, passe `:prefix` em todas as chamadas.

## Callback e sobrescritas

* `c:start_query/1` é o único `@callback`. Recebe os parâmetros já convertidos e filtrados.
* `compose/3` e `end_query/2` não são callbacks: são funções geradas e sobrescrevíveis.

## Funções de `Skeleton.Query`

Usadas pelas funções geradas; raramente chamadas direto.

```elixir
Skeleton.Query.all(module, repo, params, opts)
Skeleton.Query.one(module, repo, params, opts)
Skeleton.Query.aggregate(module, repo, params, aggregate, field, opts)
Skeleton.Query.build_query(module, params, opts)
```

Os macros `__using__/1` e `__before_compile__/1` completam o módulo público.

## `Skeleton.Query.Config`

| Função | Retorno |
|---|---|
| `repo()` | Repo configurado ou `nil` |
| `sort_param()` | Nome do parâmetro de ordenação, como string; padrão `"sort_by"` |
| `config(key, default \\ nil)` | Valor de `key` em `:skeleton_query` |

| Chave de configuração | Lida em | Padrão |
|---|---|---|
| `:repo` | compilação de cada módulo de query | nenhum |
| `:sort_param` | execução | `"sort_by"` |
