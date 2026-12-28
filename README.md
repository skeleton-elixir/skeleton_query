[English](README.md) | [Português (Brasil)](README.pt-BR.md)

# Skeleton Query

Skeleton Query helps you build composable queries with `Ecto.Repo`: you describe what each parameter does and the library builds and runs the query.

## Which version to use

This README describes the code on the `master` branch. Version **1.5.0 published on Hex has a different API**, despite having the same number:

| | `master` branch | Hex 1.5.0 |
|---|---|---|
| Filters | `compose(query, {key, value}, params)` | `filter_by(query, {key, value}, params)` |
| Sorting | `compose(query, {"sort_by", value}, params)` | `sort_by(query, value, params)` |
| Final step | `end_query(query, params)` | does not exist |
| `:allow` and `:deny` options | yes | no |
| `all/0` and `one/0` without parameters | yes | no |

## Installation

```elixir
# mix.exs

def deps do
  [
    {:skeleton_query, github: "skeleton-elixir/skeleton_query"},
    # Required to use PostgreSQL: the library only includes it for its own tests
    {:postgrex, ">= 0.0.0"}
  ]
end
```

`mix.exs` declares `elixir: "~> 1.8"` and `ecto_sql: "~> 3.0"`.

## Configuration

```elixir
# config/config.exs

config :skeleton_query,
  repo: App.Repo,       # default Repo
  sort_param: "sort_by" # optional; "sort_by" is the default
```

Optionally, create a module to hold what all your queries use:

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

## Creating a query module

```elixir
# lib/app/accounts/user_query.ex

defmodule App.Accounts.UserQuery do
  use App.Query # use App.Query, repo: App.ReadRepo to change the Repo

  alias App.Accounts.User

  # Base query (required)
  def start_query(_params) do
    from(u in User)
  end

  # Filters: one clause per parameter
  def compose(query, {"id", id}, _params) do
    where(query, id: ^id)
  end

  def compose(query, {"admin", admin}, _params) do
    where(query, admin: ^admin)
  end

  def compose(query, {"name", name}, _params) do
    where(query, name: ^name)
  end

  # Sorting: one clause per value accepted in sort_by
  def compose(query, {"sort_by", "name"}, _params) do
    order_by(query, asc: :name)
  end

  def compose(query, {"sort_by", "name_desc"}, _params) do
    order_by(query, desc: :name)
  end

  # Applied last (optional)
  def end_query(query, _params) do
    order_by(query, desc: :inserted_at)
  end
end
```

Parameters without a matching clause are ignored. Since Ecto's `order_by` is cumulative, the ordering in `end_query/2` acts as a tiebreaker.

## Querying

```elixir
alias App.Accounts.UserQuery

UserQuery.all()
UserQuery.all(%{admin: true, sort_by: ["name"]})
UserQuery.one(%{id: user.id}, allow: [:id])
UserQuery.aggregate(%{admin: true}, :count, :id)
UserQuery.build_query(%{name: "Maria"}) # returns the query without running it
```

Keys can be atoms or strings; inside `compose/3` they always arrive as strings.

### Options

| Option | Effect |
|---|---|
| `allow: [:id, :name]` | Only the listed parameters are applied |
| `allow: [:id, sort_by: [:name]]` | In addition, only the listed sort values are applied |
| `deny: [:admin]` | The listed parameters are discarded |
| `start_query: query` | Replaces the return value of `start_query/1` |
| `prefix: "tenant_a"` | Prefix passed on to the Repo (default: `"public"`) |

`build_query/2` does not use `:prefix`.

## Caveats

* **User-supplied parameters:** set `allow`. Without it, every parameter with a `compose/3` clause is applied.
* **`deny` of sort values:** `deny: [sort_by: [:name_desc]]` currently removes the whole sorting, not just `name_desc`.
* **`sort_by` is a list:** `sort_by: "name"` raises `Protocol.UndefinedError`.
* **Generic sort clause:** `compose/3` also receives `{"sort_by", list}` with the whole list. A clause such as `compose(query, {"sort_by", field}, _)` has to handle that case (for example, with `when is_binary(field)`).
* **`nil` values:** they reach `compose/3`; `where(query, name: ^nil)` raises an error.
* **Default repo:** it is read at compile time. After changing the configuration, run `mix compile --force`.

## Claude Skill

The library ships a Claude Skill covering installation, configuration, API, examples, testing and troubleshooting. After `mix deps.get`, at the root of your application, create a symbolic link (follows dependency updates):

```sh
mkdir -p .claude/skills
ln -s ../../deps/skeleton_query/skills/skeleton-query-lib .claude/skills/skeleton-query-lib
```

Or copy the files (copy again after updating the dependency):

```sh
mkdir -p .claude/skills
cp -R deps/skeleton_query/skills/skeleton-query-lib .claude/skills/
```

The skill describes the `master` branch; Hex version 1.5.0 does not include it.

## Development

The tests need a PostgreSQL server. Adjust the connection with the `POSTGRES_HOST`, `POSTGRES_USERNAME` and `POSTGRES_PASSWORD` variables.

```sh
mix deps.get
mix test
mix docs
```

## License

MIT. See the `LICENSE` file.
