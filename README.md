# rogue_type

Godot 4 で動かす、日本語タイピングゲームのプロトタイプです。

## いま入っている内容

- かなのお題を見てローマ字入力するコアゲームループ
- `shi/si` や `chi/ti` など、一般的なローマ字入力揺れへの対応
- 30秒×4セットのゲーム進行
- セット間に選択できる3種類の固定報酬と取得済み報酬の表示
- 報酬選択後、Enter / Spaceで次セット開始
- スコア、連続正解数、正確さの表示
- Enter / 送信ボタンで回答、リスタート対応

## 起動方法

1. Godot 4.7 でこのリポジトリを開く
2. `scenes/Main.tscn` を実行、またはそのままプロジェクトを再生する

メインシーンは `/home/runner/work/rogue_type/rogue_type/scenes/Main.tscn` です。

## 自動テスト

Godot 4.4.1のヘッドレスコンテナを使い、Push / Pull Requestごとにシーン読み込みとロジックテストを実行します。

ローカルにGodotをインストールしている場合は、リポジトリのルートで次を実行できます。

```sh
godot --headless --path . --editor --quit
godot --headless --path . --script res://scripts/test_main.gd
```

GUIスモークテストはXvfb上で実行できます。

```sh
xvfb-run -a godot --path . --script res://scripts/test_gui.gd
```

このテストはゲーム起動、報酬選択、Enterによる次セット開始を確認し、`/tmp/rogue_type_gui.png`に画面を保存します。CIでは失敗時にログとスクリーンショットをArtifactとして保存します。

## 手動確認チェックリスト

- [ ] セット終了後に報酬パネルが表示される
- [ ] 3種類の報酬をクリックすると、取得済み報酬に表示される
- [ ] 報酬選択後、Enter / Spaceを押すまで次セットが始まらない
- [ ] 制限時間＋5秒が次セットに反映される
- [ ] ノーミス時のスコア加算がミスのないセットだけに反映される
- [ ] 4セット終了後に最終スコアが表示される
