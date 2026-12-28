[English](troubleshooting.md) | [Português (Brasil)](troubleshooting.pt-BR.md)

# Common errors and limitations

## Diagnosis: inspect the built query

```elixir
params |> App.Accounts.UserQuery.build_query(allow: [:search]) |> IO.inspect()
```

## Problems

| Symptom | Cause | Solution |
|---|---|---|
| Compilation fails with `Repo required` | No `:repo` in `use` nor in the configuration | Set `config :skeleton_query, repo: App.Repo` |
| Changed `:repo` and nothing changed | Read at compile time | `mix compile --force` |
| Filter is not applied | Clause with an atom, a different name, or parameter not in `allow` | Use a string key and check `allow` |
| Sorting is not applied | Atom items, `:sort_by` not in `allow`, `deny` of a value or another `sort_param` | See [api.md](api.md) |
| `Protocol.UndefinedError` (Enumerable) | `sort_by` is a string or `nil` | Send a list or remove the parameter first |
| `ArgumentError`: comparison with nil is forbidden | `nil` in `where` | A specific clause with `is_nil/1` |
| `Ecto.MultipleResultsError` | `one/2` found more than one record | Filter by a unique key or use `all/2` |
| Warning that `start_query/1` is not implemented | The callback is missing | Implement `start_query/1` |
| `UndefinedFunctionError` in `aggregate(:count, :id)` or `build_query()` | `params` is required | Pass `%{}` |
| Warning "this clause ... cannot match / is redundant" on the catch-all clause | There is a `compose(query, _, _)` in your module | Remove it |
| Unknown binding error with `:start_query` | The given query does not name the binding | Add `as:` |
| Duplicate alias error | Join repeated by two composes | Guard it with `has_named_binding?/2` |
| Table not found in another schema | `"public"` is the default prefix | Pass `prefix:` |

## Known limitations

* `deny: [sort_by: [...]]` removes the whole sorting.
* `sort_by` must be a list; strings such as `"name,id"` are not interpreted.
* Filter order follows map enumeration. Filters must not depend on one another;
  sorting follows list order, after all filters.
* `all`, `one` and `aggregate` only pass `:prefix` on to the Repo.
* Only top-level keys become strings. If there are both `:name` and `"name"`, only one
  value is used; do not mix the two types.
* A generic `compose(query, {"sort_by", field}, _)` clause also receives the whole
  list; guard it with `when is_binary(field)`.
* `master` and Hex 1.5.0 have different APIs with the same version number.
