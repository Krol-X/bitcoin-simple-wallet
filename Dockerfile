FROM ghcr.io/jdx/mise:2026.10.4-debian

RUN apt-get update \
  && apt-get install -y --no-install-recommends build-essential libssl-dev \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY mise.toml Gemfile Gemfile.lock bitcoin_simple_wallet.gemspec ./
COPY bin/setup ./bin/

COPY lib/bitcoin_simple_wallet/version.rb ./lib/bitcoin_simple_wallet/version.rb
RUN mise trust && mise install && mise exec -- bin/setup

COPY . .

ENTRYPOINT ["mise", "exec", "--", "bundle", "exec", "ruby", "exe/bitcoin_simple_wallet"]
