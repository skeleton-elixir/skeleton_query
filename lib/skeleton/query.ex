defmodule Skeleton.Query do
  @moduledoc """
  Composição de queries Ecto a partir de um mapa de parâmetros.

  Cada módulo de query descreve, em cláusulas de `compose/3`, o que fazer com cada
  parâmetro. A biblioteca percorre os parâmetros, encadeia os composes e executa o
  resultado no `Ecto.Repo`.

  ## Exemplo

      defmodule App.UserQuery do
        use Skeleton.Query, repo: App.Repo

        import Ecto.Query

        def start_query(_params), do: from(u in App.User)

        def compose(query, {"name", name}, _params), do: where(query, name: ^name)

        def compose(query, {"sort_by", "name"}, _params), do: order_by(query, asc: :name)

        def end_query(query, _params), do: order_by(query, desc: :inserted_at)
      end

      App.UserQuery.all(%{name: "Maria", sort_by: ["name"]})

  ## Etapas da montagem

    1. Os parâmetros são convertidos para chaves string e filtrados por `:allow` e `:deny`.
    2. A query inicial vem de `c:start_query/1` ou da opção `:start_query`.
    3. `compose/3` é chamada uma vez para cada par `{chave, valor}`. Isso inclui o
       próprio parâmetro de ordenação, com a lista inteira como valor.
    4. `compose/3` é chamada novamente para cada item da lista de ordenação, como
       `{"sort_by", item}`, na ordem da lista.
    5. `end_query/2` é aplicada por último.

  Parâmetros sem cláusula correspondente são ignorados: a biblioteca acrescenta ao
  final do seu módulo uma cláusula de `compose/3` que devolve a query sem alterações.

  ## Funções geradas por `use Skeleton.Query`

    * `all(params \\ %{}, opts \\ [])` - veja `all/4`
    * `one(params \\ %{}, opts \\ [])` - veja `one/4`
    * `aggregate(params, aggregate, field, opts \\ [])` - veja `aggregate/6`
    * `build_query(params, opts \\ [])` - veja `build_query/3`
    * `compose(query, {chave, valor}, params)` - cláusula padrão, que não altera a query
    * `end_query(query, params)` - por padrão não altera a query; pode ser sobrescrita

  ## Opções de consulta

    * `:allow` - lista dos parâmetros aceitos; os demais são descartados. Aceita
      átomos, strings e, para a ordenação, `sort_by: [...]` com os valores aceitos.
    * `:deny` - lista dos parâmetros descartados.
    * `:start_query` - query usada no lugar do retorno de `c:start_query/1`, que
      deixa de ser chamada. Os composes e `end_query/2` continuam sendo aplicados.
    * `:prefix` - prefix (schema do PostgreSQL) repassado ao Repo. Padrão: `"public"`.

  > #### Parâmetros vindos do usuário {: .warning}
  >
  > Sem `:allow`, todo parâmetro que tiver uma cláusula de `compose/3` é aplicado.
  > Ao repassar `params` de uma requisição, informe `:allow`.

  > #### `:deny` com lista de valores de ordenação {: .warning}
  >
  > Hoje, `deny: [sort_by: [:name_desc]]` remove o parâmetro de ordenação **inteiro**,
  > e não apenas o valor informado. Para aceitar somente alguns valores, use
  > `allow: [sort_by: [:name]]`, lembrando que `:allow` também descarta todos os
  > parâmetros que não estiverem listados.

  ## Cuidados

    * O parâmetro de ordenação precisa ser uma lista. Uma string, como
      `sort_by: "name"`, levanta `Protocol.UndefinedError`.
    * A ordem em que os filtros são compostos segue a enumeração do mapa; não
      dependa dela.
    * Valores `nil` chegam a `compose/3` como qualquer outro. `where(query, name: ^nil)`
      levanta erro no Ecto.
    * Só as chaves do primeiro nível são convertidas para string.

  A configuração da biblioteca está descrita em `Skeleton.Query.Config`.
  """

  alias Skeleton.Query.Config

  @typedoc "Parâmetros da consulta: mapa ou keyword list, com chaves átomo ou string."
  @type params :: map() | keyword()

  @doc """
  Devolve a query base, antes da aplicação dos composes.

  Recebe os parâmetros já convertidos para chaves string e filtrados por `:allow` e `:deny`.

      def start_query(_params), do: from(u in App.User)
  """
  @callback start_query(map()) :: Ecto.Query.t()

  @doc """
  Transforma o módulo chamador em um módulo de query.

  ## Opções

    * `:repo` - o `Ecto.Repo` usado nas consultas. Quando omitido, vale o `:repo`
      configurado em `:skeleton_query`. A escolha é feita na compilação do módulo,
      que falha com `"Repo required"` se nenhum dos dois existir.

  ## Exemplo

      use Skeleton.Query, repo: App.ReadRepo
  """
  defmacro __using__(opts) do
    alias Skeleton.Query
    alias Skeleton.Query.Config

    quote do
      @behaviour Skeleton.Query
      @module __MODULE__
      @repo unquote(opts[:repo]) || Config.repo() || raise("Repo required")

      def all(params \\ %{}, opts \\ []), do: Query.all(@module, @repo, params, opts)

      def one(params \\ %{}, opts \\ []), do: Query.one(@module, @repo, params, opts)

      def aggregate(params, aggregate, field, opts \\ []),
        do: Query.aggregate(@module, @repo, params, aggregate, field, opts)

      def build_query(params, opts \\ []), do: Query.build_query(@module, params, opts)

      def end_query(query, _params), do: query

      @before_compile Skeleton.Query
      defoverridable end_query: 2
    end
  end

  @doc false
  # A cláusula genérica de compose/3 é adicionada aqui, depois do corpo do módulo,
  # para ficar atrás das cláusulas definidas pelo usuário.
  defmacro __before_compile__(_) do
    quote do
      def compose(query, _, _params), do: query

      defoverridable compose: 3, end_query: 2
    end
  end

  @doc """
  Monta a query de `module` e devolve todos os resultados com `repo.all/2`.

  Normalmente chamada através da função gerada no módulo de query:

      App.UserQuery.all()
      App.UserQuery.all(%{name: "Maria"}, allow: [:name], prefix: "tenant_a")

  As opções estão descritas na documentação do módulo.
  """
  @spec all(module(), module(), params(), keyword()) :: [term()]
  def all(module, repo, params, opts) do
    module
    |> prepare_query(params, opts)
    |> repo.all(prefix: get_prefix(opts))
  end

  @doc """
  Monta a query de `module` e devolve um único resultado com `repo.one/2`.

  Devolve `nil` quando nada é encontrado e levanta `Ecto.MultipleResultsError`
  quando há mais de um resultado.

      App.UserQuery.one(%{id: id}, allow: [:id])
  """
  @spec one(module(), module(), params(), keyword()) :: term() | nil
  def one(module, repo, params, opts) do
    module
    |> prepare_query(params, opts)
    |> repo.one(prefix: get_prefix(opts))
  end

  @doc """
  Monta a query de `module` e agrega `field` com `repo.aggregate/4`.

  `aggregate` é uma das agregações do Ecto, como `:count`, `:sum`, `:avg`, `:min` ou `:max`.

      App.UserQuery.aggregate(%{admin: true}, :count, :id)
  """
  @spec aggregate(module(), module(), params(), atom(), atom(), keyword()) :: term()
  def aggregate(module, repo, params, aggregate, field, opts) do
    module
    |> prepare_query(params, opts)
    |> repo.aggregate(aggregate, field, prefix: get_prefix(opts))
  end

  @doc """
  Monta a query de `module` sem executá-la.

  Útil para paginação, subqueries ou para acrescentar condições antes de chamar o Repo.
  A opção `:prefix` não tem efeito aqui: informe-a ao executar a query.

      %{admin: true}
      |> App.UserQuery.build_query()
      |> limit(10)
      |> App.Repo.all()
  """
  @spec build_query(module(), params(), keyword()) :: Ecto.Queryable.t()
  def build_query(module, params, opts) do
    prepare_query(module, params, opts)
  end

  # Get prefix

  defp get_prefix(opts) do
    opts[:prefix] || "public"
  end

  # Prepare query
  #
  # A ordem importa: os valores de ordenação são filtrados primeiro, enquanto a
  # chave ainda existe; depois as chaves inteiras são filtradas.

  defp prepare_query(module, params, opts) do
    params =
      params
      |> stringfy_map()
      |> allow_sort_by_params(opts[:allow])
      |> deny_sort_by_params(opts[:deny])
      |> allow_params(opts[:allow])
      |> deny_params(opts[:deny])

    module
    |> build_start_query(params, opts)
    |> build_composers(module, params)
    |> build_sort_by_composers(module, params)
    |> build_end_query(module, params)
  end

  # Start query

  defp build_start_query(module, params, opts) do
    if start_query = opts[:start_query] do
      start_query
    else
      module.start_query(params)
    end
  end

  # Build composers

  defp build_composers(query, module, params) do
    Enum.reduce(params, query, fn f, query ->
      apply(module, :compose, [query, f, params])
    end)
  end

  # Build sort by composers
  #
  # Cada item da lista vira uma chamada própria, preservando a ordem informada.

  defp build_sort_by_composers(query, module, params) do
    params
    |> Map.get(Config.sort_param(), [])
    |> Enum.reduce(query, fn o, query ->
      apply(module, :compose, [query, {Config.sort_param(), o}, params])
    end)
  end

  # End query

  defp build_end_query(query, module, params) do
    module.end_query(query, params)
  end

  # Stringfy map
  #
  # Com a mesma chave em átomo e em string, prevalece a primeira enumerada.

  defp stringfy_map(map) do
    stringkeys = fn {k, v}, acc ->
      Map.put_new(acc, to_string(k), v)
    end

    Enum.reduce(map, %{}, stringkeys)
  end

  # Allow sort by params
  #
  # `sort_params -- sort_params -- allow` é a interseção entre os valores
  # recebidos e os permitidos, mantendo a ordem em que foram recebidos.

  defp allow_sort_by_params(params, nil), do: params

  defp allow_sort_by_params(params, allow) do
    allow
    |> Keyword.get(String.to_atom(Config.sort_param()))
    |> case do
      p when is_list(p) ->
        allow = Enum.map(p, &to_string/1)
        sort_params = params[Config.sort_param()] || []
        allowed_sort = sort_params -- (sort_params -- allow)
        Map.put(params, Config.sort_param(), allowed_sort)

      _ ->
        params
    end
  end

  # Deny sort by params

  defp deny_sort_by_params(params, nil), do: params

  defp deny_sort_by_params(params, deny) do
    deny
    |> Keyword.get(String.to_atom(Config.sort_param()))
    |> case do
      p when is_list(p) ->
        deny = Enum.map(p, &to_string/1)
        sort_params = params[Config.sort_param()] || []
        allowed_sort = sort_params -- deny

        Map.put(params, Config.sort_param(), allowed_sort)

      _ ->
        params
    end
  end

  # Allow params

  defp allow_params(params, nil), do: params

  defp allow_params(params, allow) do
    allow =
      Enum.map(allow, fn a ->
        case a do
          a when is_atom(a) -> to_string(a)
          a when is_binary(a) -> a
          {k, _} -> to_string(k)
          _ -> ""
        end
      end)

    Map.take(params, allow)
  end

  # deny params
  #
  # Uma tupla como `{:sort_by, [...]}` descarta a chave inteira.

  defp deny_params(params, nil), do: params

  defp deny_params(params, deny) do
    deny =
      Enum.map(deny, fn a ->
        case a do
          a when is_atom(a) -> to_string(a)
          a when is_binary(a) -> a
          {k, _} -> to_string(k)
          _ -> ""
        end
      end)

    Map.drop(params, deny)
  end
end
