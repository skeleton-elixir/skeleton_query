[English](README.md) | [Português (Brasil)](README.pt-BR.md)

# Skeleton Query

O Skeleton Query ajuda a criar composes para queries feitas com o `Ecto.Repo`: você descreve o que cada parâmetro faz e a biblioteca monta e executa a query.

## Qual versão usar

Este README descreve o código do branch `master`. A versão **1.5.0 publicada no Hex tem uma API diferente**, apesar do mesmo número:

| | branch `master` | Hex 1.5.0 |
|---|---|---|
| Filtros | `compose(query, {chave, valor}, params)` | `filter_by(query, {chave, valor}, params)` |
| Ordenação | `compose(query, {"sort_by", valor}, params)` | `sort_by(query, valor, params)` |
| Etapa final | `end_query(query, params)` | não existe |
| Opções `:allow` e `:deny` | sim | não |
| `all/0` e `one/0` sem parâmetros | sim | não |

## Instalação

```elixir
# mix.exs

def deps do
  [
    {:skeleton_query, github: "skeleton-elixir/skeleton_query"},
    # Necessário para usar PostgreSQL: a biblioteca só o inclui nos próprios testes
    {:postgrex, ">= 0.0.0"}
  ]
end
```

O `mix.exs` declara `elixir: "~> 1.8"` e `ecto_sql: "~> 3.0"`.

## Configuração

```elixir
# config/config.exs

config :skeleton_query,
  repo: App.Repo,       # Repo padrão
  sort_param: "sort_by" # opcional; "sort_by" é o padrão
```

Opcionalmente, crie um módulo para concentrar o que todas as queries usam:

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

## Criando um módulo de query

```elixir
# lib/app/accounts/user_query.ex

defmodule App.Accounts.UserQuery do
  use App.Query # use App.Query, repo: App.ReadRepo para trocar o Repo

  alias App.Accounts.User

  # Query base (obrigatória)
  def start_query(_params) do
    from(u in User)
  end

  # Filtros: uma cláusula por parâmetro
  def compose(query, {"id", id}, _params) do
    where(query, id: ^id)
  end

  def compose(query, {"admin", admin}, _params) do
    where(query, admin: ^admin)
  end

  def compose(query, {"name", name}, _params) do
    where(query, name: ^name)
  end

  # Ordenação: uma cláusula por valor aceito em sort_by
  def compose(query, {"sort_by", "name"}, _params) do
    order_by(query, asc: :name)
  end

  def compose(query, {"sort_by", "name_desc"}, _params) do
    order_by(query, desc: :name)
  end

  # Aplicada por último (opcional)
  def end_query(query, _params) do
    order_by(query, desc: :inserted_at)
  end
end
```

Parâmetros sem cláusula correspondente são ignorados. Como o `order_by` do Ecto é cumulativo, a ordenação de `end_query/2` funciona como desempate.

## Consultando

```elixir
alias App.Accounts.UserQuery

UserQuery.all()
UserQuery.all(%{admin: true, sort_by: ["name"]})
UserQuery.one(%{id: user.id}, allow: [:id])
UserQuery.aggregate(%{admin: true}, :count, :id)
UserQuery.build_query(%{name: "Maria"}) # devolve a query, sem executar
```

As chaves podem ser átomos ou strings; dentro de `compose/3` elas sempre chegam como string.

### Opções

| Opção | Efeito |
|---|---|
| `allow: [:id, :name]` | Só os parâmetros listados são aplicados |
| `allow: [:id, sort_by: [:name]]` | Além disso, só os valores de ordenação listados são aplicados |
| `deny: [:admin]` | Os parâmetros listados são descartados |
| `start_query: query` | Substitui o retorno de `start_query/1` |
| `prefix: "tenant_a"` | Prefix repassado ao Repo (padrão: `"public"`) |

`build_query/2` não usa `:prefix`.

## Cuidados

* **Parâmetros vindos do usuário:** informe `allow`. Sem ele, todo parâmetro com cláusula de `compose/3` é aplicado.
* **`deny` de valores de ordenação:** `deny: [sort_by: [:name_desc]]` hoje remove a ordenação inteira, não só `name_desc`.
* **`sort_by` é uma lista:** `sort_by: "name"` levanta `Protocol.UndefinedError`.
* **Cláusula genérica de ordenação:** `compose/3` também recebe `{"sort_by", lista}` com a lista inteira. Uma cláusula como `compose(query, {"sort_by", campo}, _)` precisa tratar esse caso (por exemplo, com `when is_binary(campo)`).
* **Valores `nil`:** chegam a `compose/3`; `where(query, name: ^nil)` levanta erro.
* **Repo padrão:** é lido na compilação. Ao alterar a configuração, rode `mix compile --force`.

## Skill para o Claude

A biblioteca inclui uma Claude Skill com instalação, configuração, API, exemplos, testes e solução de problemas. Depois de `mix deps.get`, na raiz da sua aplicação, crie um link simbólico (acompanha as atualizações da dependência):

```sh
mkdir -p .claude/skills
ln -s ../../deps/skeleton_query/skills/skeleton-query-lib .claude/skills/skeleton-query-lib
```

Ou copie os arquivos (repita a cópia após atualizar a dependência):

```sh
mkdir -p .claude/skills
cp -R deps/skeleton_query/skills/skeleton-query-lib .claude/skills/
```

A skill descreve o branch `master`; a versão 1.5.0 do Hex não a inclui.

## Desenvolvimento

Os testes precisam de um PostgreSQL. Ajuste a conexão pelas variáveis `POSTGRES_HOST`, `POSTGRES_USERNAME` e `POSTGRES_PASSWORD`.

```sh
mix deps.get
mix test
mix docs
```

## Licença

MIT. Veja o arquivo `LICENSE`.
