# Signal Sync Commute

歩行者向けの信号同期・通学最適化アプリの Flutter MVP 骨格です。

## MVPの対象

- 信号マスタ管理
- 「青になった」観測記録
- ローカル保存
- 将来の Firebase 同期に耐えるイベント構造
- GPS 取得基盤
- 周期分析用の下地

## データ設計

### `signal_id`

`area_segment_variant` を基本形とします。

例:

- `hirano_exit_a`
- `hirano_mid_b`
- `huzoku_front_c`

### 観測イベント

1レコードを「事実イベント」として保存します。

```json
{
  "observationId": "uuid",
  "signalId": "hirano_exit_a",
  "eventType": "green_started",
  "recordedAt": "2026-05-23T07:58:10.123Z",
  "userId": "local-device",
  "latitude": 34.622,
  "longitude": 135.551,
  "walkingMode": "normal",
  "source": "manual_tap",
  "notes": null,
  "syncedAt": null
}
```

周期分析はこのイベント列から後段で行います。推定結果を元データに混ぜず、別スナップショットとして扱います。

## Firebase 接続

この骨格では `FirebaseFirestore` を直接必須にせず、同期サービスの差し替えを前提にしています。実運用では `flutterfire configure` 実行後に `firebase_options.dart` を追加してください。

## 横断歩道候補の取り込み

`../gemini-code-1780031423571.py` は Overpass から横断歩道候補を取得して `assets/crosswalks_bbox.json` に保存します。

アプリは起動時にこの JSON を読み込み、地図上へオレンジの候補点として重ねます。ファイルが空、または未生成でも、既存の `seededSignals` だけで動作します。

## セットアップ

この環境では `flutter` / `firebase` CLI が未導入だったため、プロジェクト初期化は手動です。実機で動かすには以下が必要です。

1. Flutter SDK を導入
2. `flutter create .`
3. 必要なら本骨格ファイルとの差分を保持
4. `flutterfire configure`
5. `flutter pub get`
6. `flutter run`
