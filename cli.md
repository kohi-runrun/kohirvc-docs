---
title: KohiRVC CLI (kohirvc-cli)
---

# KohiRVC CLI (kohirvc-cli)

[日本語](#ja)

KohiRVC CLI is a command-line interface for controlling a running instance of KohiRVC. Use it to automate KohiRVC with scripts, to integrate it with other applications, or to build your own control tools.

## Requirements

- KohiRVC CLI is bundled with KohiRVC. No separate installation is required.
- KohiRVC must be running.
- **Settings → Integrations → Integrations** must be enabled.
- Run the CLI on the same PC and as the same Windows user as KohiRVC.
- The CLI runs only while a command is executed. It does not stay resident.

Run `kohirvc-cli` from PowerShell or Command Prompt.

## Integrations and scope of support

KohiRVC and KohiRVC CLI do not provide control over a network.

With the CLI, you can build your own control tools, web interfaces, or remote control from another PC.

Tools you create, network settings, remote control environments and their security are outside the scope of KohiRVC support.

## Basic usage

```
kohirvc-cli [--no-wait] [--timeout SECONDS] <command> [value]
```

```powershell
kohirvc-cli status
kohirvc-cli start
kohirvc-cli stop
kohirvc-cli pitch =12
kohirvc-cli help
```

Each invocation sends one command and writes the result as a single line of JSON (UTF-8) to standard output. The result is also available as the exit code (see [Execution results and exit codes](#execution-results-and-exit-codes)).

Example response (excerpt, formatted for readability):

```json
{
  "app": "KohiRVC",
  "version": "1.0.x",
  "result": "accepted",
  "converting": false,
  "output_volume": 3,
  "phase": "stopped"
}
```

## Options

Options go before the command.

| Option | Description |
|---|---|
| `--timeout SECONDS` | Maximum time to wait for completion, 1–600 seconds (default: 60). See [Wait for completion](#wait-for-completion). |
| `--no-wait` | Return as soon as KohiRVC accepts the command, without waiting for completion. |

An unknown option results in `unknown`.

## Command reference

| Command | Value | Function |
|---|---|---|
| `status` | — | Get the current state |
| `start` | — | Start conversion (waits for completion) |
| `stop` | — | Stop conversion (waits for completion) |
| `convert` | — | Toggle conversion (waits for completion) |
| `monitor` / `monitor_on` / `monitor_off` | — | Toggle / turn on / turn off the monitor |
| `window` / `window_show` / `window_hide` | — | Toggle / show / hide the window (hide: to the notification area) |
| `input_volume` | `+N` `-N` `=N` | Input volume in dB (−30 to 30) |
| `output_volume` | `+N` `-N` `=N` | Output volume in dB (−30 to 30) |
| `monitor_volume` | `+N` `-N` `=N` | Monitor volume in % (0 to 400, steps of 10) |
| `desktop` | — | Toggle desktop mix (available with a WASAPI (exclusive) monitor) |
| `desktop_volume` | `+N` `-N` `=N` | Desktop mix volume in % (0 to 100, steps of 5) |
| `pitch` | `+N` `-N` `=N` | Pitch in semitones (−24 to 24) |
| `formant` | `+X` `-X` `=X` | Formant (−10 to 10, up to 2 decimal places) |
| `index` | `+X` `-X` `=X` | Index ratio (0 to 1, up to 2 decimal places) |
| `model_volume` | `+N` `-N` `=N` | Model volume in % (0 to 100) |
| `models` | — | List the imported models |
| `model_select` | model ID or name | Switch to a model (waits for completion) |
| `model_next` / `model_prev` | `[N]` (1 to 50, default 1) | Move the model candidate (as the Stream Deck dial does) |
| `model_pick` | — | Switch to the model candidate |
| `model_cancel` | — | Cancel the model candidate (a candidate is also cancelled after 5 seconds) |

### Relative and absolute values

`+N` increases the current value, `-N` decreases it, and `=N` sets it. Values are limited to the allowed range and step.

| Command | Result |
|---|---|
| `kohirvc-cli pitch +1` | Raise the pitch by 1 semitone |
| `kohirvc-cli pitch -1` | Lower the pitch by 1 semitone |
| `kohirvc-cli pitch =12` | Set the pitch to +12 semitones |
| `kohirvc-cli pitch =-12` | Set the pitch to −12 semitones |
| `kohirvc-cli output_volume =0` | Set the output volume to 0 dB |
| `kohirvc-cli formant =0.5` | Set the formant to 0.5 |

### Models

`models` lists the imported models.

Example response (formatted for readability):

```json
{
  "app": "KohiRVC",
  "version": "1.0.x",
  "result": "ok",
  "models": [
    { "id": "5ddd49939d75b8455c1056845d6b623a", "name": "My voice", "current": true, "ready": true },
    { "id": "d22ff2943b2a27a788efea9a808baee1", "name": "Another voice", "current": false, "ready": false }
  ]
}
```

| Field | Type | Description |
|---|---|---|
| `id` | string | Model ID (32 hexadecimal characters). It does not change for a model. |
| `name` | string | The name shown on the model's card |
| `current` | boolean | `true` for the selected model |
| `ready` | boolean | `true` when the model can be used for conversion now: its files are complete and it is not waiting for optimization and its optimization has not failed |

`model_select <model ID or name>` switches to a model in the same way as clicking its card. While converting, KohiRVC stops, switches the model and starts conversion again.

- The value is matched against model IDs first, then against names. A name must match exactly.
- If two or more models have the same name, no model is selected (`ambiguous`). Use the model ID instead.
- While converting, a model that is not optimized yet cannot be selected (`unavailable`).
- Enclose a name that contains spaces in quotes:

```powershell
kohirvc-cli model_select "My voice"
kohirvc-cli model_select "お気に入りのモデル"
```

## Wait for completion

`start`, `stop`, `convert` and `model_select` wait until the operation is completed, then return the state at that point:

| Command | Completed when |
|---|---|
| `start` | Conversion is running (`phase` is `running`) |
| `stop` | Conversion is stopped (`phase` is `stopped` or `loading`) |
| `convert` | As `start` or `stop`, whichever it did |
| `model_select` | The model is selected, and, if KohiRVC was converting, conversion is running again |

- If the operation does not happen (for example, conversion does not start), the result is `failed`.
- If it is not completed within `--timeout`, the result is `pending`. **The CLI only stops waiting: KohiRVC continues the operation.** Use `status` to check the outcome.
- With `--no-wait`, the CLI returns as soon as KohiRVC accepts the command (`accepted`), before completion.
- While the CLI is waiting, other commands, the Stream Deck plugin and the VR overlay can still communicate with KohiRVC.

Other commands return the state right after the command is applied.

## State fields

`status` and the other commands (except `models`) return the state. New fields may be added in future versions; ignore fields you do not use.

| Field | Type | Description |
|---|---|---|
| `app` | string | Always `"KohiRVC"` |
| `version` | string | KohiRVC version |
| `result` | string | See [Execution results and exit codes](#execution-results-and-exit-codes) |
| `phase` | string | `stopped`, `starting`, `running`, `stopping`, `loading` (the selected model is being prepared), `switching` (a model is being switched) |
| `converting` | boolean | `true` while converting, including while starting or stopping |
| `convert_enabled` | boolean | Start/stop is available now |
| `monitor_on` | boolean | The monitor is on |
| `model` | string | Name of the selected model |
| `model_id` | string | ID of the selected model |
| `select_id` | string | `model_select` only: ID of the model that was selected by the value |
| `input_volume` | number | Input volume, dB (integer) |
| `output_volume` | number | Output volume, dB (integer) |
| `monitor_volume` | number | Monitor volume, % (integer) |
| `desktop_on` | boolean | Desktop mix is on |
| `desktop_volume` | number | Desktop mix volume, % (integer) |
| `pitch` | number | Pitch, semitones (integer) |
| `formant` | number | Formant (2 decimal places) |
| `index` | number | Index ratio, 0–1 (2 decimal places) |
| `model_volume` | number | Model volume, % (integer) |
| `…_enabled` | boolean | The corresponding setting can be changed now (for example `output_enabled`, `pitch_enabled`) |
| `latency` | string | Total latency in ms as displayed by KohiRVC (for example `"49.3"`); `"—"` while not available |
| `monitor_latency` | string | Monitor latency in ms as displayed by KohiRVC; `"—"` while not available |
| `process_ms`, `block_ms` | string | Processing time and chunk length in ms as displayed by KohiRVC; empty while stopped |
| `in_level`, `out_level` | number | Input and output level, dBFS (integer; −80 means silence) |
| `window_shown` | boolean | The window is shown (not hidden to the notification area, not minimized) |
| `voice_safety` | string | Voice Safety: `"on"`, `"off"`, `"failed"`, or `""` when its status display is off |

The other fields in the response (`candidate`, `…_image_key`, `…_initial`) are used by the Stream Deck plugin.

## Execution results and exit codes

| `result` | Meaning | Exit code |
|---|---|---|
| `ok` | State returned (`status`, `models`) | 0 |
| `accepted` | Command accepted (and, for commands that wait, completed) | 0 |
| `already` | Already in the requested state (for example `start` while converting) | 0 |
| `not_running` | KohiRVC is not running for this Windows user | 1 |
| `integrations_off` | KohiRVC is running, but Integrations is disabled | 1 |
| `refused` | KohiRVC closed the connection without a response | 1 |
| `not_kohirvc` | Another program responded in place of KohiRVC (nothing was sent) | 1 |
| `no_connection` | Could not connect to KohiRVC | 1 |
| `busy` | KohiRVC did not respond in time | 2 |
| `unavailable` | Not available in the current state (the control is disabled in KohiRVC) | 2 |
| `unknown` | Unknown command, invalid value or invalid option | 3 |
| `not_found` | `model_select`: no such model | 3 |
| `ambiguous` | `model_select`: two or more models have that name | 3 |
| `failed` | Command accepted, but the operation failed (conversion did not start, the model was not switched) | 4 |
| `pending` | Command accepted, but not completed within the timeout (KohiRVC continues the operation) | 5 |

### Retrying

After `busy`, a timeout or a connection error, check the current state with `status` before retrying. The command may already have been applied: retrying a relative value (`pitch +1`) or a toggle (`convert`, `monitor`) without checking may cause an unintended change.

For automation, prefer `start` / `stop` over `convert`, `monitor_on` / `monitor_off` over `monitor`, and absolute values (`=N`) over relative values.

## Examples

PowerShell:

```powershell
$state = kohirvc-cli status | ConvertFrom-Json
if ($state.phase -eq 'stopped') { kohirvc-cli start }
```

Python:

```python
import json
import subprocess

def kohirvc(*args):
    p = subprocess.run(["kohirvc-cli", *args], capture_output=True, encoding="utf-8")
    return p.returncode, json.loads(p.stdout)

code, state = kohirvc("model_select", "My voice")
print(code, state["result"], state.get("model"))
```

## Sample: KohiRVC Remote

A sample web server that lets you control KohiRVC from a browser on another PC or a phone on the same local network, using KohiRVC CLI: [KohiRVC_Remote.zip](samples/KohiRVC_Remote.zip) ([description and source](samples/remote/)). It is a sample and outside the scope of KohiRVC support (MIT License).

## Notes

- KohiRVC handles one connection at a time. Simultaneous commands wait for each other (up to 3 seconds, then `busy`).
- Programs running as another Windows user (for example, a Windows service) cannot connect to KohiRVC.

<a id="ja"></a>

# KohiRVC CLI（kohirvc-cli）

KohiRVC CLI は、起動中の KohiRVC をコマンドラインから操作するためのインターフェースです。スクリプトによる操作の自動化、外部アプリケーションとの連携、独自の操作ツールの開発などに利用できます。

## 動作条件

- KohiRVC CLI は KohiRVC に同梱されています。別途インストールする必要はありません。
- KohiRVC が起動している必要があります。
- ［設定］→［外部連携］→「外部連携」を有効にしてください。
- KohiRVC と同一の PC・同一の Windows ユーザーから実行してください。
- CLI はコマンドの実行時のみ動作し、常駐しません。

PowerShell またはコマンドプロンプトから `kohirvc-cli` を実行できます。

## 外部連携とサポート範囲

KohiRVC 本体および CLI は、ネットワーク経由での操作を直接提供しません。

CLI を利用することで、独自の操作ツールや Web インターフェース、別 PC からのリモート操作環境を構築できます。

利用者が作成した外部ツール、ネットワーク設定、リモート操作環境およびそれらのセキュリティ管理は、KohiRVC のサポート対象外です。

## 基本的な使い方

```
kohirvc-cli [--no-wait] [--timeout 秒] <コマンド> [値]
```

```powershell
kohirvc-cli status
kohirvc-cli start
kohirvc-cli stop
kohirvc-cli pitch =12
kohirvc-cli help
```

CLI は 1 回の呼び出しにつき 1 つのコマンドを送信し、実行結果を UTF-8 の JSON 形式で 1 行、標準出力に出力します。実行結果は終了コードからも確認できます（[実行結果と終了コード](#実行結果と終了コード)）。

応答例（一部抜粋・整形済み）：

```json
{
  "app": "KohiRVC",
  "version": "1.0.x",
  "result": "accepted",
  "converting": false,
  "output_volume": 3,
  "phase": "stopped"
}
```

## オプション

オプションはコマンドの前に指定します。

| オプション | 説明 |
|---|---|
| `--timeout 秒` | 処理完了までの最大待機時間。1〜600 秒（既定：60）。[処理完了までの待機](#処理完了までの待機) を参照 |
| `--no-wait` | 処理完了を待たず、KohiRVC がコマンドを受理した時点で応答を返します |

不明なオプションは `unknown` になります。

## コマンドリファレンス

| コマンド | 値 | 機能 |
|---|---|---|
| `status` | — | 現在の状態を取得 |
| `start` | — | 変換を開始（処理完了まで待機） |
| `stop` | — | 変換を停止（処理完了まで待機） |
| `convert` | — | 変換の開始・停止を切り替え（処理完了まで待機） |
| `monitor` / `monitor_on` / `monitor_off` | — | モニターの切り替え／オン／オフ |
| `window` / `window_show` / `window_hide` | — | ウィンドウの切り替え／表示／非表示（通知領域に格納） |
| `input_volume` | `+N` `-N` `=N` | 入力音量 dB（−30〜30） |
| `output_volume` | `+N` `-N` `=N` | 出力音量 dB（−30〜30） |
| `monitor_volume` | `+N` `-N` `=N` | モニター音量 %（0〜400、10 刻み） |
| `desktop` | — | デスクトップMIX のオン・オフ（モニターが WASAPI（排他）のとき） |
| `desktop_volume` | `+N` `-N` `=N` | デスクトップMIX の音量 %（0〜100、5 刻み） |
| `pitch` | `+N` `-N` `=N` | ピッチ 半音（−24〜24） |
| `formant` | `+X` `-X` `=X` | フォルマント（−10〜10、小数点以下 2 桁まで） |
| `index` | `+X` `-X` `=X` | インデックス比率（0〜1、小数点以下 2 桁まで） |
| `model_volume` | `+N` `-N` `=N` | モデル音量 %（0〜100） |
| `models` | — | インポート済みのモデルの一覧を取得 |
| `model_select` | モデル ID または名前 | モデルを切り替え（処理完了まで待機） |
| `model_next` / `model_prev` | `[N]`（1〜50、既定 1） | モデルの候補を移動（Stream Deck のダイヤルと同じ動作） |
| `model_pick` | — | 候補のモデルに切り替え |
| `model_cancel` | — | モデル選択をキャンセル（候補は 5 秒後にも自動でキャンセル） |

### 相対値と絶対値

`+N` は現在値に加算、`-N` は減算、`=N` は指定した値に設定します。値は指定可能な範囲と刻みに制限されます。

| コマンド | 動作 |
|---|---|
| `kohirvc-cli pitch +1` | 現在値から 1 半音上げる |
| `kohirvc-cli pitch -1` | 現在値から 1 半音下げる |
| `kohirvc-cli pitch =12` | ピッチを +12 半音に設定 |
| `kohirvc-cli pitch =-12` | ピッチを −12 半音に設定 |
| `kohirvc-cli output_volume =0` | 出力音量を 0 dB に設定 |
| `kohirvc-cli formant =0.5` | フォルマントを 0.5 に設定 |

### モデル

`models` でインポート済みのモデルの一覧を取得します。

応答例（整形済み）：

```json
{
  "app": "KohiRVC",
  "version": "1.0.x",
  "result": "ok",
  "models": [
    { "id": "5ddd49939d75b8455c1056845d6b623a", "name": "My voice", "current": true, "ready": true },
    { "id": "d22ff2943b2a27a788efea9a808baee1", "name": "Another voice", "current": false, "ready": false }
  ]
}
```

| フィールド | 型 | 説明 |
|---|---|---|
| `id` | string | モデル ID（16 進数 32 文字）。モデルごとに固定です |
| `name` | string | モデルのカードに表示される名前 |
| `current` | boolean | 選択中のモデルは `true` |
| `ready` | boolean | 現在変換に使用できるモデルは `true`。必要なファイルがそろっていて、最適化待ちでも最適化の失敗でもないモデルが該当します |

`model_select <モデル ID または名前>` は、モデルのカードをクリックしたときと同じ動作でモデルを切り替えます。変換中は、変換を停止してモデルを切り替え、変換を再開します。

- 指定した値は、まずモデル ID と照合し、一致しなければ名前と照合します。名前は完全一致のみです。
- 同じ名前のモデルが 2 つ以上ある場合は選択しません（`ambiguous`）。モデル ID を指定してください。
- 変換中は、最適化が済んでいないモデルを選択できません（`unavailable`）。
- 空白を含む名前は引用符で囲んでください。

```powershell
kohirvc-cli model_select "My voice"
kohirvc-cli model_select "お気に入りのモデル"
```

## 処理完了までの待機

`start`・`stop`・`convert`・`model_select` は処理の完了まで待機し、その時点の状態を返します。

| コマンド | 完了の条件 |
|---|---|
| `start` | 変換中になった（`phase` が `running`） |
| `stop` | 変換が停止した（`phase` が `stopped` または `loading`） |
| `convert` | 実行した操作（開始または停止）に応じて `start`・`stop` と同じ |
| `model_select` | モデルが選択され、変換中だった場合は変換が再開した |

- 処理が行われなかった場合（変換が開始されなかった場合など）は `failed` になります。
- `--timeout` の時間内に完了しなかった場合は `pending` になります。**CLI が待機をやめるだけで、KohiRVC は処理を継続します。** 結果は `status` で確認してください。
- `--no-wait` を指定すると、完了を待たず、KohiRVC がコマンドを受理した時点で応答を返します（`accepted`）。
- CLI が待機している間も、ほかのコマンドや Stream Deck プラグイン、VR オーバーレイは KohiRVC と通信できます。

ほかのコマンドは、コマンドが反映された直後の状態を返します。

## 状態のフィールド

`status` とほかのコマンド（`models` を除く）は状態を返します。今後のバージョンでフィールドが追加される場合があります。使用しないフィールドは無視してください。

| フィールド | 型 | 説明 |
|---|---|---|
| `app` | string | 常に `"KohiRVC"` |
| `version` | string | KohiRVC のバージョン |
| `result` | string | [実行結果と終了コード](#実行結果と終了コード) を参照 |
| `phase` | string | `stopped` 停止中、`starting` 開始処理中、`running` 変換中、`stopping` 停止処理中、`loading` 選択したモデルを準備中、`switching` モデルを切り替え中 |
| `converting` | boolean | 変換中は `true`（開始処理中・停止処理中を含む） |
| `convert_enabled` | boolean | 現在、変換の開始・停止ができる |
| `monitor_on` | boolean | モニターがオン |
| `model` | string | 選択中のモデルの名前 |
| `model_id` | string | 選択中のモデルの ID |
| `select_id` | string | `model_select` のみ：指定された値で選んだモデルの ID |
| `input_volume` | number | 入力音量 dB（整数） |
| `output_volume` | number | 出力音量 dB（整数） |
| `monitor_volume` | number | モニター音量 %（整数） |
| `desktop_on` | boolean | デスクトップMIX がオン |
| `desktop_volume` | number | デスクトップMIX の音量 %（整数） |
| `pitch` | number | ピッチ 半音（整数） |
| `formant` | number | フォルマント（小数点以下 2 桁） |
| `index` | number | インデックス比率 0〜1（小数点以下 2 桁） |
| `model_volume` | number | モデル音量 %（整数） |
| `…_enabled` | boolean | 対応する設定を現在変更できる（`output_enabled`、`pitch_enabled` など） |
| `latency` | string | KohiRVC に表示される総遅延 ms（例：`"49.3"`）。取得できないときは `"—"` |
| `monitor_latency` | string | KohiRVC に表示されるモニター遅延 ms。取得できないときは `"—"` |
| `process_ms`、`block_ms` | string | KohiRVC に表示される処理時間・チャンク長 ms。停止中は空 |
| `in_level`、`out_level` | number | 入力・出力レベル dBFS（整数。−80 は無音） |
| `window_shown` | boolean | ウィンドウが表示されている（通知領域に格納されておらず、最小化されていない） |
| `voice_safety` | string | ボイスセーフティ：`"on"`、`"off"`、`"failed"`（設定失敗）。状態表示がオフのときは `""` |

応答に含まれるほかのフィールド（`candidate`、`…_image_key`、`…_initial`）は Stream Deck プラグイン用です。

## 実行結果と終了コード

| `result` | 意味 | 終了コード |
|---|---|---|
| `ok` | 状態を取得した（`status`、`models`） | 0 |
| `accepted` | コマンドが受理された（待機するコマンドでは処理も完了） | 0 |
| `already` | すでに指定された状態（変換中の `start` など） | 0 |
| `not_running` | この Windows ユーザーで KohiRVC が起動していない | 1 |
| `integrations_off` | KohiRVC は起動しているが、外部連携が無効 | 1 |
| `refused` | KohiRVC が応答せずに接続を閉じた | 1 |
| `not_kohirvc` | KohiRVC ではないプログラムが応答した（コマンドは送信していません） | 1 |
| `no_connection` | KohiRVC に接続できなかった | 1 |
| `busy` | KohiRVC が時間内に応答しなかった | 2 |
| `unavailable` | 現在の状態では実行できない（KohiRVC の画面で操作できない状態） | 2 |
| `unknown` | 不明なコマンド、不正な値、または不明なオプション | 3 |
| `not_found` | `model_select`：該当するモデルがない | 3 |
| `ambiguous` | `model_select`：同じ名前のモデルが 2 つ以上ある | 3 |
| `failed` | コマンドは受理されたが、処理に失敗した（変換が開始されない、モデルが切り替わらない） | 4 |
| `pending` | コマンドは受理されたが、待機時間内に処理が完了しなかった（KohiRVC は処理を継続） | 5 |

### 再試行について

`busy`、タイムアウト、通信エラーが発生した場合は、`status` コマンドで現在の状態を確認してから再試行してください。コマンドがすでに反映されている場合があり、相対値の変更（`pitch +1`）やトグル操作（`convert`、`monitor`）を無条件に再試行すると、意図しない操作が行われる場合があります。

自動化では、`convert` より `start` / `stop`、`monitor` より `monitor_on` / `monitor_off`、相対値より絶対値（`=N`）を使用してください。

## 使用例

PowerShell：

```powershell
$state = kohirvc-cli status | ConvertFrom-Json
if ($state.phase -eq 'stopped') { kohirvc-cli start }
```

Python：

```python
import json
import subprocess

def kohirvc(*args):
    p = subprocess.run(["kohirvc-cli", *args], capture_output=True, encoding="utf-8")
    return p.returncode, json.loads(p.stdout)

code, state = kohirvc("model_select", "My voice")
print(code, state["result"], state.get("model"))
```

## サンプル：KohiRVC Remote

KohiRVC CLI を使い、同じローカルネットワークにある別の PC やスマートフォンのブラウザから KohiRVC を操作できるサンプルの Web サーバーです：[KohiRVC_Remote.zip](samples/KohiRVC_Remote.zip)（[説明とソース](samples/remote/)）。サンプルであり、KohiRVC のサポート対象外です（MIT ライセンス）。

## 注意事項

- KohiRVC は一度に 1 つの接続を処理します。同時に送信されたコマンドは順番に処理されます（3 秒以内に処理できない場合は `busy`）。
- 別の Windows ユーザーとして動作するプログラム（Windows サービスなど）からは接続できません。
