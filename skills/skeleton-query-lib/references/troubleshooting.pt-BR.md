[English](troubleshooting.md) | [Português (Brasil)](troubleshooting.pt-BR.md)

# Erros comuns e limitações

## Diagnóstico: veja a query montada

```elixir
params |> App.Accounts.UserQuery.build_query(allow: [:search]) |> IO.inspect()
```

## Problemas

| Sintoma | Causa | Solução |
|---|---|---|
| Compilação falha com `Repo required` | Sem `:repo` no `use` e na configuração | Configure `config :skeleton_query, repo: App.Repo` |
| Mudou o `:repo` e nada mudou | Lido na compilação | `mix compile --force` |
| Filtro não é aplicado | Cláusula com átomo, nome diferente, ou parâmetro fora do `allow` | Use chave string e confira o `allow` |
| Ordenação não é aplicada | Itens átomo, `:sort_by` fora do `allow`, `deny` de um valor ou outro `sort_param` | Veja [api.pt-BR.md](api.pt-BR.md) |
| `Protocol.UndefinedError` (Enumerable) | `sort_by` é string ou `nil` | Envie uma lista ou remova o parâmetro antes |
| `ArgumentError`: comparison with nil is forbidden | `nil` em `where` | Cláusula específica com `is_nil/1` |
| `Ecto.MultipleResultsError` | `one/2` encontrou mais de um registro | Filtre por chave única ou use `all/2` |
| Aviso de que `start_query/1` não foi implementada | Falta o callback | Implemente `start_query/1` |
| `UndefinedFunctionError` em `aggregate(:count, :id)` ou `build_query()` | `params` é obrigatório | Passe `%{}` |
| Aviso "this clause ... cannot match / is redundant" na cláusula genérica | Há um `compose(query, _, _)` no seu módulo | Remova-o |
| Erro de binding desconhecido com `:start_query` | A query informada não nomeia o binding | Acrescente `as:` |
| Erro de alias duplicado | Join repetido por dois composes | Proteja com `has_named_binding?/2` |
| Tabela não encontrada em outro schema | `"public"` é o prefix padrão | Passe `prefix:` |

## Limitações conhecidas

* `deny: [sort_by: [...]]` remove a ordenação inteira.
* `sort_by` precisa ser uma lista; strings como `"name,id"` não são interpretadas.
* A ordem dos filtros segue a enumeração do mapa. Filtros não devem depender uns dos
  outros; a ordenação segue a ordem da lista, após todos os filtros.
* `all`, `one` e `aggregate` só repassam `:prefix` ao Repo.
* Só as chaves de primeiro nível viram string. Se houver `:name` e `"name"`, apenas um
  valor é usado; não misture os dois tipos.
* Uma cláusula `compose(query, {"sort_by", campo}, _)` genérica também recebe a lista
  inteira; proteja-a com `when is_binary(campo)`.
* O `master` e o Hex 1.5.0 têm APIs diferentes com o mesmo número de versão.
