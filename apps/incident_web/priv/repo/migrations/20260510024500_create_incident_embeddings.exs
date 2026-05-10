defmodule IncidentWeb.Repo.Migrations.CreateIncidentEmbeddings do
  use Ecto.Migration

  def change do
    create table(:incident_embeddings, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :incident_id, references(:incidents, type: :binary_id, on_delete: :delete_all),
        null: false

      add :content, :text, null: false
      add :embedding, :"vector(1536)", null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:incident_embeddings, [:incident_id])
  end
end
