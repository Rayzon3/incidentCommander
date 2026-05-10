defmodule IncidentWebWeb.IncidentLive.Index do
  use IncidentWebWeb, :live_view

  alias IncidentWeb.Incidents

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div class="space-y-8">
        <section class="ic-hero-card rounded-[1.75rem] p-8 text-[#e4e1ed]">
          <div class="grid gap-6 xl:grid-cols-[1.2fr_0.8fr]">
            <div class="space-y-4">
              <p class="ic-label ic-label-cyan">Command Surface</p>
              <h1 class="max-w-3xl text-4xl font-bold leading-[1.05] tracking-[-0.02em]">
                Realtime incident diagnosis for logs, pipelines, and crashing workloads
              </h1>
              <p class="max-w-2xl text-sm leading-7 text-[#c7c4d7]">
                Create incidents from raw logs, let Oban trigger AI analysis, and watch the dashboard update live as root causes and remediation guidance arrive.
              </p>
              <div class="flex flex-wrap gap-3 pt-2">
                <.button variant="primary" navigate={~p"/incidents/new"}>
                  <.icon name="hero-plus" /> Launch Incident
                </.button>
                <.button variant="ghost" navigate={~p"/incidents"}>
                  <.icon name="hero-bolt" /> Watch Queue
                </.button>
              </div>
            </div>
            <div class="grid gap-4 sm:grid-cols-2">
              <div class="ic-card rounded-[1.25rem] px-5 py-4">
                <p class="ic-label">Open Incidents</p>
                <p class="mt-3 text-3xl font-semibold tracking-[-0.02em]">
                  {Enum.count(@incidents, &(&1.status != "resolved"))}
                </p>
                <p class="mt-2 text-sm text-[#c7c4d7]">Active issues still under command</p>
              </div>
              <div class="ic-card rounded-[1.25rem] px-5 py-4">
                <p class="ic-label">Critical</p>
                <p class="mt-3 text-3xl font-semibold tracking-[-0.02em] text-[#ffb4ab]">
                  {Enum.count(@incidents, &(&1.severity == "critical"))}
                </p>
                <p class="mt-2 text-sm text-[#c7c4d7]">P0 and immediate attention incidents</p>
              </div>
            </div>
          </div>
        </section>

        <.header>
          Incident Queue
          <:actions>
            <.button variant="ghost" navigate={~p"/incidents/new"}>
              <.icon name="hero-plus" /> New Incident
            </.button>
          </:actions>
          <:subtitle>
            High-density queue view for live operational status, severity, and source attribution.
          </:subtitle>
        </.header>

        <.table
          id="incidents"
          rows={@streams.incidents}
          row_click={fn {_id, incident} -> JS.navigate(~p"/incidents/#{incident}") end}
        >
          <:col :let={{_id, incident}} label="Title">
            <div class="space-y-1">
              <p class="font-semibold text-[#e4e1ed]">{incident.title}</p>
              <p class="text-xs text-[#908fa0]">{String.slice(incident.id, 0, 8)}...</p>
            </div>
          </:col>
          <:col :let={{_id, incident}} label="Source">
            <span class="rounded-full bg-[#34343d] px-3 py-1 text-xs font-medium text-[#c7c4d7]">
              {incident.source}
            </span>
          </:col>
          <:col :let={{_id, incident}} label="Severity">
            <span class={severity_class(incident.severity)}>{incident.severity || "pending"}</span>
          </:col>
          <:col :let={{_id, incident}} label="Status">
            <span class={status_class(incident.status)}>{incident.status}</span>
          </:col>
          <:col :let={{_id, incident}} label="Created">
            {Calendar.strftime(incident.inserted_at, "%Y-%m-%d %H:%M")}
          </:col>
          <:action :let={{_id, incident}}>
            <.link
              navigate={~p"/incidents/#{incident}"}
              class="ic-mono text-sm font-medium text-[#4cd7f6]"
            >
              View details
            </.link>
          </:action>
        </.table>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Incidents.subscribe()

    incidents = list_incidents()

    {:ok,
     socket
     |> assign(:page_title, "Incident Queue")
     |> assign(:incidents, incidents)
     |> stream(:incidents, incidents)}
  end

  @impl true
  def handle_info({_event, incident}, socket) do
    incidents = upsert(socket.assigns.incidents, incident)

    {:noreply,
     socket
     |> assign(:incidents, incidents)
     |> stream_insert(:incidents, incident, at: 0)}
  end

  defp list_incidents() do
    Incidents.list_incidents()
  end

  defp upsert(incidents, incident) do
    incidents
    |> Enum.reject(&(&1.id == incident.id))
    |> List.insert_at(0, incident)
  end

  defp status_class("resolved"),
    do: "ic-status bg-[#123f31] text-[#78f0c6]"

  defp status_class("failed"),
    do: "ic-status bg-[#4a171d] text-[#ffb4ab]"

  defp status_class("analyzing"),
    do: "ic-status bg-[#49370f] text-[#ffd166]"

  defp status_class(_),
    do: "ic-status bg-[#34343d] text-[#c7c4d7]"

  defp severity_class("critical"),
    do: "ic-status bg-[#93000a] text-[#ffdad6] ic-glow-primary"

  defp severity_class("high"),
    do: "ic-status bg-[#703700] text-[#ffdcc5]"

  defp severity_class("medium"),
    do: "ic-status bg-[#4f3e15] text-[#ffcb66]"

  defp severity_class("low"),
    do: "ic-status bg-[#123f31] text-[#78f0c6]"

  defp severity_class(_),
    do: "ic-status bg-[#34343d] text-[#c7c4d7]"
end
