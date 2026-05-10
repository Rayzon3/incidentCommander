FROM hexpm/elixir:1.16.2-erlang-26.1.1-debian-bookworm-20260202-slim

ENV MIX_ENV=dev

RUN apt-get update && apt-get install -y --no-install-recommends \
  build-essential \
  curl \
  git \
  inotify-tools \
  postgresql-client \
  watchman \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app

RUN mix local.hex --force && mix local.rebar --force

COPY . /app

CMD ["sh", "-c", "mix deps.get && mix ecto.create && mix ecto.migrate && mix phx.server"]
