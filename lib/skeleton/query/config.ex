defmodule Skeleton.Query.Config do
  @moduledoc """
  Leitura da configuração da aplicação `:skeleton_query`.

      config :skeleton_query,
        repo: App.Repo,
        sort_param: "sort_by"

  ## Chaves

    * `:repo` - `Ecto.Repo` padrão dos módulos de query. É lido na compilação de cada
      módulo, portanto recompile (`mix compile --force`) depois de alterá-lo.
    * `:sort_param` - nome do parâmetro de ordenação. Aceita átomo ou string.
      Padrão: `"sort_by"`. É lido em tempo de execução.
  """

  @doc """
  Devolve o Repo padrão configurado, ou `nil`.
  """
  @spec repo() :: module() | nil
  def repo, do: config(:repo)

  @doc """
  Devolve o nome do parâmetro de ordenação, sempre como string.

  Sem configuração, o retorno é `"sort_by"`.
  """
  @spec sort_param() :: String.t()
  def sort_param, do: to_string(config(:sort_param, "sort_by"))

  @doc """
  Lê a chave `key` da aplicação `:skeleton_query`, devolvendo `default` se não existir.

      Skeleton.Query.Config.config(:repo)
      Skeleton.Query.Config.config(:sort_param, "sort_by")
  """
  @spec config(atom(), term()) :: term()
  def config(key, default \\ nil) do
    Application.get_env(:skeleton_query, key, default)
  end
end
