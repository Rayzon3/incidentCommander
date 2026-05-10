defmodule IncidentWeb.IncidentsFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `IncidentWeb.Incidents` context.
  """

  @doc """
  Generate a incident.
  """
  def incident_fixture(attrs \\ %{}) do
    {:ok, incident} =
      attrs
      |> Enum.into(%{
        commands_to_run: ["kubectl logs api-0"],
        error_message: nil,
        raw_logs: "some raw_logs",
        root_cause: "Database connection pool exhausted",
        severity: "medium",
        source: "manual",
        status: "pending",
        suggested_fixes: ["Restart the worker pool"],
        summary: "Workers are timing out while talking to Postgres",
        tags: ["database", "timeout"],
        title: "some title"
      })
      |> IncidentWeb.Incidents.create_incident()

    incident
  end
end
