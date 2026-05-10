defmodule IncidentWeb.Workers.AnalyzeIncidentWorker do
  @moduledoc false

  use Oban.Worker, queue: :incident_analysis, max_attempts: 3

  alias IncidentWeb.AIClient
  alias IncidentWeb.Incidents

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"incident_id" => incident_id}}) do
    incident = Incidents.get_incident!(incident_id)
    {:ok, incident} = Incidents.mark_analyzing(incident)

    case AIClient.analyze_incident(incident) do
      {:ok, payload} ->
        attrs = %{
          summary: payload["summary"],
          root_cause: payload["root_cause"],
          severity: payload["severity"],
          suggested_fixes: payload["suggested_fixes"] || [],
          commands_to_run: payload["commands_to_run"] || [],
          tags: payload["tags"] || [],
          error_message: nil
        }

        case Incidents.resolve_incident(incident, attrs) do
          {:ok, _incident} -> :ok
          {:error, changeset} -> {:error, inspect(changeset.errors)}
        end

      {:error, reason} ->
        _ = Incidents.fail_incident(incident, reason)
        {:error, reason}
    end
  end
end
