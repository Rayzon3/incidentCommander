defmodule IncidentWebWeb.IncidentLive.Form do
  use IncidentWebWeb, :live_view

  alias IncidentWeb.Incidents
  alias IncidentWeb.Incidents.Incident

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div class="grid gap-6 xl:grid-cols-[0.85fr_1.15fr]">
        <section class="ic-hero-card rounded-[1.75rem] p-8">
          <p class="ic-label ic-label-cyan">Intake Console</p>
          <h1 class="mt-3 text-4xl font-bold tracking-[-0.02em] text-[#e4e1ed]">{@page_title}</h1>
          <p class="mt-4 max-w-xl text-sm leading-7 text-[#c7c4d7]">
            Submit logs from an application, CI pipeline, or Kubernetes workload for asynchronous AI triage.
          </p>

          <div class="mt-8 space-y-4">
            <div class="ic-card rounded-[1rem] px-4 py-4">
              <p class="ic-label">Workflow</p>
              <p class="mt-2 text-sm leading-6 text-[#e4e1ed]">
                Persist incident, enqueue Oban, analyze with the AI service, and push results back live.
              </p>
            </div>
            <div class="ic-terminal rounded-[1rem] px-4 py-4 text-[13px] leading-6">
              <p>source = manual | github_actions | kubernetes | docker | app_logs</p>
              <p>status = pending -> analyzing -> resolved | failed</p>
            </div>
          </div>
        </section>

        <section class="ic-card rounded-[1.75rem] p-7">
          <.form
            for={@form}
            id="incident-form"
            phx-change="validate"
            phx-submit="save"
            class="space-y-4"
          >
            <.input
              field={@form[:title]}
              type="text"
              label="Title"
              placeholder="API pod crashloop after config rollout"
            />
            <.input
              field={@form[:source]}
              type="select"
              label="Source"
              options={Enum.map(Incident.sources(), &{humanize_source(&1), &1})}
            />
            <.input
              field={@form[:raw_logs]}
              type="textarea"
              label="Raw Logs"
              rows="20"
              class="ic-textarea ic-mono text-[13px] leading-6 text-[#7de9ff]"
              placeholder="Paste stack traces, CI output, container logs, or kubectl errors here."
            />
            <footer class="flex flex-wrap items-center gap-3 pt-4">
              <.button phx-disable-with="Queueing..." variant="primary">Queue Incident</.button>
              <.button variant="secondary" navigate={return_path(@return_to, @incident)}>
                Cancel
              </.button>
            </footer>
          </.form>
        </section>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def mount(params, _session, socket) do
    {:ok,
     socket
     |> assign(:return_to, return_to(params["return_to"]))
     |> apply_action(socket.assigns.live_action, params)}
  end

  defp return_to("show"), do: "show"
  defp return_to(_), do: "index"

  defp apply_action(socket, :edit, %{"id" => id}) do
    incident = Incidents.get_incident!(id)

    socket
    |> assign(:page_title, "Edit Incident")
    |> assign(:incident, incident)
    |> assign(:form, to_form(Incidents.change_incident(incident)))
  end

  defp apply_action(socket, :new, _params) do
    incident = %Incident{}

    socket
    |> assign(:page_title, "New Incident")
    |> assign(:incident, incident)
    |> assign(:form, to_form(Incidents.change_incident(incident)))
  end

  @impl true
  def handle_event("validate", %{"incident" => incident_params}, socket) do
    changeset = Incidents.change_incident(socket.assigns.incident, incident_params)
    {:noreply, assign(socket, form: to_form(changeset, action: :validate))}
  end

  def handle_event("save", %{"incident" => incident_params}, socket) do
    save_incident(socket, socket.assigns.live_action, incident_params)
  end

  defp save_incident(socket, :edit, incident_params) do
    case Incidents.update_incident(socket.assigns.incident, incident_params) do
      {:ok, incident} ->
        {:noreply,
         socket
         |> put_flash(:info, "Incident updated successfully")
         |> push_navigate(to: return_path(socket.assigns.return_to, incident))}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, form: to_form(changeset))}
    end
  end

  defp save_incident(socket, :new, incident_params) do
    case Incidents.create_incident(incident_params) do
      {:ok, incident} ->
        {:noreply,
         socket
         |> put_flash(:info, "Incident queued for analysis")
         |> push_navigate(to: return_path("show", incident))}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, form: to_form(changeset))}
    end
  end

  defp return_path("index", _incident), do: ~p"/incidents"
  defp return_path("show", incident), do: ~p"/incidents/#{incident}"

  defp humanize_source(source) do
    source
    |> String.replace("_", " ")
    |> String.split()
    |> Enum.map_join(" ", &String.capitalize/1)
  end
end
