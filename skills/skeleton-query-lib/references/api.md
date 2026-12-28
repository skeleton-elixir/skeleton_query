[English](api.md) | [Português (Brasil)](api.pt-BR.md)

# API reference

## `use Skeleton.Query, opts`

| Option | Effect |
|---|---|
| `:repo` | Repo used by the module. Default: `config :skeleton_query, repo:` |

Without either, compilation fails with `Repo required`. The macro declares the
`Skeleton.Query` behaviour, defines the `@module` and `@repo` attributes (do not reuse
them) and generates the functions below.

## Functions generated in the query module

| Function | Returns |
|---|---|
| `all(params \\ %{}, opts \\ [])` | A list, via `repo.all` |
| `one(params \\ %{}, opts \\ [])` | A record or `nil`, via `repo.one`; raises `Ecto.MultipleResultsError` |
| `aggregate(params, aggregate, field, opts \\ [])` | Via `repo.aggregate`; `params` is required |
| `build_query(params, opts \\ [])` | The query, without running it; `params` is required |
| `compose(query, {key, value}, params)` | The user's clauses and, last, the catch-all that returns the query |
| `end_query(query, params)` | Returns the query; can be overridden |

`params` is a map or keyword list, with atom or string keys.

## Query options

| Option | `all`/`one`/`aggregate` | `build_query` | Effect |
|---|---|---|---|
| `:allow` | yes | yes | Keeps only the listed parameters |
| `:deny` | yes | yes | Discards the listed parameters |
| `:start_query` | yes | yes | Replaces `start_query/1`, which is not called |
| `:prefix` | yes | no | Prefix passed on to the Repo; default `"public"` |

Any other option is ignored.

### `:allow`

```elixir
allow: [:id, :name]                        # only id and name
allow: ["id", "name"]                      # strings work too
allow: [:id, :sort_by]                     # any sorting
allow: [:id, sort_by: [:name, :name_desc]] # only these sort values
```

The `sort_by: [...]` form must come at the end of the list (Elixir syntax) and uses the
name configured in `sort_param`. With it, `params` will contain `"sort_by" => []` even
when the caller sent no sorting.

### `:deny`

```elixir
deny: [:admin]
deny: [:sort_by]             # removes the sorting
deny: [sort_by: [:name]]     # WARNING: also removes the whole sorting
```

### `:start_query`

```elixir
UserQuery.all(%{}, start_query: from(u in User, as: :user, where: u.admin))
```

The given query must provide the bindings that the composes and `end_query/2` use.

### `:prefix`

`"public"` is always sent when the option is omitted, even in place of a prefix
defined in the Repo's `default_options/1`. In applications that use another PostgreSQL
schema, pass `:prefix` in every call.

## Callback and overrides

* `c:start_query/1` is the only `@callback`. It receives the parameters already converted and filtered.
* `compose/3` and `end_query/2` are not callbacks: they are generated, overridable functions.

## `Skeleton.Query` functions

Used by the generated functions; rarely called directly.

```elixir
Skeleton.Query.all(module, repo, params, opts)
Skeleton.Query.one(module, repo, params, opts)
Skeleton.Query.aggregate(module, repo, params, aggregate, field, opts)
Skeleton.Query.build_query(module, params, opts)
```

The `__using__/1` and `__before_compile__/1` macros complete the public module.

## `Skeleton.Query.Config`

| Function | Returns |
|---|---|
| `repo()` | The configured Repo or `nil` |
| `sort_param()` | Name of the sort parameter, as a string; default `"sort_by"` |
| `config(key, default \\ nil)` | Value of `key` in `:skeleton_query` |

| Configuration key | Read at | Default |
|---|---|---|
| `:repo` | compilation of each query module | none |
| `:sort_param` | runtime | `"sort_by"` |
