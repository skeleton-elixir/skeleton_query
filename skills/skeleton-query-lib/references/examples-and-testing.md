[English](examples-and-testing.md) | [Português (Brasil)](examples-and-testing.pt-BR.md)

# Complete example and tests

Domain: users and posts of an organization. Assumes `App.Repo`, the configuration and the
`App.Query` macro described in `SKILL.md`.

## Migration and schemas

```elixir
# priv/repo/migrations/20260101000000_create_blog.exs
defmodule App.Repo.Migrations.CreateBlog do
  use Ecto.Migration

  def change do
    create table(:users, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :org_id, :binary_id, null: false
      add :name, :string
      add :admin, :boolean, default: false, null: false
      add :deleted_at, :utc_datetime
      timestamps()
    end

    create table(:posts, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :user_id, references(:users, type: :binary_id), null: false
      add :title, :string
      timestamps()
    end
  end
end
```

```elixir
# lib/app/accounts/user.ex
defmodule App.Accounts.User do
  use Ecto.Schema

  @primary_key {:id, :binary_id, autogenerate: true}

  schema "users" do
    field :org_id, :binary_id
    field :name, :string
    field :admin, :boolean, default: false
    field :deleted_at, :utc_datetime
    has_many :posts, App.Blog.Post
    timestamps()
  end
end
```

```elixir
# lib/app/blog/post.ex
defmodule App.Blog.Post do
  use Ecto.Schema

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "posts" do
    field :title, :string
    belongs_to :user, App.Accounts.User
    timestamps()
  end
end
```

## Query with filters, search, `nil`, sorting and preload

```elixir
# lib/app/accounts/user_query.ex
defmodule App.Accounts.UserQuery do
  use App.Query

  alias App.Accounts.User

  def start_query(_params), do: from(u in User, as: :user)

  def compose(query, {"id", id}, _params), do: where(query, [user: u], u.id == ^id)

  def compose(query, {"admin", admin}, _params), do: where(query, [user: u], u.admin == ^admin)

  # The nil clause comes before the generic one for the same parameter
  def compose(query, {"deleted_at", nil}, _params),
    do: where(query, [user: u], is_nil(u.deleted_at))

  # An empty search does not filter
  def compose(query, {"search", term}, _params) when term in [nil, ""], do: query

  def compose(query, {"search", term}, _params) do
    where(query, [user: u], ilike(u.name, ^"%#{escape_like(term)}%"))
  end

  def compose(query, {"preload", preloads}, _params), do: preload(query, ^preloads)

  def compose(query, {"sort_by", "name"}, _params), do: order_by(query, [user: u], asc: u.name)

  def compose(query, {"sort_by", "name_desc"}, _params),
    do: order_by(query, [user: u], desc: u.name)

  def end_query(query, _params), do: order_by(query, [user: u], asc: u.id)

  defp escape_like(term), do: String.replace(term, ["\\", "%", "_"], &("\\" <> &1))
end
```

`preload` is an ordinary parameter: do not include it in the `allow` of calls with user
data; add it in code.

## Query with a join

```elixir
# lib/app/blog/post_query.ex
defmodule App.Blog.PostQuery do
  use App.Query

  alias App.Blog.Post

  def start_query(_params), do: from(p in Post, as: :post)

  def compose(query, {"title", title}, _params), do: where(query, [post: p], p.title == ^title)

  def compose(query, {"user_admin", admin}, _params) do
    query
    |> join_user()
    |> where([user: u], u.admin == ^admin)
  end

  def compose(query, {"sort_by", "user_name"}, _params) do
    query
    |> join_user()
    |> order_by([user: u], asc: u.name)
  end

  defp join_user(query) do
    if has_named_binding?(query, :user) do
      query
    else
      join(query, :inner, [post: p], u in assoc(p, :user), as: :user)
    end
  end
end
```

## Context: request parameters, mandatory scope and pagination

