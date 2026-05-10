defmodule IncidentWeb.Repo.Migrations.CreateIncidents do
  use Ecto.Migration

  def change do
    execute("CREATE EXTENSION IF NOT EXISTS vector", "DROP EXTENSION IF EXISTS vector")

    create table(:incidents, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :title, :text, null: false
      add :source, :text, null: false
      add :raw_logs, :text, null: false
      add :status, :text, null: false, default: "pending"
      add :severity, :string
      add :summary, :text
      add :root_cause, :text
      add :suggested_fixes, {:array, :text}, null: false, default: []
      add :commands_to_run, {:array, :text}, null: false, default: []
      add :tags, {:array, :text}, null: false, default: []
      add :error_message, :text

      timestamps(type: :utc_datetime)
    end

    create index(:incidents, [:status])
    create index(:incidents, [:source])
    create index(:incidents, [:severity])
  end
end
