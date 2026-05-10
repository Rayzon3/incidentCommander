defmodule IncidentWeb.Incidents do
  @moduledoc """
  The Incidents context.
  """

  import Ecto.Query, warn: false
  alias Ecto.Multi
  alias IncidentWeb.Repo

  alias IncidentWeb.Incidents.Incident
  alias IncidentWeb.Workers.AnalyzeIncidentWorker

  @topic "incidents"

  def subscribe, do: Phoenix.PubSub.subscribe(IncidentWeb.PubSub, @topic)

  def subscribe(incident_id),
    do: Phoenix.PubSub.subscribe(IncidentWeb.PubSub, "#{@topic}:#{incident_id}")

  def list_incidents do
    Incident
    |> order_by([incident], desc: incident.inserted_at)
    |> Repo.all()
  end

  def get_incident!(id), do: Repo.get!(Incident, id)

  def create_incident(attrs) do
    Multi.new()
    |> Multi.insert(:incident, Incident.changeset(%Incident{}, create_attrs(attrs)))
    |> Multi.insert(:job, fn %{incident: incident} ->
      AnalyzeIncidentWorker.new(%{"incident_id" => incident.id})
    end)
    |> Repo.transaction()
    |> case do
      {:ok, %{incident: incident}} ->
        broadcast(:incident_created, incident)
        {:ok, incident}

      {:error, :incident, changeset, _changes} ->
        {:error, changeset}

      {:error, :job, reason, _changes} ->
        {:error, reason}
    end
  end

  def update_incident(%Incident{} = incident, attrs) do
    incident
    |> Incident.changeset(attrs)
    |> Repo.update()
    |> broadcast_result(:incident_updated)
  end

  def delete_incident(%Incident{} = incident) do
    Repo.delete(incident)
  end

  def mark_analyzing(%Incident{} = incident) do
    update_incident(incident, %{status: "analyzing", error_message: nil})
  end

  def resolve_incident(%Incident{} = incident, attrs) do
    update_incident(incident, Map.merge(attrs, %{status: "resolved"}))
  end

  def fail_incident(%Incident{} = incident, reason) do
    update_incident(incident, %{
      status: "failed",
      error_message: to_string(reason)
    })
  end

  def change_incident(%Incident{} = incident, attrs \\ %{}) do
    Incident.changeset(incident, attrs)
  end

  defp create_attrs(attrs) do
    attrs =
      Enum.reduce(attrs, %{}, fn
        {key, value}, acc when is_atom(key) ->
          Map.put(acc, key, value)

        {key, value}, acc when is_binary(key) ->
          atom_key =
            try do
              String.to_existing_atom(key)
            rescue
              ArgumentError -> key
            end

          Map.put(acc, atom_key, value)
      end)

    attrs
    |> Map.put(:status, "pending")
    |> Map.put_new(:severity, "medium")
    |> Map.put_new(:summary, nil)
    |> Map.put_new(:root_cause, nil)
    |> Map.put_new(:suggested_fixes, [])
    |> Map.put_new(:commands_to_run, [])
    |> Map.put_new(:tags, [])
    |> Map.put_new(:error_message, nil)
  end

  defp broadcast_result({:ok, incident}, event) do
    broadcast(event, incident)
    {:ok, incident}
  end

  defp broadcast_result(error, _event), do: error

  defp broadcast(event, incident) do
    Phoenix.PubSub.broadcast(IncidentWeb.PubSub, @topic, {event, incident})
    Phoenix.PubSub.broadcast(IncidentWeb.PubSub, "#{@topic}:#{incident.id}", {event, incident})
  end
end
