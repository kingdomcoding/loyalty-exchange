defmodule LoyaltyExchange.Release do
  @app :loyalty_exchange

  def migrate do
    load_app()
    for repo <- repos() do
      {:ok, _, _} = Ecto.Migrator.with_repo(repo, &Ecto.Migrator.run(&1, :up, all: true))
    end
  end

  def seed do
    load_app()
    for repo <- repos() do
      {:ok, _, _} = Ecto.Migrator.with_repo(repo, fn _repo ->
        Code.eval_file(Path.join(:code.priv_dir(@app) |> to_string(), "repo/seeds.exs"))
      end)
    end
  end

  defp load_app do
    Application.load(@app)
    Application.ensure_all_started(@app)
  end

  defp repos, do: Application.fetch_env!(@app, :ecto_repos)
end
