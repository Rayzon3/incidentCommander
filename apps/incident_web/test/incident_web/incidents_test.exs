defmodule IncidentWeb.IncidentsTest do
  use IncidentWeb.DataCase

  alias IncidentWeb.Incidents

  describe "incidents" do
    alias IncidentWeb.Incidents.Incident

    import IncidentWeb.IncidentsFixtures

    @invalid_attrs %{status: nil, title: nil, source: nil, raw_logs: nil}

    test "list_incidents/0 returns all incidents" do
      incident = incident_fixture()
      assert Incidents.list_incidents() == [incident]
    end

    test "get_incident!/1 returns the incident with given id" do
      incident = incident_fixture()
      assert Incidents.get_incident!(incident.id) == incident
    end

    test "create_incident/1 with valid data creates a incident" do
      valid_attrs = %{
        title: "some title",
        source: "manual",
        raw_logs: "some raw_logs",
        summary: "some summary",
        root_cause: "some root_cause",
        severity: "high",
        tags: ["ci"],
        suggested_fixes: ["rerun workflow"],
        commands_to_run: ["gh run view"]
      }

      assert {:ok, %Incident{} = incident} = Incidents.create_incident(valid_attrs)
      assert incident.status == "pending"
      assert incident.title == "some title"
      assert incident.source == "manual"
      assert incident.severity == "high"
      assert incident.tags == ["ci"]
      assert incident.summary == "some summary"
      assert incident.error_message == nil
      assert incident.raw_logs == "some raw_logs"
      assert incident.root_cause == "some root_cause"
      assert incident.suggested_fixes == ["rerun workflow"]
      assert incident.commands_to_run == ["gh run view"]
    end

    test "create_incident/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Incidents.create_incident(@invalid_attrs)
    end

    test "update_incident/2 with valid data updates the incident" do
      incident = incident_fixture()

      update_attrs = %{
        status: "resolved",
        title: "some updated title",
        source: "kubernetes",
        severity: "critical",
        tags: ["k8s"],
        summary: "some updated summary",
        error_message: nil,
        raw_logs: "some updated raw_logs",
        root_cause: "some updated root_cause",
        suggested_fixes: ["roll back deployment"],
        commands_to_run: ["kubectl rollout undo deployment/api"]
      }

      assert {:ok, %Incident{} = incident} = Incidents.update_incident(incident, update_attrs)
      assert incident.status == "resolved"
      assert incident.title == "some updated title"
      assert incident.source == "kubernetes"
      assert incident.severity == "critical"
      assert incident.tags == ["k8s"]
      assert incident.summary == "some updated summary"
      assert incident.error_message == nil
      assert incident.raw_logs == "some updated raw_logs"
      assert incident.root_cause == "some updated root_cause"
      assert incident.suggested_fixes == ["roll back deployment"]
      assert incident.commands_to_run == ["kubectl rollout undo deployment/api"]
    end

    test "update_incident/2 with invalid data returns error changeset" do
      incident = incident_fixture()
      assert {:error, %Ecto.Changeset{}} = Incidents.update_incident(incident, @invalid_attrs)
      assert incident == Incidents.get_incident!(incident.id)
    end

    test "delete_incident/1 deletes the incident" do
      incident = incident_fixture()
      assert {:ok, %Incident{}} = Incidents.delete_incident(incident)
      assert_raise Ecto.NoResultsError, fn -> Incidents.get_incident!(incident.id) end
    end

    test "change_incident/1 returns a incident changeset" do
      incident = incident_fixture()
      assert %Ecto.Changeset{} = Incidents.change_incident(incident)
    end
  end
end
