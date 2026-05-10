defmodule IncidentWeb.Repo do
  use Ecto.Repo,
    otp_app: :incident_web,
    adapter: Ecto.Adapters.Postgres
end
