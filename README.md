# dtv-nix

日本のデジタルテレビ（DTV）録画・視聴・エンコード環境を NixOS 上で構築するための Flake です。  
`px4_drv`、`recisdb`、`ISDBScanner`、Mirakurun、Linux ネイティブ版 EDCB、KonomiTV、Amatsukaze などのパッケージと NixOS モジュールを提供します。

> [!NOTE]
> このリポジトリは個人用途で管理しているため、NixOS モジュールのオプション名・既定値やパッケージ構成などは予告なく変更される可能性があります。

```text
PX4 チューナー (px4_drv + pcscd)
  └─ recisdb ─▶ Mirakurun ─┬─▶ EDCB (録画予約・EPG 管理) ──▶ Amatsukaze (自動 CM カット・エンコード)
                           └─▶ KonomiTV (ライブ視聴・録画再生 WebUI)
```

- 対応アーキテクチャ: `x86_64-linux` / `aarch64-linux`
  - `amatsukaze`、`qsvenc`、`qsvenc-legacy`、`nvenc`、`join_logo_scp`、`nicojk_ass`、AviSynth+ CUDA 関連パッケージは `x86_64-linux` のみ対応です。
  - タスク投入用の `amatsukaze-add-task` は `aarch64-linux` でも利用できます。

## NixOS モジュール

| モジュール | 名前空間 | 概要 |
| --- | --- | --- |
| `nixosModules.default` / `nixosModules.dtv` | （下記すべて） | すべての NixOS モジュールをまとめてインポート |
| `nixosModules.px4` | `hardware.px4` | `px4_drv` カーネルモジュール、`it930x-firmware`、udev ルール、`pcscd` (`ifd-px4`) |
| `nixosModules.edcb` | `services.edcb` | Linux 版 EDCB (`EpgTimerSrv` + Material WebUI)、BonDriver・WritePlugin・各種フック管理 |
| `nixosModules.konomitv` | `services.konomitv` | KonomiTV サーバー、`config.yaml` の生成・管理 |
| `nixosModules.amatsukaze` | `services.amatsukaze` | AmatsukazeServerCLI / WebUI、初期設定ディレクトリの展開 |

## 導入

`flake.nix` の `inputs` に `dtv-nix` を追加し、`nixosModules.dtv`（または必要な個別モジュール）をホストの `modules` に読み込みます。

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    dtv-nix.url = "github:yasamari/dtv-nix";
  };

  outputs =
    {
      self,
      nixpkgs,
      dtv-nix,
      ...
    }:
    {
      nixosConfigurations.dtv-server = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit dtv-nix; };
        modules = [
          ./configuration.nix
          dtv-nix.nixosModules.dtv
        ];
      };
    };
}
```

### 前提設定

- NVIDIA / CUDA 関連や一部ファームウェアを使うため、`nixpkgs.config.allowUnfree = true;` を有効にしてください。
- 旧世代 Intel CPU で `qsvenc-legacy` (`intel-media-sdk`) を利用する場合は、以下も追加してください。

```nix
{
  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.permittedInsecurePackages = [
    "intel-media-sdk-23.2.2"
  ];
}
```

> **パッケージの参照方法**  
> 各 NixOS モジュールはデフォルトで `dtv-nix` 自身の `packages.${system}.*` を参照するため、`overlays.default` は不要です。  
> パッケージを個別に追加・上書きする場合も、`dtv-nix.packages.${pkgs.stdenv.hostPlatform.system}.<name>` 経由での参照を推奨します。

---

## 構築ガイド（Mirakurun + EDCB + KonomiTV + Amatsukaze）

### Step 1: チューナーとスキャンツールの導入

まず PX4 系チューナーのドライバ・内蔵カードリーダー (`hardware.px4`) と、録画ファイルをサービス間で共有するための `dtv` グループ、`isdbscanner` / `recisdb` を導入します。

```nix
{ pkgs, dtv-nix, ... }:
let
  dtvPkgs = dtv-nix.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  hardware.px4 = {
    enable = true;
    cardReader.enable = true;
  };

  # EDCB / KonomiTV / Amatsukaze で録画ディレクトリの権限を共有するグループ
  users.groups.dtv = { };

  environment.systemPackages = [
    dtvPkgs.isdbscanner
    dtvPkgs.recisdb
  ];
}
```

`nixos-rebuild switch`（カーネルモジュール導入のため必要に応じて再起動）後、`isdb-scanner` でチャンネルスキャンを実行します。

```bash
isdb-scanner ./scanned
```

`./scanned` 配下に `Mirakurun/`（`tuners.yml`, `channels.yml`）と `EDCB-Wine/`（`ChSet4.txt`, `ChSet5.txt`）が生成されます。

---

### Step 2: Mirakurun の設定

nixpkgs の `services.mirakurun` モジュールと `dtv-nix` の `mirakurun`・`recisdb` を組み合わせ、Step 1 で生成した `tuners.yml` / `channels.yml` を配置します。  
`tuners.yml` 内の `recisdb` は Nix ストアの絶対パスに置換しておきます。

```nix
{
  config,
  pkgs,
  dtv-nix,
  ...
}:
let
  dtvPkgs = dtv-nix.packages.${pkgs.stdenv.hostPlatform.system};
  mirakurunUser = config.users.users.mirakurun.name;
  mirakurunGroup = config.users.users.mirakurun.group;
