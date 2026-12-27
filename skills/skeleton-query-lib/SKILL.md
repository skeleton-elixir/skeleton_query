---
name: skeleton-query-lib
description: Complete reference for the skeleton_query library (Skeleton.Query) to install, configure and use Ecto queries composed from parameters. Use when the user says "install skeleton_query", "configure Skeleton.Query", "create a query module", "add a filter", "add sort_by sorting", "use allow/deny", "paginate with build_query", "how do I test this query", "the filter is not being applied", "Repo required", or when the code contains `use Skeleton.Query`, `use App.Query`, `compose/3`, `start_query/1` or `end_query/2`.
---

[English](SKILL.md) | [Português (Brasil)](SKILL.pt-BR.md)

# Skeleton Query

Each query module describes what to do with each parameter (`compose/3`); the library
chains the clauses and runs the result on the `Ecto.Repo`.

Supporting files, load as needed:

| File | Contents |
|---|---|
| [references/api.md](references/api.md) | All functions, macros, options, callbacks and settings |
| [references/examples-and-testing.md](references/examples-and-testing.md) | Complete example (schemas, queries, pagination, multi-tenant) and tests |
| [references/troubleshooting.md](references/troubleshooting.md) | Common errors, diagnosis and known limitations |

## 0. Check which API the project has

The `master` branch and version **1.5.0 on Hex** have the same number and different APIs.
This skill applies to **`master`**. Check before writing code:

```sh
grep -c "def compose" deps/skeleton_query/lib/skeleton/query.ex
```

If the result is `0`, the project is on the Hex version, which uses
`filter_by(query, {key, value}, params)` and `sort_by(query, value, params)`, without
`end_query/2`, `allow` and `deny`. Do not switch the dependency of an existing project
without agreeing it with the user: the query modules would have to be rewritten.

## 1. Installation

```elixir
# mix.exs
defp deps do
  [
    {:skeleton_query, github: "skeleton-elixir/skeleton_query"},
    {:postgrex, ">= 0.0.0"}
  ]
end
```

`ecto_sql` comes along. `postgrex` must be declared: on `master` it is only a
dependency of the library's own tests. Then run `mix deps.get`.

Prerequisite: the application already has a configured and supervised `Ecto.Repo`.

## 2. Configuration

```elixir
# config/config.exs
config :skeleton_query,
  repo: App.Repo,
  sort_param: "sort_by"
```

* `repo` is the default Repo, read when each query module is **compiled**. After
  changing it, run `mix compile --force`.
* `sort_param` is optional (default `"sort_by"`).

## 3. Application macro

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

Put the helpers shared between queries in it. `import App.Query` makes the public
functions of `App.Query` available in every module.

## 4. Query module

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

## How the query is built

1. Top-level keys become strings.
2. `:allow` and `:deny` filter the parameters.
3. `start_query(params)` creates the base (or the `:start_query` option is used).
4. `compose(query, {key, value}, params)` for each parameter, including
   `{"sort_by", list}` with the whole list.
5. `compose(query, {"sort_by", item}, params)` for each item, in list order.
6. `end_query(query, params)`.

A parameter without a clause is silently ignored.

## Conventions

* One module per schema, `App.Context.SchemaQuery`, in `lib/app/context/schema_query.ex`.
* Clauses with a **string** key: `{"name", name}`, never `{:name, name}`.
* Name the binding in `start_query/1` (`as: :user`) and refer to it by name.
* Joins go in a helper guarded by `has_named_binding?/2`.
* Sorting: `"field"` for ascending and `"field_desc"` for descending.
* `end_query/2` for a stable tiebreaker and whatever applies to every query.
* Keep all `compose/3` clauses together. Do not write a catch-all clause
  `compose(query, _, _)`: the library already adds one.
* With parameters coming from a request, always set `:allow`.
* Mandatory restrictions (tenant, record owner) go in `:start_query`, not in a
  parameter that `:allow` or the caller could remove.

## Most common mistakes

| Mistake | Fix |
|---|---|
| `sort_by: "name"` | Use a list: `["name"]` |
| `sort_by: [:name]` | Items must be strings; atoms do not match |
| `allow: [:name]` and the sorting disappears | Include `:sort_by` in `allow` |
| `deny: [sort_by: [:name]]` | Removes all sorting; use `allow` |
| `where(query, name: ^nil)` | Create a clause for `nil` with `is_nil/1` |
| `timeout:` or `preload:` in `all/2` | Ignored; use `build_query/2` and call the Repo |

Details and other cases in [references/troubleshooting.md](references/troubleshooting.md).
