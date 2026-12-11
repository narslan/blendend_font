defmodule BlendendFont.Application do
  @moduledoc false
  use Application

  @impl true
  def start(_type, _args) do
    children = [
      BlendendFont.Registry
    ]

    opts = [strategy: :one_for_one, name: BlendendFont.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