```elixir
# lib/app/accounts.ex
defmodule App.Accounts do
  import Ecto.Query

  alias App.Accounts.{User, UserQuery}
  alias App.Repo

  @allow [:admin, :search, sort_by: [:name, :name_desc]]

  def list_users(org_id, params, page \\ 1, per_page \\ 20) do
    opts = [allow: @allow, start_query: scope(org_id)]

    entries =
      params
      |> UserQuery.build_query(opts)
      |> limit(^per_page)
      |> offset(^((page - 1) * per_page))
      |> Repo.all()

    %{entries: entries, total: UserQuery.aggregate(params, :count, :id, opts)}
  end

  # The scope does not depend on the received parameters, so it cannot be removed
  defp scope(org_id), do: from(u in User, as: :user, where: u.org_id == ^org_id)
end
```

## Tests

The tests use a real database with the Ecto Sandbox. `test/test_helper.exs` needs
`ExUnit.start()` and `Ecto.Adapters.SQL.Sandbox.mode(App.Repo, :manual)`.

```elixir
# test/support/data_case.ex
defmodule App.DataCase do
  use ExUnit.CaseTemplate

  using do
    quote do
      alias App.Repo
      import Ecto.Query
    end
  end

  setup tags do
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(App.Repo, shared: not tags[:async])
    on_exit(fn -> Ecto.Adapters.SQL.Sandbox.stop_owner(pid) end)
    :ok
  end
end
```

```elixir
# test/app/accounts/user_query_test.exs
defmodule App.Accounts.UserQueryTest do
  use App.DataCase, async: true

  alias App.Accounts
  alias App.Accounts.{User, UserQuery}
  alias App.Blog.{Post, PostQuery}

  setup do
    org_id = Ecto.UUID.generate()
    ana = Repo.insert!(%User{org_id: org_id, name: "Ana", admin: true})
    bia = Repo.insert!(%User{org_id: org_id, name: "Bia"})
    other = Repo.insert!(%User{org_id: Ecto.UUID.generate(), name: "Other"})

    %{org_id: org_id, ana: ana, bia: bia, other: other}
  end

  test "filters by parameter", %{ana: ana} do
    assert UserQuery.one(%{admin: true}).id == ana.id
  end

  test "ignores a parameter without a clause" do
    assert length(UserQuery.all(%{unknown: 1})) == 3
  end

  test "sorts by the list", %{ana: ana, bia: bia, other: other} do
    ids = UserQuery.all(%{sort_by: ["name_desc"]}) |> Enum.map(& &1.id)
    assert ids == [other.id, bia.id, ana.id]
  end

  test "handles nil and empty search" do
    assert length(UserQuery.all(%{deleted_at: nil, search: ""})) == 3
  end

  test "searches escaping wildcards" do
    assert UserQuery.all(%{search: "%"}) == []
    assert [%{name: "Ana"}] = UserQuery.all(%{search: "an"})
  end

  test "preloads", %{ana: ana} do
    assert UserQuery.one(%{id: ana.id, preload: [:posts]}).posts == []
  end

  test "allow discards filters that are not allowed" do
    assert length(UserQuery.all(%{admin: true}, allow: [:search])) == 3
  end

  test "joins the table only once", %{ana: ana, bia: bia} do
    Repo.insert!(%Post{user_id: ana.id, title: "A"})
    Repo.insert!(%Post{user_id: bia.id, title: "B"})

    assert [%{title: "A"}] = PostQuery.all(%{user_admin: true, sort_by: ["user_name"]})
  end

  test "paginates within the scope", %{org_id: org_id, ana: ana} do
    params = %{"sort_by" => ["name"], "org_id" => "ignored"}

    assert %{entries: [first], total: 2} = Accounts.list_users(org_id, params, 1, 1)
    assert first.id == ana.id
  end
end
```

For each module, test: each `compose/3` clause, each sort value, `end_query/2` and the
`allow` list used with user data. Since an unknown parameter is ignored, a typo only
shows up if the test checks that the result was **filtered**.
