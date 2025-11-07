FROM elixir:1.18.4-otp-27-alpine

COPY . /app
WORKDIR /app

RUN mix deps.get
RUN mix compile
RUN MIX_ENV=prod mix release

CMD ["./_build/prod/rel/redis_bucket/bin/redis_bucket", "start"]