in
{
  security.polkit.enable = true;

  # nixpkgs の services.mirakurun が使うパッケージを dtv-nix 版に差し替える
  nixpkgs.overlays = [
    (final: prev: {
      mirakurun = dtvPkgs.mirakurun;
    })
  ];

  services.mirakurun = {
    enable = true;
    port = 40772;
    openFirewall = false;
    allowSmartCardAccess = true;

    serverSettings = {
      hostname = "localhost";
      allowIPv4CidrRanges = [
        "127.0.0.0/8"
        "192.168.0.0/16"
      ];
    };

    # /etc/mirakurun/*.yml で管理するため null を指定
    tunerSettings = null;
    channelSettings = null;
  };

  environment.etc = {
    "mirakurun/channels.yml" = {
      source = ./scanned/Mirakurun/channels.yml;
      mode = "0644";
      user = mirakurunUser;
      group = mirakurunGroup;
    };
    "mirakurun/tuners.yml" = {
      source = pkgs.substitute {
        src = ./scanned/Mirakurun/tuners.yml;
        substitutions = [
          "--replace-fail"
          "recisdb"
          "${dtvPkgs.recisdb}/bin/recisdb"
        ];
      };
      mode = "0644";
      user = mirakurunUser;
      group = mirakurunGroup;
    };
  };
}
```

---

### Step 3: EDCB の設定

`services.edcb` は Linux ネイティブ版 EDCB (`EpgTimerSrv`) を起動し、`edcb-material-webui` も同梱しています。  
Mirakurun に接続する Linux 版 BonDriver（`BonDriver_LinuxMirakurun` 等）の `.so` と、Step 1 で生成した `ChSet4.txt` / `ChSet5.txt` を指定します。

- `bonDrivers.<name>` の属性名は `BonDriver_` 始まり（拡張子なし）にしてください。`chSet4File` を指定する場合は `tunerName` も必須です。
- 録画先ディレクトリはあらかじめ作成し、`dtv` グループが読み書きできるように権限を設定してください。

```nix
{ config, ... }:
let
  mkBonDriverSettings = priority: {
    GLOBAL = {
      SERVER_SOCKPATH = config.services.mirakurun.unixSocket;
      SERVER_TYPE = "unix";
      DECODE_B25 = 1;
      PRIORITY = priority;
      SERVICE_SPLIT = 0;
    };
  };

  bonDriverSo = "/path/to/BonDriver_LinuxMirakurun.so";
in
{
  services.edcb = {
    enable = true;
    group = "dtv";
    openFirewall = true; # HTTP 5510 / TCP 4510

    bonDrivers = {
      BonDriver_LinuxMirakurun_T = {
        soFile = bonDriverSo;
        tunerName = "LinuxMirakurun";
        chSet4File = ./scanned/EDCB-Wine/BonDriver_mirakc_T.ChSet4.txt;
        settings = mkBonDriverSettings 9;
      };
      BonDriver_LinuxMirakurun_S = {
        soFile = bonDriverSo;
        tunerName = "LinuxMirakurun";
        chSet4File = ./scanned/EDCB-Wine/BonDriver_mirakc_S.ChSet4.txt;
        settings = mkBonDriverSettings 10;
      };
    };

    chSet5File = ./scanned/EDCB-Wine/ChSet5.txt;
  };
}
```

起動後、`http://<ホストIP>:5510/E3/`（Material WebUI）または `http://<ホストIP>:5510/` から番組表・チューナー数・録画保存フォルダを設定します。

---

### Step 4: KonomiTV の設定

`services.konomitv` で KonomiTV を有効化し、EDCB と Mirakurun に接続します。  
`settings` に YAML 相当の Nix 属性セットを記述すると `/var/lib/konomitv/config.yaml` が生成されます。

- `mutableSettings = true`（既定）: 初回のみ `settings` をコピーし、以降は WebUI からの設定変更を保持します。
- `mutableSettings = false`: Nix で生成した `config.yaml` へのシンボリックリンクで固定します。

