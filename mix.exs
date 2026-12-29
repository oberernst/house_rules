defmodule HouseRules.MixProject do
  use Mix.Project

  @version "0.1.2"
  @source_url "https://github.com/oberernst/house_rules"

  def project do
    [
      app: :house_rules,
      version: @version,
      elixir: "~> 1.16",
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps(),
      description: "Credo checks for house style: code clauses and comment conventions",
      source_url: @source_url
    ]
  end

  def application do
    [extra_applications: []]
  end

  defp deps do
    [{:credo, "~> 1.7.19"}]
  end

  # Credo's task loads only paths, so the checks join the code path once the
  # project compiles.
  defp aliases do
    [credo: ["compile", "credo"]]
  end
end
