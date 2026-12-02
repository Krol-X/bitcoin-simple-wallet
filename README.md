# BitcoinSimpleWallet

A minimal Bitcoin signet wallet for the command line, with one-shot commands and an interactive mode.
Generates a key, shows the address and balance, builds and broadcasts
P2WPKH transactions via the mempool.space API.

> **v2.0.1** is the current development line: same feature set as
> [`v1.0`](https://github.com/Krol-X/bitcoin-simple-wallet/tree/v1.0) (encrypted storage, signet send flow),
> rebuilt on bitcoinrb with a provider-injected Esplora API, BIP-84 derivation and PSBT signing.

## Architecture

Layered, provider-agnostic design:

- **CLI** (`exe/bitcoin_simple_wallet`) — option parsing, passphrase prompt, output. No business logic. No flags enters **Interactive** mode (`BitcoinSimpleWallet::Interactive`): a REPL with `balance` / `send` / `receive` / `help` / `quit`, where any unambiguous prefix works (`bal`, `sen`, `q`). The passphrase is read once per session and never written to disk.
- **Wallet** (`BitcoinSimpleWallet::Wallet`) — facade the CLI talks to: key derivation (BIP-84, `m/84'/coin'/0'/0/0`), balance/UTXO delegation, send flow orchestration.
- **Providers** (`Providers::Base`, `Providers::Esplora`) — read-only blockchain data and broadcast over an Esplora HTTP API (mempool.space by default, works with blockstream.info / self-hosted electrs). Fails fast with domain `Error`.
- **Interactive** — `receive` renders an ASCII QR code (rqrcode gem, no block glyphs: safe on any terminal encoding).
- **Keys::Store** — the seed never touches disk in plaintext: first run generates a BIP-39 mnemonic (24 words, shown once), stored AES-256-GCM-encrypted in `storage/wallet.key` (mode 0600, PBKDF2-HMAC-SHA512, 210k rounds, via bitcoinrb `Bitcoin::Wallet::MasterKey`).
- **TransactionBuilder / UtxoSelector / FeeRate** — UTXO selection (largest-first, dust-aware), fee tier pick (`hourFee`, sat/vB), PSBT signing (SIGHASH_ALL, native SegWit), broadcast via the provider. Driven by `SendPlan` — an immutable "payment order" between the pure planning phase and the bitcoinrb execution phase.
- **Amount** — BTC↔sats parsing/formatting in Integer math only (no Float).
- **Config** — signet by default; override with `BSW_NETWORK` (signet/testnet/testnet4/mainnet), `BSW_API_BASE_URL`, `BSW_STORAGE_DIR`.

### Configuration

| Variable           | Default                                   | Purpose                          |
|--------------------|-------------------------------------------|----------------------------------|
| `BSW_NETWORK`      | `signet`                                  | signet / testnet / testnet4 / mainnet |
| `BSW_API_BASE_URL` | per-network mempool.space URL             | Esplora-compatible endpoint      |
| `BSW_STORAGE_DIR`  | `./storage`                               | where `wallet.key` lives         |
| `BSW_PASSPHRASE`   | *(unset — interactive prompt)*            | passphrase for non-interactive runs |

### Usage

Shell:

```bash
bundle exec ruby exe/bitcoin_simple_wallet                  # interactive mode (REPL)
bundle exec ruby exe/bitcoin_simple_wallet -a               # create/unlock wallet, address + balance (sats)
bundle exec ruby exe/bitcoin_simple_wallet -s ADDRESS 0.001 # send 0.001 sBTC (segwit, hourFee)
bundle exec ruby exe/bitcoin_simple_wallet -h               # help
```

Inside the REPL: `balance` (address + balance), `receive` (address + ASCII QR code),
`send [ADDRESS] [BTC]` (prompts for what's missing), `help`, `quit`.
Any unambiguous command prefix works (`bal`, `sen`, `q`, ...). The passphrase
is asked once at the start of the session.

Docker:

```bash
docker compose build
docker compose run --rm wallet                  # interactive mode (REPL), tty enabled
docker compose run --rm wallet -a               # address and balance
docker compose run --rm wallet -s ADDRESS 0.001 # send
```

First `-a` run prints a new 24-word recovery phrase **once** — back it up;
it cannot be recovered or shown again. `storage/wallet.key` is gitignored.

## Known limitations

- **Gap-limit 0.** UTXOs are spent only from the first receiving address (`m/84'/…/0/0`);
  the change address (`m/84'/…/1/0`) is **not rescanned**, so change outputs become invisible
  to subsequent sends. A complete wallet would scan indexes up to a gap limit.
- Single account, single receiving/change address index; no address discovery.
- Fee tier is fixed to `hourFee` from the provider (sat/vB); no manual fee override.
- UTXO selection is largest-first with dust awareness; no coin control.
- Signet by default. `BSW_NETWORK` selects the network (`signet` / `testnet` / `testnet4` / `mainnet`);
  on mainnet coins are real.
- The passphrase unlocks the seed in memory for the lifetime of the process only;
  no OS keychain integration. `BSW_PASSPHRASE` is convenient but visible to the process environment.

## Development

```bash
bundle install
bundle exec rake   # rspec + rubocop — the CI gate for every PR
```


## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
