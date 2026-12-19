# KohiRVC Remote

[日本語](#ja)

KohiRVC Remote is a sample web server built on [KohiRVC CLI](https://kohi-runrun.github.io/kohirvc-docs/cli). It lets you control KohiRVC from a browser on another PC or a phone on the same local network.

**This is a sample. It is not part of KohiRVC and is outside the scope of KohiRVC support. Use it at your own risk.** You are free to modify it (MIT License).

## Requirements

- KohiRVC (Microsoft Store) with KohiRVC CLI, running on this PC
- **Settings → Integrations → Integrations** enabled in KohiRVC
- Windows PowerShell 5.1 (included in Windows). Nothing else to install.
- The other PC or phone on the same local network

## Start

1. Extract the zip to any folder.
2. Double-click `KohiRVC_Remote.cmd`.
3. The window shows the addresses to open and a 6-digit PIN. A new PIN is made each time it starts.
4. If Windows Defender Firewall asks, allow **Private networks** only.
5. Open one of the addresses in a browser on the other PC or phone, and enter the PIN.

To stop, close the window (or press Ctrl+C).

To use another port: run `KohiRVC_Remote.cmd -Port 8766` from Command Prompt.

## What you can do

- See the state: converting or not, the selected model, total latency, monitor latency, inference time / chunk, input and output levels, Voice Safety
- Start and stop conversion
- Turn the monitor and desktop mix on or off, show or hide the KohiRVC window
- Volume: input, output, monitor, desktop mix
- Adjustments: pitch, formant, index, model volume
- Switch to a model from the list
- Japanese or English

Volume and adjustment changes are sent 0.7 seconds after your last touch.

## Security

- Use it only on a network you trust, such as your home network. **Do not expose it to the internet** (no port forwarding).
- Anyone who knows the address and the PIN can control KohiRVC while it runs. Stop it when you do not use it.
- After 5 wrong PINs, that address must wait 60 seconds.
- It uses plain HTTP (no encryption) on the local network.
- Only KohiRVC CLI's commands are accepted, with numbers or a model ID as values. Nothing else is run.

## Files

| File | Description |
|---|---|
| `KohiRVC_Remote.cmd` | Starts the server |
| `KohiRVC_Remote.ps1` | The web server (Windows PowerShell) |
| `web/index.html` | The page shown in the browser |
| `LICENSE` | MIT License |

<a id="ja"></a>

# KohiRVC Remote

KohiRVC Remote は、[KohiRVC CLI](https://kohi-runrun.github.io/kohirvc-docs/cli) を使ったサンプルの Web サーバーです。同じローカルネットワークにある別の PC やスマートフォンのブラウザから、KohiRVC を操作できます。

**これはサンプルです。KohiRVC の一部ではなく、KohiRVC のサポート対象外です。ご自身の責任でお使いください。** 自由に改造して使えます（MIT ライセンス）。

## 動作条件

- KohiRVC CLI を含む KohiRVC（Microsoft Store 版）が、この PC で起動していること
- KohiRVC の［設定］→［外部連携］→「外部連携」が有効であること
- Windows PowerShell 5.1（Windows に標準で入っています）。ほかにインストールするものはありません
- 操作する PC やスマートフォンが同じローカルネットワークにあること

## 起動

1. zip を任意のフォルダーに展開します。
2. `KohiRVC_Remote.cmd` をダブルクリックします。
3. ウィンドウに、開くアドレスと 6 桁の PIN が表示されます。PIN は起動するたびに変わります。
4. Windows Defender ファイアウォールの確認が表示された場合は、**プライベート ネットワーク** だけを許可してください。
5. 別の PC やスマートフォンのブラウザで表示されたアドレスを開き、PIN を入力します。

停止するときは、ウィンドウを閉じます（または Ctrl+C）。

別のポートを使うときは、コマンドプロンプトから `KohiRVC_Remote.cmd -Port 8766` のように実行します。

## できること

- 状態の表示：変換中かどうか、選択中のモデル、総遅延、モニター遅延、推論時間 / チャンク、入力・出力レベル、ボイスセーフティ
- 変換の開始・停止
- モニター・デスクトップMIX のオン・オフ、KohiRVC のウィンドウの表示・非表示
- 音量：入力、出力、モニター、デスクトップMIX
- 調整：ピッチ、フォルマント、インデックス、モデル音量
- 一覧からのモデルの切り替え
- 日本語・英語の切り替え

音量と調整の変更は、最後に操作してから 0.7 秒後に送信されます。

## セキュリティ

- 自宅など、信頼できるネットワークでのみ使用してください。**インターネットに公開しないでください**（ポート開放をしないでください）。
- 起動中は、アドレスと PIN を知っている人なら誰でも KohiRVC を操作できます。使わないときは停止してください。
- PIN を 5 回間違えた接続元は、60 秒間待つ必要があります。
- 通信はローカルネットワーク内の HTTP（暗号化なし）です。
- 受け付けるのは KohiRVC CLI のコマンドと、数値またはモデル ID の値だけです。それ以外は実行しません。

## ファイル

| ファイル | 説明 |
|---|---|
| `KohiRVC_Remote.cmd` | サーバーを起動します |
| `KohiRVC_Remote.ps1` | Web サーバー（Windows PowerShell） |
| `web/index.html` | ブラウザに表示する画面 |
| `LICENSE` | MIT ライセンス |
