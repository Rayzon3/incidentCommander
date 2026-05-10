defmodule IncidentWeb.Incidents.Incident do
  use Ecto.Schema
  import Ecto.Changeset

  @sources ~w(manual github_actions kubernetes docker app_logs)
  @statuses ~w(pending analyzing resolved failed)
  @severities ~w(low medium high critical)

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "incidents" do
    field :title, :string
    field :source, :string
    field :raw_logs, :string
    field :status, :string
    field :severity, :string
    field :summary, :string
    field :root_cause, :string
    field :suggested_fixes, {:array, :string}, default: []
    field :commands_to_run, {:array, :string}, default: []
    field :tags, {:array, :string}, default: []
    field :error_message, :string

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(incident, attrs) do
    incident
    |> cast(attrs, [
      :title,
      :source,
      :raw_logs,
      :status,
      :severity,
      :summary,
      :root_cause,
      :suggested_fixes,
      :commands_to_run,
      :tags,
      :error_message
    ])
    |> validate_required([:title, :source, :raw_logs, :status])
    |> validate_inclusion(:source, @sources)
    |> validate_inclusion(:status, @statuses)
    |> validate_inclusion(:severity, @severities)
  end

  def sources, do: @sources
  def statuses, do: @statuses
  def severities, do: @severities
end
