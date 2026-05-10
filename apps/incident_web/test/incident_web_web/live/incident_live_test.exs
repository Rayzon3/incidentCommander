defmodule IncidentWeb.IncidentLiveTest do
  use IncidentWeb.ConnCase

  import Phoenix.LiveViewTest
  import IncidentWeb.IncidentsFixtures

  @create_attrs %{title: "some title", source: "manual", raw_logs: "fatal: database timeout"}
  @update_attrs %{
    title: "some updated title",
    source: "kubernetes",
    raw_logs: "CrashLoopBackOff on api"
  }
  @invalid_attrs %{title: nil, source: nil, raw_logs: nil}
  defp create_incident(_) do
    incident = incident_fixture()

    %{incident: incident}
  end

  describe "Index" do
    setup [:create_incident]

    test "lists all incidents", %{conn: conn, incident: incident} do
      {:ok, _index_live, html} = live(conn, ~p"/incidents")

      assert html =~ "Incident Queue"
      assert html =~ incident.title
    end

    test "saves new incident", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/incidents")

      assert {:ok, form_live, _} =
               index_live
               |> element("a", "New Incident")
               |> render_click()
               |> follow_redirect(conn, ~p"/incidents/new")

      assert render(form_live) =~ "New Incident"

      assert form_live
             |> form("#incident-form", incident: @invalid_attrs)
             |> render_change() =~ "can&#39;t be blank"

      assert {:ok, index_live, _html} =
               form_live
               |> form("#incident-form", incident: @create_attrs)
               |> render_submit()
               |> follow_redirect(conn, ~p"/incidents")

      html = render(index_live)
      assert html =~ "Incident queued for analysis"
      assert html =~ "some title"
    end

    test "updates incident in listing", %{conn: conn, incident: incident} do
      {:ok, index_live, _html} = live(conn, ~p"/incidents")

      assert {:ok, form_live, _html} =
               index_live
               |> element("#incidents-#{incident.id} a", "Edit")
               |> render_click()
               |> follow_redirect(conn, ~p"/incidents/#{incident}/edit")

      assert render(form_live) =~ "Edit Incident"

      assert form_live
             |> form("#incident-form", incident: @invalid_attrs)
             |> render_change() =~ "can&#39;t be blank"

      assert {:ok, index_live, _html} =
               form_live
               |> form("#incident-form", incident: @update_attrs)
               |> render_submit()
               |> follow_redirect(conn, ~p"/incidents")

      html = render(index_live)
      assert html =~ "Incident updated successfully"
      assert html =~ "some updated title"
    end
  end

  describe "Show" do
    setup [:create_incident]

    test "displays incident", %{conn: conn, incident: incident} do
      {:ok, _show_live, html} = live(conn, ~p"/incidents/#{incident}")

      assert html =~ incident.title
      assert html =~ incident.title
    end

    test "updates incident and returns to show", %{conn: conn, incident: incident} do
      {:ok, show_live, _html} = live(conn, ~p"/incidents/#{incident}")

      assert {:ok, form_live, _} =
               show_live
               |> element("a", "Edit")
               |> render_click()
               |> follow_redirect(conn, ~p"/incidents/#{incident}/edit?return_to=show")

      assert render(form_live) =~ "Edit Incident"

      assert form_live
             |> form("#incident-form", incident: @invalid_attrs)
             |> render_change() =~ "can&#39;t be blank"

      assert {:ok, show_live, _html} =
               form_live
               |> form("#incident-form", incident: @update_attrs)
               |> render_submit()
               |> follow_redirect(conn, ~p"/incidents/#{incident}")

      html = render(show_live)
      assert html =~ "Incident updated successfully"
      assert html =~ "some updated title"
    end
  end
end
