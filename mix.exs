defmodule BlendendFont.MixProject do
  use Mix.Project

  def project do
    [
      app: :blendend_font,
      version: "0.1.0",
      elixir: "~> 1.21-dev",
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  def application do
    [
      extra_applications: [:logger],
      mod: {BlendendFont.Application, []}
    ]
  end

  defp deps do
    [
      {:blendend, "~> 0.3.7"}
    ]
  end
end