```nix
{
  config,
  pkgs,
  dtv-nix,
  ...
}:
let
  dtvPkgs = dtv-nix.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  services.konomitv = {
    enable = true;
    group = "dtv";
    openFirewall = true;
    mutableSettings = false;

    # 旧世代 Intel CPU でレガシー QSV を使う場合は以下のように override できます:
    # package = dtvPkgs.konomitv.override {
    #   qsvenc = dtvPkgs.qsvenc-legacy;
    #   nvenc = null;
    # };

    settings = {
      general = {
        backend = "EDCB";
        always_receive_tv_from_mirakurun = true;
        edcb_url = "tcp://127.0.0.1:${toString config.services.edcb.tcpPort}/";
        mirakurun_url = "http://127.0.0.1:${toString config.services.mirakurun.port}";
        encoder = "QSVEncC"; # "FFmpeg" / "QSVEncC" / "NVEncC"
      };
      server = {
        port = 7000;
      };
      video = {
        recorded_folders = [
          "/srv/tv/recorded"
          "/srv/tv/encoded"
        ];
      };
      capture = {
        upload_folders = [
          "/var/lib/konomitv/captures"
        ];
      };
    };
  };
}
```

ハードウェアエンコードを使う場合は、環境に合わせて GPU ドライバも設定してください。

- **Intel GPU (`QSVEncC`)**: `hardware.graphics.enable = true;` と `intel-media-driver`、`vpl-gpu-rt` + `intel-compute-runtime`（旧世代 Intel CPU では `intel-media-sdk` + `intel-compute-runtime-legacy1`）を `hardware.graphics.extraPackages` に追加します。
- **NVIDIA GPU (`NVEncC`)**: `hardware.graphics.enable = true;` と `hardware.nvidia` を有効化します。

---

### Step 5: Amatsukaze の追加と自動エンコード連携

`services.amatsukaze` を有効化すると、AmatsukazeServer（既定ポート `32768`）と WebUI / REST API（`32769`）が起動します。  
EDCB の `postRecEndCommand` から `AmatsukazeAddTask` を呼ぶことで、録画終了後に自動でエンコードキューへ追加できます。

- `post*Command` の先頭に `# _EDCBX_DIRECT_` を書くと、Linux 版 EDCB が直接スクリプトとして実行します。
- Amatsukaze を別ホストで動かす場合は、`-ip` をエンコードサーバーのアドレスに変更し、録画サーバー側では軽量な `dtvPkgs.amatsukaze-add-task` パッケージのみを導入できます。

```nix
{ pkgs, dtv-nix, ... }:
let
  dtvPkgs = dtv-nix.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  services.amatsukaze = {
    enable = true;
    group = "dtv";
    port = 32768; # WebUI は port + 1 (= 32769)
    openFirewall = true;
  };

  services.edcb.postRecEndCommand = ''
    # _EDCBX_DIRECT_
    set -eu

    if [ -z "''${FilePath:-}" ]; then
      exit 0
    fi

    ${dtvPkgs.amatsukaze-add-task}/bin/AmatsukazeAddTask \
      -f "$FilePath" \
      -ip 127.0.0.1 \
      -p 32768 \
      -s "自動選択_デフォルト" \
      -o "/srv/tv/encoded"
  '';
}
```

起動後、`http://<ホストIP>:32769/` から WebUI にアクセスしてエンコードプロファイルや各種設定を行います。  
NVEnc や AviSynth+ CUDA フィルタを利用する場合は、ホスト側で NVIDIA ドライバを有効にしてください（`/run/opengl-driver/lib` を参照します）。

---

## モジュール補足

| サービス | 状態ディレクトリ | 既定ユーザー / グループ | 既定ポート | 初期化・管理挙動 |
| --- | --- | --- | --- | --- |
| `services.edcb` | `/var/lib/edcb` | `edcb` / `edcb` | HTTP `5510`, TCP `4510` | `EpgTimerSrv.ini`・`HttpPublic.ini` 等は初回のみコピー。`HttpPublic`、`BonDriver_*`、`Write_*.so`、`Post*.sh`、`ChSet5.txt`（指定時）は起動前に同期 |
| `services.konomitv` | `/var/lib/konomitv` | `konomitv` / `konomitv` | `7000`（`settings.server.port`） | `mutableSettings = true` なら初回のみ `config.yaml` をコピー、`false` ならシンボリックリンクで固定 |
| `services.amatsukaze` | `/var/lib/amatsukaze` | `amatsukaze` / `amatsukaze` | Server `32768`, WebUI `32769` | `drcs` / `JL` / `profile` / `bat` / `avs` は未作成のディレクトリのみ初回コピー |

## 開発・ビルド

```bash
# 公開しているパッケージ・モジュール・チェック一覧を確認
nix flake show --all-systems

# 単一パッケージのビルド
nix build -L .#edcb
nix build -L .#konomitv
nix build -L .#amatsukaze

# 単一チェックの実行
nix build -L .#checks.x86_64-linux.edcb

# フォーマット
nix fmt
```
