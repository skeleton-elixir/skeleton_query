defmodule Skeleton.Query.Config do
  @moduledoc """
  Reads the configuration of the `:skeleton_query` application.

      config :skeleton_query,
        repo: App.Repo,
        sort_param: "sort_by"

  ## Keys

    * `:repo` - default `Ecto.Repo` of query modules. It is read when each module is
      compiled, so recompile (`mix compile --force`) after changing it.
    * `:sort_param` - name of the sort parameter. Accepts an atom or a string.
      Default: `"sort_by"`. It is read at runtime.
  """

  @doc """
  Returns the configured default Repo, or `nil`.
  """
  @spec repo() :: module() | nil
  def repo, do: config(:repo)

  @doc """
  Returns the name of the sort parameter, always as a string.

  Without configuration, returns `"sort_by"`.
  """
  @spec sort_param() :: String.t()
  def sort_param, do: to_string(config(:sort_param, "sort_by"))

  @doc """
  Reads `key` from the `:skeleton_query` application, returning `default` if it does not exist.

      Skeleton.Query.Config.config(:repo)
      Skeleton.Query.Config.config(:sort_param, "sort_by")
  """
  @spec config(atom(), term()) :: term()
  def config(key, default \\ nil) do
    Application.get_env(:skeleton_query, key, default)
  end
end
